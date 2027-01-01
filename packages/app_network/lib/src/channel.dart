import 'package:flutter/services.dart';

const channel = MethodChannel('dev.doyouhost.app_network');

/// The native answer, or null when there is none: another platform, an engine
/// without the plugin, or a platform error.
Future<Object?> ask(String method) async {
  try {
    return await channel.invokeMethod<Object?>(method);
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
}
