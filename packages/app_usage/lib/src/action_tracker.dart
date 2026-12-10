import 'package:dio/dio.dart';

import 'usage_reporter.dart';

/// Reports that the user *did* something: a write the server accepted.
///
/// A screen visit says someone looked; a `POST /queue/:id/start` that came back
/// 2xx says they started a print. Only successful writes count, so a refused
/// save or a lost connection is not an action, and a GET never is. No semantics
/// tree is needed, which is why this exists instead of recording taps.
class UsageActionTracker extends Interceptor {
  /// [ignore] is matched against the reduced path and drops what is not the
  /// user's doing: a token refresh, a heartbeat, a polling POST.
  UsageActionTracker(this.reporter, {this.ignore});

  final UsageReporter reporter;
  final RegExp? ignore;

  static const _reads = {'GET', 'HEAD', 'OPTIONS'};

  // A word, a version, or nothing: whatever else sits in a path is a value.
  static final _wordSegment = RegExp(r'^([a-z][a-z_-]{0,29}|v\d{1,2})$');

  /// Keeps the segments that name a route and turns every other one into `:id`.
  ///
  /// An allow-list of shape, not a deny-list of ids: a serial number, a UUID, a
  /// file name or a tag all fail `[a-z_-]` and so never reach the event name,
  /// whatever the server calls them. The query string is never part of it.
  static String reducePath(String path) => path
      .split('/')
      .where((s) => s.isNotEmpty)
      .map((s) => _wordSegment.hasMatch(s) ? s : ':id')
      .fold('', (acc, s) => '$acc/$s');

  static String idOf(String method, String reducedPath) =>
      'action:${method.toUpperCase()}:$reducedPath';

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final options = response.requestOptions;
    if (!_reads.contains(options.method.toUpperCase())) {
      final path = reducePath(options.uri.path);
      if (!(ignore?.hasMatch(path) ?? false)) {
        reporter.use(idOf(options.method, path));
      }
    }
    handler.next(response);
  }
}
