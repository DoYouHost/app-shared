import 'dart:async';
import 'dart:convert';

import 'package:app_usage/app_usage.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  final monday = DateTime(2026, 12, 7, 9);
  final tuesday = DateTime(2026, 12, 8, 9);

  late FakeStorage storage;
  late FakeTransport transport;
  late UsageReporter reporter;

  setUp(() {
    storage = FakeStorage();
    transport = FakeTransport();
    reporter = UsageReporter(storage: storage, transport: transport);
  });

  Future<void> grant() async {
    await reporter.load();
    await reporter.setConsent(UsageConsent.granted);
  }

  // Made in setUp, outside the fake-time zone a widget test runs its body in: a
  // future the reporter had already completed there would hand its callbacks to
  // the real event loop, which a pump never turns.
  testWidgets(
    'a reporter built before the test body still saves under fake time',
    (tester) async {
      var done = false;
      unawaited(
        reporter.setConsent(UsageConsent.granted).then((_) => done = true),
      );
      await tester.pump();

      expect(done, isTrue);
      expect(storage.value, contains('"consent":"granted"'));
    },
  );

  test('before an answer nothing is recorded and nothing is sent', () async {
    await reporter.load();
    withClock(Clock.fixed(monday), () => reporter.use('screen:/queue'));
    await withClock(Clock.fixed(tuesday), reporter.flush);

    expect(reporter.consent, UsageConsent.unknown);
    expect(transport.sent, isEmpty);
    expect(storage.value, isNull);
  });

  test('a day is sent after it is over, once, sorted', () async {
    await grant();
    withClock(Clock.fixed(monday), () {
      reporter.use('screen:/stats');
      reporter.use('screen:/queue');
      reporter.use('screen:/queue');
    });

    await withClock(Clock.fixed(monday), reporter.flush);
    expect(transport.sent, isEmpty, reason: 'today is not over');

    await withClock(Clock.fixed(tuesday), reporter.flush);
    await withClock(Clock.fixed(tuesday), reporter.flush);
    expect(transport.sent, [
      ('screen:/queue', '2026-12-07'),
      ('screen:/stats', '2026-12-07'),
    ]);
  });

  test('a failed send keeps the day and the next flush retries it', () async {
    await grant();
    withClock(Clock.fixed(monday), () {
      reporter.use('screen:/a');
      reporter.use('screen:/b');
    });
    transport.failOnSend = 2;

    await withClock(Clock.fixed(tuesday), reporter.flush);
    transport.failOnSend = null;
    await withClock(Clock.fixed(tuesday), reporter.flush);

    expect(transport.sent.map((e) => e.$1), [
      'screen:/a', // sent before the failure; the whole day is retried
      'screen:/a',
      'screen:/b',
    ]);
  });

  test('denying drops the ledger and the transport queue', () async {
    await grant();
    withClock(Clock.fixed(monday), () => reporter.use('screen:/queue'));

    await reporter.setConsent(UsageConsent.denied);
    await withClock(Clock.fixed(tuesday), reporter.flush);

    expect(transport.discards, 1);
    expect(transport.sent, isEmpty);
  });

  test('giving consent again does not bring back what was dropped', () async {
    await grant();
    withClock(Clock.fixed(monday), () => reporter.use('screen:/queue'));
    await reporter.setConsent(UsageConsent.denied);
    await reporter.setConsent(UsageConsent.granted);

    await withClock(Clock.fixed(tuesday), reporter.flush);
    expect(transport.sent, isEmpty);
  });

  test('an invalid id is not recorded', () async {
    await grant();
    withClock(Clock.fixed(monday), () => reporter.use('Kitchen printer'));
    await withClock(Clock.fixed(tuesday), reporter.flush);
    expect(transport.sent, isEmpty);
  });

  test('consent and the ledger survive a restart', () async {
    await grant();
    withClock(Clock.fixed(monday), () => reporter.use('screen:/queue'));
    await Future<void>.delayed(Duration.zero);

    final restarted = UsageReporter(storage: storage, transport: transport);
    await restarted.load();
    await withClock(Clock.fixed(tuesday), restarted.flush);

    expect(restarted.consent, UsageConsent.granted);
    expect(transport.sent, [('screen:/queue', '2026-12-07')]);
  });

  test('a damaged blob reads as never asked, and sends nothing', () async {
    storage.value = '{oops';
    await reporter.load();
    expect(reporter.consent, UsageConsent.unknown);

    storage.value = jsonEncode({'consent': 'maybe', 'days': 5});
    await reporter.load();
    expect(reporter.consent, UsageConsent.unknown);
  });

  test(
    'while paused nothing is recorded, and resuming records again',
    () async {
      await grant();
      var paused = true;
      reporter.isPaused = () => paused;

      withClock(Clock.fixed(monday), () => reporter.use('screen:/demo'));
      paused = false;
      withClock(Clock.fixed(monday), () => reporter.use('screen:/real'));
      await withClock(Clock.fixed(tuesday), reporter.flush);

      expect(transport.sent, [('screen:/real', '2026-12-07')]);
    },
  );

  group('a new day', () {
    test('marks what stands, and sends the day that is over', () async {
      await grant();
      withClock(Clock.fixed(monday), () => reporter.use('screen:/wall'));
      reporter.keep(() => 'server:1.3.3');

      await withClock(Clock.fixed(tuesday), reporter.newDay);
      expect(transport.sent, [
        ('screen:/wall', '2026-12-07'),
      ], reason: 'Monday goes; the standing id was not there on Monday');

      await withClock(Clock.fixed(DateTime(2026, 12, 9, 9)), reporter.flush);
      expect(transport.sent.last, ('server:1.3.3', '2026-12-08'));
    });

    test('a standing id that has nothing to say is skipped', () async {
      await grant();
      reporter.keep(() => null);

      await withClock(Clock.fixed(tuesday), reporter.newDay);
      await withClock(Clock.fixed(DateTime(2026, 12, 9, 9)), reporter.flush);

      expect(transport.sent, isEmpty);
    });

    test('a standing id that was taken back is not asked again', () async {
      await grant();
      final forget = reporter.keep(() => 'server:1.3.3');
      forget();

      await withClock(Clock.fixed(tuesday), reporter.newDay);
      await withClock(Clock.fixed(DateTime(2026, 12, 9, 9)), reporter.flush);

      expect(transport.sent, isEmpty);
    });

    test('before consent nothing stands and nothing is sent', () async {
      await reporter.load();
      reporter.keep(() => 'server:1.3.3');

      await withClock(Clock.fixed(tuesday), reporter.newDay);
      await withClock(Clock.fixed(DateTime(2026, 12, 9, 9)), reporter.flush);

      expect(transport.sent, isEmpty);
    });
  });

  group('a change of mind while a write is under way', () {
    test('the last answer is what the storage ends up holding', () async {
      final slow = _FirstWriteHeld();
      reporter = UsageReporter(storage: slow, transport: transport);
      await reporter.load();

      // Granted is written first and lands last: unless the writes keep their
      // order, the next launch reads "granted" after the user had said no.
      final granted = reporter.setConsent(UsageConsent.granted);
      final denied = reporter.setConsent(UsageConsent.denied);
      // Time for whatever is not queued behind the held write to finish first.
      await Future<void>.delayed(Duration.zero);
      slow.release();
      await Future.wait([granted, denied]);

      expect(reporter.consent, UsageConsent.denied);
      expect((jsonDecode(slow.value!) as Map)['consent'], 'denied');
    });
  });

  group('while a flush is under way', () {
    /// A transport whose first send waits for [release].
    Completer<void> holdFirstSend() {
      final release = Completer<void>();
      var held = false;
      transport.beforeSend = (id) async {
        if (held) return;
        held = true;
        await release.future;
      };
      return release;
    }

    Future<void> twoDaysOfThree() async {
      await grant();
      withClock(Clock.fixed(monday), () {
        reporter.use('screen:/a');
        reporter.use('screen:/b');
        reporter.use('screen:/c');
      });
    }

    test('withdrawing consent stops the rest of the day', () async {
      await twoDaysOfThree();
      final release = holdFirstSend();

      final flush = withClock(Clock.fixed(tuesday), reporter.flush);
      await Future<void>.delayed(Duration.zero);
      final denied = reporter.setConsent(UsageConsent.denied);
      release.complete();
      await Future.wait([flush, denied]);

      expect(transport.sent.map((e) => e.$1), [
        'screen:/a',
      ], reason: 'only the one that was already on its way');
      expect(
        transport.sentWhenDiscarded,
        1,
        reason: 'the queue is emptied after that send landed, not before',
      );
    });

    test(
      'an emptying that is still under way does not eat what comes next',
      () async {
        await twoDaysOfThree();
        final release = holdFirstSend();
        final flush = withClock(Clock.fixed(tuesday), reporter.flush);
        await Future<void>.delayed(Duration.zero);

        final denied = reporter.setConsent(UsageConsent.denied);
        await reporter.setConsent(UsageConsent.granted);
        withClock(Clock.fixed(monday), () => reporter.use('screen:/new'));

        final emptying = Completer<void>();
        transport.duringDiscard = () => emptying.future;
        release.complete();
        await flush;
        await Future<void>.delayed(Duration.zero);

        // The emptying for the withdrawn answer is on its way; a flush now must
        // not queue anything it would then throw out.
        final next = withClock(Clock.fixed(tuesday), reporter.flush);
        await Future<void>.delayed(Duration.zero);
        emptying.complete();
        await Future.wait([denied, next]);

        expect(transport.wiped, ['screen:/a'], reason: 'only what came before');
        expect(transport.queued, ['screen:/new']);
      },
    );

    test('two answers of no in a row leave no emptying behind', () async {
      await twoDaysOfThree();
      await reporter.setConsent(UsageConsent.granted);

      // Only the first emptying is held; the second would finish well before it
      // and, taking the marker with it, let a flush in while the first still runs.
      final first = Completer<void>();
      var calls = 0;
      transport.duringDiscard = () async {
        if (calls++ == 0) await first.future;
      };
      final one = reporter.setConsent(UsageConsent.denied);
      final two = reporter.setConsent(UsageConsent.unknown);
      await Future<void>.delayed(Duration.zero);
      await reporter.setConsent(UsageConsent.granted);
      withClock(Clock.fixed(monday), () => reporter.use('screen:/new'));

      final next = withClock(Clock.fixed(tuesday), reporter.flush);
      await Future<void>.delayed(Duration.zero);
      first.complete();
      await Future.wait([one, two, next]);

      expect(transport.queued, ['screen:/new']);
      expect(transport.wiped, isNot(contains('screen:/new')));
    });

    test(
      'withdrawing and agreeing again does not send the dropped day',
      () async {
        await twoDaysOfThree();
        final release = holdFirstSend();

        final flush = withClock(Clock.fixed(tuesday), reporter.flush);
        await Future<void>.delayed(Duration.zero);
        final denied = reporter.setConsent(UsageConsent.denied);
        release.complete();
        await denied;
        await reporter.setConsent(UsageConsent.granted);
        await flush;

        expect(transport.sent.map((e) => e.$1), ['screen:/a']);
        await withClock(Clock.fixed(DateTime(2026, 12, 9, 9)), reporter.flush);
        expect(transport.sent.map((e) => e.$1), [
          'screen:/a',
        ], reason: 'the ledger was emptied by the withdrawal');
      },
    );

    test('two callers share one flush, so nothing is sent twice', () async {
      await twoDaysOfThree();
      final release = holdFirstSend();

      final first = withClock(Clock.fixed(tuesday), reporter.flush);
      final second = withClock(Clock.fixed(tuesday), reporter.flush);
      await Future<void>.delayed(Duration.zero);
      release.complete();
      await Future.wait([first, second]);

      expect(transport.sent.map((e) => e.$1), [
        'screen:/a',
        'screen:/b',
        'screen:/c',
      ]);
    });

    test('a flush that is finished lets the next one start', () async {
      await twoDaysOfThree();
      await withClock(Clock.fixed(tuesday), reporter.flush);

      withClock(Clock.fixed(tuesday), () => reporter.use('screen:/d'));
      await withClock(Clock.fixed(DateTime(2026, 12, 9, 9)), reporter.flush);

      expect(transport.sent.last.$1, 'screen:/d');
    });
  });
}

/// A store whose first write finishes only when asked, as a slow disk would.
class _FirstWriteHeld extends FakeStorage {
  final _gate = Completer<void>();
  var _first = true;

  void release() => _gate.complete();

  @override
  Future<void> write(String v) async {
    if (_first) {
      _first = false;
      await _gate.future;
    }
    value = v;
    writes++;
  }
}
