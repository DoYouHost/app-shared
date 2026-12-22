import 'package:dash_kit/dash_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  late BuildContext screen;
  final boxKey = GlobalKey();
  const boxWidth = 200.0;

  Future<void> pumpHost(WidgetTester tester, {bool reduced = false}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: testTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: child!,
          ),
          home: Builder(
            builder: (context) {
              screen = context;
              return const Scaffold();
            },
          ),
        ),
      );

  Future<void> open(WidgetTester tester, {bool reduced = false}) async {
    await pumpHost(tester, reduced: reduced);
    dashDialog<void>(
      screen,
      builder: (_) => AlertDialog(
        // Centred: a dialog gives its content the full width, which would
        // stretch the box past the one the assertions below count with.
        content: Center(
          child: SizedBox(key: boxKey, width: boxWidth, height: 40),
        ),
      ),
    );
    await tester.pump();
  }

  /// The box's width on screen: its layout size times the scale the dialog is
  /// at, which `getTopRight - getTopLeft` measures through the transform.
  double shown(WidgetTester tester, [Finder? of]) {
    final f = of ?? find.byKey(boxKey);
    return (tester.getTopRight(f) - tester.getTopLeft(f)).dx;
  }

  testWidgets('a dialog grows from 90% and rests at full size', (tester) async {
    await open(tester);
    expect(shown(tester), closeTo(boxWidth * 0.9, 0.5));

    await tester.pump(DashMotion.dialog ~/ 2);
    expect(shown(tester), inExclusiveRange(boxWidth * 0.9, boxWidth));

    await tester.pump(DashMotion.dialog);
    expect(shown(tester), closeTo(boxWidth, 0.01));
  });

  testWidgets('leaving is the fade alone: the size does not shrink', (
    tester,
  ) async {
    await open(tester);
    await tester.pump(DashMotion.dialog);
    Navigator.of(screen).pop();
    await tester.pump();
    await tester.pump(DashMotion.dialog ~/ 2);

    expect(find.byKey(boxKey), findsOneWidget, reason: 'still on its way out');
    expect(shown(tester), closeTo(boxWidth, 0.01));
    await tester.pumpAndSettle();
    expect(find.byKey(boxKey), findsNothing);
  });

  testWidgets('closing it halfway in does not jump its size', (tester) async {
    await open(tester);
    await tester.pump(DashMotion.dialog ~/ 2);
    final before = shown(tester);
    expect(before, lessThan(boxWidth));

    Navigator.of(screen).pop();
    await tester.pump();
    expect(shown(tester), closeTo(before, 0.01));
  });

  testWidgets('the fade and the grow follow the same curve', (tester) async {
    await open(tester);
    await tester.pump(DashMotion.dialog ~/ 4);
    final fade = tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.byKey(boxKey),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;
    final grown = (shown(tester) - boxWidth * 0.9) / (boxWidth * 0.1);
    expect(fade, inExclusiveRange(0, 1));
    expect(grown, closeTo(fade, 0.01));
  });

  testWidgets('with the keyboard up the dialog grows around its own centre', (
    tester,
  ) async {
    // The dialog sits in what the keyboard leaves free, so its centre is not
    // the centre of the screen the scale would otherwise pivot on.
    tester.view.viewInsets = FakeViewPadding(
      bottom: 300 * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    await open(tester);
    final first = tester.getCenter(find.byKey(boxKey)).dy;

    await tester.pumpAndSettle();
    expect(first, closeTo(tester.getCenter(find.byKey(boxKey)).dy, 0.5));
  });

  testWidgets('with animations off it is at full size in the first frame', (
    tester,
  ) async {
    await open(tester, reduced: true);
    expect(shown(tester), closeTo(boxWidth, 0.01));
  });

  testWidgets('the route takes the dialog duration', (tester) async {
    await open(tester);
    expect(
      ModalRoute.of(tester.element(find.byKey(boxKey)))!.transitionDuration,
      DashMotion.dialog,
    );
  });

  testWidgets('with animations off the route takes no time', (tester) async {
    await open(tester, reduced: true);
    expect(
      ModalRoute.of(tester.element(find.byKey(boxKey)))!.transitionDuration,
      Duration.zero,
    );
  });

  testWidgets('a dialog that cannot be dismissed stays on a barrier tap', (
    tester,
  ) async {
    await pumpHost(tester);
    dashDialog<void>(
      screen,
      barrierDismissible: false,
      builder: (_) => AlertDialog(content: SizedBox(key: boxKey, height: 40)),
    );
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.byKey(boxKey), findsOneWidget);
  });

  testWidgets('confirmDialog and promptName arrive the same way', (
    tester,
  ) async {
    await pumpHost(tester);
    confirmDialog(
      screen,
      id: 'grow',
      title: 'Sure?',
      message: 'This cannot be undone.',
      confirmLabel: 'Yes',
    );
    await tester.pump();
    final first = shown(tester, find.byType(AlertDialog));
    await tester.pumpAndSettle();
    expect(first, lessThan(shown(tester, find.byType(AlertDialog))));

    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();

    promptName(screen, title: 'Name', label: 'Name');
    await tester.pump();
    final second = shown(tester, find.byType(AlertDialog));
    await tester.pumpAndSettle();
    expect(second, lessThan(shown(tester, find.byType(AlertDialog))));
  });
}
