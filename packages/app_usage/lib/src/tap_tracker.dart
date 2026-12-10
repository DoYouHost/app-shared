import 'usage_reporter.dart';

/// Reports which named control the user pressed. Wire it to an
/// `InteractionProbe(onTap: tracker.onTap)` from `app_diagnostics`, which does
/// the hit-testing from the semantics tree; this package does not depend on it.
///
/// The probe hands over the identifier the application's decomposer left. If an
/// application forgets to give the probe its decomposer, a value encoded
/// alongside the id (`inventory.spool@PETG`) arrives whole, and the ledger's
/// alphabet refuses it for its `@` rather than sending it.
class UsageTapTracker {
  UsageTapTracker(this.reporter);

  final UsageReporter reporter;

  /// Event name for a tap. A prefix, like `screen:` and `action:`, so the three
  /// kinds of id cannot collide.
  static String idOf(String controlId) => 'tap:$controlId';

  void onTap(String controlId) => reporter.use(idOf(controlId));
}
