import 'gateway_credential.dart';
import 'gateway_probe.dart' show GatewaySessionSignal;

/// Who answered at the server's address.
enum GatewayVerdict {
  server,

  /// Something that is not the server: a gateway that wants a sign-in.
  someoneElse,

  /// Nobody said: a timeout, a 5xx, a rate limit. Never read as a refusal.
  noAnswer,
}

/// Tells a login gateway's refusal from the server's own, for any gateway.
///
/// Gateways have no refusal in common (a redirect, a page, a 401 of their own
/// with JSON in it), so none is recognised by its looks. An answer that the
/// server would not give in that shape is only a suspect ([isSuspect]), and the
/// server's address is then asked who is there ([judge]).
///
/// One per isolate, shared by everything that talks to the server.
class GatewayCheck {
  GatewayCheck({
    required this.presented,
    required this.identify,
    required this.isServerAnswer,
  });

  /// The credential this isolate presents now, null when it presents none.
  final GatewayCredential? Function() presented;

  /// Asks the server's address who is there, sending [sent] and no other
  /// credential, through a client that does not pass through this check.
  final Future<GatewayVerdict> Function(Uri server, GatewayCredential? sent)
  identify;

  /// Whether the body of a 401 or 403 is one the server writes.
  final bool Function(Object? body) isServerAnswer;

  /// Longer than an application's own limit should be: every later suspect would
  /// wait for a question that never ends. Per question: a suspect that asks
  /// again may wait for two.
  static const _limit = Duration(seconds: 20);

  final _asking = <(Uri, GatewayCredential?), Future<GatewayVerdict>>{};

  /// The credential in force, when a request to [url] carries it.
  GatewayCredential? sentTo(Uri url) {
    final credential = presented();
    return credential != null && credential.appliesTo(url) ? credential : null;
  }

  /// Whether an answer may be a gateway's. [elsewhere] says it came from, or
  /// points to, another origin than the one asked. A page is one only when
  /// [sent] should have got past the gateway: without a credential it is as
  /// likely a wrong address. A 5xx never is: the server, or the proxy in front
  /// of it, is down.
  bool isSuspect({
    required int status,
    required bool html,
    required bool elsewhere,
    required GatewayCredential? sent,
    Object? body,
  }) {
    if (status >= 500) return false;
    if (elsewhere) return true;
    if (status == 401 || status == 403) return !isServerAnswer(body);
    return html && sent != null;
  }

  /// Asks who answered a suspect. [server] is the server's base address, on the
  /// origin the request reached; [sent] is what that request carried.
  ///
  /// Suspects that come while the same question is out share its answer. A
  /// finished answer is never used again: an old "server" would let a gateway's
  /// 401 through as the server's, and that one ends the session. For the same
  /// reason a suspect that joined a question asks again when it ends in "server":
  /// the gateway may have let the question through before it refused the suspect.
  Future<GatewayVerdict> judge(Uri server, GatewayCredential? sent) async {
    final key = (server, sent);
    final joined = _asking[key];
    var verdict = await (joined ?? (_asking[key] = _ask(key)));
    if (joined != null && verdict == GatewayVerdict.server) {
      verdict = await (_asking[key] ??= _ask(key));
    }
    // Told only while it is still the credential in force.
    if (verdict == GatewayVerdict.someoneElse &&
        sent != null &&
        sent == presented()) {
      GatewaySessionSignal.ended(sent.host, token: sent is ServiceToken);
    }
    return verdict;
  }

  Future<GatewayVerdict> _ask((Uri, GatewayCredential?) key) async {
    try {
      // Yields first, so that the entry removed below is always already there.
      await null;
      return await identify(key.$1, key.$2).timeout(_limit);
    } on Object {
      return GatewayVerdict.noAnswer;
    } finally {
      _asking.remove(key)?.ignore();
    }
  }
}
