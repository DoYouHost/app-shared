import 'dart:convert';

import 'package:app_util/app_util.dart' show jwtExpiry;
import 'package:flutter/foundation.dart' show immutable, listEquals;

import 'gateway_cookie.dart';

part 'gateway_headers.dart';

/// What the app shows the gateway in front of the server: Cloudflare Access's
/// service token, the `CF_Authorization` cookie of a browser sign-in, or the
/// headers another gateway takes. A gateway refuses a request without one, so
/// every request to the server carries it, from every isolate.
///
/// Bound to the [host] it was entered for, so [GatewayHttpClient] never offers it to
/// another one (MakerWorld thumbnails), and to `https`, so a plain-http request
/// to the same host (the app allows cleartext for LAN servers) never carries it.
/// A secret: it belongs in secure storage, never in SharedPreferences.
@immutable
sealed class GatewayCredential {
  GatewayCredential({required String host})
    : assert(host.isNotEmpty, 'an empty host matches nothing'),
      host = host.toLowerCase();

  /// Lower-case host the credential belongs to, without port or scheme.
  final String host;

  /// The headers a request to [host] carries.
  Map<String, String> get headers;

  /// Whether it lasts until someone withdraws it, unlike a sign-in, which ends
  /// by itself and is renewed by signing in again.
  bool get isFixed => true;

  /// Whether it takes the header a server's own token would go in, which leaves
  /// that server's API key as the only way to sign in to it.
  bool get takesAuthorization =>
      headers.keys.any((name) => name.toLowerCase() == 'authorization');

  /// Whether [url] is a request this credential is for. Host names are
  /// case-insensitive; the port is not compared, as Cloudflare Access is
  /// configured per host name.
  bool appliesTo(Uri url) =>
      url.isScheme('https') && url.host.toLowerCase() == host;

  Map<String, dynamic> toJson();

  /// Every field, for `==` and `hashCode`.
  List<Object?> get _fields;

  @override
  bool operator ==(Object other) =>
      other is GatewayCredential &&
      other.runtimeType == runtimeType &&
      listEquals(other._fields, _fields);

  @override
  int get hashCode => Object.hashAll(_fields);

  /// Null for a kind this version does not know, so a downgrade reads as none
  /// rather than throwing at start.
  static GatewayCredential? fromJson(Map<String, dynamic> json) {
    final host = json['host'] as String?;
    if (host == null || host.isEmpty) return null;
    final cookies = switch (json['cookies']) {
      final String header => header,
      _ => null,
    };
    switch (json['kind']) {
      case ServiceToken.kind:
        return ServiceToken(
          host: host,
          clientId: json['clientId'] as String,
          clientSecret: json['clientSecret'] as String,
        );
      case BrowserSession.cookiesKind:
        return BrowserSession.fromHeader(host: host, header: cookies);
      case BrowserSession.kind:
        final whole = BrowserSession.fromHeader(host: host, header: cookies);
        if (whole?.expiresAt != null) return whole;
        return BrowserSession(
          host: host,
          cookie: json['cookie'] as String,
          expiresAt: DateTime.fromMillisecondsSinceEpoch(
            json['expiresAt'] as int,
            isUtc: true,
          ),
        );
      case HeaderCredential.kind:
        return HeaderCredential._fromJson(host, json);
    }
    return null;
  }
}

/// Cloudflare Access service token: two headers, no expiry the app has to watch.
final class ServiceToken extends GatewayCredential {
  ServiceToken({
    required super.host,
    required this.clientId,
    required this.clientSecret,
  });

  static const kind = 'service_token';

  final String clientId;
  final String clientSecret;

  @override
  Map<String, String> get headers => {
    'CF-Access-Client-Id': clientId,
    'CF-Access-Client-Secret': clientSecret,
  };

  @override
  Map<String, dynamic> toJson() => {
    'kind': kind,
    'host': host,
    'clientId': clientId,
    'clientSecret': clientSecret,
  };

  @override
  List<Object?> get _fields => [host, clientId, clientSecret];
}

/// The cookies a browser sign-in left for the server's host. Only a person can
/// get the next ones.
final class BrowserSession extends GatewayCredential {
  /// Cloudflare Access's, whose [cookie] is a token that says when it ends.
  BrowserSession({
    required String host,
    required String cookie,
    required DateTime expiresAt,
  }) : this._(host: host, cookies: '$cookieName=$cookie', expiresAt: expiresAt);

  BrowserSession._({
    required super.host,
    required this.cookies,
    required this.expiresAt,
  });

  /// Cloudflare's, which versions before the other gateways read too.
  static const kind = 'browser_session';

  /// Any other gateway's, which those versions read as none.
  static const cookiesKind = 'cookies';

  /// Cloudflare's session of the one cookie, with the end the cookie itself
  /// names: Access signs it as a JWT, and its `exp` is the only place that end
  /// is written. Null for a cookie that is not one.
  static BrowserSession? fromCookie({
    required String host,
    required String cookie,
  }) {
    final expiresAt = jwtExpiry(cookie);
    if (host.isEmpty || expiresAt == null) return null;
    return BrowserSession(host: host, cookie: cookie, expiresAt: expiresAt);
  }

  /// The session in [header], the `Cookie` header a browser would send to
  /// [host], kept whole: which of its cookies the gateway needs is the gateway's
  /// business. [without] names those that are the server's own, which must not be
  /// sent back to it later. One that cannot go in a header is left out. Null when
  /// nothing is left.
  ///
  /// Of several `CF_Authorization` only the one that ends last is kept: a
  /// browser lists an older one (a parent domain's, say) first, and Cloudflare
  /// reads one.
  static BrowserSession? fromHeader({
    required String host,
    required String? header,
    Set<String> without = const {},
  }) {
    if (host.isEmpty || header == null) return null;
    final pairs = [
      for (final pair in cookiePairs(header))
        if (!without.contains(pair.name) &&
            _name.hasMatch(pair.name) &&
            _visible.hasMatch(pair.value))
          pair,
    ];
    ({String value, DateTime end})? access;
    for (final (:name, :value) in pairs) {
      if (name != cookieName) continue;
      final end = jwtExpiry(value);
      if (end != null && (access == null || end.isAfter(access.end))) {
        access = (value: value, end: end);
      }
    }
    if (access != null) {
      pairs
        ..removeWhere((pair) => pair.name == cookieName)
        ..insert(0, (name: cookieName, value: access.value));
    }
    if (pairs.isEmpty) return null;
    return BrowserSession._(
      host: host,
      cookies: pairs.map((pair) => '${pair.name}=${pair.value}').join('; '),
      expiresAt: access?.end,
    );
  }

  /// Whether it has ended at [now]; false for one that does not say. The caller
  /// passes the clock, so a test pins it.
  bool isExpired(DateTime now) =>
      expiresAt != null && !now.isBefore(expiresAt!);

  /// Cloudflare's name for its token; it reads nothing else.
  static const cookieName = 'CF_Authorization';

  /// All of them, as a `Cookie` header lists them.
  final String cookies;

  /// The end Cloudflare's token names. Null for any other gateway, whose cookies
  /// say nothing: it is found out when they are refused.
  final DateTime? expiresAt;

  /// Cloudflare's token, null for another gateway's session.
  String? get cookie =>
      expiresAt == null ? null : cookieValues(cookies, cookieName).firstOrNull;

  @override
  bool get isFixed => false;

  @override
  Map<String, String> get headers => {'Cookie': cookies};

  @override
  Map<String, dynamic> toJson() => {
    'host': host,
    if (expiresAt case final end?) ...{
      'kind': kind,
      'cookie': cookie,
      'expiresAt': end.millisecondsSinceEpoch,
      // Next to the token, for a policy that binds it to another cookie.
      if (cookiePairs(cookies).length > 1) 'cookies': cookies,
    } else ...{
      'kind': cookiesKind,
      'cookies': cookies,
    },
  };

  @override
  List<Object?> get _fields => [host, cookies, expiresAt];
}

/// The fixed headers a gateway takes in place of a sign-in, with no end the app
/// has to watch. Made by [buildGatewayCredential], or read back.
final class HeaderCredential extends GatewayCredential {
  HeaderCredential._({
    required super.host,
    required this.preset,
    required Map<String, String> headers,
  }) : headers = Map.unmodifiable(headers);

  static const kind = 'headers';

  /// The gateway it was entered for.
  final GatewayPreset preset;

  @override
  final Map<String, String> headers;

  @override
  Map<String, dynamic> toJson() => {
    'kind': kind,
    'host': host,
    'preset': preset.id,
    'headers': headers,
  };

  /// Held to the rules of a typed one: it may have come over the wire, from a
  /// phone to its watch. A gateway a later version knows reads as
  /// [GatewayPreset.other]: its headers work all the same.
  static HeaderCredential? _fromJson(String host, Map<String, dynamic> json) {
    final raw = json['headers'];
    if (raw is! Map || raw.isEmpty) return null;
    final headers = <String, String>{};
    for (final MapEntry(key: name, :value) in raw.entries) {
      if (name is! String || value is! String) return null;
      final wrong = checkGatewayFields(GatewayFields.header, name, value);
      if (name.isEmpty ||
          value.isEmpty ||
          wrong.first != null ||
          wrong.second != null) {
        return null;
      }
      headers[name] = value;
    }
    return HeaderCredential._(
      host: host,
      preset: GatewayPreset.byId(json['preset']) ?? GatewayPreset.other,
      headers: headers,
    );
  }

  @override
  List<Object?> get _fields => [
    host,
    preset,
    // The order they were stored in says nothing.
    for (final name in headers.keys.toList()..sort()) ...[name, headers[name]],
  ];
}
