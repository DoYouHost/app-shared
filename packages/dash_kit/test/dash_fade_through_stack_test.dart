import 'package:dash_kit/dash_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The bottom navigation's branches: every one stays mounted, and the screen on
/// view changes by fade through (90 ms out, 210 ms in), at once where animations
/// are off.
class _Probe extends StatefulWidget {
  const _Probe(this.name);

  final String name;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  int taps = 0;
  bool tickers = true;

  @override
  Widget build(BuildContext context) {
    tickers = TickerMode.valuesOf(context).enabled;
    return GestureDetector(
      onTap: () => setState(() => taps++),
      child: Center(child: Text('${widget.name} $taps')),
    );
  }
}

void main() {
  Future<void> pumpStack(
    WidgetTester tester,
    int index, {
    bool reduced = false,
  }) => tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: DashFadeThroughStack(
          index: index,
          children: const [_Probe('A'), _Probe('B'), _Probe('C')],
        ),
      ),
    ),
  );

  Finder shown(String name) => find.textContaining(name);

  Finder hiddenToo(String name) =>
      find.textContaining(name, skipOffstage: false);

  double opacityOf(WidgetTester tester, String name) => tester
      .widget<Opacity>(
        find
            .ancestor(of: hiddenToo(name), matching: find.byType(Opacity))
            .first,
      )
      .opacity;

  double scaleOf(WidgetTester tester, String name) => tester
      .widget<Transform>(
        find
            .ancestor(of: hiddenToo(name), matching: find.byType(Transform))
            .first,
      )
      .transform
      .storage[0];

  bool tickersOf(WidgetTester tester, String name) => tester
      .state<_ProbeState>(
        find.byWidgetPredicate(
          (w) => w is _Probe && w.name == name,
          skipOffstage: false,
        ),
      )
      .tickers;

  testWidgets('shows the one at the index and keeps the others mounted', (
    tester,
  ) async {
    await pumpStack(tester, 1);

    expect(shown('B'), findsOneWidget);
    expect(shown('A'), findsNothing);
    expect(shown('C'), findsNothing);
    expect(hiddenToo('A'), findsOneWidget);
    expect(hiddenToo('C'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('fades the old screen out, then the new one in and up', (
    tester,
  ) async {
    await pumpStack(tester, 0);
    await pumpStack(tester, 1);
    await tester.pump();

    await tester.pump(const Duration(milliseconds: 45));
    expect(opacityOf(tester, 'A'), closeTo(0.5, 0.05), reason: 'half way out');
    expect(opacityOf(tester, 'B'), 0, reason: 'not yet in');

    await tester.pump(const Duration(milliseconds: 105));
    expect(opacityOf(tester, 'A'), 0);
    expect(opacityOf(tester, 'B'), inExclusiveRange(0, 1));
    expect(scaleOf(tester, 'B'), inExclusiveRange(0.92, 1));

    await tester.pumpAndSettle();
    expect(shown('A'), findsNothing);
    expect(opacityOf(tester, 'B'), 1);
    expect(scaleOf(tester, 'B'), 1);
  });

  testWidgets('both screens are on view while the change runs', (tester) async {
    await pumpStack(tester, 0);
    await pumpStack(tester, 2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));

    expect(shown('A'), findsOneWidget);
    expect(shown('C'), findsOneWidget);
    expect(shown('B'), findsNothing, reason: 'the one in between never shows');
    await tester.pumpAndSettle();
  });

  testWidgets('every screen keeps its state through the changes', (
    tester,
  ) async {
    await pumpStack(tester, 0);
    await tester.tap(shown('A'));
    await tester.pump();
    expect(shown('A 1'), findsOneWidget);

    await pumpStack(tester, 1);
    await tester.pumpAndSettle();
    await pumpStack(tester, 0);
    await tester.pumpAndSettle();

    expect(shown('A 1'), findsOneWidget, reason: 'not built again');
  });

  testWidgets('the screen arriving has its tickers on at once, the old off', (
    tester,
  ) async {
    await pumpStack(tester, 0);
    await pumpStack(tester, 1);
    await tester.pump();

    expect(tickersOf(tester, 'B'), isTrue);
    expect(tickersOf(tester, 'A'), isFalse);
    await tester.pumpAndSettle();
  });

  testWidgets('a tap during the change reaches only the screen arriving', (
    tester,
  ) async {
    await pumpStack(tester, 0);
    await pumpStack(tester, 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(shown('B'));
    await tester.pumpAndSettle();

    expect(shown('B 1'), findsOneWidget);
    expect(hiddenToo('A 0'), findsOneWidget);
  });

  testWidgets('changes at once where animations are off', (tester) async {
    await pumpStack(tester, 0, reduced: true);
    await pumpStack(tester, 1, reduced: true);
    await tester.pump();

    expect(shown('B'), findsOneWidget);
    expect(shown('A'), findsNothing);
    expect(opacityOf(tester, 'B'), 1);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a change in the middle of another ends on the last one', (
    tester,
  ) async {
    await pumpStack(tester, 0);
    await pumpStack(tester, 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    await pumpStack(tester, 2);
    await tester.pumpAndSettle();

    expect(shown('C'), findsOneWidget);
    expect(shown('A'), findsNothing);
    expect(shown('B'), findsNothing);
    expect(opacityOf(tester, 'C'), 1);
  });

  testWidgets('a change in the middle of another starts from how far in the '
      'first had got, not from full', (tester) async {
    await pumpStack(tester, 0);
    await pumpStack(tester, 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    expect(opacityOf(tester, 'B'), 0, reason: 'B has not begun to arrive');

    await pumpStack(tester, 2);
    await tester.pump();

    expect(opacityOf(tester, 'B'), 0, reason: 'it must not flash up');
    expect(scaleOf(tester, 'B'), lessThan(0.95));
    await tester.pumpAndSettle();
  });

  testWidgets('one that had got half way in leaves from half, not from full', (
    tester,
  ) async {
    await pumpStack(tester, 0);
    await pumpStack(tester, 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    final inAt = opacityOf(tester, 'B');
    expect(inAt, inExclusiveRange(0, 1));

    await pumpStack(tester, 2);
    await tester.pump();

    expect(opacityOf(tester, 'B'), closeTo(inAt, 0.01));
    await tester.pumpAndSettle();
  });

  testWidgets('a screen out of sight gives up the focus it held', (
    tester,
  ) async {
    Widget fields(int i) => MaterialApp(
      home: Scaffold(
        body: DashFadeThroughStack(
          index: i,
          children: const [
            TextField(key: ValueKey('first')),
            TextField(key: ValueKey('second')),
          ],
        ),
      ),
    );
    await tester.pumpWidget(fields(0));
    await tester.tap(find.byKey(const ValueKey('first')));
    await tester.pump();
    final held = FocusManager.instance.primaryFocus!;
    expect(held.hasPrimaryFocus, isTrue);

    await tester.pumpWidget(fields(1));
    await tester.pumpAndSettle();

    expect(held.hasPrimaryFocus, isFalse);
  });

  testWidgets('the same index again plays nothing', (tester) async {
    await pumpStack(tester, 1);
    await pumpStack(tester, 1);

    expect(tester.hasRunningAnimations, isFalse);
    expect(opacityOf(tester, 'B'), 1);
  });
}
