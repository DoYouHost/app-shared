import 'package:dash_kit/dash_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// [WordFlow] in a box at most 100 dp wide, with words of fixed size, spacing 10 and run
/// spacing 4: where each word goes for a given reveal.
void main() {
  const spacing = 10.0;
  const runSpacing = 4.0;
  const height = 20.0;

  Widget flow(List<double> widths, {List<double>? reveals, double box = 100}) =>
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: box),
            child: WordFlow(
              spacing: spacing,
              runSpacing: runSpacing,
              reveals: [
                for (final (i, _) in widths.indexed)
                  if (reveals == null || i < reveals.length)
                    AlwaysStoppedAnimation(reveals?[i] ?? 1),
              ],
              children: [
                for (final (i, w) in widths.indexed)
                  SizedBox(key: ValueKey(i), width: w, height: height),
              ],
            ),
          ),
        ),
      );

  Offset at(WidgetTester tester, int i) =>
      tester.getTopLeft(find.byKey(ValueKey(i))) -
      tester.getTopLeft(find.byType(WordFlow));

  Size size(WidgetTester tester) => tester.getSize(find.byType(WordFlow));

  testWidgets('words on one line are one spacing apart', (tester) async {
    await tester.pumpWidget(flow([40, 30]));

    expect(at(tester, 0), Offset.zero);
    expect(at(tester, 1), const Offset(40 + spacing, 0));
    expect(size(tester), const Size(40 + spacing + 30, height));
  });

  testWidgets('a word that fills the line to its last dp stays on it', (
    tester,
  ) async {
    await tester.pumpWidget(flow([45, 45]));

    expect(at(tester, 1), const Offset(45 + spacing, 0));
    expect(size(tester).height, height);
  });

  testWidgets('a word one dp too wide goes to the next line', (tester) async {
    await tester.pumpWidget(flow([46, 45]));

    expect(at(tester, 1), const Offset(0, height + runSpacing));
    expect(size(tester).height, 2 * height + runSpacing);
  });

  testWidgets('no words is no size', (tester) async {
    await tester.pumpWidget(flow([]));

    expect(size(tester), Size.zero);
  });

  testWidgets('a word at 0 is not there: no gap, no line', (tester) async {
    await tester.pumpWidget(flow([40, 30, 20], reveals: [1, 0, 1]));

    expect(at(tester, 2), const Offset(40 + spacing, 0));
    expect(size(tester), const Size(40 + spacing + 20, height));
  });

  testWidgets('every word at 0 is no size', (tester) async {
    await tester.pumpWidget(flow([40, 30], reveals: [0, 0]));

    expect(size(tester), Size.zero);
  });

  testWidgets('a half-revealed word takes half its room and half its gap', (
    tester,
  ) async {
    await tester.pumpWidget(flow([30, 30, 20], reveals: [1, 0.5, 1]));

    expect(at(tester, 1).dx, 30 + spacing * 0.5);
    expect(at(tester, 2).dx, 30 + spacing * 0.5 + 30 * 0.5 + spacing);
  });

  testWidgets('a word that will not fit starts on its own line while it is '
      'still narrow', (tester) async {
    // 60 + 10 + 45 is more than 100: the second word belongs on line two, from
    // its first frame, whatever its reveal.
    await tester.pumpWidget(flow([60, 45], reveals: [1, 0.1]));

    expect(at(tester, 1).dx, 0);
    expect(at(tester, 1).dy, height + runSpacing * 0.1);
    expect(size(tester).height, closeTo(height + runSpacing * 0.1 + 2, 1e-9));
  });

  testWidgets('a line of one half-revealed word is half a line tall', (
    tester,
  ) async {
    await tester.pumpWidget(flow([60, 45], reveals: [1, 0.5]));

    expect(size(tester).height, height + runSpacing * 0.5 + height * 0.5);
  });

  testWidgets('a child with no reveal of its own is fully there', (
    tester,
  ) async {
    await tester.pumpWidget(flow([30, 30, 20], reveals: [1, 1]));

    expect(at(tester, 2).dx, 30 + spacing + 30 + spacing);
  });

  testWidgets('new reveals lay the words out again', (tester) async {
    await tester.pumpWidget(flow([40, 30], reveals: [1, 0]));
    expect(size(tester).width, 40);

    await tester.pumpWidget(flow([40, 30], reveals: [1, 1]));

    expect(size(tester).width, 40 + spacing + 30);
  });

  testWidgets('the gap after a leaving first word goes with it, so the next '
      'word does not jump when the first is gone', (tester) async {
    await tester.pumpWidget(flow([30, 30], reveals: [0.001, 1]));
    final almost = at(tester, 1).dx;

    await tester.pumpWidget(flow([30, 30], reveals: [0, 1]));

    expect(at(tester, 1).dx, 0);
    expect(almost, lessThan(0.1), reason: 'next to nothing was there');
  });

  testWidgets('the same when several words before it are leaving', (
    tester,
  ) async {
    await tester.pumpWidget(flow([20, 20, 20], reveals: [0.001, 0.001, 1]));

    expect(at(tester, 2).dx, lessThan(0.2));
  });

  testWidgets('a word that is leaving in the middle keeps the gap between its '
      'neighbours until it is gone', (tester) async {
    await tester.pumpWidget(flow([20, 20, 20], reveals: [1, 0.001, 1]));
    final almost = at(tester, 2).dx;

    await tester.pumpWidget(flow([20, 20, 20], reveals: [1, 0, 1]));

    expect(at(tester, 2).dx, 20 + spacing);
    expect((almost - at(tester, 2).dx).abs(), lessThan(0.1));
  });

  testWidgets('the run spacing above a line goes with a leaving line above', (
    tester,
  ) async {
    await tester.pumpWidget(flow([60, 45], reveals: [0.001, 1]));
    final almost = at(tester, 1).dy;

    await tester.pumpWidget(flow([60, 45], reveals: [0, 1]));

    expect(at(tester, 1).dy, 0);
    expect(almost, lessThan(0.1));
  });

  testWidgets('a word that is not there is not tapped, and takes no tap '
      'from the one at the same place', (tester) async {
    final taps = <int>[];
    Widget tappable(int i) => GestureDetector(
      key: ValueKey(i),
      behavior: HitTestBehavior.opaque,
      onTap: () => taps.add(i),
      child: const SizedBox(width: 40, height: height),
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: WordFlow(
            spacing: spacing,
            runSpacing: runSpacing,
            reveals: const [
              AlwaysStoppedAnimation(1),
              AlwaysStoppedAnimation(0),
            ],
            children: [tappable(0), tappable(1)],
          ),
        ),
      ),
    );

    await tester.tapAt(
      tester.getTopLeft(find.byType(WordFlow)) + const Offset(5, 5),
    );

    expect(taps, [0]);
  });

  testWidgets('a line that is part-way takes taps only where it is painted', (
    tester,
  ) async {
    final taps = <int>[];
    Widget tappable(int i, double width) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => taps.add(i),
      child: SizedBox(width: width, height: height),
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 100),
            child: WordFlow(
              spacing: spacing,
              runSpacing: runSpacing,
              reveals: const [
                AlwaysStoppedAnimation(0.5),
                AlwaysStoppedAnimation(1),
              ],
              children: [tappable(0, 60), tappable(1, 45)],
            ),
          ),
        ),
      ),
    );
    final origin = tester.getTopLeft(find.byType(WordFlow));

    // The line is 10 dp tall: the word's lower half is not painted, and the
    // second line starts at 12.
    await tester.tapAt(origin + const Offset(10, 11));
    expect(taps, isEmpty, reason: 'in the gap between the lines');

    await tester.tapAt(origin + const Offset(10, 5));
    expect(taps, [0]);
  });

  testWidgets('a word that is not there is not painted', (tester) async {
    final painted = <int>[];
    Widget painter(int i) => CustomPaint(
      size: const Size(40, height),
      painter: _Probe(() => painted.add(i)),
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: WordFlow(
            spacing: spacing,
            runSpacing: runSpacing,
            reveals: const [
              AlwaysStoppedAnimation(1),
              AlwaysStoppedAnimation(0),
            ],
            children: [painter(0), painter(1)],
          ),
        ),
      ),
    );

    expect(painted.toSet(), {0});
  });

  testWidgets('a word part-way is clipped to the room the line takes, one '
      'that is whole is not', (tester) async {
    RenderObject box() => tester.renderObject(find.byType(WordFlow));

    await tester.pumpWidget(flow([60, 45], reveals: [1, 0.5]));
    expect(box(), paints..clipRect());

    await tester.pumpWidget(flow([60, 45], reveals: [1, 1]));
    expect(box(), isNot(paints..clipRect()));
  });

  testWidgets('the baseline is the one of the words that are there', (
    tester,
  ) async {
    // A big word beside it, aligned by baseline: where the small word ends up
    // says which baseline the flow gave.
    Widget beside(Widget second) => Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            const Text('big', style: TextStyle(fontSize: 40)),
            second,
          ],
        ),
      ),
    );
    const key = ValueKey('word');
    const plain = Text('bb', key: key, style: TextStyle(fontSize: 20));
    await tester.pumpWidget(beside(plain));
    final expected = tester.getTopLeft(find.byKey(key)).dy;

    await tester.pumpWidget(
      beside(
        const WordFlow(
          spacing: spacing,
          runSpacing: runSpacing,
          reveals: [AlwaysStoppedAnimation(0), AlwaysStoppedAnimation(1)],
          children: [
            // Not there, and smaller: its baseline would win if it counted.
            Text('aa', style: TextStyle(fontSize: 10)),
            plain,
          ],
        ),
      ),
    );

    expect(tester.getTopLeft(find.byKey(key)).dy, expected);
  });

  testWidgets('asked for its intrinsic size it is as wide as one line and as '
      'tall as its lines', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: IntrinsicWidth(
            child: WordFlow(
              spacing: spacing,
              runSpacing: runSpacing,
              reveals: const [
                AlwaysStoppedAnimation(1),
                AlwaysStoppedAnimation(1),
              ],
              children: const [
                SizedBox(width: 30, height: height),
                SizedBox(width: 30, height: height),
              ],
            ),
          ),
        ),
      ),
    );
    expect(size(tester).width, 30 + spacing + 30);

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: IntrinsicHeight(
            child: Row(
              children: [
                SizedBox(
                  width: 50,
                  child: WordFlow(
                    spacing: spacing,
                    runSpacing: runSpacing,
                    reveals: const [
                      AlwaysStoppedAnimation(1),
                      AlwaysStoppedAnimation(1),
                    ],
                    children: const [
                      SizedBox(width: 30, height: height),
                      SizedBox(width: 30, height: height),
                    ],
                  ),
                ),
                const SizedBox(width: 5),
              ],
            ),
          ),
        ),
      ),
    );
    expect(size(tester).height, 2 * height + runSpacing);
  });

  testWidgets('a list of reveals changed in place is still noticed', (
    tester,
  ) async {
    final reveals = <Animation<double>>[kAlwaysCompleteAnimation];
    final spy = _Spy();
    Widget flowOf(List<Widget> children) => Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 100),
          child: WordFlow(
            spacing: spacing,
            runSpacing: runSpacing,
            reveals: reveals,
            children: children,
          ),
        ),
      ),
    );
    await tester.pumpWidget(
      flowOf(const [SizedBox(width: 40, height: height)]),
    );

    reveals.add(spy);
    await tester.pumpWidget(
      flowOf(const [
        SizedBox(width: 40, height: height),
        SizedBox(width: 30, height: height),
      ]),
    );

    expect(spy.listeners, 1, reason: 'listened to though the list is the same');
    spy.set(1);
    await tester.pump();
    expect(size(tester).width, 40 + spacing + 30);

    // And again: the list the flow holds is its own, not the caller's.
    final other = _Spy();
    reveals[1] = other;
    await tester.pumpWidget(
      flowOf(const [
        SizedBox(width: 40, height: height),
        SizedBox(width: 20, height: height),
      ]),
    );
    expect(spy.listeners, 0);
    expect(other.listeners, 1);
  });

  testWidgets('the smallest width a word flow needs is never above the width '
      'it wants', (tester) async {
    await tester.pumpWidget(flow([100], reveals: [0.2]));
    final box = tester.renderObject<RenderBox>(find.byType(WordFlow));

    expect(
      box.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(box.getMaxIntrinsicWidth(double.infinity)),
    );
  });

  testWidgets('a word that is not there is out of semantics', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: WordFlow(
            spacing: spacing,
            runSpacing: runSpacing,
            reveals: const [
              AlwaysStoppedAnimation(1),
              AlwaysStoppedAnimation(0),
            ],
            children: const [Text('here'), Text('gone')],
          ),
        ),
      ),
    );

    expect(find.bySemanticsLabel('here'), findsOneWidget);
    expect(find.bySemanticsLabel('gone'), findsNothing);
    handle.dispose();
  });

  testWidgets('a word after an empty first word still wraps by its width', (
    tester,
  ) async {
    await tester.pumpWidget(flow([0, 95]));

    expect(at(tester, 1), const Offset(0, height + runSpacing));
  });

  testWidgets('a line that is part-way does not paint over the one below', (
    tester,
  ) async {
    RenderObject box() => tester.renderObject(find.byType(WordFlow));

    await tester.pumpWidget(flow([60, 45], reveals: [0.5, 1]));

    expect(box(), paints..clipRect(rect: const Rect.fromLTWH(0, 0, 60, 10)));
  });

  testWidgets('another set of reveals is listened to, the old one let go', (
    tester,
  ) async {
    final first = _Spy();
    final second = _Spy();
    Widget flowOf(_Spy spy) => Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 100),
          child: WordFlow(
            spacing: spacing,
            runSpacing: runSpacing,
            reveals: [kAlwaysCompleteAnimation, spy],
            children: const [
              SizedBox(width: 40, height: height),
              SizedBox(width: 30, height: height),
            ],
          ),
        ),
      ),
    );
    await tester.pumpWidget(flowOf(first));
    expect(first.listeners, 1);

    await tester.pumpWidget(flowOf(second));

    expect(first.listeners, 0);
    expect(second.listeners, 1);
    second.set(1);
    await tester.pump();
    expect(size(tester).width, 40 + spacing + 30);
  });

  testWidgets('a reveal that moves lays the words out again, and a removed '
      'flow stops listening', (tester) async {
    final reveal = _Spy();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 100),
            child: WordFlow(
              spacing: spacing,
              runSpacing: runSpacing,
              reveals: [kAlwaysCompleteAnimation, reveal],
              children: const [
                SizedBox(width: 40, height: height),
                SizedBox(width: 30, height: height),
              ],
            ),
          ),
        ),
      ),
    );
    expect(size(tester).width, 40);
    expect(reveal.listeners, 1);

    reveal.set(1);
    await tester.pump();
    expect(size(tester).width, 40 + spacing + 30);

    await tester.pumpWidget(const SizedBox());
    expect(reveal.listeners, 0);
  });
}

/// An animation that counts who listens to it.
class _Spy extends Animation<double> {
  final _listeners = <VoidCallback>[];
  double _value = 0;

  int get listeners => _listeners.length;

  void set(double value) {
    _value = value;
    for (final l in List.of(_listeners)) {
      l();
    }
  }

  @override
  double get value => _value;

  @override
  AnimationStatus get status => AnimationStatus.forward;

  @override
  void addListener(VoidCallback listener) => _listeners.add(listener);

  @override
  void removeListener(VoidCallback listener) => _listeners.remove(listener);

  @override
  void addStatusListener(AnimationStatusListener listener) {}

  @override
  void removeStatusListener(AnimationStatusListener listener) {}
}

/// A painter that says it was asked to paint.
class _Probe extends CustomPainter {
  _Probe(this.onPaint);

  final VoidCallback onPaint;

  @override
  void paint(Canvas canvas, Size size) => onPaint();

  @override
  bool shouldRepaint(_Probe old) => true;
}
