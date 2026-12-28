import 'dart:io';

import 'package:dio/dio.dart';

/// What went wrong with a request, in the terms both applications build their
/// error codes from.
///
/// This is the part of mapping a [DioException] the two had in common, spelled
/// twice. What each makes of it — which exception class, which code, whether a
/// 403 keeps the server's sentence — stays in the application's own switch
/// over [classifyDioException].
enum DioFailure {
  /// Timed out or never connected: as far as the user can tell, the server is
  /// not there.
  unreachable,

  /// 401.
  unauthorized,

  /// 403 — authenticated, not permitted. Kept apart from [unauthorized] because
  /// one of them ends a session and the other must not.
  forbidden,

  /// 429 — refusing for now, not forever.
  tooManyRequests,

  /// Any other status; the number is on `DioException.response`.
  badResponse,

  /// TLS rejected the certificate. Its own case because self-signed
  /// certificates are common on self-hosted servers, and the remedy is not the
  /// address.
  badCertificate,

  /// The caller cancelled the request. Not a failure of the connection, so an
  /// application should not word it as one.
  cancelled,

  /// Failed in a way Dio could not name.
  unknown,
}

/// Classifies [e]. Every [DioExceptionType] is named, so a type a later Dio adds
/// fails to compile here instead of landing in a default.
DioFailure classifyDioException(DioException e) {
  // Dio leaves a `HandshakeException` as `unknown` (it names a bad certificate
  // only for its own `validateCertificate`). Other handshake failures, such as
  // plain http on an https port, stay `unknown`.
  final error = e.error;
  if (error is HandshakeException &&
      (error.osError?.message.contains('CERTIFICATE_VERIFY_FAILED') ?? false)) {
    return DioFailure.badCertificate;
  }
  return _byType(e);
}

DioFailure _byType(DioException e) => switch (e.type) {
  DioExceptionType.connectionTimeout ||
  DioExceptionType.sendTimeout ||
  DioExceptionType.receiveTimeout ||
  DioExceptionType.transformTimeout ||
  DioExceptionType.connectionError => DioFailure.unreachable,
  DioExceptionType.badResponse => switch (e.response?.statusCode) {
    401 => DioFailure.unauthorized,
    403 => DioFailure.forbidden,
    429 => DioFailure.tooManyRequests,
    _ => DioFailure.badResponse,
  },
  DioExceptionType.badCertificate => DioFailure.badCertificate,
  DioExceptionType.cancel => DioFailure.cancelled,
  DioExceptionType.unknown => DioFailure.unknown,
};
