import 'package:dash_kit/dash_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late BuildContext sheet;
  Object? answered;

  /// `home`, a page over it, and a sheet over the page.
  Future<void> pumpSheet(WidgetTester tester) async {
    answered = 'nothing yet';
    await tester.pumpWidget(const MaterialApp(home: Text('home')));
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('page')),
      ),
    );
    await tester.pumpAndSettle();
    showModalBottomSheet<String>(
      context: tester.element(find.text('page')),
      builder: (context) {
        sheet = context;
        return const Text('sheet');
      },
    ).then((value) => answered = value);
    await tester.pumpAndSettle();
  }

  testWidgets('closes the sheet and answers with the result', (tester) async {
    await pumpSheet(tester);
    expect(ownRouteShown(sheet), isTrue);

    closeOwnRoute(sheet, 'saved');
    await tester.pumpAndSettle();

    expect(find.text('sheet'), findsNothing);
    expect(find.text('page'), findsOneWidget);
    expect(answered, 'saved');
  });

  testWidgets('a sheet already sliding away takes nothing else with it', (
    tester,
  ) async {
    await pumpSheet(tester);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(sheet.mounted, isTrue);
    expect(ownRouteShown(sheet), isFalse);

    closeOwnRoute(sheet, 'saved');
    await tester.pumpAndSettle();

    expect(find.text('page'), findsOneWidget);
    expect(answered, isNull);
  });

  testWidgets('closes the sheet from under a dialog, not the dialog', (
    tester,
  ) async {
    await pumpSheet(tester);
    showDialog<void>(context: sheet, builder: (_) => const Text('dialog'));
    await tester.pumpAndSettle();
    expect(ownRouteShown(sheet), isFalse);

    closeOwnRoute(sheet, 'saved');
    await tester.pumpAndSettle();

    expect(find.text('dialog'), findsOneWidget);
    expect(find.text('sheet'), findsNothing);
    expect(answered, 'saved');
  });
}
