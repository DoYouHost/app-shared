import 'package:flutter/foundation.dart' show immutable, listEquals;

/// One address a server answers on.
@immutable
final class ServerAddress {
  /// Throws [ArgumentError] for an empty [id], a [url] that is not http(s) with
  /// a host, or a [wifi] whose names are all blank: read as empty it would
  /// make a home-only address usable everywhere.
  ServerAddress({
    required this.id,
    required this.url,
    Iterable<String> wifi = const [],
  }) : wifi = List.unmodifiable(
         {for (final name in wifi) name.trim()}..remove(''),
       ) {
    // No value in the message: addresses and SSIDs never reach a log.
    if (id.isEmpty) throw ArgumentError('empty address id');
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !(uri.isScheme('http') || uri.isScheme('https')) ||
        uri.host.isEmpty) {
      throw ArgumentError('not an http(s) address');
    }
    if (this.wifi.isEmpty && wifi.isNotEmpty) {
      throw ArgumentError('blank Wi-Fi names');
    }
  }

  final String id;

  /// The base URL.
  final String url;

  /// The SSIDs it may be used on; empty means anywhere.
  final List<String> wifi;

  bool get isConditional => wifi.isNotEmpty;

  /// Null for anything broken.
  static ServerAddress? tryParse(Object? json) {
    if (json case {'id': final String id, 'url': final String url}) {
      final wifi = (json as Map)['wifi'] ?? const <Object?>[];
      if (wifi is! List) return null;
      final names = wifi.whereType<String>().toList();
      if (names.isEmpty && wifi.isNotEmpty) return null;
      try {
        return ServerAddress(id: id, url: url, wifi: names);
      } on ArgumentError {
        return null;
      }
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'url': url,
    if (wifi.isNotEmpty) 'wifi': wifi,
  };

  @override
  bool operator ==(Object other) =>
      other is ServerAddress &&
      other.id == id &&
      other.url == url &&
      listEquals(other.wifi, wifi);

  @override
  int get hashCode => Object.hash(id, url, Object.hashAll(wifi));

  @override
  String toString() => 'ServerAddress($id, conditional: $isConditional)';
}

/// The first address usable anywhere. Throws [ArgumentError] when there is none.
ServerAddress defaultAddressOf(List<ServerAddress> addresses) =>
    addresses.firstWhere(
      (address) => !address.isConditional,
      orElse: () => throw ArgumentError('no unconditional address'),
    );

/// How the application's payload of a server goes to and from JSON.
final class PayloadCodec<T> {
  const PayloadCodec({required this.decode, required this.encode});

  /// May throw; the server is then dropped.
  final T Function(Object? json) decode;
  final Object? Function(T data) encode;
}

/// A saved server. [data] is the application's own, compared with its `==`.
@immutable
final class ServerEntry<T> {
  /// [addresses] are in order of preference. Throws [ArgumentError] for an
  /// empty [id], a repeated address id, or no unconditional address.
  ServerEntry({
    required this.id,
    this.label,
    required List<ServerAddress> addresses,
    required this.data,
  }) : addresses = List.unmodifiable(addresses) {
    if (id.isEmpty) throw ArgumentError('empty server id');
    if ({for (final a in addresses) a.id}.length != addresses.length) {
      throw ArgumentError('repeated address id');
    }
    defaultAddressOf(addresses);
  }

  /// Stable and opaque: changing an address never changes it.
  final String id;
  final String? label;
  final List<ServerAddress> addresses;
  final T data;

  ServerAddress get defaultAddress => defaultAddressOf(addresses);

  /// Drops broken and repeated addresses; null when the rest is not a server.
  static ServerEntry<T>? tryParse<T>(Object? json, PayloadCodec<T> codec) {
    if (json case {
      'id': final String id,
      'addresses': final List<dynamic> raw,
    }) {
      final addresses = <String, ServerAddress>{};
      for (final item in raw) {
        final address = ServerAddress.tryParse(item);
        if (address != null) addresses.putIfAbsent(address.id, () => address);
      }
      final map = json as Map;
      try {
        return ServerEntry<T>(
          id: id,
          label: map['label'] is String ? map['label'] as String : null,
          addresses: addresses.values.toList(),
          data: codec.decode(map['data']),
        );
      } on Object {
        // The codec is the application's and may throw anything.
        return null;
      }
    }
    return null;
  }

  Map<String, dynamic> toJson(PayloadCodec<T> codec) => {
    'id': id,
    if (label != null) 'label': label,
    'addresses': [for (final address in addresses) address.toJson()],
    'data': codec.encode(data),
  };

  @override
  bool operator ==(Object other) =>
      other is ServerEntry<T> &&
      other.id == id &&
      other.label == label &&
      listEquals(other.addresses, addresses) &&
      other.data == data;

  @override
  int get hashCode => Object.hash(id, label, Object.hashAll(addresses), data);

  @override
  String toString() => 'ServerEntry($id, addresses: ${addresses.length})';
}
