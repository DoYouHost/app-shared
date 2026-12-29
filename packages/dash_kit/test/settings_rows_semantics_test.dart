import 'dart:ui' show Tristate;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dash_kit/dash_kit.dart';

import 'support.dart';

/// The diagnostic identifier and the words a screen reader announces have to
/// land on the **same** semantics node.
///
/// Wrapping the switch row in `MergeSemantics` splits them: the identifier
/// keeps a node of its own and the wording moves to another, so the log can no
/// longer say which row was pressed. The row instead puts the switch's state on
/// its own node, as `SwitchListTile` presents itself to a reader.
void main() {
  /// Every semantics node under the app, flattened. Walked from
  /// [WidgetTester.getSemantics] rather than from the binding's semantics
  /// owner, which is deprecated and answers null on the root pipeline owner.
  List<SemanticsData> nodes(WidgetTester tester) {
    final found = <SemanticsData>[];
    void walk(SemanticsNode node) {
      found.add(node.getSemanticsData());
      node.visitChildren((child) {
        walk(child);
        return true;
      });
    }

    walk(tester.getSemantics(find.byType(MaterialApp)));
    return found;
  }

  testWidgets('one node carries both the log id and the row wording', (
    tester,
  ) async {
    // Disposed inside the body: `addTearDown` runs after the check that no
    // handle is left open, so the test fails on the handle rather than on what
    // it was asserting.
    final handle = tester.ensureSemantics();

    await pumpPhone(
      tester,
      Scaffold(
        body: SettingsCard(
          rows: [
            SettingsSwitchRow(
              tag: 'settings.row',
              title: 'Keep the bed warm',
              subtitle: 'Between two chamber-heated prints',
              value: true,
              onChanged: (_) {},
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final tagged = nodes(
      tester,
    ).where((n) => n.identifier == 'settings.row').single;
    expect(
      tagged.label,
      allOf(contains('Keep the bed warm'), contains('chamber-heated')),
      reason: 'the id sits on the node carrying the wording, not beside it',
    );

    handle.dispose();
  });

  // A reader stopping on a bare "switch, on" cannot tell which setting it is;
  // `SwitchListTile` gives the switch no stop of its own, and neither may the
  // row.
  testWidgets('the switch is the row\'s state, not a nameless second stop', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var value = true;

    await pumpPhone(
      tester,
      Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => SettingsCard(
            rows: [
              SettingsSwitchRow(
                tag: 'settings.row',
                title: 'Keep the bed warm',
                subtitle: 'Between two chamber-heated prints',
                value: value,
                onChanged: (v) => setState(() => value = v),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    final tagged = nodes(
      tester,
    ).where((n) => n.identifier == 'settings.row').single;
    expect(tagged.flagsCollection.isToggled, Tristate.isTrue);
    expect(tagged.hasAction(SemanticsAction.tap), isTrue);

    await tester.tap(find.text('Keep the bed warm'));
    await tester.pumpAndSettle();
    expect(
      nodes(tester)
          .where((n) => n.identifier == 'settings.row')
          .single
          .flagsCollection
          .isToggled,
      Tristate.isFalse,
    );

    handle.dispose();
  });

  // A row whose setting has no effect right now is dimmed; a reader has to
  // hear that too, and find nothing to press.
  testWidgets('a disabled row says so and offers no tap', (tester) async {
    final handle = tester.ensureSemantics();

    await pumpPhone(
      tester,
      const Scaffold(
        body: SettingsCard(
          rows: [
            SettingsSwitchRow(
              tag: 'settings.row',
              title: 'Keep the bed warm',
              subtitle: 'Between two chamber-heated prints',
              value: false,
              onChanged: null,
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final tagged = nodes(
      tester,
    ).where((n) => n.identifier == 'settings.row').single;
    expect(tagged.flagsCollection.isEnabled, Tristate.isFalse);
    expect(tagged.hasAction(SemanticsAction.tap), isFalse);
    expect(tagged.flagsCollection.isToggled, Tristate.isFalse);

    handle.dispose();
  });

  // The theme already fades a disabled switch. Dimmed a second time with the
  // row, its position could not be made out on a dark theme.
  testWidgets('a disabled row dims its words and leaves the switch alone', (
    tester,
  ) async {
    for (final enabled in [true, false]) {
      await pumpPhone(
        tester,
        Scaffold(
          body: SettingsSwitchRow(
            tag: 'settings.row',
            title: 'Keep the bed warm',
            subtitle: 'Between two chamber-heated prints',
            value: true,
            onChanged: enabled ? (_) {} : null,
          ),
        ),
      );

      double dimming(Finder of) => tester
          .widgetList<Opacity>(
            find.ancestor(of: of, matching: find.byType(Opacity)),
          )
          .fold(1, (all, dim) => all * dim.opacity);

      expect(dimming(find.byType(Switch)), 1, reason: 'enabled: $enabled');
      for (final words in [
        'Keep the bed warm',
        'Between two chamber-heated prints',
      ]) {
        expect(dimming(find.text(words)), enabled ? 1 : 0.5, reason: words);
      }
    }
  });

  testWidgets('a slider announces what it sets, not a bare number', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();

    await pumpPhone(
      tester,
      Scaffold(
        body: SettingsCard(
          rows: [
            SettingsSlider(
              tag: 'settings.slider',
              label: (v) => 'Chamber wait limit: ${v ~/ 60}min',
              bubble: (v) => '${v ~/ 60}min',
              value: 900,
              min: 60,
              max: 3600,
              step: 60,
              enabled: true,
              onChanged: (_) {},
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    // `Slider` always keeps a node of its own, so the row's words only reach a
    // reader through `semanticFormatterCallback`.
    final slider = nodes(tester).where((n) => n.value.isNotEmpty).single;
    expect(slider.value, 'Chamber wait limit: 15min');
    expect(slider.label, '15min', reason: 'the value indicator, not raw 900');
    // What a reader says on a swipe, before the row is rebuilt.
    expect(slider.increasedValue, 'Chamber wait limit: 16min');
    expect(slider.decreasedValue, 'Chamber wait limit: 14min');

    handle.dispose();
  });
}
