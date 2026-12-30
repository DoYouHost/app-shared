import 'aptabase_transport.dart';
import 'usage_reporter.dart';

/// Where usage statistics go, taken from the build. A build without both has
/// nowhere to send to: the switch is not offered and nothing is ever recorded.
class UsageConfig {
  static const appKey = String.fromEnvironment('USAGE_APP_KEY');
  static const host = String.fromEnvironment('USAGE_HOST');

  static bool get isConfigured => appKey.isNotEmpty && host.isNotEmpty;
}

class _NoTransport implements UsageTransport {
  const _NoTransport();

  @override
  Future<void> send(String id, {required String day}) async {}

  @override
  Future<void> discardQueued() async {}
}

class _InertStorage implements UsageStorage {
  @override
  Future<String?> read() async => null;

  @override
  Future<void> write(String value) async {}
}

/// The reporter of the UI isolate.
///
/// A static, for the HTTP clients an application builds where it has no `ref`.
/// Only what called [open] has one: a background isolate never runs `main`, so it
/// sees null here and counts nothing.
class UsageStats {
  static UsageReporter? reporter;

  /// Reads the stored consent, so the very first frame already knows it.
  ///
  /// A build with nowhere to send to reads nothing and records nothing: handing
  /// back a stored "granted" would have the router and the HTTP client keep
  /// filling the ledger for a switch that is not even shown.
  static Future<UsageReporter> open(UsageStorage storage) async {
    if (!UsageConfig.isConfigured) return inert();
    final opened = UsageReporter(
      storage: storage,
      transport: AptabaseTransport(
        appKey: UsageConfig.appKey,
        host: UsageConfig.host,
      ),
    );
    await opened.load();
    return reporter = opened;
  }

  /// A reporter that never records: what stands until [open] gave another, so a
  /// test that builds the router or an HTTP client needs no setup for it.
  static UsageReporter inert() =>
      UsageReporter(storage: _InertStorage(), transport: const _NoTransport());
}
