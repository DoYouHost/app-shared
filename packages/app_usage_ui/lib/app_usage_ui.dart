/// The consent side of `app_usage`: the one-time question, the page that says
/// what is sent, and the controller that records only while the answer is yes.
///
/// The application wires four things:
///
/// * `usageReporterProvider` overridden with what `UsageStats.open` returned, and
///   `usageBindingsProvider` with its [UsageBindings], in its root
///   `ProviderScope`;
/// * `usageControllerProvider` read once at launch, which is what starts the
///   recording and the day's flush;
/// * `UsageLocalizations.delegate` in `MaterialApp.localizationsDelegates`,
///   beside material_ui's `GlobalMaterialLocalizations.delegates`, not the
///   generated `UsageLocalizations.localizationsDelegates`: material_ui widgets
///   do not find the Material strings `gen-l10n` fills that one with;
/// * [askForUsageStats] called from its first screen, and a switch in its
///   settings, offered while `usageAvailableProvider` is true.
library;

import 'src/usage_bindings.dart';
import 'src/usage_prompt.dart';

export 'l10n/usage_localizations.dart';
export 'src/usage_bindings.dart';
export 'src/usage_controller.dart';
export 'src/usage_details_screen.dart';
export 'src/usage_prompt.dart';
