import 'dart:async';

import 'package:app_gateway/app_gateway.dart';
import 'package:dio/dio.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

final _token = ServiceToken(
  host: 'printers.example.com',
  clientId: 'abc.access',
  clientSecret: 's3cret',
);

const _signIn = 'https://team.cloudflareaccess.com/cdn-cgi/access/login/x';

/// Answers with [status], pointing at [location] when it has one, having come by
/// [hops] when it was redirected.
class _Answer implements HttpClientAdapter {
  _Answer(
    this.status, [
    this.location,
    this.body = '',
    this.type = 'application/json',
    this.hops = const [],
  ]);

  final int status;
  final String? location;
  final String body;
  final String type;
  final List<String> hops;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async =>
      ResponseBody.fromString(
          body,
          status,
          headers: {
            'content-type': [type],
            if (location case final to?) 'location': [to],
          },
        )
        ..redirects = [
          for (final hop in hops) RedirectRecord(302, 'GET', Uri.parse(hop)),
        ];

  @override
  void close({bool force = false}) {}
}

void main() {
  GatewayCredential? presented;
  final ended = <(String, bool)>[];
  final accepted = <String>[];
  final asked = <(Uri, GatewayCredential?)>[];
  late Future<GatewayVerdict> Function() verdict;

  setUp(() {
    presented = null;
    asked.clear();
    verdict = () async => GatewayVerdict.someoneElse;
    ended.clear();
    accepted.clear();
    GatewaySessionSignal.listener = (host, token) => ended.add((host, token));
    GatewaySessionSignal.acceptedListener = accepted.add;
    addTearDown(() {
      GatewaySessionSignal.listener = null;
      GatewaySessionSignal.acceptedListener = null;
    });
  });

  // One for every client, as an application holds one per isolate.
  final check = GatewayCheck(
    presented: () => presented,
    identify: (server, sent) {
      asked.add((server, sent));
      return verdict();
    },
    isServerAnswer: (body) => body is Map && body.containsKey('detail'),
  );

  Dio dioFor(HttpClientAdapter adapter) => Dio()
    ..httpClientAdapter = adapter
    ..interceptors.add(
      GatewayProbe(
        check: check,
        serverOf: (request) => request.uri.host == 'relay.example.net'
            ? null
            : request.uri.replace(path: '/base'),
        errorFor: (refusal) => refusal,
        noAnswerFor: (request) => 'nobody',
      ),
    );

  Future<Object?> get(
    String url,
    _Answer answer, {
    ResponseType type = ResponseType.json,
  }) async {
    try {
      return await dioFor(
        answer,
      ).get<dynamic>(url, options: Options(responseType: type));
    } on DioException catch (error) {
      return error;
    }
  }

  test('a refusal without a credential asks for one', () async {
    final error =
        await get('https://Printers.example.com:8443/x', _Answer(302, _signIn))
            as DioException;
    final refusal = error.error! as GatewayRefusal;
    expect(refusal.rejected, isFalse);
    expect(refusal.host, 'printers.example.com');
    expect(refusal.httpsPort, 8443);
    expect(error.response, isNull, reason: "it is not the server's answer");
    expect(ended, isEmpty);
  });

  test('a refusal of the credential in force says it ended', () async {
    presented = _token;
    final error =
        await get('https://printers.example.com/x', _Answer(302, _signIn))
            as DioException;
    expect((error.error! as GatewayRefusal).rejected, isTrue);
    expect(ended, [('printers.example.com', true)]);
  });

  test('an answer to the credential in force says it was accepted', () async {
    presented = _token;
    await get('https://printers.example.com/x', _Answer(200));
    expect(accepted, ['printers.example.com']);
    final error =
        await get(
              'https://printers.example.com/x',
              _Answer(401, null, '{"detail":"expired"}'),
            )
            as DioException;
    expect(error.response?.statusCode, 401);
    expect(accepted, hasLength(2), reason: 'an error is an answer too');
    expect(asked, isEmpty, reason: 'neither is a suspect');
  });

  const url = 'https://printers.example.com/api/x';
  const page = '<html>Sign in</html>';

  // What each gateway answered on a real bench to a request it did not accept.
  final refusals = {
    'Authentik': _Answer(
      302,
      'https://auth.example.com/application/o/authorize/?client_id=x',
    ),
    'Authentik, followed': _Answer(200, null, page, 'text/html', [
      'https://auth.example.com/application/o/authorize/?client_id=x',
      'https://auth.example.com/if/flow/default/',
    ]),
    'Authelia': _Answer(
      401,
      'https://auth.example.com/?rd=x',
      page,
      'text/html; charset=utf-8',
    ),
    'Authelia, wrong Basic': _Answer(
      401,
      null,
      '401 Unauthorized',
      'text/plain',
    ),
    'Tinyauth': _Answer(401, null, '{"message":"Unauthorized","status":401}'),
    'oauth2-proxy': _Answer(403, null, page, 'text/html'),
    'oauth2-proxy, JSON': _Answer(401, null, '{}'),
    'Cloudflare, strict': _Answer(403, null, page, 'text/html'),
    'a refusal of a HEAD': _Answer(401),
  };
  for (final MapEntry(key: name, value: answer) in refusals.entries) {
    test('$name asks for a credential, and refuses a wrong one', () async {
      var error = await get(url, answer) as DioException;
      expect((error.error! as GatewayRefusal).rejected, isFalse);
      expect((error.error! as GatewayRefusal).host, 'printers.example.com');
      expect(error.response, isNull);
      expect(ended, isEmpty);

      presented = _token;
      error = await get(url, answer) as DioException;
      expect((error.error! as GatewayRefusal).rejected, isTrue);
      expect(error.response, isNull);
      expect(ended, [('printers.example.com', true)]);
      expect(accepted, isEmpty);
      expect(asked, [
        (Uri.parse('https://printers.example.com/base'), null),
        (Uri.parse('https://printers.example.com/base'), _token),
      ]);
    });

    test('$name stands as it came when the server vouches for it', () async {
      verdict = () async => GatewayVerdict.server;
      presented = _token;
      final result = await get(url, answer);
      final response = result is DioException
          ? result.response
          : result as Response<dynamic>;
      expect(response?.statusCode, answer.status);
      expect(ended, isEmpty);
    });

    test('$name is a silence when nobody can say', () async {
      for (final failed in <Future<GatewayVerdict> Function()>[
        () async => GatewayVerdict.noAnswer,
        () => Future.error('no route'),
        () => throw StateError('no route'),
      ]) {
        verdict = failed;
        presented = _token;
        final error = await get(url, answer) as DioException;
        expect(error.error, 'nobody');
        expect(error.response, isNull);
        expect(ended, isEmpty);
      }
    });
  }

  test('a page is a suspect only when a credential went with it', () async {
    final answer = _Answer(200, null, page, 'text/html');
    expect(await get(url, answer), isA<Response<dynamic>>());
    expect(asked, isEmpty);

    presented = _token;
    expect(await get(url, answer), isA<DioException>());
    expect(asked, hasLength(1));
  });

  test("the server's own refusals and failures ask nobody", () async {
    presented = _token;
    for (final answer in [
      _Answer(401, null, '{"detail":"expired"}'),
      _Answer(403, null, '{"detail":"no permission"}'),
      _Answer(404, null, '{"detail":"Not Found"}'),
      _Answer(500, null, page, 'text/html'),
      _Answer(502, null, page, 'text/html'),
      _Answer(302, 'https://printers.example.com/elsewhere'),
    ]) {
      final error = await get(url, answer) as DioException;
      expect(error.response?.statusCode, answer.status);
    }
    expect(asked, isEmpty);
    expect(ended, isEmpty);
  });

  test('a 5xx, a 429, a page or a redirect proves no acceptance', () async {
    presented = _token;
    verdict = () async => GatewayVerdict.server;
    await get(url, _Answer(502));
    await get(url, _Answer(429));
    await get(url, _Answer(200, null, page, 'text/html'));
    await get(url, _Answer(302, 'https://other.example.com/'));
    await get(url, _Answer(403));
    expect(accepted, isEmpty);
  });

  test('the move to https is not a redirect elsewhere', () async {
    final moved = _Answer(200, null, '{}', 'application/json', [
      'https://printers.example.com/api/x',
    ]);
    expect(
      await get('http://printers.example.com/api/x', moved),
      isA<Response<dynamic>>(),
    );
    expect(asked, isEmpty);
  });

  test('a gateway met after it is asked about on https', () async {
    presented = _token;
    final error =
        await get(
              'http://printers.example.com:8000/api/x',
              _Answer(200, null, page, 'text/html', [
                'https://printers.example.com:8443/api/x',
                'https://auth.example.com/login',
              ]),
            )
            as DioException;
    // The first request was plain http, so the credential never left.
    expect(asked, [
      (Uri.parse('https://printers.example.com:8443/base'), null),
    ]);
    final refusal = error.error! as GatewayRefusal;
    expect(refusal.rejected, isFalse);
    expect(refusal.httpsPort, 8443);
    expect(ended, isEmpty);
  });

  test('a request for something else is left alone', () async {
    final error =
        await get('https://relay.example.net/x', _Answer(403)) as DioException;
    expect(error.response?.statusCode, 403);
    expect(asked, isEmpty);
  });

  test('twenty suspects at once ask once, and two in a row twice', () async {
    presented = _token;
    final out = Completer<GatewayVerdict>();
    verdict = () => out.future;
    final all = [for (var i = 0; i < 20; i++) get(url, _Answer(401))];
    await pumpEventQueue();
    expect(asked, hasLength(1));
    out.complete(GatewayVerdict.someoneElse);
    for (final error in await Future.wait(all)) {
      expect((error! as DioException).error, isA<GatewayRefusal>());
    }

    await get(url, _Answer(401));
    expect(asked, hasLength(2), reason: 'a finished verdict is not reused');
  });

  test(
    'suspects with another credential ask a question of their own',
    () async {
      final out = Completer<GatewayVerdict>();
      verdict = () => out.future;
      final bare = get(url, _Answer(401));
      await pumpEventQueue();
      presented = _token;
      final carrying = get(url, _Answer(401));
      await pumpEventQueue();
      expect(asked.map((a) => a.$2), [null, _token]);
      out.complete(GatewayVerdict.server);
      await Future.wait([bare, carrying]);
    },
  );

  test('a credential replaced meanwhile is not said to have ended', () async {
    presented = _token;
    verdict = () async {
      presented = null;
      return GatewayVerdict.someoneElse;
    };
    final error = await get(url, _Answer(401)) as DioException;
    expect((error.error! as GatewayRefusal).rejected, isTrue);
    expect(ended, isEmpty);
  });

  test('a suspect that joined a question does not trust its "server"', () async {
    // The session ends after the question was answered and before the answer is
    // read: the second 401 is the gateway's.
    presented = _token;
    final first = Completer<GatewayVerdict>();
    verdict = () => first.future;
    final early = get(url, _Answer(401));
    await pumpEventQueue();
    final late = get(url, _Answer(401));
    await pumpEventQueue();
    expect(asked, hasLength(1));

    verdict = () async => GatewayVerdict.someoneElse;
    first.complete(GatewayVerdict.server);
    expect((await early as DioException).response?.statusCode, 401);
    expect((await late as DioException).error, isA<GatewayRefusal>());
    expect(asked, hasLength(2));
  });

  test('a question that never ends is a silence, and is forgotten', () {
    fakeAsync((async) {
      verdict = () => Completer<GatewayVerdict>().future;
      GatewayVerdict? answer;
      check.judge(Uri.parse(url), null).then((v) => answer = v);
      async.elapse(const Duration(minutes: 1));
      expect(answer, GatewayVerdict.noAnswer);

      verdict = () async => GatewayVerdict.server;
      check.judge(Uri.parse(url), null).then((v) => answer = v);
      async.flushMicrotasks();
      expect(answer, GatewayVerdict.server);
    });
  });

  test('the server is the hop before the gateway, not one after it', () async {
    await get(
      'http://printers.example.com/api/x',
      _Answer(401, null, '', 'text/plain', [
        'https://auth.example.com/login',
        'https://printers.example.com:8443/callback',
      ]),
    );
    expect(asked.single.$1, Uri.parse('http://printers.example.com/base'));
  });

  test(
    'an answer from elsewhere proves nothing about the credential',
    () async {
      presented = ServiceToken(
        host: 'relay.example.net',
        clientId: 'a',
        clientSecret: 'b',
      );
      await get(
        'https://relay.example.net/x',
        _Answer(200, null, '{}', 'application/json', [
          'https://other.example.com/',
        ]),
      );
      expect(accepted, isEmpty);
    },
  );
}
