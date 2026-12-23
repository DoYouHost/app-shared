import 'package:dash_kit/dash_kit.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _scales = [1.0, 1.33, 2.0];

/// The banner in a parent that gives it loose, bounded height — a `Scaffold`
/// body — the way it is mounted on a screen. A parent that forces its height
/// would hide a banner that stretches to fill it.
Future<void> _pump(
  WidgetTester tester, {
  String title = 'Certificate problem',
  String? subtitle = 'The certificate is for another address',
  VoidCallback? onTap,
  bool announce = false,
  String? actionLabel,
  Widget? trailing,
  double scale = 1,
  TextDirection direction = TextDirection.ltr,
}) => tester.pumpWidget(
  MaterialApp(
    theme: testTheme,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: Directionality(textDirection: direction, child: child!),
    ),
    home: Scaffold(
      body: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: 360,
          child: DashBanner(
            id: 'test.banner',
            title: title,
            subtitle: subtitle,
            onTap: onTap,
            announce: announce,
            actionLabel: actionLabel,
            trailing: trailing,
          ),
        ),
      ),
    ),
  ),
);

/// The one merged semantics node that carries the banner's label.
SemanticsNode _labelled(WidgetTester tester) =>
    tester.getSemantics(find.bySemanticsLabel(RegExp('Certificate problem')));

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

    testWidgets('is as tall as its content, not as its parent', (tester) async {
      await _pump(tester);
      expect(tester.getSize(find.byType(DashBanner)).height, lessThan(100));
    });

    testWidgets('a banner with no subtitle is one line of text', (
      tester,
    ) async {
      await _pump(tester, subtitle: null, onTap: () {});
      expect(
        find.descendant(
          of: find.byType(DashBanner),
          matching: find.byType(Text),
        ),
        findsOneWidget,
      );
      expect(
        tester.getSize(find.byType(DashBanner)).height,
        inInclusiveRange(kMinInteractiveDimension, 80),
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

    testWidgets('is one button node holding both lines', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, onTap: () {});
      final node = _labelled(tester);
      expect(node.getSemanticsData().label, contains('another address'));
      expect(node.getSemanticsData().flagsCollection.isButton, isTrue);
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      handle.dispose();
    });

    testWidgets('announce puts the live region on the node with the label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, onTap: () {}, announce: true);
      expect(
        _labelled(tester).getSemanticsData().flagsCollection.isLiveRegion,
        isTrue,
      );
      handle.dispose();
    });

    testWidgets('without announce it is not a live region', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, onTap: () {});
      expect(
        _labelled(tester).getSemanticsData().flagsCollection.isLiveRegion,
        isFalse,
      );
      handle.dispose();
    });

    testWidgets('the action label is read with the title and shown under it', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, actionLabel: 'Sign in', onTap: () {});
      expect(find.text('Sign in'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Sign in')).dy,
        greaterThanOrEqualTo(
          tester
              .getBottomLeft(
                find.text('The certificate is for another address'),
              )
              .dy,
        ),
        reason: 'under the subtitle',
      );
      expect(
        find.bySemanticsLabel(RegExp(r'Certificate problem[\s\S]*Sign in')),
        findsOneWidget,
      );
      handle.dispose();
    });

    group('trailing', () {
      var closed = 0;
      var opened = 0;
      Widget close() => IconButton(
        key: const Key('close'),
        icon: const Icon(Icons.close),
        tooltip: 'Dismiss',
        onPressed: () => closed++,
      );

      setUp(() {
        closed = 0;
        opened = 0;
      });

      testWidgets('is its own target: a tap on it does not open the banner', (
        tester,
      ) async {
        await _pump(tester, onTap: () => opened++, trailing: close());
        await tester.tap(find.byKey(const Key('close')));
        expect(closed, 1);
        expect(opened, 0);
      });

      testWidgets('a tap on the text opens it and does not dismiss', (
        tester,
      ) async {
        await _pump(tester, onTap: () => opened++, trailing: close());
        await tester.tap(find.text('Certificate problem'));
        expect(opened, 1);
        expect(closed, 0);
      });

      testWidgets('stays a button of its own, outside the merged label', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await _pump(tester, onTap: () {}, trailing: close());
        expect(find.byTooltip('Dismiss'), findsOneWidget);
        expect(
          find.bySemanticsLabel(RegExp(r'Certificate problem[\s\S]*Dismiss')),
          findsNothing,
        );
        handle.dispose();
      });

      testWidgets('a banner that is a statement can still be dismissed', (
        tester,
      ) async {
        await _pump(tester, trailing: close());
        await tester.tap(find.byKey(const Key('close')));
        expect(closed, 1);
        expect(find.byIcon(Icons.chevron_right), findsNothing);
      });

      for (final scale in _scales) {
        testWidgets('fits a long line beside it at ${scale}x text', (
          tester,
        ) async {
          // A screen scrolls, so the height is not what this checks.
          tester.view.physicalSize = const Size(1080, 6000);
          addTearDown(tester.view.resetPhysicalSize);
          await _pump(
            tester,
            title: 'Some recent prints archived without their thumbnails',
            subtitle: 'The slicer did not leave the file on the printer card',
            actionLabel: 'See install step 4',
            onTap: () {},
            trailing: close(),
            scale: scale,
          );
          expect(tester.takeException(), isNull);
          expect(
            tester.getRect(find.byKey(const Key('close'))).right,
            lessThanOrEqualTo(tester.getRect(find.byType(DashBanner)).right),
          );
        });
      }
    });

    testWidgets('an action label with no tap is drawn quiet, as if disabled', (
      tester,
    ) async {
      Color inkOf(WidgetTester tester) =>
          tester.widget<Text>(find.text('Sign in')).style!.color!;

      await _pump(tester, actionLabel: 'Sign in', onTap: () {});
      final live = inkOf(tester);
      await _pump(tester, actionLabel: 'Sign in');
      final quiet = inkOf(tester);

      expect(quiet, isNot(live));
      expect(
        quiet,
        DashTokens.of(tester.element(find.text('Sign in'))).textTertiary,
      );
    });

    testWidgets('the trailing control is its own semantics node', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        onTap: () {},
        trailing: IconButton(
          key: const Key('close'),
          icon: const Icon(Icons.close),
          tooltip: 'Dismiss',
          onPressed: () {},
        ),
      );
      final banner = _labelled(tester);
      final close = tester.getSemantics(find.byKey(const Key('close')));
      expect(close.id, isNot(banner.id));
      expect(close.getSemanticsData().flagsCollection.isButton, isTrue);
      expect(close.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      expect(banner.getSemanticsData().label, isNot(contains('Dismiss')));
      handle.dispose();
    });

    testWidgets('the row target ends where the trailing control begins', (
      tester,
    ) async {
      var opened = 0;
      await _pump(
        tester,
        onTap: () => opened++,
        trailing: IconButton(
          key: const Key('close'),
          icon: const Icon(Icons.close),
          onPressed: () {},
        ),
      );
      final close = tester.getRect(find.byKey(const Key('close')));
      expect(
        tester.getRect(find.byType(InkWell).first).right,
        lessThanOrEqualTo(close.left),
      );
      // The margin right of the control is not the row either.
      await tester.tapAt(Offset(close.right + 2, close.center.dy));
      expect(opened, 0);
    });

    group('ripple shape', () {
      InkWell rowInk(WidgetTester tester) =>
          tester.widget<InkWell>(find.byType(InkWell).first);
      const radius = Radius.circular(DashRadius.lg);
      final close = IconButton(icon: const Icon(Icons.close), onPressed: () {});

      testWidgets('is rounded all round when the row stands alone', (
        tester,
      ) async {
        await _pump(tester, onTap: () {});
        expect(
          rowInk(tester).borderRadius,
          BorderRadius.circular(DashRadius.lg),
        );
      });

      testWidgets('is square beside the trailing control, left to right', (
        tester,
      ) async {
        await _pump(tester, onTap: () {}, trailing: close);
        expect(
          rowInk(tester).borderRadius,
          const BorderRadius.horizontal(left: radius),
        );
      });

      testWidgets('is square beside the trailing control, right to left', (
        tester,
      ) async {
        await _pump(
          tester,
          onTap: () {},
          trailing: close,
          direction: TextDirection.rtl,
        );
        expect(
          rowInk(tester).borderRadius,
          const BorderRadius.horizontal(right: radius),
        );
        // The control sits on the left, the row to its right.
        expect(
          tester.getRect(find.byType(IconButton)).right,
          lessThanOrEqualTo(tester.getRect(find.byType(InkWell).first).left),
        );
      });
    });

    testWidgets('a quiet action label meets the contrast guideline', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, actionLabel: 'Sign in');
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  });
}
