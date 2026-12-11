import 'usage_reporter.dart';

/// Reports which version of the server the application talked to, as
/// `server:<version>`, or `server:<family>:<version>` for a server that is a
/// fork of the one the application is made for.
///
/// The version is the application's to normalise: pass numbers only (`1.3.3`),
/// never the string a server sent. A server is software the user runs and may
/// have built themselves, so what it calls itself is input. The ledger refuses
/// anything after `server:` that is not dotted numbers, as a second line, not the
/// first: the application is the one that knows which numbers are the version.
///
/// The family is the application's too: a short lowercase token it chose
/// (`printbuddy`), never anything the server reported. Leave it out for the
/// main server so its ids stay what they always were.
class UsageServerTracker {
  UsageServerTracker(this.reporter);

  final UsageReporter reporter;

  /// Event name for a server version. A prefix, like the other kinds, so a
  /// version cannot collide with a screen, a tap or an action.
  static String idOf(String version, {String? family}) =>
      family == null ? 'server:$version' : 'server:$family:$version';

  void note(String version, {String? family}) =>
      reporter.use(idOf(version, family: family));
}
