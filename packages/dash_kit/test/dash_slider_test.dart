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
  });

  final double initial;
  final bool locked;

  /// The most the owner accepts, as a mix that keeps a share for every part.
  final double ceiling;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late double value = widget.initial;
  late bool locked = widget.locked;
  final dragged = <double>[];
  final dropped = <double>[];

  void set(double next) => setState(() => value = next);

  void lock() => setState(() => locked = true);

  @override
  Widget build(BuildContext context) => DashSlider(
    value: value,
    max: 100,
    divisions: 20,
    onChanged: locked
        ? null
        : (v) {
            dragged.add(v);
            setState(() => value = v > widget.ceiling ? widget.ceiling : v);
          },
    onChangeEnd: locked ? null : dropped.add,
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
  }) => tester.pumpWidget(
    _app(
      reduced: reduced,
      child: _Host(
        key: key,
        initial: initial,
        locked: locked,
        ceiling: ceiling,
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
}
