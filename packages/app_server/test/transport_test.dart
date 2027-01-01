import 'dart:convert';
import 'dart:io';

import 'package:app_gateway/app_gateway.dart';
import 'package:app_server/app_server.dart';
import 'package:flutter_test/flutter_test.dart';

// Test-only certificates, valid for localhost and 127.0.0.1.
List<int> _fixture(String name) =>
    File('test/fixtures/tls/$name').readAsBytesSync();

SecurityContext _trusting() =>
    SecurityContext()..setTrustedCertificatesBytes(_fixture('ca.pem'));

void main() {
  late HttpServer a;
  late HttpServer b;
  late TransportTable table;
  late HttpClient client;

  /// `<server> <client id header> <user agent>` of each request.
  final heard = <String>[];

  /// Where server A redirects `/away`.
  late Uri away;

  Future<HttpServer> serve(String name) async {
    final server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      SecurityContext()
        ..useCertificateChainBytes(_fixture('server.pem'))
        ..usePrivateKeyBytes(_fixture('server.key')),
    );
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      heard.add(
        '$name ${request.headers.value('cf-access-client-id')} '
        '${request.headers.value('user-agent')}',
      );
      if (request.uri.path == '/away') {
        request.response.statusCode = 302;
        request.response.headers.set('location', '$away');
      } else {
        request.response.write(name);
      }
      await request.response.close();
    });
    return server;
  }

  Uri url(HttpServer server, [String path = '/']) =>
      Uri.parse('https://127.0.0.1:${server.port}$path');

  Future<String> read(Uri target) async {
    final response = await (await client.getUrl(target)).close();
    return '${response.statusCode} '
        '${await response.transform(utf8.decoder).join()}';
  }

  setUp(() async {
    // The test binding answers every HttpClient with a canned 400.
    final mocked = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = mocked);
    heard.clear();
    a = await serve('a');
    b = await serve('b');
    table = TransportTable();
    HttpOverrides.global = ServerHttpOverrides(table);
    client = HttpClient()..userAgent = 'app';
    addTearDown(() => client.close(force: true));
  });

  test('the overrides route every client', () {
    expect(client, isA<RoutingHttpClient>());
  });

  test('a CA for origin A is not used for B', () async {
    table.set(url(a), AddressTransport(context: _trusting()));
    expect(await read(url(a)), '200 a');
    await expectLater(read(url(b)), throwsA(isA<HandshakeException>()));
  });

  test('nor carried there by a redirect', () async {
    table.set(url(a), AddressTransport(context: _trusting()));
    away = url(b);
    expect(await read(url(a, '/away')), '302 ');
    expect(heard, hasLength(1));
  });

  test('a long-lived client follows every change of the table', () async {
    await expectLater(read(url(a)), throwsA(isA<HandshakeException>()));
    final context = _trusting();
    GatewayCredential token(String id) =>
        ServiceToken(host: '127.0.0.1', clientId: id, clientSecret: 's');
    for (final id in ['one', 'two']) {
      table.set(
        url(a),
        AddressTransport(context: context, credential: token(id)),
      );
      expect(await read(url(a)), '200 a');
    }
    table.set(url(a), null);
    await expectLater(read(url(a)), throwsA(isA<HandshakeException>()));
    expect(heard, ['a one app', 'a two app']);
  });

  test('a credential stays with its origin', () async {
    final context = _trusting();
    table
      ..set(
        url(a),
        AddressTransport(
          context: context,
          credential: ServiceToken(
            host: '127.0.0.1',
            clientId: 'id',
            clientSecret: 's',
          ),
        ),
      )
      ..set(url(b), AddressTransport(context: context));
    await read(url(a));
    await read(url(b));
    expect(heard, ['a id app', 'b null app']);
  });

  group('the fallback', () {
    AddressTransport other(String id) => AddressTransport(
      context: _trusting(),
      credential: ServiceToken(
        host: '127.0.0.1',
        clientId: id,
        clientSecret: 's',
      ),
    );

    test('serves an origin without an entry, and only that one', () async {
      table
        ..set(url(a), const AddressTransport())
        ..fallback = other('fallback');
      expect(await read(url(b)), '200 b');
      await expectLater(read(url(a)), throwsA(isA<HandshakeException>()));
      expect(heard, ['b fallback app']);
      expect(table.entryOf(url(b)), isNull);
    });

    test('a long-lived client follows its change and its removal', () async {
      table.fallback = other('one');
      await read(url(a));
      table.fallback = other('two');
      await read(url(a));
      table.fallback = null;
      await expectLater(read(url(a)), throwsA(isA<HandshakeException>()));
      expect(heard, ['a one app', 'a two app']);
    });

    test('a redirect is followed, as by a plain client', () async {
      table.fallback = AddressTransport(context: _trusting());
      away = url(b);
      expect(await read(url(a, '/away')), '200 b');
    });

    test('an entry set or removed is a new version over any fallback', () {
      final target = url(a);
      final seen = <int>{table.versionOf(target)};
      table.fallback = other('one');
      expect(seen.add(table.versionOf(target)), isTrue);
      table.set(target, other('own'));
      expect(seen.add(table.versionOf(target)), isTrue);
      table.fallback = table.fallback;
      expect(seen.contains(table.versionOf(target)), isTrue);
      table.set(target, null);
      expect(seen.add(table.versionOf(target)), isTrue);
    });
  });

  test('properties reach clients made before and after', () async {
    table
      ..set(url(a), AddressTransport(context: _trusting()))
      ..set(url(b), AddressTransport(context: _trusting()));
    await read(url(a));
    client
      ..userAgent = 'later'
      ..autoUncompress = false
      ..connectionTimeout = const Duration(seconds: 9);
    await read(url(a));
    await read(url(b));
    expect(heard, ['a null app', 'a null later', 'b null later']);
    expect(client.userAgent, 'later');
    expect(client.autoUncompress, isFalse);
    expect(client.connectionTimeout, const Duration(seconds: 9));
  });

  test('closed is closed', () async {
    client.close();
    await expectLater(client.getUrl(url(a)), throwsStateError);
  });

  test('a WebSocket URL counts as its http origin', () {
    final transport = AddressTransport(context: _trusting());
    table.set(Uri.parse('wss://Example.test/ws'), transport);
    expect(table[Uri.parse('https://example.test:443/a')], transport);
    expect(table[Uri.parse('http://example.test/a')], isNull);
    expect(table[Uri.parse('https://example.test:444')], isNull);
    table.set(Uri.parse('https://example.test'), transport);
    expect(table.versionOf(Uri.parse('https://example.test')), 1);
  });
}
