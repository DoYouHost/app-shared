import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_news_core/app_news_core.dart';
import 'package:dio/dio.dart';

/// The [NewsTransport] over Dio.
///
/// The byte ceiling is enforced while the body is read, never after: a host that
/// lies about its size, or streams without end, must not be able to fill memory.
/// The count is of the bytes Dio hands over, so a compressed body that expands
/// past the ceiling is stopped too.
///
/// A redirect is a refusal. A host moving is announced by the signed feed's
/// mirror list, not by a Location header anybody on the path could add.
class DioNewsTransport {
  DioNewsTransport({
    required this.userAgent,
    Dio? dio,
    this.timeout = const Duration(seconds: 30),
    this.allowPlainHttp = false,
  }) : _dio = dio ?? Dio(BaseOptions(connectTimeout: timeout));

  /// Sent on every request. Cloudflare answers a library's default agent with a
  /// 403 (error 1010), so the application names itself.
  final String userAgent;

  /// How long a host may take to answer, and then to go on sending: the wait for
  /// the headers, and the gap between two chunks of the body. Not the whole
  /// download, a long file over a slow link is not a failure.
  final Duration timeout;

  /// For tests against a local server only; a real host is https.
  final bool allowPlainHttp;
  final Dio _dio;

  /// Pass as `NewsClient(transport: transport.call)`.
  Future<FeedResponse> call(
    Uri uri, {
    String? etag,
    required int maxBytes,
    void Function(int received)? onProgress,
    NewsCancel? cancel,
  }) async {
    if (uri.scheme != 'https' && !(allowPlainHttp && uri.scheme == 'http')) {
      throw const TransportException('only https is fetched');
    }
    // Every way out but a finished body cancels: with only the listener dropped,
    // Dio goes on reading and decompressing the socket in the background. The
    // user's Cancel takes the same road, and a token cancelled before the first
    // byte is refused by Dio before a request is made.
    final token = CancelToken();
    unawaited(cancel?.whenCancelled.then((_) => token.cancel('cancelled')));
    final Response<ResponseBody> response;
    try {
      response = await _dio
          .getUri<ResponseBody>(
            uri,
            cancelToken: token,
            options: Options(
              responseType: ResponseType.stream,
              followRedirects: false,
              // Every status is an answer to read, not an exception: the client
              // decides what a 404 or a 304 means.
              validateStatus: (_) => true,
              sendTimeout: timeout,
              receiveTimeout: timeout,
              headers: {'User-Agent': userAgent, 'If-None-Match': ?etag},
            ),
          )
          // The connect, the TLS handshake and the wait for the headers under
          // one bound, whatever Dio the caller gave.
          .timeout(
            timeout,
            onTimeout: () {
              token.cancel('timed out');
              throw const TransportException('timed out');
            },
          );
    } on DioException catch (e) {
      throw TransportException(_describe(e));
    }

    final status = response.statusCode ?? 0;
    final stream = response.data!.stream;
    final etagHeader = response.headers.value('etag');
    if (status != 200) {
      // Nothing of the body is wanted.
      token.cancel('not wanted');
      unawaited(stream.listen((_) {}, onError: (_) {}).cancel());
      return FeedResponse(status, etag: etagHeader);
    }

    final declared = int.tryParse(
      response.headers.value('content-length') ?? '',
    );
    if (declared != null && declared > maxBytes) {
      token.cancel('too large');
      unawaited(stream.listen((_) {}, onError: (_) {}).cancel());
      throw const TransportException('larger than asked for');
    }
    final body = BytesBuilder(copy: false);
    final done = Completer<void>();
    late StreamSubscription<List<int>> sub;
    sub = stream.listen(
      (chunk) {
        body.add(chunk);
        onProgress?.call(body.length);
        if (body.length > maxBytes) {
          sub.cancel();
          if (!done.isCompleted) {
            done.completeError(
              const TransportException('larger than asked for'),
            );
          }
        }
      },
      onError: (Object e) {
        if (done.isCompleted) return;
        // What a host does to a connection mid-body: reset it, cut it, send a
        // compressed stream that does not decompress. All of them are the host's
        // doing, and the client goes on to the next. Anything else is a bug.
        // Dio hands a reset or a cut body over as its own exception, which the
        // first branch takes; a bare IOException has not been seen, and is here
        // so that one cannot end the refresh of every host.
        done.completeError(switch (e) {
          DioException() => TransportException(_describe(e)),
          IOException() || FormatException() => const TransportException(
            'the connection broke while reading',
          ),
          _ => e,
        });
      },
      onDone: () {
        if (!done.isCompleted) done.complete();
      },
      cancelOnError: true,
    );
    try {
      await done.future;
    } catch (_) {
      // Whatever went wrong, the socket is not to be left open behind it.
      token.cancel('failed');
      rethrow;
    }
    return FeedResponse(status, body: body.takeBytes(), etag: etagHeader);
  }

  static String _describe(DioException e) => switch (e.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout => 'timed out',
    DioExceptionType.badCertificate => 'certificate refused',
    DioExceptionType.cancel => 'cancelled',
    _ => e.message ?? 'connection failed',
  };
}
