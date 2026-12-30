import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

/// A server as it is counted: the numbers of its release and, for a fork, the
/// application's own token for it. Never a string the server reported; see
/// `UsageServerTracker`.
typedef UsageServer = ({String version, String? family});

/// What the question and the details say about this application.
///
/// The application's to say, not this package's: each line is a claim about its
/// own nouns, a printer's name or a vehicle's plate. Already localized.
typedef UsageTexts = ({
  /// The question's body: what is sent, and what of the user's never is.
  String promptBody,

  /// An example under each kind of thing sent.
  String screensExample,
  String tapsExample,
  String writesExample,

  /// "Version of your … server, numbers only".
  String sentServer,

  /// The names that are not sent, and the secrets.
  String notSentNames,
  String notSentSecrets,
});

/// Everything the consent flow needs from the application.
class UsageBindings {
  const UsageBindings({
    required this.isDemo,
    required this.server,
    required this.texts,
    required this.exampleIds,
    this.decompose = noSemanticsIdFields,
    this.maxContentWidth,
  });

  /// Whether the server is a demo, whose screens and writes are the
  /// application's own fake: nothing is recorded and nobody is asked.
  final ProviderListenable<bool> isDemo;

  /// The server in use, null while none has answered. Not read before the user
  /// has agreed.
  final ProviderListenable<UsageServer?> server;

  final UsageTexts Function(BuildContext context) texts;

  /// One day of statistics as it would leave the phone. Build it with the
  /// trackers' own `idOf`, so the example cannot drift from what is sent.
  final List<String> exampleIds;

  /// The application's splitter of a control's id, the one its log uses: without
  /// it a control that encodes a value beside its id is never counted.
  final SemanticsIdDecomposer decompose;

  /// Caps the details' width on a tablet; null lets them span the display.
  final double? maxContentWidth;
}

/// Overridden once, in the application's root `ProviderScope`. Not read in a
/// build that has nowhere to send to.
final usageBindingsProvider = Provider<UsageBindings>(
  (_) => throw UnimplementedError(
    'usageBindingsProvider has no override: the application has to say in its '
    'root ProviderScope which server is counted and what the question promises.',
  ),
);
