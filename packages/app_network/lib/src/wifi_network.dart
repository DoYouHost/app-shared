import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'channel.dart';

/// Why there is no network name.
enum WifiSsidMissing {
  notOnWifi,

  /// Precise location is not granted; approximate is not enough.
  permission,

  /// Granted only while in use, and no screen is visible. A foreground service
  /// that is not of type `location` counts as not visible.
  backgroundPermission,

  /// Location is switched off on the device.
  locationOff,
  unavailable,
}

/// The answer of [WifiNetwork.read].
@immutable
sealed class WifiReading {
  const WifiReading();
}

final class WifiSsid extends WifiReading {
  const WifiSsid(this.ssid);

  /// Without quotes. A name that is not UTF-8 arrives as the hex digits Android
  /// gives for it. Never log it.
  final String ssid;

  @override
  bool operator ==(Object other) => other is WifiSsid && other.ssid == ssid;

  @override
  int get hashCode => ssid.hashCode;

  @override
  String toString() => 'WifiSsid(hidden)';
}

final class WifiNoSsid extends WifiReading {
  const WifiNoSsid(this.reason);

  final WifiSsidMissing reason;

  @override
  bool operator ==(Object other) =>
      other is WifiNoSsid && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'WifiNoSsid(${reason.name})';
}

abstract final class WifiNetwork {
  static const _events = EventChannel('dev.doyouhost.app_network/changes');

  // One stream for the isolate: a second receiveBroadcastStream() would replace
  // the first one's message handler.
  static final Stream<void> _changes = _events.receiveBroadcastStream().map(
    (_) {},
  );

  static Future<WifiReading> read() async {
    final answer = await ask('readWifi');
    if (answer is Map) {
      final ssid = answer['ssid'];
      if (ssid is String && ssid.isNotEmpty) return WifiSsid(ssid);
      final reason = WifiSsidMissing.values.asNameMap()[answer['reason']];
      if (reason != null) return WifiNoSsid(reason);
    }
    return const WifiNoSsid(WifiSsidMissing.unavailable);
  }

  /// A Wi-Fi network appeared or was lost, or the default network changed (VPN
  /// up or down). Broadcast; the platform is watched only while listened to.
  ///
  /// One switch fires it twice: at once, and when the networks have settled.
  /// It may fire right after listening although nothing changed, and it does
  /// not fire when the user grants a permission or switches location on: read
  /// again when the application resumes.
  static Stream<void> get changes =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? _changes
      : const Stream.empty();
}
