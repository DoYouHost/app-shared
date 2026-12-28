import 'dart:convert';
import 'dart:io';

/// A certificate the user imported so an application trusts a server signed by
/// their own certificate authority, on top of the system roots.
///
/// `dart:io` keeps its own copy of the system roots: it never reads the Android
/// user store and ignores `network_security_config`, so a CA installed on the
/// phone does not reach it. Which clients get [context] is the application's
/// choice.
class CustomCa {
  CustomCa._(this.name, this.pem);

  /// The file it came from, to show the user.
  final String name;

  /// Only the `CERTIFICATE` blocks of the file, so a private key picked by
  /// mistake is never stored.
  final String pem;

  /// The system roots plus this CA, built once and shared: do not add a client
  /// certificate or anything else to it, every user of this CA would get it.
  late final SecurityContext context = SecurityContext(withTrustedRoots: true)
    ..setTrustedCertificatesBytes(utf8.encode(pem));

  static final _block = RegExp(
    '-----BEGIN CERTIFICATE-----[A-Za-z0-9+/=\\s]+?-----END CERTIFICATE-----',
  );

  /// A root certificate is a few KB and a chain file a few times that; the cap
  /// keeps a video picked by mistake from being decoded on the UI isolate.
  static const maxBytes = 64 * 1024;

  /// Reads a `.pem`, `.crt` or `.cer` file, PEM or DER. Null when it holds no
  /// certificate `dart:io` accepts.
  static CustomCa? parse(String name, List<int> bytes) {
    if (bytes.isEmpty || bytes.length > maxBytes) return null;
    final text = utf8.decode(bytes, allowMalformed: true);
    final blocks = _block.allMatches(text).map((m) => m[0]!).toList();
    final pem = blocks.isNotEmpty ? '${blocks.join('\n')}\n' : _derToPem(bytes);
    // DER grows as PEM, and what is stored has to pass [fromJson] again.
    final stored = utf8.encode(pem);
    if (stored.length > maxBytes) return null;
    try {
      SecurityContext(
        withTrustedRoots: false,
      ).setTrustedCertificatesBytes(stored);
    } on TlsException {
      return null;
    }
    return CustomCa._(name, pem);
  }

  /// Null for anything but a stored certificate that still loads, so a damaged
  /// entry falls back to the system roots instead of failing at start.
  static CustomCa? fromJson(Object? json) => switch (json) {
    {'name': final String name, 'pem': final String pem} => parse(
      name,
      utf8.encode(pem),
    ),
    _ => null,
  };

  Map<String, dynamic> toJson() => {'name': name, 'pem': pem};

  static String _derToPem(List<int> der) {
    final b64 = base64.encode(der);
    final lines = [
      for (var i = 0; i < b64.length; i += 64)
        b64.substring(i, i + 64 > b64.length ? b64.length : i + 64),
    ];
    return '-----BEGIN CERTIFICATE-----\n${lines.join('\n')}\n'
        '-----END CERTIFICATE-----\n';
  }

  @override
  bool operator ==(Object other) =>
      other is CustomCa && other.name == name && other.pem == pem;

  @override
  int get hashCode => Object.hash(name, pem);
}
