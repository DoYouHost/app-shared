import 'package:dash_kit/dash_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

// One theme object for the whole file: a fresh one on every pump would start
// MaterialApp's own theme animation and keep `hasRunningAnimations` true.
final _theme = testTheme;

/// [child] under the test theme, with the system's "remove animations" on or off.
Future<void> pumpMotion(
  WidgetTester tester,
  Widget child, {
  bool reduced = false,
}) => tester.pumpWidget(
  MaterialApp(
    theme: _theme,
    builder: (context, home) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
      child: home!,
    ),
    home: Scaffold(body: Center(child: child)),
  ),
);

/// The colours of the characters of the one rich text showing [text].
List<bool> hiddenChars(WidgetTester tester, String text) {
  final span = tester.widget<Text>(find.text(text)).textSpan as TextSpan;
  return [
    for (final c in span.children!.cast<TextSpan>())
      c.style?.color == const Color(0x00000000),
  ];
}

void main() {
  group('rollingDiff', () {
    test('one digit of a percentage', () {
      expect(rollingDiff('34%', '35%'), [const RollCell(1, '4')]);
    });

    test('two digits when both changed, in reading order', () {
      expect(rollingDiff('19:59', '20:00'), [
        const RollCell(0, '1'),
        const RollCell(1, '9'),
        const RollCell(3, '5'),
        const RollCell(4, '9'),
      ]);
    });

    test('nothing when the text is the same', () {
      expect(rollingDiff('35%', '35%'), isEmpty);
    });

    test(
      'a number that grows takes the new digit without a character to leave',
      () {
        expect(rollingDiff('99%', '100%'), [
          const RollCell(0, null),
          const RollCell(1, '9'),
          const RollCell(2, '9'),
        ]);
      },
    );

    test('a number that shrinks rolls what is left and drops the rest', () {
      expect(rollingDiff('100°', '99°'), [
        const RollCell(0, '0'),
        const RollCell(1, '0'),
      ]);
    });

    test('empty on either side', () {
      expect(rollingDiff('', '5'), [const RollCell(0, null)]);
      expect(rollingDiff('5', ''), isEmpty);
      expect(rollingDiff('', ''), isEmpty);
    });
  });

  group('DashRollingText', () {
    testWidgets('is a plain Text until it changes', (tester) async {
      await pumpMotion(tester, const DashRollingText('34%'));

      expect(find.byType(CustomPaint).evaluate().where(_isRoll), isEmpty);
      expect(find.text('34%'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('rolls only the character that changed', (tester) async {
      await pumpMotion(tester, const DashRollingText('34%'));
      await pumpMotion(tester, const DashRollingText('35%'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('35%'), findsOneWidget);
      expect(hiddenChars(tester, '35%'), [false, true, false]);
      expect(tester.hasRunningAnimations, isTrue);
    });

    testWidgets('settles back to a plain Text with the new value', (
      tester,
    ) async {
      await pumpMotion(tester, const DashRollingText('34%'));
      await pumpMotion(tester, const DashRollingText('35%'));
      await tester.pumpAndSettle();

      expect(tester.widget<Text>(find.text('35%')).data, '35%');
      expect(find.byType(CustomPaint).evaluate().where(_isRoll), isEmpty);
    });

    testWidgets('says the current text and nothing else, mid-roll', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpMotion(tester, const DashRollingText('34%'));
      await pumpMotion(tester, const DashRollingText('35%'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.bySemanticsLabel('35%'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('34')), findsNothing);
      handle.dispose();
    });

    testWidgets('does not move when the system turns animations off', (
      tester,
    ) async {
      await pumpMotion(tester, const DashRollingText('34%'), reduced: true);
      await pumpMotion(tester, const DashRollingText('35%'), reduced: true);

      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.widget<Text>(find.text('35%')).data, '35%');
    });

    testWidgets('takes a change that lands in the middle of a roll', (
      tester,
    ) async {
      await pumpMotion(tester, const DashRollingText('34%'));
      await pumpMotion(tester, const DashRollingText('35%'));
      await tester.pump(const Duration(milliseconds: 100));
      await pumpMotion(tester, const DashRollingText('36%'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(hiddenChars(tester, '36%'), [false, true, false]);
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.text('36%')).data, '36%');
    });

    testWidgets('keeps its width through the roll', (tester) async {
      await pumpMotion(
        tester,
        const DashRollingText('34%', style: TextStyle(fontFamily: 'Roboto')),
      );
      final before = tester.getSize(find.byType(DashRollingText)).width;
      await pumpMotion(
        tester,
        const DashRollingText('35%', style: TextStyle(fontFamily: 'Roboto')),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.getSize(find.byType(DashRollingText)).width, before);
    });

    testWidgets('a clipped line still lays out inside a narrow slot', (
      tester,
    ) async {
      Widget narrow(String t) => SizedBox(
        width: 40,
        child: DashRollingText(t, overflow: TextOverflow.ellipsis),
      );
      await pumpMotion(tester, narrow('left 1h 49min'));
      await pumpMotion(tester, narrow('left 1h 48min'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
    });
  });

  group('DashRollingText on more than one line', () {
    Widget narrow(String text) =>
        SizedBox(width: 60, child: DashRollingText(text, maxLines: null));

    testWidgets('rolls a character that wrapped onto a later line', (
      tester,
    ) async {
      await pumpMotion(tester, narrow('aa bb cc dd'));
      expect(
        tester.getSize(find.byType(DashRollingText)).height,
        greaterThan(30),
      );
      await pumpMotion(tester, narrow('aa bb cc de'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);
      expect(hiddenChars(tester, 'aa bb cc de').last, isTrue);
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.text('aa bb cc de')).data, 'aa bb cc de');
    });

    testWidgets('one line is still the default and cuts what does not fit', (
      tester,
    ) async {
      Widget one(String t) => SizedBox(
        width: 60,
        child: DashRollingText(t, overflow: TextOverflow.clip),
      );
      await pumpMotion(tester, one('aa bb cc dd'));
      await pumpMotion(tester, one('aa bb cc de'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
    });
  });

  group('DashPill rolling', () {
    Widget pill(String label, {bool rolling = true}) => DashPill(
      label: label,
      accent: const Color(0xFFFFC65C),
      rolling: rolling,
    );

    testWidgets('a count that changes rolls only its changed digit', (
      tester,
    ) async {
      await pumpMotion(tester, pill('19'));
      await pumpMotion(tester, pill('20'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(hiddenChars(tester, '20'), [true, true]);
      await pumpMotion(tester, pill('21'));
      await tester.pumpAndSettle();
      await pumpMotion(tester, pill('22'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(hiddenChars(tester, '22'), [false, true]);
      await tester.pumpAndSettle();
    });

    testWidgets('without the flag it is the plain Text it always was', (
      tester,
    ) async {
      await pumpMotion(tester, pill('2', rolling: false));
      await pumpMotion(tester, pill('3', rolling: false));

      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.widget<Text>(find.text('3')).data, '3');
    });

    testWidgets('the label is still found and read once', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpMotion(tester, pill('7'));

      expect(find.text('7'), findsOneWidget);
      expect(find.bySemanticsLabel('7'), findsOneWidget);
      handle.dispose();
    });
  });

  group('DashProgressBar', () {
    double shown(WidgetTester tester) => tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
        .value!;

    testWidgets('shows its first value as it is', (tester) async {
      await pumpMotion(
        tester,
        const SizedBox(
          width: 200,
          child: DashProgressBar(value: 0.3, height: 8),
        ),
      );

      expect(shown(tester), 0.3);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('glides to a new value', (tester) async {
      Widget bar(double v) =>
          SizedBox(width: 200, child: DashProgressBar(value: v, height: 8));
      await pumpMotion(tester, bar(0.3));
      await pumpMotion(tester, bar(0.5));
      await tester.pump(const Duration(milliseconds: 150));

      expect(shown(tester), inExclusiveRange(0.3, 0.5));
      await tester.pumpAndSettle();
      expect(shown(tester), 0.5);
    });

    testWidgets('jumps when the system turns animations off', (tester) async {
      Widget bar(double v) =>
          SizedBox(width: 200, child: DashProgressBar(value: v, height: 8));
      await pumpMotion(tester, bar(0.3), reduced: true);
      await pumpMotion(tester, bar(0.5), reduced: true);

      expect(shown(tester), 0.5);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('tells a screen reader the value it is going to', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      Widget bar(double v) =>
          SizedBox(width: 200, child: DashProgressBar(value: v, height: 8));
      await pumpMotion(tester, bar(0.3));
      await pumpMotion(tester, bar(0.5));
      await tester.pump(const Duration(milliseconds: 150));

      expect(
        tester.getSemantics(find.byType(LinearProgressIndicator)).value,
        '50%',
      );
      await tester.pumpAndSettle();
      handle.dispose();
    });

    testWidgets('an indeterminate bar stays indeterminate', (tester) async {
      await pumpMotion(
        tester,
        const SizedBox(
          width: 200,
          child: DashProgressBar(value: null, height: 8),
        ),
      );

      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        isNull,
      );
    });
  });

  group('DashIconTile', () {
    Color fillOf(WidgetTester tester) {
      // The painted decoration, not the one the widget is heading for.
      final painted = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(AnimatedContainer),
          matching: find.byType(DecoratedBox),
        ),
      );
      return (painted.decoration as BoxDecoration).color!;
    }

    Widget tile(Color fill, Color ink) => DashIconTile(
      icon: Icons.print,
      size: 36,
      radius: 12,
      fill: fill,
      ink: ink,
    );

    testWidgets('moves between two colours instead of switching', (
      tester,
    ) async {
      const a = Color(0xFF00FF00);
      const b = Color(0xFFFF0000);
      await pumpMotion(tester, tile(a, a));
      await pumpMotion(tester, tile(b, b));
      await tester.pump(const Duration(milliseconds: 150));

      expect(fillOf(tester), isNot(a));
      expect(fillOf(tester), isNot(b));
      await tester.pumpAndSettle();
      expect(fillOf(tester), b);
      expect(tester.widget<Icon>(find.byType(Icon)).color, b);
    });

    testWidgets('switches at once when the system turns animations off', (
      tester,
    ) async {
      const a = Color(0xFF00FF00);
      const b = Color(0xFFFF0000);
      await pumpMotion(tester, tile(a, a), reduced: true);
      await pumpMotion(tester, tile(b, b), reduced: true);
      await tester.pump();

      expect(fillOf(tester), b);
      expect(tester.widget<Icon>(find.byType(Icon)).color, b);
    });
  });

  group('DashRiseIn', () {
    double opacityOf(WidgetTester tester) {
      final opacity = find.descendant(
        of: find.byType(DashRiseIn),
        matching: find.byType(Opacity),
      );
      return opacity.evaluate().isEmpty
          ? 1
          : tester.widget<Opacity>(opacity).opacity;
    }

    const child = SizedBox(width: 50, height: 20, child: Text('card'));

    testWidgets('fades in once and then leaves nothing around the child', (
      tester,
    ) async {
      await pumpMotion(tester, const DashRiseIn(child: child));
      expect(opacityOf(tester), 0);
      await tester.pump(const Duration(milliseconds: 250));
      expect(opacityOf(tester), inExclusiveRange(0, 1));
      await tester.pumpAndSettle();

      expect(find.byType(Opacity), findsNothing);
      expect(find.text('card'), findsOneWidget);
    });

    testWidgets('waits out its delay, so a list arrives one after another', (
      tester,
    ) async {
      await pumpMotion(
        tester,
        const DashRiseIn(delay: Duration(milliseconds: 200), child: child),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(opacityOf(tester), 0);
      await tester.pumpAndSettle();
      expect(find.byType(Opacity), findsNothing);
    });

    testWidgets('play false shows the child as it is', (tester) async {
      await pumpMotion(tester, const DashRiseIn(play: false, child: child));

      expect(find.byType(Opacity), findsNothing);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('shows the child at once when animations are off', (
      tester,
    ) async {
      await pumpMotion(tester, const DashRiseIn(child: child), reduced: true);

      expect(find.byType(Opacity), findsNothing);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('does not play again when its parent rebuilds', (tester) async {
      await pumpMotion(tester, const DashRiseIn(child: child));
      await tester.pumpAndSettle();
      await pumpMotion(tester, const DashRiseIn(child: child));

      expect(find.byType(Opacity), findsNothing);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('plays again when replay changes, and only then', (
      tester,
    ) async {
      await pumpMotion(tester, const DashRiseIn(replay: 0, child: child));
      await tester.pumpAndSettle();

      await pumpMotion(tester, const DashRiseIn(replay: 0, child: child));
      expect(find.byType(Opacity), findsNothing, reason: 'same token');

      await pumpMotion(tester, const DashRiseIn(replay: 1, child: child));
      await tester.pump(const Duration(milliseconds: 100));
      expect(opacityOf(tester), inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(find.byType(Opacity), findsNothing);
    });

    testWidgets('a new replay token does nothing while play is false', (
      tester,
    ) async {
      await pumpMotion(
        tester,
        const DashRiseIn(play: false, replay: 0, child: child),
      );
      await pumpMotion(
        tester,
        const DashRiseIn(play: false, replay: 1, child: child),
      );

      expect(find.byType(Opacity), findsNothing);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('a new replay token does nothing where animations are off', (
      tester,
    ) async {
      await pumpMotion(
        tester,
        const DashRiseIn(replay: 0, child: child),
        reduced: true,
      );
      await pumpMotion(
        tester,
        const DashRiseIn(replay: 1, child: child),
        reduced: true,
      );

      expect(find.byType(Opacity), findsNothing);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('a replay keeps the child\'s state', (tester) async {
      await pumpMotion(tester, const DashRiseIn(replay: 0, child: _Counter()));
      await tester.pumpAndSettle();
      tester.state<_CounterState>(find.byType(_Counter)).bump();

      await pumpMotion(tester, const DashRiseIn(replay: 1, child: _Counter()));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      expect(
        tester.state<_CounterState>(find.byType(_Counter)).count,
        1,
        reason: 'the rise is not a new widget',
      );
    });

    testWidgets('keeps the child\'s state when the rise ends', (tester) async {
      // The wrapper around the child goes away at the end of the rise; without
      // a key of its own the child would be built again, taking a swipe, a
      // focus or a running animation inside it down with it.
      await pumpMotion(tester, const DashRiseIn(child: _Counter()));
      await tester.pump(const Duration(milliseconds: 100));
      // Still mid-rise: the wrapper is there, so ending it is a real change.
      expect(find.byType(Opacity), findsOneWidget);
      final before = tester.state<_CounterState>(find.byType(_Counter));
      before.bump();

      await tester.pumpAndSettle();

      expect(find.byType(Opacity), findsNothing);
      expect(tester.state<_CounterState>(find.byType(_Counter)), same(before));
      expect(find.text('count 1'), findsOneWidget);
    });
  });

  test('DashMotion.of is zero only where the system asks for it', () {
    expect(DashMotion.value, greaterThan(Duration.zero));
    expect(DashMotion.stagger * 6, lessThan(DashMotion.enter * 2));
  });
}

bool _isRoll(Element e) =>
    (e.widget as CustomPaint).foregroundPainter.runtimeType.toString() ==
    '_RollPainter';

/// A child with state of its own, to tell a rebuilt subtree from the same one.
class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int count = 0;

  void bump() => setState(() => count++);

  @override
  Widget build(BuildContext context) => Text('count $count');
}
