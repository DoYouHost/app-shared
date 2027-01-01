import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_server/app_server.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

/// Answers by host: an entry in [down] fails that way.
class _Adapter implements HttpClientAdapter {
  final down = <String, Object>{};
  final sent = <String>[];
  int unauthorized = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    sent.add('${options.method} ${options.uri}');
    final failure = down[options.uri.host];
    if (failure is DioExceptionType) {
      throw DioException(requestOptions: options, type: failure);
    }
    if (failure != null) throw failure;
    final status = unauthorized-- > 0 ? 401 : 200;
    return ResponseBody.fromString(
      jsonEncode({'host': options.uri.host}),
      status,
      headers: {
        'content-type': ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Retries once after a 401, as an application's auth interceptor does.
class _Auth extends Interceptor {
  _Auth(this.dio);

  final Dio dio;
  int errors = 0;

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    errors++;
    if (err.response?.statusCode != 401) return handler.next(err);
    try {
      handler.resolve(await dio.fetch<dynamic>(err.requestOptions));
    } on DioException catch (again) {
      handler.reject(again);
    }
  }
}

void main() {
  const local = '192.168.1.2';
  late FakeNetwork network;
  late AddressSelector selector;
  late _Adapter adapter;
  late Dio dio;
  late _Auth auth;

  setUp(() async {
    network = FakeNetwork();
    selector = AddressSelector(
      addresses: [home, remote],
      network: network,
      probe: (_) async => true,
    );
    adapter = _Adapter();
    dio = Dio()..httpClientAdapter = adapter;
    auth = _Auth(dio);
    dio.interceptors.addAll([auth, AddressInterceptor(dio, selector)]);
    await selector.start();
    addTearDown(selector.dispose);
  });

  test('a request waits for the new network to be judged', () async {
    network.gate = Completer();
    network.move(const OnWifi('Home'));
    final answer = dio.get<dynamic>('/a');
    await pumpEventQueue();
    expect(adapter.sent, isEmpty);

    network.gate!.complete(const OnWifi('Home'));
    await answer;
    expect(adapter.sent, ['GET http://$local:8000/a']);
  });

  test('one slow answer does not leave the local address', () async {
    adapter.down[local] = DioExceptionType.receiveTimeout;
    await expectLater(dio.get<dynamic>('/slow'), throwsA(isA<DioException>()));
    expect(adapter.sent, hasLength(1));
    expect(selector.current, home);
  });

  test('an answer that took too long to decode is not a failure', () async {
    adapter.down[local] = DioExceptionType.transformTimeout;
    await expectLater(dio.get<dynamic>('/big'), throwsA(isA<DioException>()));
    expect(adapter.sent, hasLength(1));
    expect(selector.current, home);
  });

  test('the base URL is the current address at request time', () async {
    final first = await dio.get<dynamic>('/a');
    expect(first.requestOptions.baseUrl, home.url);
    network.move(const NotOnWifi());
    final second = await dio.get<dynamic>('/a');
    expect(second.requestOptions.baseUrl, remote.url);
  });

  test('an absolute URL is left alone and reports nothing', () async {
    adapter.down['other.test'] = DioExceptionType.connectionError;
    await expectLater(
      dio.get<dynamic>('http://other.test/a'),
      throwsA(isA<DioException>()),
    );
    expect(adapter.sent, ['GET http://other.test/a']);
    expect(selector.current, home);
  });

  for (final method in ['GET', 'HEAD']) {
    test('$method is repeated once on the default address', () async {
      adapter.down[local] = DioExceptionType.connectionTimeout;
      final response = await dio.request<Map<String, dynamic>>(
        '/a',
        options: Options(method: method),
      );
      expect(response.realUri.host, 'example.test');
      expect(adapter.sent, [
        '$method ${home.url}/a',
        '$method ${remote.url}/a',
      ]);
    });
  }

  for (final method in ['POST', 'PUT', 'PATCH', 'DELETE']) {
    test('$method is not repeated and keeps its error', () async {
      adapter.down[local] = DioExceptionType.connectionError;
      await expectLater(
        dio.request<dynamic>('/a', options: Options(method: method)),
        throwsA(
          isA<DioException>().having(
            (e) => e.requestOptions.baseUrl,
            'address',
            home.url,
          ),
        ),
      );
      expect(adapter.sent, ['$method ${home.url}/a']);
      expect(selector.current, remote);
    });
  }

  test('both addresses down: two tries, the second error', () async {
    adapter.down[local] = DioExceptionType.connectionError;
    adapter.down['example.test'] = DioExceptionType.receiveTimeout;
    await expectLater(
      dio.get<dynamic>('/a'),
      throwsA(
        isA<DioException>().having(
          (e) => e.type,
          'type',
          DioExceptionType.receiveTimeout,
        ),
      ),
    );
    // The failed default sends the selector back to the local one, but this
    // request is not sent a third time.
    expect(adapter.sent, hasLength(2));
  });

  test('a failed default is repeated on the local one once found', () async {
    await selector.reportFailure(home);
    adapter.down['example.test'] = DioExceptionType.connectionError;
    final response = await dio.get<dynamic>('/a');
    expect(response.data, {'host': local});
    expect(adapter.sent, hasLength(2));
  });

  test('a bad certificate counts as unreachable', () async {
    adapter.down[local] = const HandshakeException(
      'handshake',
      OSError('CERTIFICATE_VERIFY_FAILED'),
    );
    await dio.get<dynamic>('/a');
    expect(selector.current, remote);
  });

  test('a cancelled request and a plain refusal report nothing', () async {
    final token = CancelToken()..cancel();
    await expectLater(
      dio.get<dynamic>('/a', cancelToken: token),
      throwsA(isA<DioException>()),
    );
    adapter.down[local] = DioExceptionType.cancel;
    await expectLater(dio.get<dynamic>('/a'), throwsA(isA<DioException>()));
    expect(selector.current, home);
  });

  test('a repeat after a 401 goes to the current address', () async {
    adapter.unauthorized = 1;
    await dio.get<dynamic>('/a');
    expect(adapter.sent, hasLength(2));

    adapter.sent.clear();
    adapter.unauthorized = 1;
    adapter.down[local] = DioExceptionType.connectionError;
    auth.errors = 0;
    final response = await dio.get<dynamic>('/a');
    expect(response.data, {'host': 'example.test'});
    expect(adapter.sent, [
      'GET ${home.url}/a',
      'GET ${remote.url}/a',
      'GET ${remote.url}/a',
    ]);
    // The original failure and the repeat's 401, neither seen twice.
    expect(auth.errors, 2);
  });
}
