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

  test(
    'a fork is counted under its family, apart from the main server',
    () async {
      await reporter.setConsent(UsageConsent.granted);
      final ids = await sent(() {
        server.note('1.3.3');
        server.note('0.2.5.7', family: 'printbuddy');
        server.note('0.2.5.7', family: 'printbuddy');
      });
      expect(ids, ['server:1.3.3', 'server:printbuddy:0.2.5.7']);
    },
  );

  test('a family a server reported itself is refused, not sent', () async {
    await reporter.setConsent(UsageConsent.granted);
    final ids = await sent(() {
      server.note('0.2.5.7', family: 'My Printer Farm');
      server.note('0.2.5.7', family: 'home.example.com');
      server.note('0.2.5.7', family: '');
      server.note('0.2.5.7', family: 'x');
    });
    expect(ids, isEmpty);
  });

  test('idOf keeps the main server\'s id as it was', () {
    expect(UsageServerTracker.idOf('1.3.3'), 'server:1.3.3');
    expect(
      UsageServerTracker.idOf('0.2.5.7', family: 'printbuddy'),
      'server:printbuddy:0.2.5.7',
    );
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
