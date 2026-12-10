import 'usage_reporter.dart';

/// Reports which version of the server the application talked to, as
/// `server:<version>`.
///
/// The version is the application's to normalise: pass numbers only (`1.3.3`),
/// never the string a server sent. A server is software the user runs and may
/// have built themselves, so what it calls itself is input; whatever does not fit
/// the ledger's alphabet is refused there and not sent.
class UsageServerTracker {
  UsageServerTracker(this.reporter);

  final UsageReporter reporter;

  /// Event name for a server version. A prefix, like the other kinds, so a
  /// version cannot collide with a screen, a tap or an action.
  static String idOf(String version) => 'server:$version';

  void note(String version) {
    // `server:` alone would pass the ledger's alphabet and mean nothing.
    if (version.isEmpty) return;
    reporter.use(idOf(version));
  }
}
