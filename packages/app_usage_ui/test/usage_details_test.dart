import 'package:app_usage_ui/app_usage_ui.dart';
import 'package:app_usage_ui/l10n/usage_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

final en = UsageLocalizationsEn();

void main() {
  testWidgets("the application's own claims are all on the page", (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 2000);
    addTearDown(tester.view.reset);
    final c = Rig().container();
    await pumpApp(tester, c, const UsageDetailsScreen());

    for (final claim in [
      texts.screensExample,
      texts.tapsExample,
      texts.writesExample,
      texts.sentServer,
      texts.notSentNames,
      texts.notSentSecrets,
      ...bindings.exampleIds,
    ]) {
      expect(find.text(claim), findsOneWidget, reason: claim);
    }
    // A short row starts where a long one does.
    expect(
      tester.getTopLeft(find.text(en.usageNotSentDevice)).dx,
      tester.getTopLeft(find.text(en.usageSentSystem)).dx,
    );
    await close(tester, c);
  });

  testWidgets('every language fits a narrow phone at a large text size', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final locale in UsageLocalizations.supportedLocales) {
      final c = Rig().container();
      await pumpApp(tester, c, const UsageDetailsScreen(), locale: locale);
      await tester.drag(find.byType(ListView), const Offset(0, -5000));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull, reason: '$locale');
      await close(tester, c);
    }
  });
}
