import 'package:dash_kit/dash_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _scales = [1.0, 1.33, 2.0];

Future<void> _pump(
  WidgetTester tester, {
  String title = 'Certificate problem',
  String? subtitle = 'The certificate is for another address',
  VoidCallback? onTap,
  double scale = 1,
}) => tester.pumpWidget(
  MaterialApp(
    theme: testTheme,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: Scaffold(
      body: SizedBox(
        width: 360,
        child: DashBanner(
          id: 'test.banner',
          title: title,
          subtitle: subtitle,
          onTap: onTap,
        ),
      ),
    ),
  ),
);

void main() {
  group('DashBanner', () {
    testWidgets('shows the title and the subtitle', (tester) async {
      await _pump(tester);
      expect(find.text('Certificate problem'), findsOneWidget);
      expect(
        find.text('The certificate is for another address'),
        findsOneWidget,
      );
    });

    testWidgets('a tap anywhere on the row opens it', (tester) async {
      var taps = 0;
      await _pump(tester, onTap: () => taps++);
      await tester.tapAt(
        tester.getTopRight(find.byType(DashBanner)) + const Offset(-4, 4),
      );
      expect(taps, 1);
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    });

    testWidgets('without onTap it is a statement: no chevron, no target', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.byIcon(Icons.chevron_right), findsNothing);
      expect(find.byType(InkWell), findsNothing);
    });

    testWidgets('a banner with no subtitle is one line', (tester) async {
      await _pump(tester, subtitle: null, onTap: () {});
      expect(find.text('Certificate problem'), findsOneWidget);
      expect(
        tester.getSize(find.byType(DashBanner)).height,
        greaterThanOrEqualTo(kMinInteractiveDimension),
      );
    });

    testWidgets('records its tap under its id', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, onTap: () {});
      expect(byLogId('test.banner'), findsOneWidget);
      handle.dispose();
    });

    for (final scale in _scales) {
      testWidgets('holds a long line at ${scale}x text without overflow', (
        tester,
      ) async {
        await _pump(
          tester,
          title: 'The server does not send its full certificate chain',
          subtitle: 'The certificate is for another address, not this one',
          onTap: () {},
          scale: scale,
        );
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.byType(DashBanner)).height,
          greaterThanOrEqualTo(kMinInteractiveDimension),
        );
      });
    }

    testWidgets('meets the tap target guideline', (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final handle = tester.ensureSemantics();
      await _pump(tester, onTap: () {});
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    testWidgets('reads as one node holding both lines', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, onTap: () {});
      expect(
        find.bySemanticsLabel(
          RegExp(r'Certificate problem[\s\S]*another address'),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });
  });
}
