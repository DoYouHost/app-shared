import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';

enum PlayUpdatePhase {
  /// Nothing to offer, or nobody to ask.
  none,

  /// Play has a newer version that a flexible update can fetch.
  available,

  /// The flow has started: Play's consent dialog or the download itself.
  downloading,

  /// Downloaded; [PlayUpdate.install] restarts into it.
  ready,
}

@immutable
class PlayUpdateState {
  const PlayUpdateState(this.phase, [this.versionCode]);

  static const none = PlayUpdateState(PlayUpdatePhase.none);

  final PlayUpdatePhase phase;

  /// The offered `versionCode`, to remember what the person has already seen.
  /// `null` with [PlayUpdatePhase.none].
  final int? versionCode;

  @override
  bool operator ==(Object other) =>
      other is PlayUpdateState &&
      other.phase == phase &&
      other.versionCode == versionCode;

  @override
  int get hashCode => Object.hash(phase, versionCode);

  @override
  String toString() => 'PlayUpdateState(${phase.name}, $versionCode)';
}

/// The state of a Google Play flexible in-app update.
///
/// Call [check] at start and on every resume: a download that finished while the
/// app was away, or in an earlier process, is only found by asking again.
///
/// Only an install that came from Play is asked about. A sideloaded build
/// (GitHub, Obtainium) always reads [PlayUpdatePhase.none], as does any
/// platform without Play. Wear OS has no in-app updates, so a watch has no
/// reason to create one.
class PlayUpdate extends ValueNotifier<PlayUpdateState> {
  PlayUpdate({this.onError, this.onAnswer}) : super(PlayUpdateState.none);

  static const _playStore = 'com.android.vending';

  /// A refusal from Play, for the application's log. The state stays usable.
  final void Function(PlatformException error)? onError;

  /// How each question ended, for the application's log: [value] alone cannot
  /// say why there is nothing to offer. `installer` is always a key, once it
  /// is known. A Play install adds `availability`, `install_status`,
  /// `flexible_allowed` and `version_code`, or `error` when Play refused; an
  /// answer with neither means Play was not asked.
  final void Function(Map<String, Object?> answer)? onAnswer;

  bool _updating = false;
  bool _disposed = false;
  int _asked = 0;

  /// A failed question keeps the last answer: losing the network must not take
  /// back a downloaded update.
  Future<void> check() async {
    if (_updating) return;
    final next = await _ask();
    if (next != null && !_updating) _set(next);
  }

  /// Opens Play's consent dialog and downloads. Ends in
  /// [PlayUpdatePhase.ready], or back in [PlayUpdatePhase.available] when the
  /// person says no, cancels the download or Play fails.
  Future<void> download() async {
    if (_updating || value.phase != PlayUpdatePhase.available) return;
    _updating = true;
    StreamSubscription<InstallStatus>? statuses;
    try {
      // Play's update info starts one flow only, so each attempt asks anew.
      final offer = await _ask();
      if (offer == null || _disposed) return;
      if (offer.phase != PlayUpdatePhase.available) return _set(offer);
      _set(PlayUpdateState(PlayUpdatePhase.downloading, offer.versionCode));

      // `in_app_update` 5.0.0 never completes startFlexibleUpdate when the
      // download is cancelled from Play's notification, so the install states
      // are watched as well.
      final stopped = Completer<AppUpdateResult>();
      statuses = InAppUpdate.installUpdateListener.listen((status) {
        if ((status == InstallStatus.canceled ||
                status == InstallStatus.failed) &&
            !stopped.isCompleted) {
          stopped.complete(AppUpdateResult.inAppUpdateFailed);
        }
      });
      // The error is reported from the call itself: after a failed download the
      // plugin sends the install state first, so [stopped] wins and the
      // exception behind it would otherwise be dropped.
      final flow = InAppUpdate.startFlexibleUpdate();
      unawaited(
        flow.then<void>(
          (_) {},
          onError: (Object e) {
            if (e is PlatformException) onError?.call(e);
          },
        ),
      );
      // shortcut: if the activity is recreated while Play's consent dialog is
      // up, the plugin loses the answer and this waits until the app restarts.
      // Flutter's default `configChanges` covers rotation and resizing. Fix it
      // here or in the plugin if a report shows a download stuck like that.
      final result = await Future.any([flow, stopped.future]);
      _set(
        PlayUpdateState(
          result == AppUpdateResult.success
              ? PlayUpdatePhase.ready
              : PlayUpdatePhase.available,
          offer.versionCode,
        ),
      );
    } on PlatformException {
      // Reported by the listener on the call above.
      _fallBack();
    } catch (_) {
      _fallBack();
      rethrow;
    } finally {
      _updating = false;
      await statuses?.cancel();
    }
  }

  /// Installs the downloaded update, which restarts the application.
  void install() {
    if (value.phase != PlayUpdatePhase.ready) return;
    // Not awaited: `in_app_update` 5.0.0 never answers this call on success.
    unawaited(
      InAppUpdate.completeFlexibleUpdate().catchError(
        (Object e) => onError?.call(e as PlatformException),
        test: (e) => e is PlatformException,
      ),
    );
  }

  /// What Play says now, or `null` when it could not be asked, or when a newer
  /// question or [dispose] has made this answer worthless: it is then neither
  /// applied nor reported.
  Future<PlayUpdateState?> _ask() async {
    final turn = ++_asked;
    bool stale() => turn != _asked || _disposed;
    final answer = <String, Object?>{};
    try {
      final installer = (await PackageInfo.fromPlatform()).installerStore;
      if (stale()) return null;
      answer['installer'] = installer;
      if (installer != _playStore) {
        onAnswer?.call(answer);
        return PlayUpdateState.none;
      }
      final info = await InAppUpdate.checkForUpdate();
      if (stale()) return null;
      final code = info.availableVersionCode;
      onAnswer?.call({
        ...answer,
        'availability': info.updateAvailability.name,
        'install_status': info.installStatus.name,
        'flexible_allowed': info.flexibleUpdateAllowed,
        'version_code': code,
      });
      return switch (info) {
        AppUpdateInfo(installStatus: InstallStatus.downloaded) =>
          PlayUpdateState(PlayUpdatePhase.ready, code),
        // Started by an earlier process: no future to wait on, so a later
        // [check] is what finds it downloaded.
        AppUpdateInfo(
          installStatus: InstallStatus.pending || InstallStatus.downloading,
        ) =>
          PlayUpdateState(PlayUpdatePhase.downloading, code),
        AppUpdateInfo(
          updateAvailability: UpdateAvailability.updateAvailable,
          flexibleUpdateAllowed: true,
        ) =>
          PlayUpdateState(PlayUpdatePhase.available, code),
        _ => PlayUpdateState.none,
      };
    } on PlatformException catch (e) {
      if (stale()) return null;
      onError?.call(e);
      onAnswer?.call({...answer, 'error': '${e.code}: ${e.message}'});
      return null;
    } on MissingPluginException {
      if (stale()) return null;
      // A platform or a test host without the plugins: nothing to offer.
      onAnswer?.call({...answer, 'error': 'MissingPluginException'});
      return PlayUpdateState.none;
    }
  }

  void _fallBack() {
    if (value.phase == PlayUpdatePhase.downloading) {
      _set(PlayUpdateState(PlayUpdatePhase.available, value.versionCode));
    }
  }

  void _set(PlayUpdateState next) {
    if (!_disposed) value = next;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
