import 'package:app_usage/app_usage.dart';
import 'package:app_usage_ui/app_usage_ui.dart';
import 'package:app_usage_ui/l10n/usage_localizations_en.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

/// An application's first screen, which asks when it appears.
class _Home extends ConsumerStatefulWidget {
  const _Home();

  @override
  ConsumerState<_Home> createState() => _HomeState();
}

class _HomeState extends ConsumerState<_Home> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) askForUsageStats(context, ref);
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('home'));
}

final en = UsageLocalizationsEn();

void main() {
  final question = find.text(en.usagePromptTitle, skipOffstage: false);
  late Rig rig;

  setUp(() => rig = Rig());

  testWidgets('agreeing records the answer', (tester) async {
    final c = rig.container();
    await pumpApp(tester, c, const _Home());
    expect(question, findsOneWidget);
    expect(find.text(texts.promptBody), findsOneWidget);

    await tester.tap(find.text(en.usagePromptAllow));
    await tester.pumpAndSettle();

    expect(question, findsNothing);
    expect(rig.reporter.consent, UsageConsent.granted);
    expect(c.read(usageControllerProvider), UsageConsent.granted);
    await close(tester, c);
  });

  testWidgets('declining is an answer, and it is not asked again', (
    tester,
  ) async {
    final c = rig.container();
    await pumpApp(tester, c, const _Home());
    await tester.tap(find.text(en.usagePromptDecline));
    await tester.pumpAndSettle();
    expect(rig.reporter.consent, UsageConsent.denied);
    await close(tester, c);

    final again = rig.container();
    await pumpApp(tester, again, const _Home());
    expect(question, findsNothing);
    await close(tester, again);
  });

  testWidgets('neither the barrier nor back answers it', (tester) async {
    final c = rig.container();
    await pumpApp(tester, c, const _Home());

    await tester.tapAt(const Offset(2, 2));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(question, findsOneWidget);
    expect(rig.reporter.consent, UsageConsent.unknown);
    await close(tester, c);
  });

  testWidgets('reading the details does not cost the question', (tester) async {
    final c = rig.container();
    await pumpApp(tester, c, const _Home());

    await tester.tap(find.text(en.usagePromptDetails));
    await tester.pumpAndSettle();
    expect(find.text(en.usageDetailsTitle), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(question, findsOneWidget);
    expect(rig.reporter.consent, UsageConsent.unknown);
    await close(tester, c);
  });

  testWidgets('a second home over the first does not stack a question', (
    tester,
  ) async {
    final c = rig.container();
    await pumpApp(tester, c, const _Home());

    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(MaterialPageRoute<void>(builder: (_) => const _Home()));
    await tester.pumpAndSettle();

    expect(question, findsOneWidget);
    await close(tester, c);
  });

  testWidgets('an answer given after its screen was replaced still counts', (
    tester,
  ) async {
    final c = rig.container();
    await pumpApp(tester, c, const _Home());

    // The page goes from under the dialog, which stays.
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.removeRouteBelow(ModalRoute.of(tester.element(question))!);
    await tester.pumpAndSettle();
    expect(find.text('home', skipOffstage: false), findsNothing);
    await tester.tap(find.text(en.usagePromptAllow));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(rig.reporter.consent, UsageConsent.granted);
    await close(tester, c);
  });

  testWidgets('a build that cannot send never asks', (tester) async {
    final c = rig.container(available: false);
    await pumpApp(tester, c, const _Home());

    expect(question, findsNothing);
    await close(tester, c);
  });

  testWidgets('a demo waits for the first real server', (tester) async {
    final c = rig.container();
    c.read(demo.notifier).set(true);
    await pumpApp(tester, c, const _Home());
    expect(question, findsNothing);
    await close(tester, c);
  });
}
