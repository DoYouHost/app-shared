part of 'gateway_credential.dart';

/// The gateways the application knows by name: what each takes as a fixed
/// credential. [id] is what is stored.
enum GatewayPreset {
  cloudflare('cloudflare', GatewayFields.token),
  authentik('authentik', GatewayFields.basic),
  authelia('authelia', GatewayFields.basic),
  tinyauth('tinyauth', GatewayFields.basic),
  oauth2Proxy('oauth2-proxy', GatewayFields.basic),
  pangolin('pangolin', GatewayFields.token),
  other('other', GatewayFields.header);

  const GatewayPreset(this.id, this.fields);

  final String id;
  final GatewayFields fields;

  static GatewayPreset? byId(Object? id) =>
      values.where((preset) => preset.id == id).firstOrNull;
}

/// The two things a gateway asks for.
enum GatewayFields {
  /// A user name and a password, sent as `Authorization: Basic`.
  basic,

  /// The id of a token and its secret, in two headers of the gateway's own.
  token,

  /// The name of one header and its value.
  header,
}

/// What is wrong with one of the two things typed.
enum GatewayFieldError {
  /// Not something a header can be called.
  name,

  /// A header the connection or the server's own sign-in needs.
  reserved,

  /// A character that cannot be sent.
  value,

  /// A user name with a colon, which would end it early.
  colon,
}

/// What is wrong with [first] and [second], each null when it is right. An
/// empty one is not wrong, only missing.
({GatewayFieldError? first, GatewayFieldError? second}) checkGatewayFields(
  GatewayFields fields,
  String first,
  String second,
) {
  GatewayFieldError? value(String text) =>
      text.isEmpty || _isHeaderValue(text) ? null : GatewayFieldError.value;
  GatewayFieldError? basic(String text) =>
      _control.hasMatch(text) ? GatewayFieldError.value : null;
  return switch (fields) {
    GatewayFields.basic => (
      first: first.contains(':') ? GatewayFieldError.colon : basic(first),
      second: basic(second),
    ),
    GatewayFields.token => (first: value(first), second: value(second)),
    GatewayFields.header => (
      first: first.isEmpty || _isHeaderName(first)
          ? (_isReserved(first) ? GatewayFieldError.reserved : null)
          : GatewayFieldError.name,
      second: value(second),
    ),
  };
}

/// The credential for [preset] from what was typed, or null when something is
/// missing or [checkGatewayFields] refuses it.
GatewayCredential? buildGatewayCredential({
  required GatewayPreset preset,
  required String host,
  required String first,
  required String second,
}) {
  final wrong = checkGatewayFields(preset.fields, first, second);
  if (host.isEmpty ||
      first.isEmpty ||
      second.isEmpty ||
      wrong.first != null ||
      wrong.second != null) {
    return null;
  }
  if (preset == GatewayPreset.cloudflare) {
    // Its own kind, which versions before the other gateways read too.
    return ServiceToken(host: host, clientId: first, clientSecret: second);
  }
  return HeaderCredential._(
    host: host,
    preset: preset,
    headers: switch (preset.fields) {
      GatewayFields.basic => {
        'Authorization': 'Basic ${base64Encode(utf8.encode('$first:$second'))}',
      },
      GatewayFields.token => {_pangolinId: first, 'P-Access-Token': second},
      GatewayFields.header => {first: second},
    },
  );
}

/// The gateway [credential] was entered for and the part of it that is not a
/// secret, to show again; null for a browser session, which nobody typed.
({GatewayPreset preset, String first})? gatewayFieldsOf(
  GatewayCredential? credential,
) => switch (credential) {
  null || BrowserSession() => null,
  ServiceToken(:final clientId) => (
    preset: GatewayPreset.cloudflare,
    first: clientId,
  ),
  HeaderCredential(:final preset, :final headers) => (
    preset: preset,
    first: switch (preset.fields) {
      GatewayFields.basic => _userOf(headers.values.first),
      // By name: a stored map can list the secret first.
      GatewayFields.token => headers[_pangolinId] ?? '',
      GatewayFields.header => headers.keys.first,
    },
  ),
};

const _pangolinId = 'P-Access-Token-Id';

String _userOf(String authorization) {
  try {
    final pair = utf8.decode(
      base64Decode(authorization.substring('Basic '.length)),
    );
    return pair.substring(0, pair.indexOf(':'));
  } on Object {
    return '';
  }
}

final _name = RegExp(r"^[!#$%&'*+\-.^_`|~0-9A-Za-z]+$");
final _visible = RegExp(r'^[\x21-\x7e]([\x20-\x7e]*[\x21-\x7e])?$');
final _control = RegExp(r'[\x00-\x1f\x7f]');

bool _isHeaderName(String name) => _name.hasMatch(name);

bool _isHeaderValue(String value) => _visible.hasMatch(value);

/// The headers that frame a request, choose its answer's form or sign in to the
/// server itself. One of them from here would break every request.
const _reserved = {
  'accept',
  'accept-encoding',
  'connection',
  'cookie',
  'expect',
  'host',
  'keep-alive',
  'range',
  'te',
  'trailer',
  'transfer-encoding',
  'upgrade',
  'x-api-key',
};

bool _isReserved(String name) {
  final lower = name.toLowerCase();
  return _reserved.contains(lower) ||
      lower.startsWith('content-') ||
      lower.startsWith('sec-');
}
