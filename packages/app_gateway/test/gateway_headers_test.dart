import 'dart:convert';

import 'package:app_gateway/app_gateway.dart';
import 'package:flutter_test/flutter_test.dart';

const _host = 'printers.example.com';

GatewayCredential? _build(GatewayPreset preset, String first, String second) =>
    buildGatewayCredential(
      preset: preset,
      host: _host,
      first: first,
      second: second,
    );

void main() {
  group('what each gateway is sent', () {
    for (final preset in GatewayPreset.values.where(
      (preset) => preset.fields == GatewayFields.basic,
    )) {
      test('${preset.id}: the user and the password as Basic', () {
        final made = _build(preset, 'ania', 'zażółć: 1')!;
        expect(made.headers.keys, ['Authorization']);
        final value = made.headers['Authorization']!;
        expect(value, startsWith('Basic '));
        expect(utf8.decode(base64Decode(value.substring(6))), 'ania:zażółć: 1');
        expect(made.takesAuthorization, isTrue);
      });
    }

    test('cloudflare: the kind older versions read', () {
      final made = _build(GatewayPreset.cloudflare, 'id', 's3cret');
      expect(
        made,
        ServiceToken(host: _host, clientId: 'id', clientSecret: 's3cret'),
      );
      expect(made!.takesAuthorization, isFalse);
    });

    test('pangolin: its two headers', () {
      final made = _build(GatewayPreset.pangolin, 'id', 's3cret')!;
      expect(made.headers, {
        'P-Access-Token-Id': 'id',
        'P-Access-Token': 's3cret',
      });
      expect(made.takesAuthorization, isFalse);
    });

    test('any other: the header that was named', () {
      final made = _build(GatewayPreset.other, 'X-Gateway', 'a b')!;
      expect(made.headers, {'X-Gateway': 'a b'});
      expect(made.takesAuthorization, isFalse);
      expect(
        _build(
          GatewayPreset.other,
          'authorization',
          'Bearer x',
        )!.takesAuthorization,
        isTrue,
        reason: 'however it is written',
      );
    });
  });

  group('what is refused', () {
    test('nothing is made of half of it', () {
      for (final preset in GatewayPreset.values) {
        expect(_build(preset, '', 'b'), isNull);
        expect(_build(preset, 'a', ''), isNull);
      }
    });

    void refuses(
      GatewayFields fields,
      String first,
      String second,
      ({GatewayFieldError? first, GatewayFieldError? second}) wrong,
    ) {
      expect(checkGatewayFields(fields, first, second), wrong);
      final preset = GatewayPreset.values.firstWhere((p) => p.fields == fields);
      expect(_build(preset, first, second), isNull);
    }

    test('a line break anywhere', () {
      for (final evil in ['a\r\nX-Evil: 1', 'a\nb', 'a\u0000']) {
        refuses(GatewayFields.basic, evil.replaceAll(':', ''), 'b', (
          first: GatewayFieldError.value,
          second: null,
        ));
        refuses(GatewayFields.basic, 'a', evil, (
          first: null,
          second: GatewayFieldError.value,
        ));
        refuses(GatewayFields.token, evil, evil, (
          first: GatewayFieldError.value,
          second: GatewayFieldError.value,
        ));
        refuses(GatewayFields.header, evil, evil, (
          first: GatewayFieldError.name,
          second: GatewayFieldError.value,
        ));
      }
    });

    test('a colon in a user name, not in a password', () {
      refuses(GatewayFields.basic, 'a:b', 'c', (
        first: GatewayFieldError.colon,
        second: null,
      ));
      expect(_build(GatewayPreset.authelia, 'a', 'b:c'), isNotNull);
    });

    test('a header the connection or the server needs, in any case', () {
      for (final name in [
        'Host',
        'COOKIE',
        'x-api-key',
        'Range',
        'Content-Length',
        'Sec-WebSocket-Key',
        'Transfer-Encoding',
      ]) {
        refuses(GatewayFields.header, name, 'v', (
          first: GatewayFieldError.reserved,
          second: null,
        ));
      }
    });

    test('a name or a value that is not one', () {
      for (final name in ['X Gateway', 'X-Gateway:', 'Nagłówek']) {
        refuses(GatewayFields.header, name, 'v', (
          first: GatewayFieldError.name,
          second: null,
        ));
      }
      refuses(GatewayFields.header, 'X-G', 'ż', (
        first: null,
        second: GatewayFieldError.value,
      ));
    });
  });

  group('stored', () {
    test('every gateway survives its own JSON', () {
      for (final preset in GatewayPreset.values) {
        final made = _build(preset, 'X-First', 'second')!;
        final read = GatewayCredential.fromJson(
          jsonDecode(jsonEncode(made.toJson())) as Map<String, dynamic>,
        );
        expect(read, made);
        expect(gatewayFieldsOf(read), (preset: preset, first: 'X-First'));
      }
    });

    Map<String, dynamic> json(Object? headers, [Object? preset = 'other']) => {
      'kind': 'headers',
      'host': _host,
      'preset': preset,
      'headers': headers,
    };

    test('a gateway from a later version keeps its headers', () {
      final read = GatewayCredential.fromJson(json({'X-New': 'v'}, 'someday'));
      expect(read!.headers, {'X-New': 'v'});
      expect(gatewayFieldsOf(read)!.preset, GatewayPreset.other);
    });

    test('what could not have been typed reads as none', () {
      for (final headers in <Object?>[
        null,
        'X: 1',
        <String, String>{},
        {'X-A': 1},
        {'X-A': ''},
        {'X-A': 'a\r\nHost: evil'},
        {'Cookie': 'a=b'},
        {'X-A': 'fine', 'Host': 'evil'},
      ]) {
        expect(GatewayCredential.fromJson(json(headers)), isNull);
      }
    });

    test('a different header, value or gateway is a different credential', () {
      final a = _build(GatewayPreset.other, 'X-A', 'v');
      expect(a, isNot(_build(GatewayPreset.other, 'X-B', 'v')));
      expect(a, isNot(_build(GatewayPreset.other, 'X-A', 'w')));
      expect(
        _build(GatewayPreset.authentik, 'a', 'b'),
        isNot(_build(GatewayPreset.authelia, 'a', 'b')),
      );
    });

    test('the same headers in another order are the same credential', () {
      final json = _build(GatewayPreset.pangolin, 'id', 's3cret')!.toJson();
      final headers = json['headers'] as Map<String, String>;
      final turned = GatewayCredential.fromJson({
        ...json,
        'headers': Map.fromEntries(headers.entries.toList().reversed),
      });
      expect(turned, GatewayCredential.fromJson(json));
      expect(turned.hashCode, GatewayCredential.fromJson(json).hashCode);
    });

    test('a token stored in another order never shows its secret', () {
      final read = GatewayCredential.fromJson(
        json({
          'P-Access-Token': 's3cret',
          'P-Access-Token-Id': 'id',
        }, 'pangolin'),
      );
      expect(gatewayFieldsOf(read)!.first, 'id');
    });

    test('a Basic header nobody can read shows no user', () {
      final read = GatewayCredential.fromJson(
        json({'Authorization': 'Bearer x'}, 'authentik'),
      );
      expect(gatewayFieldsOf(read)!.first, '');
    });
  });

  test('a browser session has nothing to type again', () {
    final session = BrowserSession(
      host: _host,
      cookie: 'c',
      expiresAt: DateTime.utc(2100),
    );
    expect(session.isFixed, isFalse);
    expect(gatewayFieldsOf(session), isNull);
    expect(gatewayFieldsOf(null), isNull);
  });
}
