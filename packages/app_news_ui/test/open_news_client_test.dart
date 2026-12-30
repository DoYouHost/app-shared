import 'package:app_news_ui/app_news_ui.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _SupportDir extends PathProviderPlatform {
  @override
  Future<String?> getApplicationSupportPath() async => '/support';
}

void main() {
  test('exactly the main key and the spare are trusted', () {
    // The ids `keygen` printed for the two pairs; a copy that lost a character
    // would have another id.
    expect(newsTrustedKeys.map((k) => k.id), [
      '709b54533350f0ad',
      'b5fbd8f22018b9e4',
    ]);
  });

  test('the two are different keys, not one twice', () {
    expect(newsTrustedKeys[0].ed25519, isNot(newsTrustedKeys[1].ed25519));
    expect(newsTrustedKeys[0].mlDsa87Key, isNot(newsTrustedKeys[1].mlDsa87Key));
  });

  test('the client reads one https host, under the trusted keys', () async {
    PathProviderPlatform.instance = _SupportDir();

    final client = await openNewsClient('some-app');

    expect(client.appId, 'some-app');
    expect(client.keys, same(newsTrustedKeys));
    expect(client.bases, [Uri.parse('https://news.doyouhost.dev')]);
  });

  test('the state stays in the file installed applications have', () async {
    PathProviderPlatform.instance = _SupportDir();

    final client = await openNewsClient('some-app');

    expect(
      (client.store as FileNewsStateStore).file.path,
      '/support/news_state.json',
    );
  });

  test('the time is the ambient clock, asked for on every read', () async {
    PathProviderPlatform.instance = _SupportDir();
    final client = await openNewsClient('some-app');
    final day = DateTime(2026, 12, 7);

    expect(withClock(Clock.fixed(day), client.now), day);
  });
}
