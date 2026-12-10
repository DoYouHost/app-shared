import 'package:app_usage/app_usage.dart';
import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support.dart';

void main() {
  final monday = DateTime(2026, 12, 7, 9);
  final tuesday = DateTime(2026, 12, 8, 9);

  testWidgets('reports the route pattern, never the id in the location', (
    tester,
  ) async {
    final transport = FakeTransport();
    final reporter = UsageReporter(
      storage: FakeStorage(),
      transport: transport,
    );
    await reporter.load();
    await reporter.setConsent(UsageConsent.granted);

    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Text('home')),
        GoRoute(path: '/controller/:id', builder: (_, _) => const Text('c')),
      ],
    );
    final tracker = UsageRouteTracker(reporter)..watch(router);
    addTearDown(() {
      tracker.unwatch();
      router.dispose();
    });

    await withClock(Clock.fixed(monday), () async {
      await tester.pumpWidget(
        WidgetsApp.router(color: const Color(0xFF000000), routerConfig: router),
      );
      router.push('/controller/42');
      await tester.pumpAndSettle();
      router.push('/controller/43');
      await tester.pumpAndSettle();
    });
    await withClock(Clock.fixed(tuesday), reporter.flush);

    expect(transport.sent.map((e) => e.$1), [
      'screen:/',
      'screen:/controller/:id',
    ]);
    expect(transport.sent.any((e) => e.$1.contains('42')), isFalse);
  });

  testWidgets('a screen left up all night is still used on the next day', (
    tester,
  ) async {
    final transport = FakeTransport();
    final reporter = UsageReporter(
      storage: FakeStorage(),
      transport: transport,
    );
    await reporter.load();
    await reporter.setConsent(UsageConsent.granted);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Text('home')),
        GoRoute(path: '/wall', builder: (_, _) => const Text('wall')),
      ],
    );
    final tracker = UsageRouteTracker(reporter)..watch(router);
    addTearDown(() {
      tracker.unwatch();
      router.dispose();
    });

    await withClock(Clock.fixed(monday), () async {
      await tester.pumpWidget(
        WidgetsApp.router(color: const Color(0xFF000000), routerConfig: router),
      );
      router.go('/wall');
      await tester.pumpAndSettle();
    });
    // No navigation on Tuesday or Wednesday: only the midnight call speaks.
    await withClock(Clock.fixed(tuesday), reporter.newDay);
    await withClock(Clock.fixed(DateTime(2026, 12, 9, 9)), reporter.newDay);

    expect(
      transport.sent.where((e) => e.$1 == 'screen:/wall').map((e) => e.$2),
      ['2026-12-07', '2026-12-08'],
    );
  });

  testWidgets('a router that is no longer watched stands for nothing', (
    tester,
  ) async {
    final transport = FakeTransport();
    final reporter = UsageReporter(
      storage: FakeStorage(),
      transport: transport,
    );
    await reporter.load();
    await reporter.setConsent(UsageConsent.granted);
    final router = GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => const Text('home'))],
    );
    final tracker = UsageRouteTracker(reporter)..watch(router);
    await withClock(Clock.fixed(monday), () async {
      await tester.pumpWidget(
        WidgetsApp.router(color: const Color(0xFF000000), routerConfig: router),
      );
    });
    tracker.unwatch();
    router.dispose();

    await withClock(Clock.fixed(tuesday), reporter.newDay);
    await withClock(Clock.fixed(DateTime(2026, 12, 9, 9)), reporter.newDay);

    expect(
      transport.sent.map((e) => e.$2),
      isNot(contains('2026-12-08')),
      reason: 'nothing was marked for Tuesday',
    );
  });
}
