import 'package:app_usage/app_usage.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  final monday = DateTime(2026, 12, 7, 9);
  final tuesday = DateTime(2026, 12, 8, 9);

  late FakeTransport transport;
  late UsageReporter reporter;
  late UsageServerTracker server;

  setUp(() async {
    transport = FakeTransport();
    reporter = UsageReporter(storage: FakeStorage(), transport: transport);
    server = UsageServerTracker(reporter);
    await reporter.load();
  });

  Future<List<String>> sent(void Function() act) async {
    withClock(Clock.fixed(monday), act);
    await withClock(Clock.fixed(tuesday), reporter.flush);
    return [for (final (id, _) in transport.sent) id];
  }

  test('a version becomes server:<version>, once a day', () async {
    await reporter.setConsent(UsageConsent.granted);
    final ids = await sent(() {
      server.note('1.3.3');
      server.note('1.3.3');
    });
    expect(ids, ['server:1.3.3']);
  });

  test('before consent nothing is recorded', () async {
    expect(await sent(() => server.note('1.3.3')), isEmpty);
  });

  test('what a server calls itself is refused, not sent', () async {
    await reporter.setConsent(UsageConsent.granted);
    final ids = await sent(() {
      server.note('1.3.3 (my printer farm)');
      server.note('home.example.com?token=abc');
      server.note('home.example.com');
      server.note('my-printer-farm');
      server.note('192.168.1.50:8000');
      server.note('');
      server.note('9' * 60);
    });
    expect(ids, isEmpty);
  });
}
