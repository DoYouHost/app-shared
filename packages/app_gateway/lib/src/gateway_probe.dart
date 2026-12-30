import 'package:dio/dio.dart';

import 'gateway_check.dart';
import 'gateway_credential.dart';
import 'gateway_request.dart' show isAnotherOrigin;

/// Whether [uri] is on a Cloudflare Access team domain, where its sign-in page
/// lives.
bool isCloudflareSignIn(Uri uri) =>
    uri.host.toLowerCase().endsWith('.cloudflareaccess.com');

/// Told when the gateway stops accepting the credential the app presented: a
/// browser session that ended or was revoked, or a fixed credential that was. A static hook, like the `HttpOverrides` the credential rides on: the probe
/// sits in a Dio that is built in every isolate, and each isolate that can tell
/// the user sets its own listener.
class GatewaySessionSignal {
  const GatewaySessionSignal._();

  /// Called with the host and whether it was a fixed credential ([token]) and
  /// not a browser session, from whichever request noticed. More than once for the same ending: the listener decides
  /// what to do about a repeat.
  static void Function(String host, bool token)? listener;

  static void ended(String host, {bool token = false}) =>
      listener?.call(host, token);

  /// Called with the host when a request that carried the credential in force got
  /// a real answer, so the gateway accepted it: whatever was recorded against it
  /// was a passing refusal (a policy being edited, a rule that missed for a
  /// moment). Called for every such request, so a listener must be cheap.
  static void Function(String host)? acceptedListener;

  static void accepted(String host) => acceptedListener?.call(host);
}

/// A request that ended at the gateway instead of the server.
class GatewayRefusal {
  const GatewayRefusal({
    required this.rejected,
    required this.host,
    required this.httpsPort,
    required this.request,
    this.cloudflare = false,
  });

  /// Whether it is known to be Cloudflare Access, by its sign-in address.
  final bool cloudflare;

  /// Whether the request carried a credential, so it was refused rather than
  /// missing.
  final bool rejected;

  /// The host the gateway is in front of, which a credential is bound to. For
  /// Cloudflare the one that redirected to its sign-in page, not always the one
  /// the address named (an alias, or an address that moved to its canonical host
  /// first); for any other gateway the one the address named.
  final String host;

  /// The `https` port of [host], 443 when that hop was plain http.
  final int httpsPort;

  final RequestOptions request;
}

/// Turns an answer that is the gateway's into the error it is. Without this a
/// sign-in page reads as an answer from the wrong server, which sends the user to
/// the address when the remedy is a credential, and a gateway's 401 reads as the
/// server's, which starts a re-login against it.
///
/// A Cloudflare Access sign-in is known by its team domain. What the app sees
/// depends on who followed the redirect: `dart:io` follows it to a page of HTML
/// (and on to the identity provider when there is only one), while a request that
/// carries a credential is a `GatewayRequest`, which never follows a redirect to
/// another origin and hands back the 302 itself. A request is sent to sign-in when
/// it did not start on the team domain, went through it (or was told to go
/// there), and did not come back to its own host. The last condition keeps a
/// round trip that ended on the server, which is the server's own answer.
///
/// Any other gateway is found by [GatewayCheck], for the requests [serverOf]
/// places on the server: an answer the server would not give is held back until
/// the server's address says who is there.
///
/// The errors carry no response, on purpose. Callers that ask "did the server
/// answer, and with what status" before they map the error would
/// otherwise read the login page's 200 as the server's own answer.
///
/// [GatewayRefusal.rejected] says whether the app presented a credential for the
/// host: without one it needs one, with one the gateway did not accept it.
class GatewayProbe extends Interceptor {
  GatewayProbe({
    required this.check,
    required this.serverOf,
    required this.errorFor,
    required this.noAnswerFor,
  });

  final GatewayCheck check;

  /// The base address of the server a request is for, null when it is for
  /// something else, whose answers are left alone.
  final Uri? Function(RequestOptions request) serverOf;

  /// The application's own exception for a refusal.
  final Object Function(GatewayRefusal refusal) errorFor;

  /// The application's own exception for a suspect nobody vouched for: the
  /// server could not be asked, so the answer is worth no more than silence.
  final Object Function(RequestOptions request) noAnswerFor;

  static const _sentWith = 'gatewaySentWith';

  /// What the request carried when it left, kept for when it comes back:
  /// the credential can be replaced in between (signing in again, another isolate
  /// adopting a new one), and a refusal of the old one must not be held against
  /// the new.
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_sentWith] = check.sentTo(options.uri);
    handler.next(options);
  }

  @override
  Future<void> onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) async {
    final error = await _judged(response);
    if (error == null) return handler.next(response);
    // Not through the error interceptors: the probes before this one have
    // already seen this exchange as the answer it was, and would see it again
    // as a failure with no response.
    handler.reject(error);
  }

  /// A gateway's refusal can come with any status, a 401 or 403 of its own
  /// included. It must not start a re-login against the server: the new error
  /// has no response, so an auth interceptor finds no 401 to act on.
  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final response = err.response;
    handler.next((response == null ? null : await _judged(response)) ?? err);
  }

  /// The error [response] really is, or null when it stands as it came.
  Future<DioException?> _judged(Response<dynamic> response) async {
    final options = response.requestOptions;
    // By where the request started, not by the hop that refused it:
    // `GatewayHttpClient` adds the credential at `openUrl` only, so a request
    // that `dart:io` then redirected to the credential's host (http to https, an
    // alias) arrived without it.
    final sent = options.extra.containsKey(_sentWith)
        ? options.extra[_sentWith] as GatewayCredential?
        : check.sentTo(options.uri);
    final journey = _journey(response);

    final cloudflare = _cloudflareSender(journey);
    if (cloudflare != null) {
      // Told only while it is still the credential in force.
      if (sent != null && sent == check.presented()) {
        GatewaySessionSignal.ended(
          cloudflare.host.toLowerCase(),
          token: sent.isFixed,
        );
      }
      return _refusal(
        options,
        cloudflare,
        rejected: sent != null,
        cloudflare: true,
      );
    }

    final status = response.statusCode ?? 0;
    final html =
        response.headers[Headers.contentTypeHeader]?.any(
          (type) => type.toLowerCase().contains('text/html'),
        ) ??
        false;
    final server = serverOf(options);
    final hop = _serverHop(journey);
    final elsewhere = isAnotherOrigin(hop, journey.last);
    if (server != null) {
      if (check.isSuspect(
        status: status,
        html: html,
        elsewhere: elsewhere,
        sent: sent,
        body: response.data,
      )) {
        final asked = server.replace(
          scheme: hop.scheme,
          host: hop.host,
          port: hop.port,
        );
        return switch (await check.judge(asked, sent)) {
          GatewayVerdict.server => null,
          GatewayVerdict.someoneElse => _refusal(
            options,
            hop,
            rejected: sent != null,
          ),
          GatewayVerdict.noAnswer => DioException(
            requestOptions: options,
            error: noAnswerFor(options),
          ),
        };
      }
    }
    if (sent != null &&
        sent == check.presented() &&
        !elsewhere &&
        _provesAccepted(status, html, response.data)) {
      GatewaySessionSignal.accepted(sent.host);
    }
    return null;
  }

  /// Whether the answer shows that the gateway let the request through. A
  /// redirect says where to go, a page may be its own, and a 5xx or a 429 may
  /// come from the proxy before the gateway was asked.
  bool _provesAccepted(int status, bool html, Object? body) =>
      ((status >= 200 && status < 300) || (status >= 400 && status < 500)) &&
      status != 429 &&
      !html &&
      ((status != 401 && status != 403) || check.isServerAnswer(body));

  DioException _refusal(
    RequestOptions options,
    Uri hop, {
    required bool rejected,
    bool cloudflare = false,
  }) => DioException(
    requestOptions: options,
    error: errorFor(
      GatewayRefusal(
        rejected: rejected,
        cloudflare: cloudflare,
        host: hop.host.toLowerCase(),
        httpsPort: hop.isScheme('https') ? hop.port : 443,
        request: options,
      ),
    ),
  );

  /// The hop that stands for the server: where the request started, or the https
  /// address the same host moved it to, before it went anywhere else. A
  /// credential is bound to that one.
  static Uri _serverHop(List<Uri> journey) => journey
      .takeWhile((hop) => hop.host == journey.first.host)
      .firstWhere((hop) => hop.isScheme('https'), orElse: () => journey.first);

  /// The place that sent the request to Cloudflare Access, or null when the
  /// request did not end there.
  ///
  /// It counts when the journey reaches the team domain, did not start there, and
  /// did not end back on the host that sent it to the team domain: that host
  /// answering is its own answer, whether it is the one the request started on or
  /// the canonical one an alias redirected to first.
  static Uri? _cloudflareSender(List<Uri> journey) {
    final team = journey.indexWhere(isCloudflareSignIn);
    if (team < 1) return null;
    final sender = journey[team - 1];
    if (sender.host.isEmpty) return null;
    return journey.last.host.toLowerCase() == sender.host.toLowerCase()
        ? null
        : sender;
  }

  /// [Response.requestOptions] URI, every redirect it followed, and where an
  /// unfollowed 3xx points, each resolved against the one before. A location
  /// that is not a URI ends the journey there.
  static List<Uri> _journey(Response<dynamic> response) {
    final journey = [response.requestOptions.uri];
    Uri next(String location) => journey.last.resolve(location);
    try {
      for (final hop in response.redirects) {
        journey.add(journey.last.resolveUri(hop.location));
      }
      final status = response.statusCode ?? 0;
      // `Headers.value` throws on a header sent twice; a 3xx that says where
      // to go twice does not say where.
      final locations = response.headers['location'];
      if (status >= 300 && status < 400 && locations?.length == 1) {
        journey.add(next(locations!.first));
      }
    } on FormatException {
      // What was resolved so far is the journey.
    }
    return journey;
  }
}
