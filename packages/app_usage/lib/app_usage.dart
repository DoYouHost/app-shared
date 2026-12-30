/// Opt-in, anonymous "which parts of the app are used".
///
/// What leaves the phone is one event per screen per local day the user opened
/// it (`screen:/orders/:id/edit`, a route *pattern*), every write the server
/// accepted (`action:POST:/queue/:id/start`) and every named control pressed
/// (`tap:queue.add`), and the version of the server it talked to
/// (`server:1.3.3`, or `server:printbuddy:0.2.5.7` for a fork), with the day as the only property. No counts, no time of day, no order: the
/// ledger is a set, and a day is sent after it is over, sorted.
///
/// Three things bind it to an application, each a parameter:
///
/// * [UsageStorage] — where the consent and the ledger are kept;
/// * [UsageTransport] — [AptabaseTransport] for a self-hosted Aptabase, or any
///   other sink;
/// * the consent screen, which calls [UsageReporter.setConsent]: `app_usage_ui`,
///   or the application's own.
library;

export 'src/action_tracker.dart';
export 'src/aptabase_transport.dart';
export 'src/day_ticker.dart';
export 'src/route_tracker.dart';
export 'src/server_tracker.dart';
export 'src/tap_tracker.dart';
export 'src/usage_ledger.dart';
export 'src/usage_reporter.dart';
export 'src/usage_stats.dart';
