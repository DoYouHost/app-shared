import 'package:dash_kit/dash_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Form extends StatefulWidget {
  const _Form();

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> with FormSubmission {
  @override
  Widget build(BuildContext context) =>
      Text(submitting ? 'sending' : 'form: ${error ?? 'no error'}');
}

void main() {
  late _FormState form;
  late ScaffoldMessengerState messenger;

  /// A page with the form in a sheet over it, its write already out.
  Future<void> pumpSubmitting(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('page'))),
    );
    final page = tester.element(find.text('page'));
    messenger = ScaffoldMessenger.of(page);
    showModalBottomSheet<void>(context: page, builder: (_) => const _Form());
    await tester.pumpAndSettle();
    form = tester.state(find.byType(_Form));
    // ignore: invalid_use_of_protected_member
    form.setState(() => form.submitting = true);
    await tester.pump();
    expect(find.text('sending'), findsOneWidget);
  }

  testWidgets('a refusal is said in the form, which can be sent again', (
    tester,
  ) async {
    await pumpSubmitting(tester);

    form.refuse(messenger, 'refused');
    await tester.pump();

    expect(find.text('form: refused'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a form sliding away says it in a snack', (tester) async {
    await pumpSubmitting(tester);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(form.mounted, isTrue);

    form.refuse(messenger, 'refused');
    await tester.pump();

    expect(find.widgetWithText(SnackBar, 'refused'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('a form that is gone says it in a snack', (tester) async {
    await pumpSubmitting(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(form.mounted, isFalse);

    form.refuse(messenger, 'refused');
    await tester.pump();

    expect(find.widgetWithText(SnackBar, 'refused'), findsOneWidget);
  });
}
