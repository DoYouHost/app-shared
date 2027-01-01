import 'dart:convert';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/server_localizations.dart';
import 'row.dart';

/// The longest network name Wi-Fi allows.
const _maxSsidBytes = 32;

/// The rows of the home Wi-Fi list: the names, "add current" and "type a name".
/// A typed name arrives trimmed, new to [networks] and at most 32 bytes.
class HomeNetworks extends StatefulWidget {
  const HomeNetworks({
    super.key,
    required this.area,
    required this.networks,
    required this.onAddCurrent,
    required this.onAddTyped,
    required this.onRemove,
    this.card = true,
  });

  final String area;
  final List<String> networks;

  /// Runs the permission flow and adds the network the phone is on.
  final Future<void> Function() onAddCurrent;
  final ValueChanged<String> onAddTyped;
  final ValueChanged<String> onRemove;

  /// False inside a card that is already there.
  final bool card;

  @override
  State<HomeNetworks> createState() => _HomeNetworksState();
}

class _HomeNetworksState extends State<HomeNetworks> {
  bool _adding = false;
  bool _typing = false;

  Future<void> _addCurrent() async {
    if (_adding) return;
    setState(() => _adding = true);
    try {
      await widget.onAddCurrent();
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  Future<void> _type() async {
    if (_typing) return;
    _typing = true;
    try {
      final name = await dashDialog<String>(
        context,
        builder: (_) =>
            _NetworkDialog(area: widget.area, taken: widget.networks),
      );
      // The current network may have been added under the dialog.
      if (name != null && mounted && !widget.networks.contains(name)) {
        widget.onAddTyped(name);
      }
    } finally {
      _typing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = ServerLocalizations.of(context);
    final rows = [
      for (final name in widget.networks)
        Padding(
          padding: const EdgeInsets.only(left: DashSpace.md),
          child: Row(
            children: [
              Icon(
                Icons.wifi_rounded,
                size: DashIcon.md,
                color: t.textSecondary,
              ),
              const SizedBox(width: DashSpace.md),
              Expanded(child: Text(name, style: t.bodyStrong)),
              IconButton(
                onPressed: () => widget.onRemove(name),
                tooltip: l10n.serverRemoveNetwork(name),
                color: t.textSecondary,
                icon: const Icon(Icons.close),
              ).tagged('${widget.area}.network_remove'),
            ],
          ),
        ),
      ServerRow(
        id: '${widget.area}.network_add_current',
        title: l10n.serverAddCurrentNetwork,
        icon: Icons.add_rounded,
        ink: t.accentInk,
        onTap: _adding ? null : _addCurrent,
      ),
      ServerRow(
        id: '${widget.area}.network_type',
        title: l10n.serverTypeNetwork,
        icon: Icons.edit_outlined,
        ink: t.accentInk,
        onTap: _type,
      ),
    ];
    return widget.card ? SettingsCard(rows: rows) : Column(children: rows);
  }
}

class _NetworkDialog extends StatefulWidget {
  const _NetworkDialog({required this.area, required this.taken});

  final String area;
  final List<String> taken;

  @override
  State<_NetworkDialog> createState() => _NetworkDialogState();
}

class _NetworkDialogState extends State<_NetworkDialog> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String get _value => _name.text.trim();

  String? _error(ServerLocalizations l10n) {
    if (utf8.encode(_value).length > _maxSsidBytes) {
      return l10n.serverNetworkTooLong;
    }
    // Exact case: Wi-Fi names that differ in it are different networks.
    return widget.taken.contains(_value) ? l10n.serverNetworkDuplicate : null;
  }

  bool get _valid =>
      _value.isNotEmpty && _error(ServerLocalizations.of(context)) == null;

  void _done() {
    // A second tap lands while the dialog is on its way out.
    if (_valid && ModalRoute.of(context)!.isCurrent) {
      Navigator.pop(context, _value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = ServerLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.serverTypeNetwork),
      content: TextField(
        controller: _name,
        autofocus: true,
        autocorrect: false,
        enableSuggestions: false,
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _done(),
        decoration: dashDecoration(
          t,
          labelText: l10n.serverNetworkName,
          errorText: _error(l10n),
        ).copyWith(errorMaxLines: 5),
      ).tagged('${widget.area}.network_name'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ).tagged('${widget.area}.network_cancel'),
        FilledButton(
          onPressed: _valid ? _done : null,
          child: Text(l10n.serverAdd),
        ).tagged('${widget.area}.network_confirm'),
      ],
    );
  }
}
