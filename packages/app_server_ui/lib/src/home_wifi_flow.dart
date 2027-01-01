import 'package:app_network/app_network.dart'
    show HomeWifiPermissionStatus, LocationAccess;
import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/server_localizations.dart';

/// Gets what reading the home Wi-Fi name takes: explanation, location request,
/// second explanation, background request. Answers what is granted at the end,
/// which may be nothing; the caller keeps whatever network it added.
///
/// Where Android no longer shows a dialog, [openAppSettings] opens instead and
/// the answer is what was granted before: read it again on resume.
///
/// [features] completes "Location access in the background lets … use the home
/// address", in the application's words and language. Google Play asks for every
/// feature that uses it to be named.
/// [backgroundOption] is `PackageManager.getBackgroundPermissionOptionLabel()`,
/// for an application that can read it.
Future<HomeWifiPermissionStatus> requestHomeWifiAccess(
  BuildContext context, {
  required String area,
  required String appName,
  required String features,
  required Future<HomeWifiPermissionStatus> Function() status,
  required Future<HomeWifiPermissionStatus> Function() request,
  required Future<HomeWifiPermissionStatus> Function() requestBackground,
  required Future<bool> Function() openAppSettings,
  String? backgroundOption,
}) {
  // A second tap while the flow runs joins it: no second explanation, and the
  // same answer.
  final navigator = Navigator.of(context, rootNavigator: true);
  return _running[navigator] ??= _flow(
    context,
    area: area,
    appName: appName,
    features: features,
    status: status,
    request: request,
    requestBackground: requestBackground,
    openAppSettings: openAppSettings,
    backgroundOption: backgroundOption,
  ).whenComplete(() => _running[navigator] = null);
}

final _running = Expando<Future<HomeWifiPermissionStatus>>(
  'homeWifiFlowRunning',
);

Future<HomeWifiPermissionStatus> _flow(
  BuildContext context, {
  required String area,
  required String appName,
  required String features,
  required Future<HomeWifiPermissionStatus> Function() status,
  required Future<HomeWifiPermissionStatus> Function() request,
  required Future<HomeWifiPermissionStatus> Function() requestBackground,
  required Future<bool> Function() openAppSettings,
  required String? backgroundOption,
}) async {
  final l10n = ServerLocalizations.of(context);
  Future<bool> explain(String id, String title, String message) =>
      confirmDialog(
        context,
        id: '$area.$id',
        icon: Icons.location_on_outlined,
        title: title,
        message: message,
        confirmLabel: l10n.serverAgree,
        cancelLabel: l10n.serverNotNow,
      );

  var now = await status();
  if (now.access == LocationAccess.none ||
      now.access == LocationAccess.approximate) {
    if (!context.mounted ||
        !await explain(
          'location_disclosure',
          l10n.serverLocationTitle,
          l10n.serverLocationMessage(appName),
        ) ||
        !context.mounted) {
      return now;
    }
    if (!now.canAskAgain) {
      await openAppSettings();
      return now;
    }
    now = await request();
  }
  if (now.access != LocationAccess.whileInUse) return now;
  if (!context.mounted ||
      !await explain(
        'background_disclosure',
        l10n.serverBackgroundTitle,
        l10n.serverBackgroundMessage(
          appName,
          features,
          backgroundOption ?? l10n.serverAllTheTime,
        ),
      ) ||
      !context.mounted) {
    return now;
  }
  if (!now.canAskAgain) {
    await openAppSettings();
    return now;
  }
  return await requestBackground();
}
