import 'package:app_guards/app_guards.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  List<String> scan(String source, {List<String> tellers = const ['say']}) => [
    for (final hit in silencedRefusals(
      root: tree({'a.dart': source}),
      tellers: tellers,
    ))
      hit.split(':').last,
  ];

  test('a messenger withheld once unmounted is reported', () {
    expect(
      scan('''
void f() {
  fail(mounted ? messenger : null, e);
  fail(context.mounted
      ? _messenger
      : null, e);
}
'''),
      ['2  withholds the messenger', '3  withholds the messenger'],
    );
  });

  test('a return before a teller is reported, before anything else is not', () {
    expect(
      scan('''
Future<void> f() async {
  if (!mounted) return;
  say(messenger, result);
  if (!context.mounted) {
    return;
  }
  say(messenger, result);
  if (!mounted) return;
  setState(() {});
}
'''),
      [
        '2  returns before saying the outcome',
        '4  returns before saying the outcome',
      ],
    );
  });

  test('comments, strings and the messenger handed over are fine', () {
    expect(
      scan('''
/// Not `mounted ? messenger : null`.
final a = 'mounted ? messenger : null';
void f() => say(messenger, result);
'''),
      isEmpty,
    );
  });

  test('without tellers only the withheld messenger is looked for', () {
    expect(
      scan('void f() { if (!mounted) return; say(); }', tellers: const []),
      isEmpty,
    );
  });
}
