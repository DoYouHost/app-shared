import 'package:app_util/app_util.dart';
import 'package:dio/dio.dart';

import 'address_selector.dart';
import 'models.dart';

/// Sends each relative request to the selector's current address, and repeats a
/// read once when that address stops answering. A write is never repeated.
///
/// Add it after every interceptor that awaits in `onRequest` (a token read),
/// so the address is chosen as late as Dio allows.
class AddressInterceptor extends Interceptor {
  AddressInterceptor(this._dio, this._selector);

  final Dio _dio;
  final AddressSelector _selector;

  static const _used = 'app_server.address';
  static const _repeated = 'app_server.repeated';

  /// Dio's own test for a path that ignores the base URL.
  static final _absolute = RegExp('^https?:');

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (_absolute.hasMatch(options.path)) {
      options.extra.remove(_used);
    } else {
      // Again after each: the network may have moved on meanwhile.
      while (_selector.settling != null) {
        await _selector.settling;
      }
      final address = _selector.current;
      // The base URL itself, not only the URI: a usage tracker strips its path.
      options.baseUrl = address.url;
      options.extra[_used] = address;
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final used = options.extra[_used];
    final failure = classifyDioException(err);
    // A bad certificate too: the other address is another origin, with its own
    // trust.
    // `transformTimeout` is this device decoding an answer that did arrive.
    if (used is! ServerAddress ||
        err.type == DioExceptionType.transformTimeout ||
        (failure != DioFailure.unreachable &&
            failure != DioFailure.badCertificate)) {
      return handler.next(err);
    }
    await _selector.reportFailure(
      used,
      reached:
          err.type == DioExceptionType.receiveTimeout ||
          err.type == DioExceptionType.sendTimeout,
    );
    final method = options.method.toUpperCase();
    if ((method != 'GET' && method != 'HEAD') ||
        options.extra[_repeated] == true ||
        _selector.current.url == used.url) {
      return handler.next(err);
    }
    try {
      handler.resolve(
        await _dio.fetch<dynamic>(
          options.copyWith(extra: {...options.extra, _repeated: true}),
        ),
      );
    } on DioException catch (again) {
      // `reject`, not `next`: it has been through every interceptor already.
      handler.reject(again);
    }
  }
}
