import 'dart:convert';
import 'dart:io';

import 'package:app_util/app_util.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter_test/flutter_test.dart';

// Test-only certificates, valid for localhost and 127.0.0.1.
List<int> _fixture(String name) =>
    File('test/fixtures/tls/$name').readAsBytesSync();

void main() {
  final ca = CustomCa.parse('ca.pem', _fixture('ca.pem'))!;

  group('parse', () {
    test('keeps the certificates of a bundle and drops the key', () {
      final bundle = [..._fixture('server.key'), ..._fixture('ca.pem')];
      expect(CustomCa.parse('ca.pem', bundle), ca);
    });

    test('reads DER as the same certificate', () {
      final der = base64.decode(
        ca.pem.split('\n').where((line) => !line.startsWith('-')).join(),
      );
      expect(CustomCa.parse('ca.pem', der), ca);
    });

    test('refuses no certificate, a key alone and an oversized file', () {
      expect(CustomCa.parse('empty.pem', []), isNull);
      expect(CustomCa.parse('bad.pem', utf8.encode('nonsense')), isNull);
      expect(CustomCa.parse('key.pem', _fixture('server.key')), isNull);
      final padding = List.filled(CustomCa.maxBytes, 0);
      expect(
        CustomCa.parse('big.pem', [...padding, ..._fixture('ca.pem')]),
        isNull,
      );
    });
  });

  test('a stored entry that does not load is null, not an error', () {
    expect(CustomCa.fromJson(ca.toJson()), ca);
    expect(CustomCa.fromJson(null), isNull);
    expect(CustomCa.fromJson({'name': 'ca.pem', 'pem': 'broken'}), isNull);
    expect(CustomCa.fromJson({'name': 1}), isNull);
  });

  test('a stored entry keeps certificates only', () {
    final key = utf8.decode(_fixture('server.key'));
    final stored = CustomCa.fromJson({
      'name': 'ca.pem',
      'pem': '$key${ca.pem}',
    });
    expect(stored, ca);
  });

  test(
    'an untrusted server is a bad certificate until its CA is given',
    () async {
      final server = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4,
        0,
        SecurityContext()
          ..useCertificateChainBytes(_fixture('server.pem'))
          ..usePrivateKeyBytes(_fixture('server.key')),
      );
      addTearDown(() => server.close(force: true));
      server.listen((request) => request.response.close());
      final url = 'https://127.0.0.1:${server.port}/';

      await expectLater(
        Dio().get<void>(url),
        throwsA(
          isA<DioException>().having(
            classifyDioException,
            'failure',
            DioFailure.badCertificate,
          ),
        ),
      );

      final trusting = Dio()
        ..httpClientAdapter = IOHttpClientAdapter(
          createHttpClient: () => HttpClient(context: ca.context),
        );
      expect((await trusting.get<void>(url)).statusCode, 200);
    },
  );

  test('another handshake failure is not a bad certificate', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) => request.response.close());

    await expectLater(
      Dio().get<void>('https://127.0.0.1:${server.port}/'),
      throwsA(
        isA<DioException>().having(
          classifyDioException,
          'failure',
          DioFailure.unknown,
        ),
      ),
    );
  });
}
