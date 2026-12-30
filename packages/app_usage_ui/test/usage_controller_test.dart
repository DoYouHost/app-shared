import 'dart:async';

import 'package:app_usage/app_usage.dart';
import 'package:app_usage_ui/app_usage_ui.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  final monday = Clock.fixed(DateTime(2026, 12, 7, 9));
  final tuesday = Clock.fixed(DateTime(2026, 12, 8, 9));
  late Rig rig;

  setUp(() => rig = Rig());

  /// What had been recorded by the next day.
  Future<List<String>> nextDay() async {
    await withClock(tuesday, rig.reporter.flush);
    return rig.transport.sent;
  }

  testWidgets('the server is counted once the user has agreed', (tester) async {
    final c = rig.container();
    await withClock(monday, () async {
      c.read(usageControllerProvider);
      await c
          .read(usageControllerProvider.notifier)
          .setConsent(UsageConsent.granted);
    });
    c.dispose();

    expect(await nextDay(), ['server:1.7.4']);
  });

  testWidgets('nothing is recorded before the answer', (tester) async {
    final c = rig.container();
    withClock(monday, () => c.read(usageControllerProvider));
    c.dispose();

    expect(await nextDay(), isEmpty);
  });

  testWidgets('a server that answers later, and a fork after it, both count', (
    tester,
  ) async {
    await rig.reporter.setConsent(UsageConsent.granted);
    final c = rig.container();
    c.read(answered.notifier).set(null);
    await withClock(monday, () async {
      c.read(usageControllerProvider);
      c.read(answered.notifier).set((version: '1.7.4', family: null));
      await tester.pump(Duration.zero);
      c.read(answered.notifier).set((version: '0.2.5', family: 'fork'));
      await tester.pump(Duration.zero);
    });
    c.dispose();

    expect(await nextDay(), ['server:1.7.4', 'server:fork:0.2.5']);
  });

  testWidgets('a demo is not counted, a real server of its version is', (
    tester,
  ) async {
    await rig.reporter.setConsent(UsageConsent.granted);
    final c = rig.container();
    c.read(demo.notifier).set(true);
    await withClock(monday, () async => c.read(usageControllerProvider));
    expect(await nextDay(), isEmpty);

    await withClock(monday, () async {
      c.read(demo.notifier).set(false);
      await tester.pump();
    });
    c.dispose();

    expect(await nextDay(), ['server:1.7.4']);
  });

  testWidgets('a tap counts under what the splitter left of its id', (
    tester,
  ) async {
    await rig.reporter.setConsent(UsageConsent.granted);
    final c = rig.container();
    await withClock(monday, () async {
      c.read(usageControllerProvider);
      await pumpApp(tester, c, taggedButton('shelf.spool@PETG'));
      await tester.tap(find.text('press'));
      await tester.pumpAndSettle();
      await close(tester, c);
    });

    expect(await nextDay(), ['server:1.7.4', 'tap:shelf.spool']);
  });

  testWidgets('withdrawing stops the taps and empties what was recorded', (
    tester,
  ) async {
    await rig.reporter.setConsent(UsageConsent.granted);
    final c = rig.container();
    await withClock(monday, () async {
      c.read(usageControllerProvider);
      await pumpApp(tester, c, taggedButton('shelf.spool'));
      await c
          .read(usageControllerProvider.notifier)
          .setConsent(UsageConsent.denied);
      await tester.tap(find.text('press'));
      await tester.pumpAndSettle();
      await close(tester, c);
    });

    expect(await nextDay(), isEmpty);
    expect(rig.transport.discards, greaterThan(0));
  });

  testWidgets('a failed write still leaves the answer the reporter holds', (
    tester,
  ) async {
    await rig.reporter.setConsent(UsageConsent.granted);
    final c = rig.container();
    expect(c.read(usageControllerProvider), UsageConsent.granted);

    rig.storage.failWrites = true;
    await expectLater(
      c.read(usageControllerProvider.notifier).setConsent(UsageConsent.denied),
      throwsStateError,
    );

    expect(c.read(usageControllerProvider), UsageConsent.denied);
    c.dispose();
  });

  testWidgets('a withdrawal shows at once, not after a send in flight', (
    tester,
  ) async {
    await rig.reporter.setConsent(UsageConsent.granted);
    withClock(monday, () => rig.reporter.use('screen:/'));
    final c = rig.container();
    c.read(usageControllerProvider);

    final gate = Completer<void>();
    rig.transport.gate = gate.future;
    final flushing = withClock(tuesday, rig.reporter.flush);
    await tester.pump();
    final answer = c
        .read(usageControllerProvider.notifier)
        .setConsent(UsageConsent.denied);

    expect(c.read(usageControllerProvider), UsageConsent.denied);
    gate.complete();
    await answer;
    await flushing;
    c.dispose();
  });

  testWidgets('leaving during the answer throws nothing', (tester) async {
    final c = rig.container();
    c.read(usageControllerProvider);
    final answer = c
        .read(usageControllerProvider.notifier)
        .setConsent(UsageConsent.granted);
    c.dispose();

    await expectLater(answer, completes);
  });

  testWidgets('a build that cannot send ignores the switch', (tester) async {
    await rig.reporter.setConsent(UsageConsent.granted);
    final c = rig.container(available: false);

    expect(c.read(usageControllerProvider), UsageConsent.unknown);
    await c
        .read(usageControllerProvider.notifier)
        .setConsent(UsageConsent.denied);

    expect(rig.reporter.consent, UsageConsent.granted);
    c.dispose();
  });

  testWidgets('disposing it leaves the reporter with no stale pause check', (
    tester,
  ) async {
    final c = rig.container();
    c.read(usageControllerProvider);
    c.dispose();

    expect(rig.reporter.isPaused(), isFalse);
  });
}
