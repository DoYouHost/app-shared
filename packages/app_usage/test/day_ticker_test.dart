import 'package:app_usage/app_usage.dart';
import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Runs [body] with the ambient clock and the timers on the same fake time,
  /// starting at [start].
  void inFakeTime(DateTime start, void Function(FakeAsync async) body) =>
      fakeAsync((async) {
        withClock(async.getClock(start), () => body(async));
      }, initialTime: start);

  test('fires just after the next local midnight, not before', () {
    final calls = <DateTime>[];
    inFakeTime(DateTime(2026, 12, 7, 23, 50), (async) {
      final ticker = UsageDayTicker(() => calls.add(clock.now()))..start();

      async.elapse(const Duration(minutes: 9, seconds: 59));
      expect(calls, isEmpty, reason: 'ten minutes to go, less a second');

      async.elapse(const Duration(seconds: 6));
      expect(calls, hasLength(1));
      expect(calls.single.day, 8);
      ticker.stop();
    });
  });

  test('goes on to the following nights without being started again', () {
    var calls = 0;
    inFakeTime(DateTime(2026, 12, 7, 12), (async) {
      final ticker = UsageDayTicker(() => calls++)..start();

      async.elapse(const Duration(days: 3));

      expect(calls, 3);
      ticker.stop();
    });
  });

  test('rolls over a month and a year end', () {
    var calls = 0;
    inFakeTime(DateTime(2026, 12, 31, 23, 59, 30), (async) {
      final ticker = UsageDayTicker(() => calls++)..start();
      async.elapse(const Duration(minutes: 1));
      expect(calls, 1);
      ticker.stop();
    });
  });

  test('stopped, it never fires, and starting twice does not double it', () {
    var calls = 0;
    inFakeTime(DateTime(2026, 12, 7, 12), (async) {
      final ticker = UsageDayTicker(() => calls++)
        ..start()
        ..start();
      async.elapse(const Duration(days: 1));
      expect(calls, 1, reason: 'one timer, however often it was started');

      ticker.stop();
      async.elapse(const Duration(days: 3));
      expect(calls, 1);
      expect(ticker.isRunning, isFalse);
    });
  });

  test('a clock that reports UTC still gets the local midnight', () {
    // The widget-test binding's clock is UTC. Building midnight from its fields
    // used to produce a moment already past, which re-armed at once, for ever.
    var calls = 0;
    final start = DateTime.utc(2026, 12, 7, 12);
    fakeAsync((async) {
      withClock(async.getClock(start), () {
        final ticker = UsageDayTicker(() => calls++)..start();
        async.elapse(const Duration(days: 3));
        ticker.stop();
      });
    }, initialTime: start);

    expect(calls, inInclusiveRange(2, 4), reason: 'one a night, not a flood');
  });
}
