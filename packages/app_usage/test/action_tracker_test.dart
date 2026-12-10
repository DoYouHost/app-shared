import 'dart:typed_data';

import 'package:app_usage/app_usage.dart';
import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

/// Answers every request with [status].
class _Adapter implements HttpClientAdapter {
  _Adapter(this.status);
  final int status;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString('{}', status);

  @override
  void close({bool force = false}) {}
}

void main() {
  final monday = DateTime(2026, 12, 7, 9);
  final tuesday = DateTime(2026, 12, 8, 9);

  group('reducePath', () {
    test('keeps route words and turns values into :id', () {
      expect(
        UsageActionTracker.reducePath('/api/v1/print-queue/42/start'),
        '/api/v1/print-queue/:id/start',
      );
    });

    test('a UUID, a serial, a file name and a tag never survive', () {
      expect(
        UsageActionTracker.reducePath(
          '/printers/01P00A381200434/files/Benchy v2.3mf/'
          '123e4567-e89b-12d3-a456-426614174000/Kitchen',
        ),
        '/printers/:id/files/:id/:id/:id',
      );
    });

    test('the query string is not part of the path', () {
      expect(
        UsageActionTracker.reducePath(Uri.parse('/queue?name=Secret').path),
        '/queue',
      );
    });

    test('an empty path reduces to nothing', () {
      expect(UsageActionTracker.reducePath(''), '');
      expect(UsageActionTracker.reducePath('/'), '');
    });
  });

  group('as an interceptor', () {
    late FakeTransport transport;
    late UsageReporter reporter;

    Future<Dio> dio(
      int status, {
      RegExp? ignore,
      String baseUrl = 'http://server.test',
      Set<String> valueAfter = const {},
    }) async {
      transport = FakeTransport();
      reporter = UsageReporter(storage: FakeStorage(), transport: transport);
      await reporter.load();
      await reporter.setConsent(UsageConsent.granted);
      return Dio(BaseOptions(baseUrl: baseUrl))
        ..httpClientAdapter = _Adapter(status)
        ..interceptors.add(
          UsageActionTracker(reporter, ignore: ignore, valueAfter: valueAfter),
        );
    }

    Future<List<String>> sentAfter(Future<void> Function() act) async {
      await withClock(Clock.fixed(monday), act);
      await withClock(Clock.fixed(tuesday), reporter.flush);
      return [for (final (id, _) in transport.sent) id];
    }

    test('an accepted write is an action', () async {
      final client = await dio(200);
      final ids = await sentAfter(() => client.post('/queue/7/start'));
      expect(ids, ['action:POST:/queue/:id/start']);
    });

    test('a read is not', () async {
      final client = await dio(200);
      expect(await sentAfter(() => client.get('/queue/7')), isEmpty);
    });

    test('a refused write is not', () async {
      final client = await dio(409);
      final ids = await sentAfter(() async {
        try {
          await client.delete('/queue/7');
        } on DioException {
          // The refusal is the case under test.
        }
      });
      expect(ids, isEmpty);
    });

    test('an ignored path is not, the rest of the app still is', () async {
      final client = await dio(200, ignore: RegExp(r'^/auth/'));
      final ids = await sentAfter(() async {
        await client.post('/auth/refresh');
        await client.put('/settings/queue');
      });
      expect(ids, ['action:PUT:/settings/queue']);
    });

    test(
      'the prefix a server is served under never leaves the phone',
      () async {
        final client = await dio(
          200,
          baseUrl: 'https://home.example.com/my-printers/',
        );
        final ids = await sentAfter(() => client.post('/api/v1/queue/7/start'));
        expect(ids, ['action:POST:/api/v1/queue/:id/start']);
        expect(ids.single.contains('my-printers'), isFalse);
      },
    );

    test('a request to the base URL itself carries nothing of it', () async {
      final client = await dio(200, baseUrl: 'http://h.test/my-printers');
      final ids = await sentAfter(() => client.post(''));
      expect(ids, isEmpty);
    });

    test('a status the client lets through is still not accepted', () async {
      transport = FakeTransport();
      reporter = UsageReporter(storage: FakeStorage(), transport: transport);
      await reporter.load();
      await reporter.setConsent(UsageConsent.granted);
      // `validateStatus` admitting everything sends a 409 to onResponse, not
      // onError; the app's own client never does, a future caller may.
      final client =
          Dio(
              BaseOptions(
                baseUrl: 'http://server.test',
                validateStatus: (_) => true,
              ),
            )
            ..httpClientAdapter = _Adapter(409)
            ..interceptors.add(UsageActionTracker(reporter));
      final ids = await sentAfter(() => client.delete('/queue/7'));
      expect(ids, isEmpty);
    });

    test('a prefix of two segments goes as well', () async {
      final client = await dio(200, baseUrl: 'http://h.test/farm/printers');
      final ids = await sentAfter(() => client.delete('/queue/7'));
      expect(ids, ['action:DELETE:/queue/:id']);
    });

    test(
      'a segment after a value-bearing word is a value, whatever it is',
      () async {
        final client = await dio(200, valueAfter: {'attachments'});
        final ids = await sentAfter(
          () => client.delete('/projects/5/attachments/readme'),
        );
        expect(ids, ['action:DELETE:/projects/:id/attachments/:id']);
      },
    );

    test(
      'without that word it would have gone: the shape is not enough',
      () async {
        final client = await dio(200);
        final ids = await sentAfter(
          () => client.delete('/projects/5/attachments/readme'),
        );
        expect(ids, ['action:DELETE:/projects/:id/attachments/readme']);
      },
    );

    test('before consent nothing is recorded', () async {
      final client = await dio(200);
      await reporter.setConsent(UsageConsent.denied);
      expect(await sentAfter(() => client.post('/queue')), isEmpty);
    });
  });
}
