import 'dart:io';

import 'package:app_gateway/app_gateway.dart';
import 'package:flutter/foundation.dart' show immutable;

/// What the requests to one origin are made with.
@immutable
final class AddressTransport {
  const AddressTransport({this.context, this.credential});

  /// A private CA or a client certificate. Replace it to change it: one mutated
  /// in place is not noticed.
  final SecurityContext? context;
  final GatewayCredential? credential;

  @override
  bool operator ==(Object other) =>
      other is AddressTransport &&
      identical(other.context, context) &&
      other.credential == credential;

  @override
  int get hashCode => Object.hash(context, credential);
}

/// The transport of each origin (scheme, host, effective port). `ws` and `wss`
/// count as `http` and `https`.
class TransportTable {
  final _entries = <String, ({AddressTransport? transport, int version})>{};
  AddressTransport? _fallback;
  int _fallbackVersion = 0;

  /// What an origin without an entry is reached with; null is nothing at all.
  /// Its credential still goes to its own host only.
  AddressTransport? get fallback => _fallback;
  set fallback(AddressTransport? transport) {
    if (_fallback == transport) return;
    _fallback = transport;
    _fallbackVersion++;
  }

  static String originOf(Uri url) {
    final secure = url.isScheme('https') || url.isScheme('wss');
    final port = url.hasPort ? url.port : (secure ? 443 : 80);
    return '${secure ? 'https' : 'http'}://${url.host.toLowerCase()}:$port';
  }

  /// Null removes the entry of [url]'s origin.
  void set(Uri url, AddressTransport? transport) {
    final origin = originOf(url);
    final old = _entries[origin];
    if (old?.transport == transport) return;
    _entries[origin] = (transport: transport, version: (old?.version ?? 0) + 1);
  }

  /// The entry of [url]'s origin, else [fallback].
  AddressTransport? operator [](Uri url) => entryOf(url) ?? _fallback;

  /// The entry of [url]'s origin alone.
  AddressTransport? entryOf(Uri url) => _entries[originOf(url)]?.transport;

  /// Moves on with every change to [url]'s origin, removal included, and to
  /// [fallback].
  int versionOf(Uri url) =>
      (_entries[originOf(url)]?.version ?? 0) + _fallbackVersion;
}

/// An `HttpClient` that picks trust, client certificate and gateway credential
/// by the origin of each request, as [table] has them at that moment, so a
/// long-lived client follows a change.
///
/// An origin with its own [SecurityContext] never follows a redirect to another
/// one (http to https on the same host aside): `dart:io` would reuse the context
/// there. One reached with [TransportTable.fallback] follows it, as a plain
/// client does.
class RoutingHttpClient implements HttpClient {
  /// [create] makes a plain client; it must not lead back here through
  /// `HttpOverrides`. [context] is the caller's own, for an origin the table
  /// gives none; null means the system roots.
  RoutingHttpClient(
    this.table, {
    required this._create,
    this.context,
    this.pinned = false,
  }) : _settings = _create(context);

  final TransportTable table;
  final HttpClient Function(SecurityContext? context) _create;
  final SecurityContext? context;
  final bool pinned;

  /// Never connects: it holds the properties the getters read.
  final HttpClient _settings;

  /// Everything set on this client, to repeat on a client made later.
  final _setup = <Object, void Function(HttpClient)>{};
  final _clients = <String, ({int version, HttpClient client})>{};

  bool _closed = false;

  HttpClient _clientFor(Uri url) {
    if (_closed) throw StateError('Client is closed');
    final origin = TransportTable.originOf(url);
    final version = table.versionOf(url);
    final cached = _clients[origin];
    if (cached != null) {
      if (cached.version == version) return cached.client;
      // Lets a request under way finish.
      cached.client.close();
    }
    final own = table.entryOf(url)?.context ?? context;
    final inner = _create(own ?? table[url]?.context);
    for (final apply in _setup.values) {
      apply(inner);
    }
    final client = GatewayHttpClient(
      inner,
      table[url]?.credential,
      pinned: pinned || own != null,
    );
    _clients[origin] = (version: version, client: client);
    return client;
  }

  void _apply(Object key, void Function(HttpClient client) apply) {
    _setup[key] = apply;
    apply(_settings);
    for (final entry in _clients.values) {
      apply(entry.client);
    }
  }

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _clientFor(url).openUrl(method, url);

  @override
  Future<HttpClientRequest> open(
    String method,
    String host,
    int port,
    String path,
  ) async => _clientFor(
    Uri(scheme: 'http', host: host, port: port),
  ).open(method, host, port, path);

  @override
  Future<HttpClientRequest> get(String host, int port, String path) =>
      open('get', host, port, path);
  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('get', url);
  @override
  Future<HttpClientRequest> post(String host, int port, String path) =>
      open('post', host, port, path);
  @override
  Future<HttpClientRequest> postUrl(Uri url) => openUrl('post', url);
  @override
  Future<HttpClientRequest> put(String host, int port, String path) =>
      open('put', host, port, path);
  @override
  Future<HttpClientRequest> putUrl(Uri url) => openUrl('put', url);
  @override
  Future<HttpClientRequest> delete(String host, int port, String path) =>
      open('delete', host, port, path);
  @override
  Future<HttpClientRequest> deleteUrl(Uri url) => openUrl('delete', url);
  @override
  Future<HttpClientRequest> patch(String host, int port, String path) =>
      open('patch', host, port, path);
  @override
  Future<HttpClientRequest> patchUrl(Uri url) => openUrl('patch', url);
  @override
  Future<HttpClientRequest> head(String host, int port, String path) =>
      open('head', host, port, path);
  @override
  Future<HttpClientRequest> headUrl(Uri url) => openUrl('head', url);

  @override
  Duration get idleTimeout => _settings.idleTimeout;
  @override
  set idleTimeout(Duration value) =>
      _apply(#idleTimeout, (c) => c.idleTimeout = value);

  @override
  Duration? get connectionTimeout => _settings.connectionTimeout;
  @override
  set connectionTimeout(Duration? value) =>
      _apply(#connectionTimeout, (c) => c.connectionTimeout = value);

  @override
  int? get maxConnectionsPerHost => _settings.maxConnectionsPerHost;
  @override
  set maxConnectionsPerHost(int? value) =>
      _apply(#maxConnectionsPerHost, (c) => c.maxConnectionsPerHost = value);

  @override
  bool get autoUncompress => _settings.autoUncompress;
  @override
  set autoUncompress(bool value) =>
      _apply(#autoUncompress, (c) => c.autoUncompress = value);

  @override
  String? get userAgent => _settings.userAgent;
  @override
  set userAgent(String? value) =>
      _apply(#userAgent, (c) => c.userAgent = value);

  @override
  void addCredentials(
    Uri url,
    String realm,
    HttpClientCredentials credentials,
  ) => _apply(Object(), (c) => c.addCredentials(url, realm, credentials));

  @override
  void addProxyCredentials(
    String host,
    int port,
    String realm,
    HttpClientCredentials credentials,
  ) => _apply(
    Object(),
    (c) => c.addProxyCredentials(host, port, realm, credentials),
  );

  @override
  set authenticate(
    Future<bool> Function(Uri url, String scheme, String? realm)? f,
  ) => _apply(#authenticate, (c) => c.authenticate = f);

  @override
  set authenticateProxy(
    Future<bool> Function(String host, int port, String scheme, String? realm)?
    f,
  ) => _apply(#authenticateProxy, (c) => c.authenticateProxy = f);

  @override
  set badCertificateCallback(
    bool Function(X509Certificate cert, String host, int port)? callback,
  ) => _apply(
    #badCertificateCallback,
    (c) => c.badCertificateCallback = callback,
  );

  @override
  set connectionFactory(
    Future<ConnectionTask<Socket>> Function(
      Uri url,
      String? proxyHost,
      int? proxyPort,
    )?
    f,
  ) => _apply(#connectionFactory, (c) => c.connectionFactory = f);

  @override
  set findProxy(String Function(Uri url)? f) =>
      _apply(#findProxy, (c) => c.findProxy = f);

  @override
  set keyLog(Function(String line)? callback) =>
      _apply(#keyLog, (c) => c.keyLog = callback);

  @override
  void close({bool force = false}) {
    _closed = true;
    _settings.close(force: force);
    for (final entry in _clients.values) {
      entry.client.close(force: force);
    }
  }
}

/// For `HttpOverrides.global`: every client routes through [table].
class ServerHttpOverrides extends HttpOverrides {
  ServerHttpOverrides(this.table, [this.previous]);

  final TransportTable table;

  /// The overrides this replaces, which still make the plain clients.
  final HttpOverrides? previous;

  @override
  HttpClient createHttpClient(SecurityContext? context) => RoutingHttpClient(
    table,
    context: context,
    create: (c) => previous?.createHttpClient(c) ?? super.createHttpClient(c),
  );

  @override
  String findProxyFromEnvironment(Uri url, Map<String, String>? environment) =>
      previous?.findProxyFromEnvironment(url, environment) ??
      super.findProxyFromEnvironment(url, environment);
}
