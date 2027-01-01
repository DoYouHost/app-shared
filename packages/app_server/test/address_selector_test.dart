import 'dart:async';

import 'package:app_server/app_server.dart';
import 'package:app_util/app_util.dart' show JitterBackoff;
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

void main() {
  late FakeNetwork network;
  late List<ServerAddress> probed;
  late List<ServerAddress> changed;
  late Future<bool> Function(ServerAddress) probe;

  setUp(() {
    network = FakeNetwork();
    probed = [];
    changed = [];
    probe = (_) async => true;
  });

  AddressSelector selector([List<ServerAddress>? addresses]) => AddressSelector(
    addresses: addresses ?? [home, remote],
    network: network,
    probe: (a) {
      probed.add(a);
      return probe(a);
    },
    onChange: changed.add,
    // Always the whole ceiling: 1 s, 2 s, 4 s...
    backoff: JitterBackoff(random: () => 0.999999),
  );

  /// A selector sitting on the local address.
  Future<AddressSelector> onLocal() async {
    final s = selector();
    await s.start();
    expect(s.current, home);
    probed.clear();
    changed.clear();
    return s;
  }

  test('one unconditional address never touches the network', () async {
    final s = selector([remote]);
    await s.start();
    await s.refresh();
    await s.reportFailure(remote);
    network.controller.add(null);
    expect(s.current, remote);
    expect((network.reads, network.listens), (0, 0));
    expect(probed, isEmpty);
  });

  test('nothing conditional before start', () async {
    final s = selector();
    await s.refresh();
    await s.reportFailure(remote);
    expect(s.current, remote);
    expect(network.reads, 0);
  });

  test('moves to the local address on a listed network', () async {
    final s = selector();
    final seen = s.changes.first;
    expect(s.current, remote);
    await s.start();
    expect(s.current, home);
    expect(await seen, home);
    expect(changed, [home]);
    expect(s.lastReading, const OnWifi('Home'));
  });

  test('off the list the local address is not even probed', () async {
    for (final reading in [
      const OnWifi('Cafe'),
      const NotOnWifi(),
      const WifiUnknown(WifiUnknownReason.permission),
    ]) {
      network.reading = reading;
      final s = selector();
      await s.start();
      expect(s.current, remote);
      expect(s.lastReading, reading);
    }
    expect(probed, isEmpty);
  });

  test('a signal leaves the local address before any await', () async {
    final s = await onLocal();
    network.gate = Completer();
    network.move(const OnWifi('Cafe'));
    expect(s.current, remote);
    expect(changed, [remote]);
    network.gate!.complete(const OnWifi('Cafe'));
    await pumpEventQueue();
    expect(s.current, remote);
    expect(probed, isEmpty);
  });

  test('refresh leaves it at once too, and comes back', () async {
    final s = await onLocal();
    final done = s.refresh();
    expect(s.current, remote);
    await done;
    expect(s.current, home);
  });

  group('a slow answer from the local address', () {
    test('does not leave it while it answers a probe', () async {
      final s = await onLocal();
      await s.reportFailure(home, reached: true);
      expect(probed, [home]);
      expect(s.current, home);
      expect(changed, isEmpty);
    });

    test('leaves it when the probe fails too', () async {
      final s = await onLocal();
      probe = (_) async => false;
      await s.reportFailure(home, reached: true);
      expect(s.current, remote);
    });

    test('a signal during that probe wins', () async {
      final s = await onLocal();
      final gate = Completer<bool>();
      probe = (_) => gate.future;
      final reported = s.reportFailure(home, reached: true);
      network.move(const OnWifi('Cafe'));
      gate.complete(true);
      await reported;
      await pumpEventQueue();
      expect(s.current, remote);
    });
  });

  group('a failure of the default address', () {
    test('holds no other request up, and several ask once', () async {
      network.reading = const NotOnWifi();
      final s = selector();
      await s.start();
      network
        ..reading = const OnWifi('Home')
        ..gate = Completer();
      final reads = network.reads;
      final reported = [for (var i = 0; i < 5; i++) s.reportFailure(remote)];
      expect(s.settling, isNull);
      expect(network.reads, reads + 1);

      network.gate!.complete(const OnWifi('Home'));
      await Future.wait(reported);
      expect(probed, [home]);
      expect(s.current, home);
    });

    test('is not looked into when it only answered late', () async {
      network.reading = const NotOnWifi();
      final s = selector();
      await s.start();
      final reads = network.reads;
      await s.reportFailure(remote, reached: true);
      expect(network.reads, reads);
    });

    test('is settled only when the newest judgement is', () async {
      network.reading = const NotOnWifi();
      final s = selector();
      await s.start();
      network.gate = Completer();
      var settled = false;
      final reported = s.reportFailure(remote).then((_) => settled = true);
      network.move(const OnWifi('Home'));
      await pumpEventQueue();
      expect(settled, isFalse);

      network.gate!.complete(const OnWifi('Home'));
      await reported;
      expect(s.current, home);
    });
  });

  test('settling lasts for a first choice, not for a quiet retry', () {
    fakeAsync((async) {
      probe = (_) => Completer<bool>().future;
      final s = selector();
      expect(s.settling, isNull);
      unawaited(s.start());
      expect(s.settling, isNotNull);
      // The probe runs out, and the retry after it starts another.
      async.elapse(const Duration(seconds: 3));
      expect(s.settling, isNull);
      async.elapse(const Duration(milliseconds: 1500));
      expect(probed, hasLength(2));
      expect(s.settling, isNull);
      s.dispose();
    });
  });

  test('whoever waits is let go when the network moves on', () async {
    network.gate = Completer();
    final s = selector();
    unawaited(s.start());
    var woken = 0;
    unawaited(s.settling!.then((_) => woken++));
    network.move(const OnWifi('Home'));
    await pumpEventQueue();
    // The read it waited for never answered.
    expect(woken, 1);
    expect(s.settling, isNotNull);
    s.dispose();
  });

  test('the retries start over only after a stable minute', () {
    fakeAsync((async) {
      var up = false;
      probe = (_) async => up;
      final s = selector();
      unawaited(s.start());
      // Three failures: the next retry is 8 s away.
      async.elapse(const Duration(seconds: 7));
      up = true;
      async.elapse(const Duration(seconds: 8));
      expect(s.current, home);

      // Failing at once keeps the long delay.
      unawaited(s.reportFailure(home));
      async.elapse(const Duration(seconds: 10));
      expect(s.current, remote);
      async.elapse(const Duration(seconds: 6));
      expect(s.current, home);

      // A minute up, and it is back to one second.
      async.elapse(const Duration(minutes: 1));
      unawaited(s.reportFailure(home));
      async.elapse(const Duration(seconds: 1));
      expect(s.current, home);
      s.dispose();
    });
  });

  test('dispose ends settling', () async {
    probe = (_) => Completer<bool>().future;
    final s = selector();
    unawaited(s.start());
    s.dispose();
    expect(s.settling, isNull);
  });

  test('a signal error counts as a signal', () async {
    final s = await onLocal();
    network.gate = Completer();
    network.controller.addError(StateError('gone'));
    expect(s.current, remote);
  });

  test('a late probe of an older network changes nothing', () async {
    final answer = Completer<bool>();
    probe = (_) => answer.future;
    final s = selector();
    unawaited(s.start());
    await pumpEventQueue();
    network.move(const NotOnWifi());
    answer.complete(true);
    await pumpEventQueue();
    expect(s.current, remote);
    expect(changed, isEmpty);
  });

  test('a late read of an older network probes nothing', () async {
    final old = network.gate = Completer();
    final s = selector();
    unawaited(s.start());
    network.gate = null;
    network.move(const NotOnWifi());
    old.complete(const OnWifi('Home'));
    await pumpEventQueue();
    expect(probed, isEmpty);
    expect(s.lastReading, const NotOnWifi());
  });

  test('nothing happens after dispose', () async {
    final answer = Completer<bool>();
    probe = (_) => answer.future;
    final s = selector();
    unawaited(s.start());
    await pumpEventQueue();
    s.dispose();
    s.dispose();
    answer.complete(true);
    await pumpEventQueue();
    network.move(const OnWifi('Home'));
    await s.start();
    await s.refresh();
    await s.update([remote]);
    await s.reportFailure(remote);
    expect(s.current, remote);
    expect(changed, isEmpty);
    expect(network.reads, 1);
    expect(network.controller.hasListener, isFalse);
  });

  test('dispose on the local address leaves the default', () async {
    final s = await onLocal();
    s.dispose();
    expect(s.current, remote);
  });

  test('a probe that throws or hangs keeps the default', () {
    for (final failing in <Future<bool> Function(ServerAddress)>[
      (_) => throw StateError('no'),
      (_) async => false,
      (_) => Completer<bool>().future,
    ]) {
      fakeAsync((time) {
        probe = failing;
        final s = selector();
        var done = false;
        s.start().then((_) => done = true);
        time.elapse(const Duration(seconds: 3));
        expect(done, isTrue);
        expect(s.current, remote);
        s.dispose();
      });
    }
  });

  test('a network read that hangs or throws reads as unavailable', () {
    fakeAsync((time) {
      network.gate = Completer();
      final s = selector();
      s.start();
      time.elapse(const Duration(seconds: 3));
      expect(s.lastReading, const WifiUnknown(WifiUnknownReason.unavailable));
    });
  });

  test('the next of several local addresses is tried', () async {
    final second = ServerAddress(id: 'b', url: 'http://b', wifi: ['Home']);
    probe = (a) async => a == second;
    final s = selector([home, second, remote]);
    await s.start();
    expect(probed, [home, second]);
    expect(s.current, second);
  });

  test('a failed local address is retried with a growing delay', () {
    fakeAsync((time) {
      final s = selector();
      s.start();
      time.flushMicrotasks();
      probed.clear();
      probe = (_) async => false;

      s.reportFailure(home);
      expect(s.current, remote);
      expect(probed, isEmpty);
      time.elapse(const Duration(seconds: 1));
      expect(probed, hasLength(1));
      time.elapse(const Duration(seconds: 1));
      expect(probed, hasLength(1));
      time.elapse(const Duration(seconds: 1));
      expect(probed, hasLength(2));

      probe = (_) async => true;
      time.elapse(const Duration(seconds: 4));
      expect(s.current, home);
      time.elapse(const Duration(minutes: 5));
      expect(probed, hasLength(3));
      s.dispose();
    });
  });

  test('the retry stops when the network is no longer listed', () {
    fakeAsync((time) {
      final s = selector();
      s.start();
      time.flushMicrotasks();
      probed.clear();
      s.reportFailure(home);
      network.reading = const NotOnWifi();
      time.elapse(const Duration(minutes: 5));
      expect(probed, isEmpty);
      expect(time.pendingTimers, isEmpty);
    });
  });

  test('a failure of an address that is not current is ignored', () async {
    final s = await onLocal();
    await s.reportFailure(remote);
    expect(s.current, home);
    expect(probed, isEmpty);
    await s.reportFailure(home);
    await s.reportFailure(home);
    expect(changed, [remote]);
    s.dispose();
  });

  test('a failed default re-probes the local one, once', () async {
    probe = (_) async => false;
    final s = selector();
    await s.start();
    probed.clear();
    probe = (_) async => true;
    await Future.wait([s.reportFailure(remote), s.reportFailure(remote)]);
    expect(probed, [home]);
    expect(s.current, home);
    s.dispose();
  });

  test('update drops the local address and subscribes as needed', () async {
    final s = selector([remote]);
    await s.start();
    final done = s.update([home, remote]);
    await done;
    expect(s.current, home);

    network.gate = Completer();
    final moved = ServerAddress(id: 'local', url: home.url, wifi: ['Other']);
    unawaited(s.update([moved, remote]));
    expect(s.current, remote);

    await s.update([remote]);
    expect(network.controller.hasListener, isFalse);
    expect(() => s.update([home]), throwsArgumentError);
  });

  test('update with the same addresses keeps the local one', () async {
    final s = await onLocal();
    await s.update([home, remote]);
    expect(s.current, home);
    expect(probed, isEmpty);
  });
}
