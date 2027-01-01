import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_server/app_server.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/server_localizations.dart';
import 'home_networks.dart';
import 'row.dart';

/// One address as the page shows it.
class AddressSummary {
  const AddressSummary(this.url, {this.detail});

  final String url;

  /// What is set for it ("Own certificate"), in the application's words.
  final String? detail;
}

/// A server's page, without its app bar.
class ServerPageBody extends StatelessWidget {
  const ServerPageBody({
    super.key,
    required this.area,
    required this.defaultAddress,
    required this.onOpenDefault,
    required this.onAddLocal,
    required this.onOpenLocal,
    required this.networks,
    required this.onAddCurrentNetwork,
    required this.onAddTypedNetwork,
    required this.onRemoveNetwork,
    required this.onAllowLocation,
    required this.onTurnLocationOn,
    required this.keptNote,
    required this.onSignOutAndRemove,
    this.name,
    this.onNameChanged,
    this.localAddress,
    this.localInUse = false,
    this.backgroundLocationMissing = false,
    this.wifi,
    this.localDidNotAnswer = false,
    this.applicationRows = const [],
    this.onAddServer,
  });

  final String area;

  /// The name field is shown when [onNameChanged] is given: with several
  /// servers only.
  final String? name;
  final ValueChanged<String>? onNameChanged;

  final AddressSummary defaultAddress;
  final AddressSummary? localAddress;

  /// Which address requests go to, when there are two. Null for a server that is
  /// not the one in use: neither.
  final bool? localInUse;
  final VoidCallback onOpenDefault;
  final VoidCallback onOpenLocal;
  final VoidCallback onAddLocal;

  /// What the network last read as, and whether the local address was tried on
  /// it without an answer. Null while not known.
  final WifiReading? wifi;
  final bool localDidNotAnswer;

  /// Location is allowed only while the application is open. Said also while the
  /// local address is in use, as it then works on screen and not in the background.
  final bool backgroundLocationMissing;

  final List<String> networks;
  final Future<void> Function() onAddCurrentNetwork;
  final ValueChanged<String> onAddTypedNetwork;
  final ValueChanged<String> onRemoveNetwork;
  final VoidCallback onAllowLocation;
  final VoidCallback onTurnLocationOn;

  final List<Widget> applicationRows;

  /// For a single server, whose page is where a second one starts.
  final VoidCallback? onAddServer;

  /// What stays on the server, said in the confirmation.
  final String keptNote;
  final Future<void> Function() onSignOutAndRemove;

  static const _gap = SizedBox(height: DashSpace.xl);

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = ServerLocalizations.of(context);
    final local = localAddress;
    final badge = DashPill(
      label: l10n.serverInUse,
      accent: t.accent,
      accentInk: t.accentInk,
      leadingDot: true,
      dense: true,
    );
    final reason = local == null || (localInUse ?? false)
        ? null
        : _reason(context);
    return ListView(
      padding: screenListPadding(context),
      children: [
        if (onNameChanged case final onNameChanged?) ...[
          TextFormField(
            initialValue: name,
            onChanged: onNameChanged,
            style: t.bodyStrong,
            decoration: dashDecoration(t, labelText: l10n.serverNameLabel),
          ).tagged('$area.name'),
          _gap,
        ],
        SettingsSectionHeader(l10n.serverAddresses),
        SettingsCard(
          rows: [
            ServerRow(
              id: '$area.address_default',
              title: local == null ? l10n.serverAddress : l10n.serverDefault,
              value: defaultAddress.url,
              detail: defaultAddress.detail,
              badge: local != null && localInUse == false ? badge : null,
              chevron: true,
              onTap: onOpenDefault,
            ),
            if (local != null)
              ServerRow(
                id: '$area.address_local',
                title: l10n.serverLocal,
                value: local.url,
                detail: local.detail,
                badge: localInUse ?? false ? badge : null,
                chevron: true,
                onTap: onOpenLocal,
              )
            else
              ServerRow(
                id: '$area.address_add_local',
                title: l10n.serverAddLocal,
                value: l10n.serverAddLocalNote,
                icon: Icons.add_rounded,
                ink: t.accentInk,
                onTap: onAddLocal,
              ),
          ],
        ),
        if (reason != null) ...[const SizedBox(height: DashSpace.sm), reason],
        if (local != null &&
            networks.isNotEmpty &&
            backgroundLocationMissing &&
            wifi is! WifiUnknown) ...[
          const SizedBox(height: DashSpace.sm),
          _locationBanner(
            l10n.serverNoBackgroundLocation,
            l10n.serverAllow,
            onAllowLocation,
          ),
        ],
        if (local != null) ...[
          _gap,
          SettingsSectionHeader(l10n.serverHomeNetworks),
          HomeNetworks(
            area: area,
            networks: networks,
            onAddCurrent: onAddCurrentNetwork,
            onAddTyped: onAddTypedNetwork,
            onRemove: onRemoveNetwork,
          ),
        ],
        if (applicationRows.isNotEmpty) ...[
          _gap,
          SettingsCard(rows: applicationRows),
        ],
        _gap,
        if (onAddServer case final onAddServer?) ...[
          SettingsCard(
            rows: [
              ServerRow(
                id: '$area.add_server',
                title: l10n.serverAddServer,
                icon: Icons.add_rounded,
                ink: t.accentInk,
                onTap: onAddServer,
              ),
            ],
          ),
          const SizedBox(height: DashSpace.md),
        ],
        _SignOutRow(
          area: area,
          keptNote: keptNote,
          onConfirmed: onSignOutAndRemove,
        ),
      ],
    );
  }

  Widget _locationBanner(
    String title,
    String action,
    VoidCallback onTap, {
    IconData? icon,
  }) => DashBanner(
    id: '$area.location_problem',
    tone: DashBannerTone.warning,
    icon: icon,
    title: title,
    actionLabel: action,
    onTap: onTap,
  );

  /// Why the local address is not used, or null while there is nothing to say.
  Widget? _reason(BuildContext context) {
    final l10n = ServerLocalizations.of(context);
    Widget note(String text) => InlineNote(
      text,
      icon: Icons.wifi_off_rounded,
      padding: EdgeInsets.zero,
    );
    if (networks.isEmpty) return note(l10n.serverReasonNoNetworks);
    return switch (wifi) {
      null => null,
      WifiUnknown(:final reason) => switch (reason) {
        WifiUnknownReason.permission => _locationBanner(
          l10n.serverNoLocation,
          l10n.serverAllow,
          onAllowLocation,
        ),
        WifiUnknownReason.backgroundPermission => _locationBanner(
          l10n.serverNoBackgroundLocation,
          l10n.serverAllow,
          onAllowLocation,
        ),
        WifiUnknownReason.locationOff => _locationBanner(
          l10n.serverLocationOff,
          l10n.serverTurnOn,
          onTurnLocationOn,
          icon: Icons.location_off_outlined,
        ),
        WifiUnknownReason.unavailable => note(l10n.serverReasonUnavailable),
      },
      // Where the phone is says nothing about a server that is not in use.
      OnWifi() || NotOnWifi() when localInUse == null => null,
      OnWifi(:final ssid) when networks.contains(ssid) =>
        localDidNotAnswer ? note(l10n.serverReasonNoAnswer) : null,
      OnWifi() || NotOnWifi() => note(l10n.serverReasonNotHome),
    };
  }
}

class _SignOutRow extends StatefulWidget {
  const _SignOutRow({
    required this.area,
    required this.keptNote,
    required this.onConfirmed,
  });

  final String area;
  final String keptNote;
  final Future<void> Function() onConfirmed;

  @override
  State<_SignOutRow> createState() => _SignOutRowState();
}

class _SignOutRowState extends State<_SignOutRow> {
  bool _busy = false;

  Future<void> _ask() async {
    if (_busy) return;
    _busy = true;
    try {
      final l10n = ServerLocalizations.of(context);
      final confirmed = await confirmDialog(
        context,
        id: '${widget.area}.remove_confirm',
        title: l10n.serverRemoveTitle,
        message: '${l10n.serverRemoveMessage}\n\n${widget.keptNote}',
        confirmLabel: l10n.serverSignOutRemove,
        destructive: true,
      );
      // Confirmed is confirmed, even if the page went away under the dialog.
      if (confirmed) await widget.onConfirmed();
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) => SettingsCard(
    rows: [
      ServerRow(
        id: '${widget.area}.sign_out_remove',
        title: ServerLocalizations.of(context).serverSignOutRemove,
        icon: Icons.logout_rounded,
        ink: DashTokens.of(context).dangerInk,
        onTap: _ask,
      ),
    ],
  );
}
