import 'package:dash_kit/dash_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A tab that is mounted only while it is on view: the old one fades out (90 ms
/// of 300) and is dropped, the new one is mounted from the first frame and fades
/// in, at once where animations are off.
class _Probe extends StatefulWidget {
  const _Probe(this.name, {super.key});

  final String name;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _Other extends StatelessWidget {
  const _Other({super.key});

  @override
  Widget build(BuildContext context) => const Text('other');
}

int _built = 0;
int _disposed = 0;

class _ProbeState extends State<_Probe> {
  int taps = 0;
  bool tickers = true;

  @override
  void initState() {
    super.initState();
    _built++;
  }

  @override
  void dispose() {
    _disposed++;
    super.dispose();
  }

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
  setUp(() {
    _built = 0;
    _disposed = 0;
  });

  Future<void> pump(WidgetTester tester, String name, {bool reduced = false}) =>
      tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: DashFadeThroughSwitcher(
              child: KeyedSubtree(key: ValueKey(name), child: _Probe(name)),
            ),
          ),
        ),
      );

  Finder shown(String name) => find.textContaining(name);

  double opacityOf(WidgetTester tester, String name) => tester
      .widget<Opacity>(
        find.ancestor(of: shown(name), matching: find.byType(Opacity)).first,
      )
      .opacity;

  double scaleOf(WidgetTester tester, String name) => tester
      .widget<Transform>(
        find.ancestor(of: shown(name), matching: find.byType(Transform)).first,
      )
      .transform
      .storage[0];

  bool tickersOf(WidgetTester tester, String name) => tester
      .state<_ProbeState>(
        find.byWidgetPredicate((w) => w is _Probe && w.name == name),
      )
      .tickers;

  testWidgets('mounts the one screen it is given and nothing else', (
    tester,
  ) async {
    await pump(tester, 'A');

    expect(shown('A'), findsOneWidget);
    expect(find.byType(_Probe), findsOneWidget);
    expect(opacityOf(tester, 'A'), 1);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('the new screen is mounted from the first frame of the change', (
    tester,
  ) async {
    await pump(tester, 'A');
    await pump(tester, 'B');

    expect(shown('B'), findsOneWidget, reason: 'built with the change');
    expect(shown('A'), findsOneWidget, reason: 'still going out');
    expect(opacityOf(tester, 'B'), 0);
    await tester.pumpAndSettle();
  });

  testWidgets('fades the old screen out, drops it, then fades the new one in '
      'and up', (tester) async {
    await pump(tester, 'A');
    await pump(tester, 'B');
    await tester.pump();

    await tester.pump(const Duration(milliseconds: 45));
    expect(opacityOf(tester, 'A'), closeTo(0.5, 0.05), reason: 'half way out');
    expect(opacityOf(tester, 'B'), 0, reason: 'not yet in');

    await tester.pump(const Duration(milliseconds: 105));
    expect(shown('A'), findsNothing, reason: 'gone once it has faded out');
    expect(_disposed, 1);
    expect(opacityOf(tester, 'B'), inExclusiveRange(0, 1));
    expect(scaleOf(tester, 'B'), inExclusiveRange(0.92, 1));

    await tester.pumpAndSettle();
    expect(find.byType(_Probe), findsOneWidget);
    expect(opacityOf(tester, 'B'), 1);
    expect(scaleOf(tester, 'B'), 1);
  });

  testWidgets('a screen that stays is not built again by a change', (
    tester,
  ) async {
    await pump(tester, 'A');
    await pump(tester, 'B');
    await tester.pumpAndSettle();
    final builtBeforeTheChange = _built;

    await tester.tap(shown('B'));
    await tester.pump();
    expect(shown('B 1'), findsOneWidget);

    // The same key: the screen is updated where it stands, no change runs.
    await pump(tester, 'B');
    expect(tester.hasRunningAnimations, isFalse);
    expect(shown('B 1'), findsOneWidget);
    expect(_built, builtBeforeTheChange);
  });

  testWidgets('the screen going out takes no taps and has its tickers off', (
    tester,
  ) async {
    await pump(tester, 'A');
    await pump(tester, 'B');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));

    expect(tickersOf(tester, 'A'), isFalse);
    expect(tickersOf(tester, 'B'), isTrue);
    // The one arriving lies on top, so a tap would never reach the old one
    // anyway: what is checked is that nothing is left to take it.
    bool ignoring(String name) => tester
        .widgetList<IgnorePointer>(
          find.ancestor(of: shown(name), matching: find.byType(IgnorePointer)),
        )
        .any((w) => w.ignoring);
    expect(ignoring('A'), isTrue);
    expect(ignoring('B'), isFalse);
    await tester.pumpAndSettle();
  });

  testWidgets('the screen going out is not read out', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, 'A');
    await pump(tester, 'B');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));

    expect(find.semantics.byLabel(RegExp('^A')), findsNothing);

    // Once the new one has begun to show, it is the one that is read.
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.semantics.byLabel(RegExp('^B')), findsOneWidget);
    await tester.pumpAndSettle();
    handle.dispose();
  });

  testWidgets('a change while one runs sends the arriving screen out from '
      'however visible it had got', (tester) async {
    await pump(tester, 'A');
    await pump(tester, 'B');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));
    final arrived = opacityOf(tester, 'B');
    expect(arrived, inExclusiveRange(0, 1));

    await pump(tester, 'C');
    await tester.pump();

    expect(shown('A'), findsNothing, reason: 'not brought back');
    expect(opacityOf(tester, 'B'), closeTo(arrived, 0.05));
    expect(opacityOf(tester, 'C'), 0);
    await tester.pumpAndSettle();
    expect(find.byType(_Probe), findsOneWidget);
    expect(shown('C'), findsOneWidget);
  });

  testWidgets('a change while the old screen is still going out leaves the '
      'arriving one unseen', (tester) async {
    await pump(tester, 'A');
    await pump(tester, 'B');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));

    await pump(tester, 'C');
    await tester.pump();

    expect(opacityOf(tester, 'B'), 0, reason: 'it had not shown yet');
    await tester.pumpAndSettle();
    expect(shown('C'), findsOneWidget);
    expect(find.byType(_Probe), findsOneWidget);
  });

  testWidgets('changes at once where animations are off', (tester) async {
    await pump(tester, 'A', reduced: true);
    await pump(tester, 'B', reduced: true);

    expect(shown('A'), findsNothing);
    expect(shown('B'), findsOneWidget);
    expect(opacityOf(tester, 'B'), 1);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a screen with no key is refused', (tester) async {
    expect(
      () => DashFadeThroughSwitcher(child: const SizedBox()),
      throwsAssertionError,
    );
  });

  testWidgets('another kind of screen under the same key is another screen', (
    tester,
  ) async {
    Future<void> pumpKind(Widget child) => tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: DashFadeThroughSwitcher(child: child),
      ),
    );
    await pumpKind(const _Probe('A', key: ValueKey('tab')));
    await pumpKind(const _Other(key: ValueKey('tab')));
    await tester.pump(const Duration(milliseconds: 150));

    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(find.byType(_Other), findsOneWidget);
    expect(find.byType(_Probe), findsNothing);
  });

  testWidgets('a screen with a global key is a screen too', (tester) async {
    final first = GlobalKey();
    final second = GlobalKey();
    Future<void> pumpKeyed(GlobalKey key, String name) => tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: DashFadeThroughSwitcher(child: _Probe(name, key: key)),
      ),
    );
    await pumpKeyed(first, 'A');
    await pumpKeyed(second, 'B');
    await tester.pump(const Duration(milliseconds: 150));

    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(shown('B'), findsOneWidget);
    expect(find.byType(_Probe), findsOneWidget);
  });
}
