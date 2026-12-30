import 'package:dash_kit/dash_kit.dart';
import 'package:flutter/rendering.dart' show RenderSliver;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  var builds = 0;

  Future<void> pump(
    WidgetTester tester, {
    required double width,
    required int count,
    int? maxColumns,
    double runSpacing = 0,
  }) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 600);
    addTearDown(tester.view.reset);
    builds = 0;
    return tester.pumpWidget(
      MaterialApp(
        home: CustomScrollView(
          slivers: [
            SliverResponsiveCards(
              itemCount: count,
              maxColumns: maxColumns,
              runSpacing: runSpacing,
              itemBuilder: (_, i) {
                builds++;
                return SizedBox(height: 50.0 + i % 2 * 30, child: Text('$i'));
              },
            ),
          ],
        ),
      ),
    );
  }

  test('a column is added at each width, not before it', () {
    expect(responsiveColumns(0), 1);
    expect(responsiveColumns(599), 1);
    expect(responsiveColumns(600), 2);
    expect(responsiveColumns(1099), 2);
    expect(responsiveColumns(1100), 3);
  });

  testWidgets('the cap holds on a wide screen', (tester) async {
    await pump(tester, width: 1200, count: 3, maxColumns: 2);

    expect(tester.getTopLeft(find.text('1')).dy, 0);
    expect(tester.getTopLeft(find.text('2')).dy, 80);
  });

  testWidgets('a short last row keeps its cell width, top-aligned', (
    tester,
  ) async {
    await pump(tester, width: 812, count: 3);

    expect(tester.getTopLeft(find.text('0')), Offset.zero);
    expect(tester.getTopLeft(find.text('1')), const Offset(412, 0));
    expect(tester.getSize(find.text('2')).width, 400);
  });

  testWidgets('the gap is between rows, never under the last', (tester) async {
    await pump(tester, width: 400, count: 2, runSpacing: 10);

    expect(tester.getTopLeft(find.text('1')).dy, 60);
    final sliver = tester.renderObject<RenderSliver>(
      find.descendant(
        of: find.byType(SliverResponsiveCards),
        matching: find.byType(SliverList),
      ),
    );
    expect(sliver.geometry!.scrollExtent, 50 + 10 + 80);
  });

  testWidgets('no items is an empty sliver', (tester) async {
    await pump(tester, width: 800, count: 0);

    expect(tester.takeException(), isNull);
    expect(builds, 0);
  });

  testWidgets('only the cards near the screen are built', (tester) async {
    await pump(tester, width: 400, count: 500);

    expect(builds, inInclusiveRange(1, 50));
  });

  // The cost of getting this wrong is stutter, which no layout assertion sees.
  testWidgets('scrolling does not rebuild the cards on screen', (tester) async {
    await pump(tester, width: 400, count: 500);
    builds = 0;

    final gesture = await tester.startGesture(const Offset(200, 300));
    for (var i = 0; i < 20; i++) {
      await gesture.moveBy(const Offset(0, -4));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();

    expect(builds, lessThan(5));
  });
}
