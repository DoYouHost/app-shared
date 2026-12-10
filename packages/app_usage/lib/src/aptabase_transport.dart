import 'package:aptabase_flutter/aptabase_flutter.dart';
import 'package:aptabase_flutter/storage_manager_shared_prefs.dart';
import 'package:flutter/foundation.dart';

import 'usage_reporter.dart';

/// Sends to an Aptabase server through the official SDK.
///
/// What the SDK adds to every event, read from its source (0.5.0): OS name and
/// version, locale, app version and build, whether it is a debug build, and its
/// own version. No device model, no identifier: the "user" is a hash the server
/// makes of the IP and user agent with a salt that rotates daily.
class AptabaseTransport implements UsageTransport {
  AptabaseTransport({
    required this.appKey,
    required this.host,
    this.tickDuration = const Duration(minutes: 15),
  });

  /// `A-SH-…` for a self-hosted server.
  final String appKey;
  final String host;

  /// How often the SDK looks for queued events. Its default is 30 s, and its
  /// timer is never stopped when the app goes to the background, so a process
  /// kept alive by the foreground service would wake twice a minute for a queue
  /// that is filled once a day. It also sends when the app becomes inactive,
  /// which is when a flush is usually waiting.
  final Duration tickDuration;

  @visibleForTesting
  InitOptions get initOptions =>
      InitOptions(host: host, tickDuration: tickDuration);

  // The SDK keeps its client in `late final` statics, so a second `init` in one
  // process throws.
  static bool _initialised = false;

  // The SDK's own default store, held here so `discardQueued` can reach it:
  // the SDK keeps a copy of the queue in memory, so removing preference keys
  // alone would still send what was queued. Static like `_initialised`: the
  // queue belongs to the one SDK client, whichever transport object reaches it.
  static final _storage = StorageManagerSharedPrefs();

  Future<void> _ensureInit() async {
    if (_initialised) return;
    await Aptabase.init(appKey, initOptions, _storage);
    _initialised = true;
  }

  @override
  Future<void> send(String id, {required String day}) async {
    await _ensureInit();
    await Aptabase.instance.trackEvent(id, {'day': day});
  }

  @override
  Future<void> discardQueued() async {
    await _storage.init();
    final queued = await _storage.getItems(1 << 30);
    await _storage.deleteEvents({for (final e in queued) e.key});
  }
}
