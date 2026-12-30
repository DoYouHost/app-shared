import 'dart:async';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_usage/app_usage.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'usage_bindings.dart';

/// Overridden in `main` with the reporter that has read its stored consent.
/// The default records nothing.
final usageReporterProvider = Provider<UsageReporter>(
  (ref) => UsageStats.inert(),
);

/// Whether this build can send anywhere. A test that exercises the switch
/// overrides it.
final usageAvailableProvider = Provider<bool>(
  (ref) => UsageConfig.isConfigured,
);

/// The consent, and what hangs off it: the tap probe is attached only while it
/// is granted, and the day's flush runs at launch and on every resume.
final usageControllerProvider = NotifierProvider<UsageController, UsageConsent>(
  UsageController.new,
);

class UsageController extends Notifier<UsageConsent> {
  InteractionProbe? _taps;
  AppLifecycleListener? _lifecycle;
  List<ProviderSubscription<Object?>> _server = const [];
  UsageDayTicker? _midnight;
  void Function()? _forgetServer;

  /// The server's id as last noted: what still stands on a day with no event.
  String? _serverId;

  /// Whether the consent question is on screen, so a second screen that wants to
  /// ask finds it taken. On the controller and not a global: it lives and dies
  /// with the app's providers.
  bool asking = false;

  /// The reporter this controller configured, kept so that disposing it can
  /// undo that: `ref` is not usable while a provider is being disposed.
  UsageReporter? _held;

  UsageReporter get _reporter => ref.read(usageReporterProvider);
  UsageBindings get _bindings => ref.read(usageBindingsProvider);

  @override
  UsageConsent build() {
    final reporter = _held = _reporter;
    ref.onDispose(_stop);
    if (!ref.read(usageAvailableProvider)) return UsageConsent.unknown;

    reporter.isPaused = () => ref.read(_bindings.isDemo);
    _lifecycle = AppLifecycleListener(onResume: _onResume);
    if (reporter.consent == UsageConsent.granted) _start();
    unawaited(reporter.flush());
    return reporter.consent;
  }

  /// What the switch in the settings calls. A build with nowhere to send to
  /// ignores it, so a stored "granted" can never outlive the server it was for.
  Future<void> setConsent(UsageConsent value) async {
    if (!ref.read(usageAvailableProvider)) return;
    // The reporter takes the answer synchronously and then waits for a send in
    // flight and for its queue to be emptied. The screen and the probes follow
    // at once: a withdrawal is final on the spot, and a switch that stayed on
    // until a network call finished would say otherwise.
    final pending = _reporter.setConsent(value);
    _follow();
    try {
      await pending;
    } finally {
      // What the reporter holds, not what this call asked for: a switch flipped
      // twice quickly lets the first answer finish after the second, and a write
      // that failed still left the reporter with the answer it was given.
      if (ref.mounted) _follow();
    }
  }

  void _follow() {
    state = _reporter.consent;
    if (state == UsageConsent.granted) {
      _start();
    } else {
      _stopRecording();
    }
  }

  /// Everything that records, started together: the taps, the server's version,
  /// which is not even read before the user has agreed, and the call at midnight.
  void _start() {
    _attachTaps();
    // A phone left on one screen with the app in front has no resume, no
    // navigation and no tap on the second day; this is what tells the
    // statistics that the day has turned, so that it sends the last one and
    // counts the screen and the server again.
    _forgetServer ??= _reporter.keep(() => _serverId);
    _midnight ??= UsageDayTicker(() => unawaited(_reporter.newDay()))..start();
    if (_server.isEmpty) {
      // On the container: nothing watches this controller, and Riverpod pauses the
      // listeners of a provider nobody watches.
      final container = ref.container;
      // The demo flag too: a demo and a real server may be of one version, and
      // then only the flag says that there is something to count now.
      _server = [
        container.listen(_bindings.server, (_, _) => _noteServer()),
        container.listen(_bindings.isDemo, (_, _) => _noteServer()),
      ];
      _noteServer();
    }
  }

  void _stopRecording() {
    _detachTaps();
    for (final subscription in _server) {
      subscription.close();
    }
    _server = const [];
    _midnight?.stop();
    _midnight = null;
    _forgetServer?.call();
    _forgetServer = null;
    _serverId = null;
  }

  void _noteServer() {
    // Nothing stands for a demo or a server that did not answer: an id left over
    // from the last server would be counted for the next one at midnight.
    final server = _reporter.isPaused() ? null : ref.read(_bindings.server);
    _serverId = server == null
        ? null
        : UsageServerTracker.idOf(server.version, family: server.family);
    if (server != null) {
      UsageServerTracker(_reporter).note(server.version, family: server.family);
    }
  }

  /// A resume may be the first moment of a new day, which has not seen the
  /// server's version yet: the provider only speaks when the answer changes.
  void _onResume() {
    unawaited(_reporter.flush());
    if (state == UsageConsent.granted) _noteServer();
  }

  void _attachTaps() {
    _taps ??= InteractionProbe(
      onTap: UsageTapTracker(_reporter).onTap,
      decompose: _bindings.decompose,
    )..attach();
  }

  void _detachTaps() {
    _taps?.detach();
    _taps = null;
  }

  void _stop() {
    _stopRecording();
    // The reporter outlives this controller (it is held by `UsageStats` for the
    // HTTP client), and its pause check reads a `ref` that is gone by now.
    _held?.isPaused = () => false;
    _lifecycle?.dispose();
    _lifecycle = null;
  }
}
