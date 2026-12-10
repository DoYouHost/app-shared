import 'package:app_usage/app_usage.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  final monday = DateTime(2026, 12, 7, 9);
  final tuesday = DateTime(2026, 12, 8, 9);

  late FakeTransport transport;
  late UsageReporter reporter;
  late UsageTapTracker taps;

  setUp(() async {
    transport = FakeTransport();
    reporter = UsageReporter(storage: FakeStorage(), transport: transport);
    taps = UsageTapTracker(reporter);
    await reporter.load();
  });

  Future<List<String>> sent(void Function() act) async {
    withClock(Clock.fixed(monday), act);
    await withClock(Clock.fixed(tuesday), reporter.flush);
    return [for (final (id, _) in transport.sent) id];
  }

  test('a tap becomes tap:<id>, once however often it is pressed', () async {
    await reporter.setConsent(UsageConsent.granted);
    final ids = await sent(() {
      taps.onTap('queue.add');
      taps.onTap('queue.add');
      taps.onTap('inventory.spool');
    });
    expect(ids, ['tap:inventory.spool', 'tap:queue.add']);
  });

  test('before consent a tap leaves nothing', () async {
    expect(await sent(() => taps.onTap('queue.add')), isEmpty);
  });

  test('a value encoded in the id is refused, not sent', () async {
    await reporter.setConsent(UsageConsent.granted);
    final ids = await sent(() => taps.onTap('inventory.spool@PETG'));
    expect(ids, isEmpty);
  });

  test('an id too long for an event name is dropped, not cut', () async {
    await reporter.setConsent(UsageConsent.granted);
    final ids = await sent(() => taps.onTap('a' * 57));
    expect(ids, isEmpty, reason: '"tap:" plus 57 is 61');
    expect(await sent(() => taps.onTap('a' * 56)), isNotEmpty);
  });
}
