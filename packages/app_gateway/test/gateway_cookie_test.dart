import 'package:app_gateway/app_gateway.dart';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

// What is made of the cookie a browser sign-in leaves. The WebView itself and the
// platform's cookie store are not here: a fake plays the store.

String _jwt(Map<String, Object?> payload) {
  String part(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  return '${part({'alg': 'RS256'})}.${part(payload)}.sig';
}

final _expiry = DateTime.utc(2026, 11, 24, 12);
int get _expSeconds => _expiry.millisecondsSinceEpoch ~/ 1000;

class _FakeJar implements GatewayCookieJar {
  _FakeJar([this.value]);

  String? value;
  final asked = <Uri>[];

  @override
  Future<String?> header(Uri url) async {
    asked.add(url);
    return value;
  }

  @override
  Future<void> flush() async {}

  @override
  Future<void> clear() async => value = null;
}

void main() {
  group('BrowserSession.fromCookie', () {
    test('ends where the token says', () {
      final session = BrowserSession.fromCookie(
        host: 'printers.example.com',
        cookie: _jwt({'exp': _expSeconds}),
      )!;
      expect(session.expiresAt, _expiry);
      expect(session.host, 'printers.example.com');
      expect(session.headers, {
        'Cookie': 'CF_Authorization=${_jwt({'exp': _expSeconds})}',
      });
    });

    test('is nothing for a cookie that cannot be told to expire', () {
      for (final cookie in [
        '',
        'opaque',
        'a.b',
        _jwt({'sub': 'u'}),
      ]) {
        expect(
          BrowserSession.fromCookie(host: 'h.example.com', cookie: cookie),
          isNull,
          reason: cookie,
        );
      }
    });

    test('is nothing without a host', () {
      expect(
        BrowserSession.fromCookie(host: '', cookie: _jwt({'exp': _expSeconds})),
        isNull,
      );
    });

    test('has ended at its expiry, not a moment before', () {
      final session = BrowserSession.fromCookie(
        host: 'h.example.com',
        cookie: _jwt({'exp': _expSeconds}),
      )!;
      expect(
        session.isExpired(_expiry.subtract(const Duration(seconds: 1))),
        isFalse,
      );
      expect(session.isExpired(_expiry), isTrue);
      expect(session.isExpired(_expiry.add(const Duration(days: 1))), isTrue);
    });
  });

  group('cookieValues', () {
    test('finds a cookie among others', () {
      expect(
        cookieValues('a=1; CF_Authorization=tok; c=3', 'CF_Authorization'),
        ['tok'],
      );
      expect(cookieValues('CF_Authorization=tok', 'CF_Authorization'), ['tok']);
    });

    test('keeps every one, in the order given', () {
      expect(cookieValues('k=old; a=1; k=new', 'k'), ['old', 'new']);
    });

    test('keeps a value that holds an equals sign', () {
      expect(cookieValues('k=a=b==', 'k'), ['a=b==']);
    });

    test('matches the whole name only', () {
      expect(
        cookieValues(
          'X_CF_Authorization=no; CF_Authorization_2=no',
          'CF_Authorization',
        ),
        isEmpty,
      );
    });

    test('is empty for nothing, an empty value and a header without it', () {
      expect(cookieValues(null, 'k'), isEmpty);
      expect(cookieValues('', 'k'), isEmpty);
      expect(cookieValues('k=', 'k'), isEmpty);
      expect(cookieValues('a=1; b=2', 'k'), isEmpty);
      expect(cookieValues('junk; ;', 'k'), isEmpty);
    });

    test('tolerates the spacing a browser uses', () {
      expect(
        cookieValues(' a=1 ;CF_Authorization = tok ', 'CF_Authorization'),
        ['tok'],
      );
    });
  });

  group('BrowserSession.fromHeader', () {
    const host = 'printers.example.com';
    BrowserSession? of(String? header, [Set<String> without = const {}]) =>
        BrowserSession.fromHeader(host: host, header: header, without: without);

    test('keeps every cookie as it came, two of one name included', () {
      const header = 'authentik_proxy_a=x=y; _oauth2_proxy_0=1; k=old; k=new';
      final session = of(header)!;
      expect(session.headers, {'Cookie': header});
      expect(session.cookie, isNull);
      expect(session.expiresAt, isNull);
      expect(session.isExpired(DateTime.utc(3000)), isFalse);
      expect(session.isFixed, isFalse);
    });

    test("leaves the server's own out", () {
      expect(of('2fa_challenge=1; s=2', {'2fa_challenge'})!.cookies, 's=2');
      expect(of('2fa_challenge=1', {'2fa_challenge'}), isNull);
    });

    test('is nothing for nothing', () {
      for (final header in [null, '', 'junk; ;', 'a=']) {
        expect(of(header), isNull);
      }
      expect(BrowserSession.fromHeader(host: '', header: 'a=1'), isNull);
    });

    test('leaves out what a header cannot hold', () {
      expect(of('a=1\r\nHost: evil; b=2; ż=3; c=ż')!.cookies, 'b=2');
    });

    test("Cloudflare's token gives the end, and its companion stays", () {
      final earlier = _jwt({'exp': _expSeconds - 3600});
      final latest = _jwt({'exp': _expSeconds});
      for (final tokens in [
        [earlier, latest, 'opaque'],
        ['opaque', latest, earlier],
      ]) {
        final header = [
          'CF_Binding=b',
          for (final token in tokens) 'CF_Authorization=$token',
        ].join('; ');
        final session = of(header)!;
        expect(session.cookie, latest);
        expect(session.expiresAt, _expiry);
        expect(session.cookies, 'CF_Authorization=$latest; CF_Binding=b');
      }
    });

    test('survives its own JSON, and an older version reads what it can', () {
      final token = _jwt({'exp': _expSeconds});
      final alone = of('CF_Authorization=$token')!;
      final bound = of('CF_Authorization=$token; CF_Binding=b')!;
      final other = of('authentik=a; b=2')!;
      for (final session in [alone, bound, other]) {
        final json =
            jsonDecode(jsonEncode(session.toJson())) as Map<String, dynamic>;
        expect(GatewayCredential.fromJson(json), session);
      }
      expect(alone.toJson(), {
        'kind': 'browser_session',
        'host': host,
        'cookie': token,
        'expiresAt': _expiry.millisecondsSinceEpoch,
      });
      expect(bound.toJson(), containsPair('cookie', token));
      expect(other.toJson()['kind'], 'cookies');
    });

    test(
      'a Cloudflare session with unusable extra cookies keeps its token',
      () {
        final json = BrowserSession.fromCookie(
          host: host,
          cookie: _jwt({'exp': _expSeconds}),
        )!.toJson();
        final read = GatewayCredential.fromJson({...json, 'cookies': 1});
        expect((read! as BrowserSession).cookie, json['cookie']);
      },
    );

    test('a token that names no end is no Cloudflare session', () {
      final session = BrowserSession.fromHeader(
        host: host,
        header: 'CF_Authorization=opaque',
      )!;
      expect(session.cookie, isNull);
      expect(session.cookies, 'CF_Authorization=opaque');
    });

    test('unusable cookies in storage read as none', () {
      for (final cookies in [
        null,
        '',
        'junk',
        1,
        <String>['a=1'],
      ]) {
        expect(
          GatewayCredential.fromJson({
            'kind': 'cookies',
            'host': host,
            'cookies': cookies,
          }),
          isNull,
        );
      }
    });
  });

  group('GatewaySignIn.check', () {
    final now = DateTime.utc(2026, 11, 24, 9);
    late _FakeJar jar;
    late List<(Uri, GatewayCredential?)> asked;
    var verdict = GatewayVerdict.server;
    late bool Function(GatewayCredential? sent) accepts;

    setUp(() {
      asked = [];
      accepts = (_) => true;
      verdict = GatewayVerdict.server;
    });

    Future<BrowserSession?> check(
      String? header, [
      String server = 'https://printers.example.com:8443/bambuddy',
    ]) => GatewaySignIn(
      server: Uri.parse(server),
      jar: jar = _FakeJar(header),
      now: () => now,
      serverCookies: const {'2fa_challenge'},
      identify: (server, sent) async {
        asked.add((server, sent));
        return accepts(sent) ? verdict : GatewayVerdict.someoneElse;
      },
    ).check();

    test('asks nobody while the store holds nothing of the gateway', () async {
      expect(await check(null), isNull);
      expect(await check('2fa_challenge=1'), isNull);
      expect(asked, isEmpty);
    });

    test('is the session once the server answers to its cookies', () async {
      final session = (await check('s=1; 2fa_challenge=x'))!;
      expect(session.host, 'printers.example.com');
      expect(session.cookies, 's=1');
      expect(jar.asked, [
        Uri.parse('https://printers.example.com:8443/bambuddy/'),
      ]);
      expect(asked, [
        (Uri.parse('https://printers.example.com:8443/bambuddy'), session),
      ]);
    });

    test('a cookie set before anyone signed in is not one', () async {
      for (final answer in [
        GatewayVerdict.someoneElse,
        GatewayVerdict.noAnswer,
      ]) {
        verdict = answer;
        expect(await check('authentik_proxy=1'), isNull);
      }
    });

    test('a token that has ended is not asked about', () async {
      final ended = _jwt({'exp': _expSeconds - 24 * 3600});
      expect(await check('CF_Authorization=$ended'), isNull);
      expect(asked, isEmpty);
    });

    test("an ended token does not hide another gateway's cookies", () async {
      final ended = _jwt({'exp': _expSeconds - 24 * 3600});
      final session = await check('CF_Authorization=$ended; authentik=1');
      expect(session!.cookies, 'authentik=1');
      expect(session.expiresAt, isNull);
      expect(asked, hasLength(1));
    });

    test('of two good tokens the one the server answers to', () async {
      final here = _jwt({'exp': _expSeconds});
      final elsewhere = _jwt({'exp': _expSeconds + 3600});
      accepts = (sent) => (sent! as BrowserSession).cookie == here;
      final session = await check(
        'CF_Authorization=$elsewhere; CF_Authorization=$here; b=1',
      );
      expect(session!.cookies, 'CF_Authorization=$here; b=1');
    });

    test(
      "a token the gateway does not need is no end of its session",
      () async {
        final other = _jwt({'exp': _expSeconds});
        final session = await check('CF_Authorization=$other; authentik=1');
        expect(session!.cookies, 'authentik=1');
        expect(session.expiresAt, isNull);
      },
    );

    test('of two tokens that both open it the one that ends last', () async {
      final early = _jwt({'exp': _expSeconds});
      final late = _jwt({'exp': _expSeconds + 3600});
      accepts = (sent) => (sent! as BrowserSession).cookie != null;
      final session = await check(
        'CF_Authorization=$early; CF_Authorization=$late; CF_Binding=b',
      );
      expect(session!.cookies, 'CF_Authorization=$late; CF_Binding=b');
    });

    test('a lone token is asked about once', () async {
      final token = _jwt({'exp': _expSeconds});
      expect((await check('CF_Authorization=$token'))!.cookie, token);
      expect(asked, hasLength(1));
    });

    test('a server that does not answer is asked once', () async {
      verdict = GatewayVerdict.noAnswer;
      final token = _jwt({'exp': _expSeconds});
      expect(await check('CF_Authorization=$token; b=1'), isNull);
      expect(asked, hasLength(1));
    });
  });
}
