import 'package:app_news_core/app_news_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('pickByLanguage', () {
    final texts = {'en': 'English', 'pl': 'Polski', 'pt-BR': 'Brasil'};

    test('takes the exact tag, in any case', () {
      expect(pickByLanguage(texts, 'pl'), 'Polski');
      expect(pickByLanguage(texts, 'PL'), 'Polski');
      expect(pickByLanguage(texts, 'pt-br'), 'Brasil');
      expect(pickByLanguage(texts, 'pt_BR'), 'Brasil');
    });

    test('then the same language in another region, either way round', () {
      expect(pickByLanguage(texts, 'pl-PL'), 'Polski');
      expect(pickByLanguage(texts, 'pt'), 'Brasil');
      expect(pickByLanguage(texts, 'pt-PT'), 'Brasil');
      expect(pickByLanguage({'pl': 'Polski', 'en': 'E'}, 'pl-PL'), 'Polski');
    });

    test('a key written with an underscore matches like one with a hyphen', () {
      final byTag = {'pt_BR': 'Brasil', 'en': 'English'};
      expect(pickByLanguage(byTag, 'pt_BR'), 'Brasil');
      expect(pickByLanguage(byTag, 'pt-BR'), 'Brasil');
      expect(pickByLanguage(byTag, 'pt'), 'Brasil');
    });

    test('an exact tag beats an earlier same-language one', () {
      expect(
        pickByLanguage({'pt': 'Portugal', 'pt-BR': 'Brasil'}, 'pt-BR'),
        'Brasil',
      );
    });

    test('then English', () {
      expect(pickByLanguage(texts, 'de'), 'English');
      expect(pickByLanguage(texts, ''), 'English');
      expect(pickByLanguage(texts, 'zh-Hans-CN'), 'English');
    });

    test('and null when there is not even English', () {
      expect(pickByLanguage({'pl': 'Polski'}, 'de'), isNull);
      expect(pickByLanguage(<String, String>{}, 'en'), isNull);
    });
  });

  group('allowedLink', () {
    const hosts = {'github.com', 'doyouhost.dev'};
    Uri? link(String? raw) => allowedLink(raw, hosts);

    test('opens an https link on an allowed host or its subdomain', () {
      expect(link('https://github.com/a/b'), isNotNull);
      expect(link('https://GitHub.com/a'), isNotNull);
      expect(link('https://news.doyouhost.dev/x'), isNotNull);
      expect(link('https://github.com:443/a'), isNotNull);
    });

    test('refuses everything else', () {
      for (final bad in <String?>[
        null,
        '',
        'github.com',
        'http://github.com/a',
        'ftp://github.com',
        'javascript:alert(1)',
        'intent://github.com#Intent;end',
        'https://evilgithub.com',
        'https://github.com.evil.com',
        'https://evil.com/github.com',
        'https://user:pw@github.com',
        'https://github.com:8443',
        'https://example.com',
        'https://',
      ]) {
        expect(link(bad), isNull, reason: '$bad');
      }
    });

    test('with no allowed host opens nothing', () {
      expect(allowedLink('https://github.com', const {}), isNull);
    });
  });
}
