import 'package:flutter/foundation.dart' show immutable;

/// The phone's network, as far as an address choice needs it.
abstract interface class NetworkSource {
  Future<WifiReading> read();

  /// An event as soon as the network may have changed. Every selector listens,
  /// so it must be a broadcast stream.
  Stream<void> get changes;
}

@immutable
sealed class WifiReading {
  const WifiReading();
}

final class OnWifi extends WifiReading {
  const OnWifi(this.ssid);

  final String ssid;

  @override
  bool operator ==(Object other) => other is OnWifi && other.ssid == ssid;

  @override
  int get hashCode => ssid.hashCode;

  @override
  String toString() => 'OnWifi';
}

final class NotOnWifi extends WifiReading {
  const NotOnWifi();

  @override
  bool operator ==(Object other) => other is NotOnWifi;

  @override
  int get hashCode => (NotOnWifi).hashCode;

  @override
  String toString() => 'NotOnWifi';
}

enum WifiUnknownReason {
  permission,
  backgroundPermission,
  locationOff,
  unavailable,
}

/// On Wi-Fi or not, the network cannot be named.
final class WifiUnknown extends WifiReading {
  const WifiUnknown(this.reason);

  final WifiUnknownReason reason;

  @override
  bool operator ==(Object other) =>
      other is WifiUnknown && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'WifiUnknown(${reason.name})';
}
