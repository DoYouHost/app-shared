import 'dart:async';

import 'package:app_util/app_util.dart' show JitterBackoff;
import 'package:flutter/foundation.dart' show listEquals;

import 'models.dart';
import 'network.dart';

/// The addresses usable under [reading], best first: the conditional ones
/// listing its SSID, then the unconditional ones.
List<ServerAddress> candidates(
  List<ServerAddress> addresses,
  WifiReading reading,
) => [
  if (reading is OnWifi)
    ...addresses.where((a) => a.wifi.contains(reading.ssid)),
  ...addresses.where((a) => !a.isConditional),
];

/// Which address of one server requests go to now: [current] is the default
/// one, or a conditional one that answered on a network listed for it.
///
/// A conditional address is left the moment the network may have changed,
/// before the new one is read: on a stranger's LAN the same IP is another
/// machine. Nothing conditional is chosen before [start], which is what
/// subscribes to those changes.
class AddressSelector {
  AddressSelector({
    required List<ServerAddress> addresses,
    required this._network,
    required this._probe,
    this.probeTimeout = const Duration(seconds: 3),
    this.onChange,
    JitterBackoff? backoff,
  }) : _addresses = List.unmodifiable(addresses),
       _current = defaultAddressOf(addresses),
       _backoff =
           backoff ??
           JitterBackoff(
             base: const Duration(seconds: 5),
             cap: const Duration(minutes: 5),
           );

  final NetworkSource _network;

  /// Whether the server answers at an address. It must send no sign-in secret.
  final Future<bool> Function(ServerAddress address) _probe;
  final Duration probeTimeout;

  /// Called as [current] changes, after it has.
  final void Function(ServerAddress address)? onChange;
  final JitterBackoff _backoff;

  List<ServerAddress> _addresses;
  ServerAddress _current;
  WifiReading? _lastReading;
  final _changes = StreamController<ServerAddress>.broadcast();
  StreamSubscription<void>? _signals;
  Timer? _retry;
  Future<void>? _running;
  Completer<void>? _settling;

  /// Moves on whenever what an evaluation in flight was asked no longer holds.
  int _epoch = 0;
  bool _started = false;
  bool _disposed = false;

  ServerAddress get current => _current;
  Stream<ServerAddress> get changes => _changes.stream;

  /// Under way while a new network is being judged, null otherwise. A request
  /// that waits for it does not try the default address first, which at home
  /// may not answer at all. Bounded: one read and one probe per listed address.
  /// Completes early when the network moves on again, so look once more after it.
  Future<void>? get settling => _settling?.future;

  /// What the network last read as; null when it was never read.
  WifiReading? get lastReading => _lastReading;

  bool get _hasConditional => _addresses.any((a) => a.isConditional);

  /// Completes when the first choice is made.
  Future<void> start() {
    if (_started || _disposed) return _running ?? Future.value();
    _started = true;
    _listen();
    return _evaluate();
  }

  /// For an application coming back: the network may have changed unheard.
  Future<void> refresh() {
    if (!_started || _disposed || !_hasConditional) return Future.value();
    _invalidate();
    _backoff.reset();
    _move(defaultAddressOf(_addresses));
    return _evaluate();
  }

  /// A request to [failed] got no answer. Completes once [current] is settled.
  ///
  /// [reached] says a connection was made and only the answer did not come in
  /// time: one slow route is no reason to leave an address that still answers
  /// a probe.
  Future<void> reportFailure(
    ServerAddress failed, {
    bool reached = false,
  }) async {
    if (!_started || _disposed || failed != _current) return;
    if (!failed.isConditional) {
      if (reached) return;
      // At once, even while a retry waits: nothing else is left to try. Quiet,
      // or every other request would wait for it.
      if (_running == null) unawaited(_evaluate(quiet: true));
      while (_running != null) {
        await _running;
      }
      return;
    }
    if (reached) {
      final epoch = _epoch;
      if (await _answers(failed) || epoch != _epoch) return;
    }
    _invalidate();
    // Before the move, so that a `refresh` from [onChange] cancels it.
    _scheduleRetry();
    _move(defaultAddressOf(_addresses));
  }

  Future<void> update(List<ServerAddress> addresses) {
    final fallback = defaultAddressOf(addresses);
    if (_disposed || listEquals(addresses, _addresses)) return Future.value();
    _invalidate();
    _backoff.reset();
    _addresses = List.unmodifiable(addresses);
    if (_started) _listen();
    _move(fallback);
    return _evaluate();
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _invalidate();
    // Nothing watches the network any more.
    _current = defaultAddressOf(_addresses);
    unawaited(_signals?.cancel());
    unawaited(_changes.close());
  }

  /// With nothing conditional the network is never asked anything.
  void _listen() {
    if (_hasConditional) {
      _signals ??= _network.changes.listen(
        (_) => refresh(),
        onError: (Object _) => refresh(),
      );
    } else {
      unawaited(_signals?.cancel());
      _signals = null;
    }
  }

  void _invalidate() {
    _epoch++;
    _running = null;
    _settle();
    _retry?.cancel();
  }

  void _settle() {
    final waiting = _settling;
    _settling = null;
    waiting?.complete();
  }

  void _scheduleRetry() {
    _retry?.cancel();
    // Requests go on over the default address meanwhile.
    _retry = Timer(_backoff.nextDelay(), () => _evaluate(quiet: true));
  }

  void _move(ServerAddress address) {
    if (_disposed || address == _current) return;
    _current = address;
    _changes.add(address);
    onChange?.call(address);
  }

  /// Only ever entered with [current] on the default address.
  Future<void> _evaluate({bool quiet = false}) {
    if (!_started || _disposed || !_hasConditional) return Future.value();
    _invalidate();
    final epoch = _epoch;
    final run = _run(epoch).whenComplete(() {
      if (epoch != _epoch) return;
      _running = null;
      _settle();
    });
    if (!quiet) _settling = Completer();
    return _running = run;
  }

  Future<void> _run(int epoch) async {
    WifiReading reading;
    try {
      reading = await _network.read().timeout(probeTimeout);
    } on Object {
      reading = const WifiUnknown(WifiUnknownReason.unavailable);
    }
    if (epoch != _epoch) return;
    _lastReading = reading;
    final local = candidates(
      _addresses,
      reading,
    ).where((a) => a.isConditional).toList();
    for (final address in local) {
      final answered = await _answers(address);
      if (epoch != _epoch) return;
      if (answered) {
        // Not at once: an address that answers a probe and then fails again
        // would be tried every few seconds.
        _retry = Timer(const Duration(minutes: 1), _backoff.reset);
        return _move(address);
      }
    }
    if (local.isNotEmpty) _scheduleRetry();
  }

  Future<bool> _answers(ServerAddress address) async {
    try {
      return await _probe(address).timeout(probeTimeout);
    } on Object {
      return false;
    }
  }
}
