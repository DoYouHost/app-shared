import 'package:dash_kit/dash_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final scroll = ScrollController();

  /// A screenful of content with the error, when there is one, below the fold.
  Future<void> pump(WidgetTester tester, {Object? answer}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SingleChildScrollView(
          controller: scroll,
          child: Column(
            children: [
              const SizedBox(height: 900),
              if (answer != null)
                ScrollIntoView(
                  trigger: answer,
                  child: const SizedBox(height: 40, child: Text('refused')),
                ),
              const SizedBox(height: 900),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('an error that appears below the fold is scrolled to', (
    tester,
  ) async {
    await pump(tester);
    expect(scroll.offset, 0);

    await pump(tester, answer: 1);

    expect(scroll.offset, greaterThan(0));
    expect(find.text('refused').hitTestable(), findsOneWidget);
  });

  testWidgets('a rebuild leaves the scroll alone, a new answer does not', (
    tester,
  ) async {
    await pump(tester, answer: 1);
    scroll.jumpTo(0);

    await pump(tester, answer: 1);
    expect(scroll.offset, 0);

    await pump(tester, answer: 2);
    expect(scroll.offset, greaterThan(0));
  });
}
