import 'dart:io';
import 'dart:math';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:dio/dio.dart';

/// Re-sends a read that failed in a way the next attempt could plausibly
/// survive: a dropped connection, a wifi-to-mobile handover, or a proxy that
/// answered 502/503 while the server was restarting.
///
/// Goes **before** anything that answers a failure from a cache, so a blip is
/// retried before it is allowed to become "you are offline".
///
/// Two deliberate limits:
///
/// - **Reads only.** A `POST /add` whose connection dropped may well have been
///   executed; re-sending it writes the record twice.
/// - **Timeouts are not retried** ([worthRetrying]). A request that spent its
///   whole budget just demonstrated the server is not answering in time; two
///   more attempts turn a 15-second failure into a 45-second one.
class RetryInterceptor extends Interceptor {
  RetryInterceptor({
    required this.dio,
    this.isOffline,
    this.maxAttempts = defaultMaxAttempts,
    this.baseDelay = defaultBaseDelay,
    Random? random,
    this.sleep = _wait,
  }) : _random = random ?? Random();

  static const int defaultMaxAttempts = 3;
  static const Duration defaultBaseDelay = Duration(milliseconds: 400);

  /// The client to re-send through — the whole chain runs again, so a retried
  /// attempt is cached, probed and counted like any other request.
  final Dio dio;

  /// Whether the application already knows the server is unreachable, asked on
  /// every failure: one more round of attempts then only makes every screen
  /// slower to give up. Null when nothing keeps track.
  final bool Function()? isOffline;

  /// How many times a request may be sent in total, first attempt included.
  final int maxAttempts;

  /// The wait before the second attempt; each further one triples it.
  final Duration baseDelay;

  /// Injected so a test can assert the backoff without waiting through it.
  final Future<void> Function(Duration) sleep;

  final Random _random;

  /// Attempt number of this request, carried on the options so the re-sent
  /// request — which runs through this interceptor again — can count.
  static const _attemptKey = 'app_util.attempt';

  static Future<void> _wait(Duration d) => Future<void>.delayed(d);

  /// Whether [err] is the kind of failure a second attempt could survive.
  static bool worthRetrying(DioException err) => switch (err.type) {
    DioExceptionType.connectionError => true,
    DioExceptionType.badResponse => (err.response?.statusCode ?? 0) >= 500,
    DioExceptionType.unknown =>
      err.error is SocketException || err.error is HttpException,
    _ => false,
  };

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    if (options.method.toUpperCase() != 'GET' ||
        (isOffline?.call() ?? false) ||
        !worthRetrying(err)) {
      return handler.next(err);
    }

    final attempt = options.extra[_attemptKey] as int? ?? 1;
    if (attempt >= maxAttempts) {
      _log('retry_exhausted', {'path': options.path, 'attempts': attempt});
      return handler.next(err);
    }

    final delay = _delayFor(attempt);
    _log('retry', {
      'path': options.path,
      'attempt': attempt + 1,
      'delayMs': delay.inMilliseconds,
      'cause': err.response?.statusCode ?? err.type.name,
    });
    await sleep(delay);

    options.extra[_attemptKey] = attempt + 1;
    try {
      handler.resolve(await dio.fetch<dynamic>(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  /// Exponential backoff with jitter over the lower half of each step, so a
  /// screen that fired six list requests at once does not retry all six in the
  /// same millisecond and re-create the burst that may have caused the failure.
  Duration _delayFor(int attempt) {
    final step = baseDelay * pow(3, attempt - 1).toDouble();
    return step * (0.5 + _random.nextDouble() * 0.5);
  }

  void _log(String event, Map<String, Object?> fields) => DiagnosticRecorder
      .active
      ?.add(LogSource.http, event, lvl: LogLevel.warn, fields: fields);
}
