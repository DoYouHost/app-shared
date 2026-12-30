import 'gateway_check.dart';
import 'gateway_credential.dart';

/// Where the cookies of the sign-in WebView can be read.
///
/// A gateway's session cookie is HttpOnly, so the page cannot read it with
/// `document.cookie`. Android's `CookieManager` can, and it is a native call.
abstract interface class GatewayCookieJar {
  /// The `Cookie` header the WebView would send to [url], null when it holds
  /// none for it.
  Future<String?> header(Uri url);

  /// Writes what the WebView holds to disk now. It does so on its own only once
  /// in a while, and an application killed before that has forgotten the sign-in.
  Future<void> flush();

  /// Forgets every cookie the WebView holds: a signed-out server must not be
  /// signed back in by the cookie it left.
  Future<void> clear();
}

/// The cookies in a `Cookie` header, `a=1; b=2`, in its order. Splits on the
/// first `=` only (a value may hold more). A pair without a name or a value is
/// left out.
List<({String name, String value})> cookiePairs(String header) => [
  for (final pair in header.split(';'))
    if (pair.indexOf('=') case final at when at > 0)
      if ((
            name: pair.substring(0, at).trim(),
            value: pair.substring(at + 1).trim(),
          )
          case final cookie
          when cookie.name.isNotEmpty && cookie.value.isNotEmpty)
        cookie,
];

/// Every value of [name] in a `Cookie` header, in its order.
List<String> cookieValues(String? header, String name) => [
  for (final pair in cookiePairs(header ?? ''))
    if (pair.name == name) pair.value,
];

/// What a sign-in WebView does with the pages it reaches: after each one, asks
/// whether its cookies now open the gateway.
class GatewaySignIn {
  GatewaySignIn({
    required this.server,
    required this.jar,
    required this.identify,
    required this.now,
    this.serverCookies = const {},
  });

  /// The server's https base address, on the host the session is for.
  final Uri server;
  final GatewayCookieJar jar;

  /// As [GatewayCheck.identify].
  final Future<GatewayVerdict> Function(Uri server, GatewayCredential? sent)
  identify;
  final DateTime Function() now;

  /// The names of the cookies the server behind the gateway sets itself.
  final Set<String> serverCookies;

  /// The session the WebView holds for [server], or null while the gateway does
  /// not accept it. A cookie being there proves nothing (Authentik sets its own
  /// before anyone signed in, and the same one is good afterwards), so the
  /// server is asked every time.
  Future<BrowserSession?> check() async {
    final path = server.path.endsWith('/') ? server.path : '${server.path}/';
    var header = await jar.header(server.replace(path: path));
    BrowserSession? opened;
    while (true) {
      final session = BrowserSession.fromHeader(
        host: server.host,
        header: header,
        without: serverCookies,
      );
      if (session == null) return opened;
      if (!session.isExpired(now())) {
        final verdict = await identify(server, session);
        if (verdict == GatewayVerdict.noAnswer) return opened;
        if (verdict == GatewayVerdict.server &&
            (opened == null || session.cookie == null)) {
          opened = session;
        }
      }
      // A token left over from an earlier gateway, or a parent domain's, must
      // neither hide the cookies that do open this one nor lend them its end:
      // once more without it.
      final token = session.cookie;
      if (token == null) return opened;
      header = [
        for (final (:name, :value) in cookiePairs(header!))
          if (name != BrowserSession.cookieName || value != token)
            '$name=$value',
      ].join('; ');
    }
  }
}
