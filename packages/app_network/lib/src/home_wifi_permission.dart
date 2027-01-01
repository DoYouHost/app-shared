import 'package:flutter/foundation.dart';

import 'channel.dart';

enum LocationAccess {
  none,

  /// Android 12+: the network name cannot be read with this.
  approximate,
  whileInUse,

  /// Below Android 10 precise location always includes the background.
  always,
}

@immutable
class HomeWifiPermissionStatus {
  const HomeWifiPermissionStatus({
    required this.access,
    required this.locationOn,
    required this.canAskAgain,
  });

  final LocationAccess access;

  /// The device-wide location switch.
  final bool locationOn;

  /// False once Android stopped showing the dialog for the next step
  /// ([HomeWifiPermission.request] below `whileInUse`,
  /// [HomeWifiPermission.requestBackground] after it): offer
  /// [HomeWifiPermission.openAppSettings] instead.
  final bool canAskAgain;

  @override
  bool operator ==(Object other) =>
      other is HomeWifiPermissionStatus &&
      other.access == access &&
      other.locationOn == locationOn &&
      other.canAskAgain == canAskAgain;

  @override
  int get hashCode => Object.hash(access, locationOn, canAskAgain);

  @override
  String toString() =>
      'HomeWifiPermissionStatus(${access.name}, locationOn: $locationOn, '
      'canAskAgain: $canAskAgain)';
}

abstract final class HomeWifiPermission {
  static Future<HomeWifiPermissionStatus> status() => _status('status');

  /// Asks for approximate and precise location. Without a visible screen (a
  /// headless engine) nothing is shown and the current status comes back.
  static Future<HomeWifiPermissionStatus> request() => _status('request');

  /// "All the time", a step of its own: Android 11+ opens the settings page of
  /// the application for it. Does nothing below `whileInUse`. Explain why
  /// before calling it.
  static Future<HomeWifiPermissionStatus> requestBackground() =>
      _status('requestBackground');

  /// False when no settings screen could be opened.
  static Future<bool> openAppSettings() async =>
      await ask('openAppSettings') == true;

  static Future<bool> openLocationSettings() async =>
      await ask('openLocationSettings') == true;

  static Future<HomeWifiPermissionStatus> _status(String method) async {
    final answer = await ask(method);
    final map = answer is Map ? answer : const {};
    return HomeWifiPermissionStatus(
      access:
          LocationAccess.values.asNameMap()[map['access']] ??
          LocationAccess.none,
      locationOn: map['locationOn'] == true,
      canAskAgain: map['canAskAgain'] == true,
    );
  }
}
