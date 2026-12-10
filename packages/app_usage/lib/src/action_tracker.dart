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
  UsageActionTracker(this.reporter, {this.ignore, this.valueAfter = const {}});

  final UsageReporter reporter;
  final RegExp? ignore;

  /// Route words after which the next segment is a value however it looks: a file
  /// name with no dot and no capital (`readme`) has the shape of a route word,
  /// and only the application knows which routes carry one.
  final Set<String> valueAfter;

  static const _reads = {'GET', 'HEAD', 'OPTIONS'};

  // A word, a version, or nothing: whatever else sits in a path is a value.
  static final _wordSegment = RegExp(r'^([a-z][a-z_-]{0,29}|v\d{1,2})$');

  /// Keeps the segments that name a route and turns every other one into `:id`.
  ///
  /// An allow-list of shape, not a deny-list of ids: a serial number, a UUID, a
  /// file name or a tag all fail `[a-z_-]` and so never reach the event name,
  /// whatever the server calls them. The query string is never part of it.
  static String reducePath(String path, {Set<String> valueAfter = const {}}) {
    final kept = <String>[];
    var valueNext = false;
    for (final segment in path.split('/').where((s) => s.isNotEmpty)) {
      if (valueNext || !_wordSegment.hasMatch(segment)) {
        kept.add(':id');
        valueNext = false;
      } else {
        kept.add(segment);
        valueNext = valueAfter.contains(segment);
      }
    }
    return kept.isEmpty ? '' : '/${kept.join('/')}';
  }

  /// The request's path *below* the base URL. A user may serve the server under a
  /// prefix of their own choosing (`https://host/my-printers`), which is as much
  /// the address as the host is and has the shape of a route word: left in, it
  /// would travel in every event.
  static String relativePath(RequestOptions options) {
    final path = options.uri.path;
    var prefix = Uri.tryParse(options.baseUrl)?.path ?? '';
    if (prefix.endsWith('/')) prefix = prefix.substring(0, prefix.length - 1);
    if (prefix.isEmpty) return path;
    // The base URL itself, with nothing below it, is the prefix and nothing else.
    if (path == prefix) return '';
    return path.startsWith('$prefix/') ? path.substring(prefix.length) : path;
  }

  static String idOf(String method, String reducedPath) =>
      'action:${method.toUpperCase()}:$reducedPath';

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final options = response.requestOptions;
    final status = response.statusCode ?? 0;
    // Dio sends a refusal to onError unless a caller's `validateStatus` lets it
    // through; only a 2xx is a write the server accepted either way.
    final accepted = status >= 200 && status < 300;
    if (accepted && !_reads.contains(options.method.toUpperCase())) {
      final path = reducePath(relativePath(options), valueAfter: valueAfter);
      if (!(ignore?.hasMatch(path) ?? false)) {
        reporter.use(idOf(options.method, path));
      }
    }
    handler.next(response);
  }
}
