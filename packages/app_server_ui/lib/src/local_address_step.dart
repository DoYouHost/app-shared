import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/server_localizations.dart';
import 'checked_url.dart';
import 'home_networks.dart';

/// The optional step after a server was added, without its app bar (titled
/// `ServerLocalizations.serverLocalTitle`). Saving needs a network: an address
/// kept without one would be used everywhere.
class LocalAddressStep extends StatefulWidget {
  const LocalAddressStep({
    super.key,
    required this.area,
    required this.networks,
    required this.onAddCurrentNetwork,
    required this.onAddTypedNetwork,
    required this.onRemoveNetwork,
    required this.check,
    required this.save,
    required this.onSaved,
    required this.onSkip,
  });

  final String area;

  /// Held by the application until [save].
  final List<String> networks;
  final Future<void> Function() onAddCurrentNetwork;
  final ValueChanged<String> onAddTypedNetwork;
  final ValueChanged<String> onRemoveNetwork;
  final Future<AddressCheckProblem?> Function(String url) check;
  final Future<void> Function(String url) save;
  final VoidCallback onSaved;
  final VoidCallback onSkip;

  @override
  State<LocalAddressStep> createState() => _LocalAddressStepState();
}

class _LocalAddressStepState extends State<LocalAddressStep> with CheckedUrl {
  void _save() {
    if (widget.networks.isEmpty) return;
    submit(check: widget.check, save: widget.save, done: widget.onSaved);
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = ServerLocalizations.of(context);
    final ready = url.text.trim().isNotEmpty && widget.networks.isNotEmpty;
    return ListView(
      padding: screenListPadding(context),
      children: [
        Container(
          padding: const EdgeInsets.all(DashSpace.lg),
          decoration: t.cardBox,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.serverStepIntro, style: t.bodySoft),
              const SizedBox(height: DashSpace.lg),
              urlField('${widget.area}.local_url', onSubmitted: _save),
              const SizedBox(height: DashSpace.sm),
              whileIdle(
                HomeNetworks(
                  area: widget.area,
                  networks: widget.networks,
                  onAddCurrent: widget.onAddCurrentNetwork,
                  onAddTyped: widget.onAddTypedNetwork,
                  onRemove: widget.onRemoveNetwork,
                  card: false,
                ),
              ),
              ?problemNote,
              if (url.text.trim().isNotEmpty && widget.networks.isEmpty)
                InlineNote(
                  l10n.serverStepNeedsNetwork,
                  icon: Icons.info_outline,
                ),
              const SizedBox(height: DashSpace.md),
              saveButton('${widget.area}.local_save', ready ? _save : null),
              const SizedBox(height: DashSpace.sm),
              FilledButton(
                style: dashNeutralButtonStyle(t),
                onPressed: busy ? null : widget.onSkip,
                child: Text(l10n.serverSkip),
              ).tagged('${widget.area}.local_skip'),
            ],
          ),
        ),
      ],
    );
  }
}
