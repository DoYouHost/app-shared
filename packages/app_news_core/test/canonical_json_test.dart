import 'dart:convert';
import 'dart:io';

import 'package:app_news_core/app_news_core.dart';
import 'package:flutter_test/flutter_test.dart';

String canonical(Object? v) => utf8.decode(canonicalJson(v));

void main() {
  group('against Python json.dumps', () {
    final fixture =
        jsonDecode(
              File('test/fixtures/canonical_vectors.json').readAsStringSync(),
            )
            as Map<String, dynamic>;
    for (final v in fixture['vectors'] as List) {
      final input = (v as Map)['input'] as String;
      test(input, () {
        expect(canonical(jsonDecode(input)), v['canonical']);
      });
    }
  });

  test('map insertion order does not matter', () {
    expect(canonicalJson({'a': 1, 'b': 2}), canonicalJson({'b': 2, 'a': 1}));
  });

  test('a float is refused, even a whole one', () {
    expect(() => canonicalJson({'n': 1.5}), throwsArgumentError);
    expect(() => canonicalJson({'n': 1.0}), throwsArgumentError);
    expect(() => canonicalJson(double.nan), throwsArgumentError);
  });

  test('a non-string key is refused', () {
    expect(() => canonicalJson({1: 'a'}), throwsArgumentError);
  });

  test('a lone surrogate is refused rather than signed as U+FFFD', () {
    expect(
      () => canonicalJson(String.fromCharCode(0xD800)),
      throwsFormatException,
    );
    expect(
      () => canonicalJson(String.fromCharCode(0xDC00)),
      throwsFormatException,
    );
    expect(
      () => canonicalJson('a${String.fromCharCode(0xD800)}'),
      throwsFormatException,
    );
  });

  test(
    'nesting is bounded, so a hostile file is refused and not a stack overflow',
    () {
      Object? nested(int levels) {
        Object? v = 1;
        for (var i = 0; i < levels; i++) {
          v = [v];
        }
        return v;
      }

      expect(canonicalJson(nested(60)), isNotEmpty);
      expect(() => canonicalJson(nested(70)), throwsArgumentError);
      expect(() => canonicalJson(nested(200000)), throwsArgumentError);
    },
  );

  test('an unrelated object is refused', () {
    expect(() => canonicalJson(DateTime(2026)), throwsArgumentError);
  });
}
