import 'package:app_gateway/app_gateway.dart';
import 'package:flutter_test/flutter_test.dart';

final _token = ServiceToken(
  host: '127.0.0.1',
  clientId: 'abc.access',
  clientSecret: 's3cret',
);

final _session = BrowserSession(
  host: '127.0.0.1',
  cookie: 'eyJ.jwt.value',
  expiresAt: DateTime.utc(2027, 1, 2, 3, 4, 5),
);

void main() {
  group('model', () {
    test('a service token sends the two Cloudflare headers', () {
      expect(_token.headers, {
        'CF-Access-Client-Id': 'abc.access',
        'CF-Access-Client-Secret': 's3cret',
      });
    });

    test('a browser session sends the cookie by Cloudflare\'s name', () {
      expect(_session.headers, {'Cookie': 'CF_Authorization=eyJ.jwt.value'});
    });

    test('both kinds survive their own JSON', () {
      for (final access in <GatewayCredential>[_token, _session]) {
        expect(GatewayCredential.fromJson(access.toJson()), access);
      }
    });

    test('the host is compared without regard to case', () {
      final built = ServiceToken(
        host: 'Printers.Example.COM',
        clientId: 'a',
        clientSecret: 'b',
      );
      final read = GatewayCredential.fromJson(built.toJson())!;
      expect(built.host, 'printers.example.com');
      expect(read, built);
      bool applies(String url) => read.appliesTo(Uri.parse(url));
      expect(applies('https://PRINTERS.example.com/x'), isTrue);
      expect(applies('https://example.com/'), isFalse);
      expect(applies('https://printers.example.com.evil.net/'), isFalse);
    });

    test('only https carries it, whatever the host', () {
      bool applies(String url) => _token.appliesTo(Uri.parse(url));
      expect(applies('https://127.0.0.1:8443/'), isTrue);
      expect(applies('http://127.0.0.1/'), isFalse);
      expect(
        applies('wss://127.0.0.1/ws'),
        isFalse,
        reason: 'not a URL scheme',
      );
    });

    test('an unknown kind, or no host, reads as none', () {
      expect(
        GatewayCredential.fromJson({'kind': 'passkey', 'host': 'a'}),
        isNull,
      );
      expect(GatewayCredential.fromJson({'kind': 'service_token'}), isNull);
      expect(
        GatewayCredential.fromJson({'kind': 'service_token', 'host': ''}),
        isNull,
      );
    });
  });
}
