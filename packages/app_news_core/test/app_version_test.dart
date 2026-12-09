import 'package:app_news_core/app_news_core.dart';
import 'package:flutter_test/flutter_test.dart';

AppVersion v(String s) => AppVersion.tryParse(s)!;

void main() {
  group('parsing', () {
    test('reads the forms a version comes in', () {
      expect(v('1.2.3'), const AppVersion(1, 2, 3));
      expect(v('v1.2.3'), const AppVersion(1, 2, 3));
      expect(v(' 1.2.3 '), const AppVersion(1, 2, 3));
      expect(v('1.2'), const AppVersion(1, 2, 0));
      expect(v('7'), const AppVersion(7, 0, 0));
      expect(v('0.18.1+2036020'), const AppVersion(0, 18, 1));
      expect(v('1.0.0-dev.3+1200003'), const AppVersion(1, 0, 0));
      expect(v('10.20.30'), const AppVersion(10, 20, 30));
    });

    test('refuses the rest', () {
      for (final bad in [
        '',
        'abc',
        '1.2.3.4',
        '1..3',
        '.1.2',
        '1.2.x',
        '-1.0.0',
        '1.2.3 beta',
        '9999999999.0.0',
      ]) {
        expect(AppVersion.tryParse(bad), isNull, reason: bad);
      }
    });
  });

  test('versions compare by number, not by text', () {
    expect(v('1.10.0').compareTo(v('1.9.0')), greaterThan(0));
    expect(v('2.0.0').compareTo(v('1.99.99')), greaterThan(0));
    expect(v('1.2.3'), v('1.2.3-dev.9'));
    expect(v('1.2.3').hashCode, v('1.2.3+5').hashCode);
    expect(v('1.2.3').toString(), '1.2.3');
  });

  group('a target', () {
    NewsTarget t(Object? json) => NewsTarget.fromJson(json);
    bool hits(Object? target, String version) => t(target).matches(v(version));

    test('with no bounds is everyone', () {
      expect(hits(null, '0.0.1'), isTrue);
      expect(hits(<String, Object?>{}, '99.0.0'), isTrue);
      expect(hits({'min_version': null, 'max_version': ''}, '1.0.0'), isTrue);
    });

    test('newer than X: the bound itself is included', () {
      final target = {'min_version': '1.4.0'};
      expect(hits(target, '1.3.9'), isFalse);
      expect(hits(target, '1.4.0'), isTrue);
      expect(hits(target, '1.4.1'), isTrue);
      expect(hits(target, '2.0.0'), isTrue);
    });

    test('older than Y: the bound itself is included', () {
      final target = {'max_version': '1.4.0'};
      expect(hits(target, '1.4.1'), isFalse);
      expect(hits(target, '1.4.0'), isTrue);
      expect(hits(target, '0.1.0'), isTrue);
    });

    test('between X and Y', () {
      final target = {'min_version': '1.2.0', 'max_version': '1.4.0'};
      expect(hits(target, '1.1.9'), isFalse);
      expect(hits(target, '1.2.0'), isTrue);
      expect(hits(target, '1.3.5'), isTrue);
      expect(hits(target, '1.4.0'), isTrue);
      expect(hits(target, '1.4.1'), isFalse);
    });

    test('exactly X.Y.Z', () {
      final target = {'min_version': '1.3.2', 'max_version': '1.3.2'};
      expect(hits(target, '1.3.1'), isFalse);
      expect(hits(target, '1.3.2'), isTrue);
      expect(hits(target, '1.3.2-dev.4'), isTrue);
      expect(hits(target, '1.3.3'), isFalse);
    });

    test('an empty range matches nobody', () {
      final target = {'min_version': '2.0.0', 'max_version': '1.0.0'};
      for (final version in ['0.5.0', '1.0.0', '1.5.0', '2.0.0', '3.0.0']) {
        expect(hits(target, version), isFalse, reason: version);
      }
    });

    test('with a bound nobody can read matches nobody', () {
      for (final bad in <Object?>[
        {'min_version': 'soon'},
        {'max_version': '1.x'},
        {'min_version': 5},
        {'min_version': '1.0.0', 'max_version': 'later'},
        'everyone',
        [1],
      ]) {
        expect(hits(bad, '1.0.0'), isFalse, reason: '$bad');
        expect(hits(bad, '99.0.0'), isFalse, reason: '$bad');
      }
    });
  });
}
