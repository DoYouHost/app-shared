import 'package:app_gateway/app_gateway.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

final _token = ServiceToken(
  host: 'printers.example.com',
  clientId: 'abc.access',
  clientSecret: 's3cret',
);

const _signIn = 'https://team.cloudflareaccess.com/cdn-cgi/access/login/x';

/// Answers with [status], pointing at [location] when it has one.
class _Answer implements HttpClientAdapter {
  _Answer(this.status, [this.location]);

  final int status;
  final String? location;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    '',
    status,
    headers: {
      if (location case final to?) 'location': [to],
    },
  );

  @override
  void close({bool force = false}) {}
}

void main() {
  GatewayCredential? presented;
  final ended = <(String, bool)>[];
  final accepted = <String>[];

  setUp(() {
    presented = null;
    ended.clear();
    accepted.clear();
    GatewaySessionSignal.listener = (host, token) => ended.add((host, token));
    GatewaySessionSignal.acceptedListener = accepted.add;
    addTearDown(() {
      GatewaySessionSignal.listener = null;
      GatewaySessionSignal.acceptedListener = null;
    });
  });

  Future<Object?> get(String url, _Answer answer) async {
    final dio = Dio()
      ..httpClientAdapter = answer
      ..interceptors.add(
        GatewayProbe(
          presented: () => presented,
          errorFor: (refusal) => refusal,
        ),
      );
    try {
      return await dio.get<void>(url);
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
        await get('https://printers.example.com/x', _Answer(401))
            as DioException;
    expect(error.response?.statusCode, 401);
    expect(accepted, hasLength(2), reason: 'an error is an answer too');
  });

  test('a redirect elsewhere is left alone and proves nothing', () async {
    presented = _token;
    final error =
        await get(
              'https://printers.example.com/x',
              _Answer(302, 'https://other.example.com/'),
            )
            as DioException;
    expect(error.response?.statusCode, 302);
    expect(ended, isEmpty);
    expect(accepted, isEmpty);
  });
}
