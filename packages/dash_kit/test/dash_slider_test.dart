import 'package:flutter/semantics.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// The slider the controls share: a new settled value glides, a finger on the
/// thumb is followed at once, and none of it where animations are off.
class _Host extends StatefulWidget {
  const _Host({
    super.key,
    required this.initial,
    this.locked = false,
    this.ceiling = 100,
    this.follow = true,
    this.rebuildOnEnd = false,
    this.commitOnEnd = false,
  });

  final double initial;
  final bool locked;

  /// Whether the owner takes what the finger reports; one that does not never
  /// rebuilds the slider for it.
  final bool follow;

  /// The owner rebuilds when the finger lifts (a draft cleared, a flag lowered),
  /// whether or not the value moved.
  final bool rebuildOnEnd;

  /// The owner takes the value only when the finger lifts, as a fan card does
  /// with what it sends.
  final bool commitOnEnd;

  /// The most the owner accepts, as a mix that keeps a share for every part.
  final double ceiling;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late double value = widget.initial;
  late bool locked = widget.locked;
  final started = <double>[];
  final dragged = <double>[];
  final dropped = <double>[];

  void set(double next) => setState(() => value = next);

  void lock() => setState(() => locked = true);

  /// A rebuild for a reason of the owner's own, with the same value.
  void rebuild() => setState(() {});

  @override
  Widget build(BuildContext context) => DashSlider(
    value: value,
    max: 100,
    divisions: 20,
    onChangeStart: locked ? null : started.add,
    onChanged: locked
        ? null
        : (v) {
            dragged.add(v);
            if (widget.follow) {
              setState(() => value = v > widget.ceiling ? widget.ceiling : v);
            }
          },
    onChangeEnd: locked
        ? null
        : (v) {
            dropped.add(v);
            if (widget.commitOnEnd) setState(() => value = v);
            if (widget.rebuildOnEnd) setState(() {});
          },
  );
}

/// A Slider with divisions builds an overlay for its value indicator, so the
/// tests run under an app.
Widget _app({required Widget child, bool reduced = false}) => MaterialApp(
  builder: (context, home) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
    child: home!,
  ),
  home: Scaffold(
    body: Center(child: SizedBox(width: 300, child: child)),
  ),
);

/// What a screen reader gets for the slider: the value of the semantics node
/// that can be increased.
String _spoken(WidgetTester tester) =>
    find.semantics.byAction(SemanticsAction.increase).evaluate().single.value;

void main() {
  final key = GlobalKey<_HostState>();

  Future<void> pump(
    WidgetTester tester, {
    double initial = 20,
    bool reduced = false,
    bool locked = false,
    double ceiling = 100,
    bool follow = true,
    bool rebuildOnEnd = false,
    bool commitOnEnd = false,
  }) => tester.pumpWidget(
    _app(
      reduced: reduced,
      child: _Host(
        key: key,
        initial: initial,
        locked: locked,
        ceiling: ceiling,
        follow: follow,
        rebuildOnEnd: rebuildOnEnd,
        commitOnEnd: commitOnEnd,
      ),
    ),
  );

  double shown(WidgetTester tester) =>
      tester.widget<Slider>(find.byType(Slider)).value;

  testWidgets('shows its first value as it is', (tester) async {
    await pump(tester, initial: 60);
    expect(shown(tester), 60);
  });

  testWidgets('glides to a new settled value and stops on it', (tester) async {
    await pump(tester, initial: 20);

    key.currentState!.set(80);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final mid = shown(tester);
    expect(mid, greaterThan(20));
    expect(mid, lessThan(80));

    await tester.pumpAndSettle();
    expect(shown(tester), 80);
  });

  testWidgets('follows a finger at once, with no glide behind it', (
    tester,
  ) async {
    await pump(tester, initial: 20);
    final box = tester.getRect(find.byType(Slider));

    final gesture = await tester.startGesture(
      Offset(box.left + 24 + (box.width - 48) * 0.2, box.center.dy),
    );
    await gesture.moveTo(
      Offset(box.left + 24 + (box.width - 48) * 0.7, box.center.dy),
    );
    await tester.pump(const Duration(milliseconds: 16));

    final host = key.currentState!;
    expect(host.dragged, isNotEmpty);
    // The slider stands where the finger put it, a frame later.
    expect(shown(tester), closeTo(host.dragged.last, 0.001));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(host.dropped, hasLength(1));
  });

  testWidgets('stays where it was dropped when the caller agrees', (
    tester,
  ) async {
    await pump(tester, initial: 20);
    final box = tester.getRect(find.byType(Slider));
    final gesture = await tester.startGesture(
      Offset(box.left + 24 + (box.width - 48) * 0.2, box.center.dy),
    );
    await gesture.moveTo(
      Offset(box.left + 24 + (box.width - 48) * 0.7, box.center.dy),
    );
    await tester.pump();
    final host = key.currentState!;
    final at = host.dragged.last;

    await gesture.up();
    host.set(at);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(shown(tester), closeTo(at, 0.001), reason: 'no trip back and forth');
  });

  testWidgets('jumps where animations are off', (tester) async {
    await pump(tester, initial: 20, reduced: true);

    key.currentState!.set(80);
    await tester.pump();
    await tester.pump();

    expect(shown(tester), 80);
  });

  testWidgets('a locked slider is a reading that still glides', (tester) async {
    await pump(tester, initial: 20, locked: true);
    expect(tester.widget<Slider>(find.byType(Slider)).onChanged, isNull);

    key.currentState!.set(80);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(shown(tester), inExclusiveRange(20, 80));
  });

  testWidgets(
    'tells a reader the value it is going to, not the ones it passes',
    (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, initial: 20);

      key.currentState!.set(80);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      expect(_spoken(tester), '80%');
      handle.dispose();
    },
  );

  testWidgets('uses the caller\'s words for a value when it has some', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        child: DashSlider(
          value: 40,
          max: 100,
          onChanged: (_) {},
          semanticFormatterCallback: (v) => '${v.round()} per cent',
        ),
      ),
    );

    expect(_spoken(tester), '40 per cent');
    handle.dispose();
  });

  testWidgets('passes its colour on to the slider', (tester) async {
    await tester.pumpWidget(
      _app(
        child: DashSlider(
          value: 40,
          max: 100,
          activeColor: const Color(0xFF123456),
          onChanged: (_) {},
        ),
      ),
    );

    expect(
      tester.widget<Slider>(find.byType(Slider)).activeColor,
      const Color(0xFF123456),
    );
  });

  testWidgets('stays where the owner keeps it when it refuses the finger', (
    tester,
  ) async {
    await pump(tester, initial: 20, ceiling: 60);
    final box = tester.getRect(find.byType(Slider));

    final gesture = await tester.startGesture(
      Offset(box.left + 24 + (box.width - 48) * 0.2, box.center.dy),
    );
    await gesture.moveTo(
      Offset(box.left + 24 + (box.width - 48) * 0.9, box.center.dy),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(
      key.currentState!.dragged.last,
      greaterThan(60),
      reason: 'the finger',
    );
    expect(
      shown(tester),
      60,
      reason: 'the thumb is the owner\'s, not the finger\'s',
    );
    await gesture.up();
    await tester.pumpAndSettle();
    expect(shown(tester), 60);
  });

  testWidgets('glides again after it was locked under a finger', (
    tester,
  ) async {
    await pump(tester, initial: 20);
    final box = tester.getRect(find.byType(Slider));
    final gesture = await tester.startGesture(
      Offset(box.left + 24 + (box.width - 48) * 0.2, box.center.dy),
    );
    await gesture.moveBy(const Offset(10, 0));
    await tester.pump();

    // The owner locks the slider before the finger lifts: nobody hears it leave.
    key.currentState!.lock();
    await tester.pump();
    await gesture.up();
    await tester.pump();

    final from = shown(tester);
    key.currentState!.set(90);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(
      shown(tester),
      inExclusiveRange(from, 90),
      reason: 'a glide, not a jump',
    );
  });

  testWidgets('a range of no width neither throws nor divides by zero', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        child: DashSlider(
          value: 5,
          min: 5,
          max: 5,
          divisions: 4,
          onChanged: (_) {},
        ),
      ),
    );

    await tester.pump();

    expect(tester.takeException(), isNull);
    handle.dispose();
  });

  testWidgets('keeps the thumb inside a range that shrinks under it', (
    tester,
  ) async {
    Widget slider(double max) => _app(
      child: DashSlider(value: max, max: max, onChanged: (_) {}),
    );
    await tester.pumpWidget(slider(65));
    expect(shown(tester), 65);

    // A ceiling of 60 arrives: the thumb was at 65, outside it.
    await tester.pumpWidget(slider(60));
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.takeException(), isNull);
    expect(shown(tester), lessThanOrEqualTo(60));
    await tester.pumpAndSettle();
    expect(shown(tester), 60);
  });

  testWidgets('does not stand on the ceiling when the range shrinks under it', (
    tester,
  ) async {
    Widget slider(double max, double value) => _app(
      child: DashSlider(value: value, max: max, onChanged: (_) {}),
    );
    await tester.pumpWidget(slider(300, 250));
    expect(shown(tester), 250);

    // The ceiling falls to 100 and the value with it: a new range is not a
    // value moving, so the thumb is at the value at once, not frozen on 100
    // while an unseen glide from 250 runs out.
    await tester.pumpWidget(slider(100, 80));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(shown(tester), 80);
  });

  testWidgets('a finger on a gliding thumb holds it, and lifting sends it on', (
    tester,
  ) async {
    // An owner that does not rebuild the slider for what the finger reports.
    await pump(tester, initial: 20, follow: false);
    key.currentState!.set(80);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final mid = shown(tester);
    expect(mid, inExclusiveRange(20, 80));

    final box = tester.getRect(find.byType(Slider));
    double xOf(double v) => box.left + 24 + (box.width - 48) * v / 100;
    final gesture = await tester.startGesture(Offset(xOf(mid), box.center.dy));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Under the finger, not teleported to where the glide was going.
    expect(shown(tester), closeTo(mid, 1.5));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(shown(tester), 80, reason: 'on to the value once the finger lifts');
  });

  testWidgets('a drop in the frame of the last move lands where it dropped', (
    tester,
  ) async {
    await pump(tester, initial: 20);
    final box = tester.getRect(find.byType(Slider));
    double xOf(double v) => box.left + 24 + (box.width - 48) * v / 100;

    // Move and lift with no frame between, as a flick does.
    final gesture = await tester.startGesture(Offset(xOf(20), box.center.dy));
    await tester.pump();
    await gesture.moveTo(Offset(xOf(75), box.center.dy));
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    final host = key.currentState!;
    expect(
      shown(tester),
      closeTo(host.value, 0.001),
      reason: 'no trailing glide',
    );
  });

  testWidgets('a step by a reader in the middle of a glide does not leap', (
    tester,
  ) async {
    await pump(tester, initial: 20);
    key.currentState!.set(80);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final mid = shown(tester);

    final handle = tester.ensureSemantics();
    tester.semantics.performAction(
      find.semantics.byAction(SemanticsAction.increase),
      SemanticsAction.increase,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    handle.dispose();

    // The step is taken from the thumb, so it ends near it: not at 80, where the
    // glide was going, and not travelling back from there.
    final host = key.currentState!;
    expect(shown(tester), closeTo(host.value, 0.001));
    expect(host.value, inExclusiveRange(mid, 80));
  });

  testWidgets('ends a glide that is running when animations are turned off', (
    tester,
  ) async {
    await pump(tester, initial: 20);
    key.currentState!.set(80);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(shown(tester), inExclusiveRange(20, 80));

    await tester.pumpWidget(
      _app(reduced: true, child: _Host(key: key, initial: 20)),
    );
    await tester.pump();

    expect(shown(tester), 80);
  });

  testWidgets('tells a reader the value, at the middle of a division too', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        child: DashSlider(
          value: 14.5,
          min: 1,
          max: 99,
          divisions: 98,
          onChanged: (_) {},
          semanticFormatterCallback: (v) => v.toStringAsFixed(1),
        ),
      ),
    );

    // The slider rounds 14.5 to its division 14; the value it leads to is 14.5.
    expect(_spoken(tester), '14.5');
    handle.dispose();
  });

  Future<(TestGesture, double)> holdGlidingThumb(
    WidgetTester tester, {
    bool follow = false,
    bool rebuildOnEnd = false,
  }) async {
    await pump(tester, initial: 20, follow: follow, rebuildOnEnd: rebuildOnEnd);
    key.currentState!.set(80);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final mid = shown(tester);
    final box = tester.getRect(find.byType(Slider));
    final gesture = await tester.startGesture(
      Offset(box.left + 24 + (box.width - 48) * mid / 100, box.center.dy),
    );
    await tester.pump();
    return (gesture, mid);
  }

  testWidgets('a thumb caught on its way stays with the finger, not with the '
      'value it was going to', (tester) async {
    // The owner takes what the finger reports, as a fan card does.
    final (gesture, mid) = await holdGlidingThumb(tester, follow: true);

    // The owner rebuilds for its own reasons (a poll), the value unchanged.
    key.currentState!.rebuild();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // At the division the finger is on, a step or so from where it was caught.
    expect(shown(tester), closeTo(mid, 5.001));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(shown(tester), closeTo(mid, 5.001), reason: 'it was dropped there');
  });

  testWidgets('a drop is where it lifted, though the owner rebuilds as it '
      'lifts', (tester) async {
    final (gesture, mid) = await holdGlidingThumb(
      tester,
      follow: true,
      rebuildOnEnd: true,
    );

    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(shown(tester), closeTo(mid, 5.001));
  });

  testWidgets('what the finger reported to an owner that ignored it does not '
      'make the next value jump', (tester) async {
    final (gesture, _) = await holdGlidingThumb(tester);
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(shown(tester), 80, reason: 'back on the owner\'s value');
    expect(
      key.currentState!.dragged,
      isNotEmpty,
      reason: 'the finger did report',
    );

    // A later value is glided to, not snapped to by a report nobody consumed.
    key.currentState!.set(30);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(shown(tester), inExclusiveRange(30, 80));
  });

  testWidgets(
    'a held thumb that has reported nothing stays through a rebuild',
    (tester) async {
      await pump(tester, initial: 20, follow: false);
      key.currentState!.set(80);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      final mid = shown(tester);

      // A finger lands exactly on the thumb: the slider reports a start and, as
      // the value it would report is the one it has, nothing more.
      tester.widget<Slider>(find.byType(Slider)).onChangeStart!(mid);
      await tester.pump();
      key.currentState!.rebuild();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(shown(tester), closeTo(mid, 0.001));
      tester.widget<Slider>(find.byType(Slider)).onChangeEnd!(mid);
      await tester.pumpAndSettle();
      expect(shown(tester), 80, reason: 'and on to the value once it lifts');
    },
  );

  testWidgets('a held thumb stays under the finger when the owner took none '
      'of what it reported, whatever else rebuilds it', (tester) async {
    final (gesture, mid) = await holdGlidingThumb(tester);
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump();

    // The owner rebuilds for a reason of its own, a frame later than the report.
    key.currentState!.rebuild();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(shown(tester), closeTo(mid, 5.001));
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('lifted after a report the owner ignored, the thumb glides on to '
      'the value though the owner rebuilds as it lifts', (tester) async {
    final (gesture, mid) = await holdGlidingThumb(tester, rebuildOnEnd: true);
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(shown(tester), inExclusiveRange(mid, 80));
    await tester.pumpAndSettle();
    expect(shown(tester), 80);
  });

  testWidgets('a thumb caught inside its division and sent where it was does '
      'not set off for the old value first', (tester) async {
    await pump(tester, initial: 20, commitOnEnd: true);
    key.currentState!.set(80);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final mid = shown(tester);

    // A finger on the thumb reports a start and, with no division crossed,
    // nothing more; the owner takes what it lifts with on the end.
    final slider = tester.widget<Slider>(find.byType(Slider));
    slider.onChangeStart!(mid);
    await tester.pump();
    slider.onChangeEnd!(mid);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(shown(tester), closeTo(mid, 0.001), reason: 'frame $i');
    }
    await tester.pumpAndSettle();
    expect(shown(tester), closeTo(mid, 0.001));
  });

  testWidgets('tells the owner where a gliding thumb was taken, not where it '
      'was going', (tester) async {
    final (gesture, mid) = await holdGlidingThumb(tester, follow: true);

    expect(key.currentState!.started, hasLength(1));
    expect(key.currentState!.started.single, closeTo(mid, 5.001));
    expect(key.currentState!.started.single, lessThan(80));
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a locked slider hears no start', (tester) async {
    await pump(tester, locked: true);
    expect(tester.widget<Slider>(find.byType(Slider)).onChangeStart, isNull);
  });

  testWidgets('a flick the owner ignored, lifted in the same frame, glides on '
      'to the value though the owner rebuilds as it lifts', (tester) async {
    await pump(tester, initial: 20, follow: false, rebuildOnEnd: true);
    key.currentState!.set(80);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final mid = shown(tester);

    // A tap on the track or a fast flick: start, report and end in one go.
    final slider = tester.widget<Slider>(find.byType(Slider));
    slider.onChangeStart!(mid);
    slider.onChanged!(50);
    slider.onChangeEnd!(50);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(shown(tester), inExclusiveRange(mid - 0.001, 79));
    await tester.pumpAndSettle();
    expect(shown(tester), 80);
  });

  testWidgets('a report the owner took at the value it already had is still '
      'where the thumb stands', (tester) async {
    await pump(tester, initial: 20);
    key.currentState!.set(80);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    // The finger catches the thumb on its way and takes it to where it was
    // going: the owner's value does not change by it.
    final slider = tester.widget<Slider>(find.byType(Slider));
    slider.onChangeStart!(shown(tester));
    slider.onChanged!(80);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(shown(tester), 80);
  });

  testWidgets('the owner\'s own new value, in the frame of a report it did not '
      'take, is the owner\'s: a controlled slider shows what it is given', (
    tester,
  ) async {
    await pump(tester, initial: 70, follow: false);
    final slider = tester.widget<Slider>(find.byType(Slider));
    slider.onChangeStart!(70);
    slider.onChanged!(55);
    // A poll lands in the same frame, with a value of the owner's own: nothing
    // tells it apart from the owner's answer to the report.
    key.currentState!.set(30);
    await tester.pump();

    expect(shown(tester), 30);
  });

  testWidgets('a thumb caught on its way and dragged past the owner\'s ceiling '
      'stands on the ceiling', (tester) async {
    await pump(tester, initial: 20, ceiling: 60);
    key.currentState!.set(60);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final mid = shown(tester);
    expect(mid, inExclusiveRange(20, 60));

    // The finger takes the thumb on its way and goes past what the owner
    // allows: the owner answers with the ceiling it already had.
    final slider = tester.widget<Slider>(find.byType(Slider));
    slider.onChangeStart!(mid);
    slider.onChanged!(70);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(shown(tester), 60);
  });

  testWidgets('under a finger, an owner that took no report but rebuilds in '
      'its frame has its value shown, as a plain slider would', (tester) async {
    await pump(tester, initial: 20, follow: false);
    key.currentState!.set(80);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final mid = shown(tester);

    final slider = tester.widget<Slider>(find.byType(Slider));
    slider.onChangeStart!(mid);
    slider.onChanged!(mid + 5);
    key.currentState!.rebuild();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(shown(tester), 80);
  });

  testWidgets('lifted in the frame of a report at a ceiling the owner already '
      'had, the thumb glides to it', (tester) async {
    await pump(tester, initial: 20, ceiling: 60);
    key.currentState!.set(60);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final mid = shown(tester);

    final slider = tester.widget<Slider>(find.byType(Slider));
    slider.onChangeStart!(mid);
    slider.onChanged!(70);
    slider.onChangeEnd!(70);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(shown(tester), inExclusiveRange(mid - 0.001, 60));

    await tester.pumpAndSettle();
    expect(shown(tester), 60);
  });
}
