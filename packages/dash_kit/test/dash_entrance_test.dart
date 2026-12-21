import 'package:clock/clock.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The entrance window of a list that stays mounted: open from the first
/// frame, closed a second after the list has rows, open again when the tab is
/// brought back after a while.
class _Screen extends StatefulWidget {
  const _Screen({this.hasRows = true});

  final bool hasRows;

  @override
  State<_Screen> createState() => _ScreenState();
}

class _ScreenState extends State<_Screen> with DashEntrance<_Screen> {
  @override
  Widget build(BuildContext context) {
    if (widget.hasRows) armEntrance();
    return Text('open=$entranceOpen epoch=$entranceEpoch');
  }
}

void main() {
  late DateTime now;
  setUp(() => now = DateTime(2026, 12, 21, 12));

  Future<void> pumpTab(
    WidgetTester tester, {
    required bool shown,
    bool hasRows = true,
  }) => withClock(
    Clock(() => now),
    () => tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: TickerMode(
          enabled: shown,
          child: _Screen(hasRows: hasRows),
        ),
      ),
    ),
  );

  Future<void> away(WidgetTester tester, Duration d) async {
    await pumpTab(tester, shown: false);
    now = now.add(d);
    await pumpTab(tester, shown: true);
    await withClock(Clock(() => now), () => tester.pump());
  }

  Future<void> closeWindow(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 2));

  testWidgets('is open from the first frame and closes after the window', (
    tester,
  ) async {
    await pumpTab(tester, shown: true);
    expect(find.text('open=true epoch=0'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('open=true epoch=0'), findsOneWidget);

    await closeWindow(tester);
    expect(find.text('open=false epoch=0'), findsOneWidget);
  });

  testWidgets('a list with no rows never starts the window', (tester) async {
    await pumpTab(tester, shown: true, hasRows: false);
    await closeWindow(tester);

    expect(find.text('open=true epoch=0'), findsOneWidget);
  });

  testWidgets('a tab that was hidden does not start its window', (
    tester,
  ) async {
    await pumpTab(tester, shown: false);
    await closeWindow(tester);
    expect(find.text('open=true epoch=0'), findsOneWidget);

    await pumpTab(tester, shown: true);
    await closeWindow(tester);
    expect(find.text('open=false epoch=0'), findsOneWidget);
  });

  testWidgets('coming back after the replay time opens it again', (
    tester,
  ) async {
    await pumpTab(tester, shown: true);
    await closeWindow(tester);

    await away(tester, const Duration(seconds: 30));
    expect(find.text('open=true epoch=1'), findsOneWidget);

    await closeWindow(tester);
    expect(find.text('open=false epoch=1'), findsOneWidget);
  });

  testWidgets('flipping between tabs is not a replay each', (tester) async {
    await pumpTab(tester, shown: true);
    await closeWindow(tester);

    await away(tester, const Duration(seconds: 29));

    expect(find.text('open=false epoch=0'), findsOneWidget);
  });

  testWidgets('a tab never armed does not replay on its first return', (
    tester,
  ) async {
    await pumpTab(tester, shown: true, hasRows: false);
    await away(tester, const Duration(minutes: 5));

    expect(find.text('open=true epoch=0'), findsOneWidget);
  });

  testWidgets('the phone out of the pocket counts as coming back', (
    tester,
  ) async {
    await pumpTab(tester, shown: true);
    await closeWindow(tester);

    final binding = tester.binding;
    await withClock(Clock(() => now), () async {
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = now.add(const Duration(minutes: 2));
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
    });

    expect(find.text('open=true epoch=1'), findsOneWidget);
  });

  testWidgets('a short trip to the background replays nothing', (tester) async {
    await pumpTab(tester, shown: true);
    await closeWindow(tester);

    final binding = tester.binding;
    await withClock(Clock(() => now), () async {
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = now.add(const Duration(seconds: 5));
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
    });

    expect(find.text('open=false epoch=0'), findsOneWidget);
  });

  testWidgets('a replay waits for the list to be on screen', (tester) async {
    await pumpTab(tester, shown: true);
    await closeWindow(tester);

    await pumpTab(tester, shown: false);
    now = now.add(const Duration(minutes: 1));
    // Back on the tab, but showing a view without the list.
    await pumpTab(tester, shown: true, hasRows: false);
    await closeWindow(tester);
    expect(find.text('open=false epoch=0'), findsOneWidget);

    await pumpTab(tester, shown: true);
    expect(find.text('open=true epoch=1'), findsOneWidget);
    await closeWindow(tester);
    expect(find.text('open=false epoch=1'), findsOneWidget);
  });

  testWidgets('a trip to another tab inside the window still closes it', (
    tester,
  ) async {
    await pumpTab(tester, shown: true);
    await tester.pump(const Duration(milliseconds: 200));
    await pumpTab(tester, shown: false);
    await closeWindow(tester);
    now = now.add(const Duration(seconds: 5));
    await pumpTab(tester, shown: true);
    await withClock(Clock(() => now), () => tester.pump());

    expect(
      find.text('open=false epoch=0'),
      findsOneWidget,
      reason: 'left open, every row that arrives later would rise',
    );
  });

  testWidgets('a rebuild while the app is in the background is not a return', (
    tester,
  ) async {
    await pumpTab(tester, shown: true);
    await closeWindow(tester);

    final binding = tester.binding;
    await withClock(Clock(() => now), () async {
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = now.add(const Duration(minutes: 2));
      // A dependency changes while paused: the tab's TickerMode is still on.
      await pumpTab(tester, shown: true);
      await tester.pump();
      expect(find.text('open=false epoch=0'), findsOneWidget);

      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
    });

    expect(find.text('open=true epoch=1'), findsOneWidget);
  });
}
