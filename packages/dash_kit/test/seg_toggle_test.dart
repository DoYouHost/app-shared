import 'package:dash_kit/dash_kit.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  testWidgets('a tap reports its value, and only the picked one is selected', (
    tester,
  ) async {
    final picked = <int>[];
    await pumpPhone(
      tester,
      Scaffold(
        body: DashSegToggle<int>(
          id: 'test.seg',
          selected: 1,
          segments: const [
            (value: 1, label: 'One', icon: null),
            (value: 2, label: 'Two', icon: Icons.star),
          ],
          onChanged: picked.add,
        ),
      ),
    );

    await tester.tap(find.text('Two'));
    expect(picked, [2]);

    final tags = tester.widgetList<Semantics>(byLogId('test.seg')).toList();
    expect(tags.map((s) => s.properties.selected), [true, false]);
  });

  for (final (scale, stacked) in [(1.0, false), (3.0, true)]) {
    testWidgets('segments ${stacked ? 'stack' : 'stand side by side'} at text '
        '$scale, no word cut', (tester) async {
      tester.view.physicalSize = const Size(600, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: testTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: DashSegToggle<int>(
              id: 'test.seg',
              selected: 1,
              segments: const [
                (value: 1, label: 'Immediately', icon: Icons.star),
                (value: 2, label: 'Queue', icon: Icons.star),
                (value: 3, label: 'Schedule', icon: Icons.star),
              ],
              onChanged: (_) {},
            ),
          ),
        ),
      );

      expect(
        tester.getTopLeft(find.text('Queue')).dy >
            tester.getBottomLeft(find.text('Immediately')).dy,
        stacked,
      );
      for (final label in ['Immediately', 'Queue', 'Schedule']) {
        // One line each: `maxLines` is unset, so `didExceedMaxLines` says
        // nothing about a wrapped or split word.
        final boxes = tester
            .renderObject<RenderParagraph>(find.text(label))
            .getBoxesForSelection(
              TextSelection(baseOffset: 0, extentOffset: label.length),
            );
        expect({for (final b in boxes) b.top}, hasLength(1), reason: label);
      }
    });
  }

  testWidgets('with no width to share out the segments keep their own', (
    tester,
  ) async {
    await pumpPhone(
      tester,
      Scaffold(
        body: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DashSegToggle<int>(
            id: 'test.seg',
            selected: 1,
            segments: const [
              (value: 1, label: 'One', icon: null),
              (value: 2, label: 'Two', icon: Icons.star),
            ],
            onChanged: (_) {},
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(
      tester.getCenter(find.text('One')).dy,
      tester.getCenter(find.text('Two')).dy,
    );
  });

  testWidgets(
    'keeps its own height where the parent offers more, word centred',
    (tester) async {
      await pumpPhone(
        tester,
        Scaffold(
          body: DashSegToggle<int>(
            id: 'test.seg',
            selected: 1,
            segments: const [
              (value: 1, label: 'One', icon: null),
              (value: 2, label: 'Two', icon: Icons.star),
            ],
            onChanged: (_) {},
          ),
        ),
      );

      final pill = tester.getRect(byLogId('test.seg').first);
      expect(pill.height, 48);
      expect(tester.getCenter(find.text('One')).dy, pill.center.dy);
      expect(tester.getCenter(find.text('One')).dx, pill.center.dx);
    },
  );
}
