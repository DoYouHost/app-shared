import 'package:dash_kit/dash_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

// One theme object for the whole file: a fresh one on every pump would start
// MaterialApp's own theme animation and keep `hasRunningAnimations` true.
final _theme = testTheme;

const _section = Key('section');

/// A section 100 dp tall, so a height is easy to read off.
Widget _box({String label = 'Section'}) =>
    SizedBox(key: _section, height: 100, child: Text(label));

/// [section] under a [DashSectionReveal] between two fixed lines, with the
/// system's "remove animations" on or off. The height of the whole column says
/// how far the section has grown.
Future<void> _pump(
  WidgetTester tester,
  Widget? section, {
  bool reduced = false,
  double gap = 0,
}) => tester.pumpWidget(
  MaterialApp(
    theme: _theme,
    builder: (context, home) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
      child: home!,
    ),
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: Column(
          key: const Key('column'),
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10, width: 10),
            DashSectionReveal(gap: gap, child: section),
            const SizedBox(height: 10, width: 10),
          ],
        ),
      ),
    ),
  ),
);

double _height(WidgetTester tester) =>
    tester.getSize(find.byKey(const Key('column'))).height;

T _ancestor<T extends Widget>(WidgetTester tester) => tester.widget<T>(
  find.ancestor(of: find.byKey(_section), matching: find.byType(T)).first,
);

double _lift(WidgetTester tester) =>
    _ancestor<Transform>(tester).transform.getTranslation().y;

const _short = Duration(milliseconds: 150);

void main() {
  group('DashSectionReveal', () {
    testWidgets('a section that is there on the first build is there at once', (
      tester,
    ) async {
      await _pump(tester, _box());

      expect(_height(tester), 120);
      expect(_ancestor<SizeTransition>(tester).sizeFactor.value, 1);
      expect(_ancestor<FadeTransition>(tester).opacity.value, 1);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('a section that is not there on the first build is not in the '
        'tree and leaves no room', (tester) async {
      await _pump(tester, null, gap: 12);

      expect(find.byKey(_section), findsNothing);
      expect(_height(tester), 20);
    });

    testWidgets('grows to its height while it fades in', (tester) async {
      await _pump(tester, null);

      await _pump(tester, _box());
      await tester.pump(_short);
      final between = _height(tester);
      final opacity = _ancestor<FadeTransition>(tester).opacity.value;
      await tester.pumpAndSettle();

      expect(between, inExclusiveRange(20, 120));
      expect(opacity, inExclusiveRange(0, 1));
      expect(_height(tester), 120);
    });

    testWidgets('the room above it grows with it and is gone with it', (
      tester,
    ) async {
      await _pump(tester, _box(), gap: 12);
      expect(_height(tester), 132);

      await _pump(tester, null, gap: 12);
      await tester.pumpAndSettle();

      expect(_height(tester), 20);
    });

    testWidgets('keeps the last child while it leaves, then lets go of it', (
      tester,
    ) async {
      await _pump(tester, _box(label: 'Benchy'));

      await _pump(tester, null);
      await tester.pump(_short);

      expect(find.text('Benchy'), findsOneWidget, reason: 'still leaving');
      expect(_height(tester), inExclusiveRange(20, 120));
      expect(
        _ancestor<FadeTransition>(tester).opacity.value,
        inExclusiveRange(0, 1),
      );
      await tester.pumpAndSettle();
      expect(find.text('Benchy'), findsNothing);
      expect(_height(tester), 20);
    });

    testWidgets('a section that is leaving takes no taps and says nothing to a '
        'reader', (tester) async {
      await _pump(tester, _box());
      await _pump(tester, null);
      await tester.pump(_short);

      expect(_ancestor<IgnorePointer>(tester).ignoring, isTrue);
      expect(_ancestor<ExcludeSemantics>(tester).excluding, isTrue);
      await tester.pumpAndSettle();
    });

    testWidgets('a section shown again while it leaves comes back from where '
        'it is, and hiding it half-way in does not snap it', (tester) async {
      await _pump(tester, null);
      await _pump(tester, _box());
      await tester.pump(const Duration(milliseconds: 100));
      final arriving = _lift(tester);
      expect(arriving, greaterThan(0));

      await _pump(tester, null);
      await tester.pump();
      expect(_lift(tester), closeTo(arriving, 1.0));

      final goingAway = _height(tester);
      await _pump(tester, _box());
      await tester.pump();
      expect(_height(tester), closeTo(goingAway, 4));
      await tester.pumpAndSettle();
      expect(_height(tester), 120);
    });

    testWidgets('is instant where animations are off', (tester) async {
      await _pump(tester, null, reduced: true);

      await _pump(tester, _box(), reduced: true);
      await tester.pump(const Duration(milliseconds: 1));
      expect(_height(tester), 120);
      expect(_ancestor<FadeTransition>(tester).opacity.value, 1);

      await _pump(tester, null, reduced: true);
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.byKey(_section), findsNothing);
      expect(_height(tester), 20);
    });

    testWidgets(
      'animations turned off while it arrives let it arrive at once',
      (tester) async {
        await _pump(tester, null);
        await _pump(tester, _box());
        await tester.pump(_short);
        expect(_height(tester), lessThan(120));

        await _pump(tester, _box(), reduced: true);
        await tester.pump();

        expect(_height(tester), 120);
        await tester.pumpAndSettle();
      },
    );

    testWidgets('animations turned off while it leaves let it go at once', (
      tester,
    ) async {
      await _pump(tester, _box());
      await _pump(tester, null);
      await tester.pump(_short);
      expect(find.byKey(_section), findsOneWidget);

      await _pump(tester, null, reduced: true);
      await tester.pump();

      expect(find.byKey(_section), findsNothing);
      expect(_height(tester), 20);
      await tester.pumpAndSettle();
    });

    testWidgets('keeps the child\'s state while the child changes under it', (
      tester,
    ) async {
      await _pump(tester, const _Counter(label: 'a'));
      await tester.tap(find.byType(_Counter));
      await tester.pump();
      expect(find.text('a 1'), findsOneWidget);

      await _pump(tester, const _Counter(label: 'b'));

      expect(find.text('b 1'), findsOneWidget);
    });

    testWidgets('a keyed section keeps its place when the widgets around it '
        'come and go', (tester) async {
      Future<void> frame({required bool banner, Widget? section}) =>
          tester.pumpWidget(
            MaterialApp(
              theme: _theme,
              home: Scaffold(
                body: Column(
                  key: const Key('column'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (banner) const SizedBox(height: 10, width: 10),
                    DashSectionReveal(key: const ValueKey('s'), child: section),
                    const SizedBox(height: 10, width: 10),
                  ],
                ),
              ),
            ),
          );

      await frame(banner: true, section: _box());
      await frame(banner: false);
      await tester.pump(_short);

      expect(find.byKey(_section), findsOneWidget, reason: 'on its way out');
      await tester.pumpAndSettle();
      expect(find.byKey(_section), findsNothing);
    });
  });
}

class _Counter extends StatefulWidget {
  const _Counter({required this.label});

  final String label;

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => setState(() => _taps++),
    child: SizedBox(height: 100, child: Text('${widget.label} $_taps')),
  );
}
