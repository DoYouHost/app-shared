import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/server_localizations.dart';
import 'row.dart';

/// One saved server as a list shows it.
class ServerItem {
  const ServerItem({
    required this.id,
    required this.name,
    required this.host,
    this.localInUse,
    this.selected = false,
    this.muted = false,
  });

  /// Handed back to the callbacks; never part of a diagnostic id.
  final String id;
  final String name;
  final String host;

  /// Which of its addresses is in use; null when not known.
  final bool? localInUse;
  final bool selected;

  /// Its notifications are off.
  final bool muted;
}

/// The servers inside the application's settings.
class ServerListSection extends StatelessWidget {
  const ServerListSection({
    super.key,
    required this.area,
    required this.servers,
    required this.onOpen,
    required this.onAdd,
  });

  final String area;
  final List<ServerItem> servers;
  final ValueChanged<String> onOpen;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = ServerLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSectionHeader(l10n.serverServers),
        SettingsCard(
          rows: [
            for (final server in servers)
              _ServerTile(
                id: '$area.server_open',
                name: server.name,
                subtitle: !server.selected
                    ? server.host
                    : switch (server.localInUse) {
                        null => l10n.serverSelected,
                        true => l10n.serverSelectedLocal,
                        false => l10n.serverSelectedDefault,
                      },
                trailing: [
                  if (server.muted)
                    Padding(
                      padding: const EdgeInsets.only(right: DashSpace.sm),
                      child: Icon(
                        Icons.notifications_off_outlined,
                        size: DashIcon.sm,
                        color: t.textTertiary,
                        semanticLabel: l10n.serverMuted,
                      ),
                    ),
                  Icon(Icons.chevron_right, color: t.textTertiary),
                ],
                onTap: () => onOpen(server.id),
              ),
            ServerRow(
              id: '$area.add_server',
              title: l10n.serverAddServer,
              icon: Icons.add_rounded,
              ink: t.accentInk,
              onTap: onAdd,
            ),
          ],
        ),
      ],
    );
  }
}

/// The chip in the drawer header that opens the switcher. The application leaves
/// it out with a single server.
class ServerSwitcherChip extends StatelessWidget {
  const ServerSwitcherChip({
    super.key,
    required this.area,
    required this.name,
    required this.expanded,
    required this.onPressed,
  });

  final String area;
  final String name;
  final bool expanded;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    // Only as wide as its name, wherever it is put.
    return Align(
      alignment: AlignmentDirectional.centerStart,
      heightFactor: 1,
      child: logTag(
        '$area.switcher',
        expanded: expanded,
        OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: t.textPrimary,
            minimumSize: const Size(DashSize.d48, DashSize.d48),
            side: BorderSide(color: t.hairline),
            shape: const StadiumBorder(),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.dns_outlined,
                size: DashIcon.sm,
                color: t.textSecondary,
              ),
              const SizedBox(width: DashSpace.sm),
              Flexible(child: Text(name, style: t.titleSm)),
              const SizedBox(width: DashSpace.xs),
              Icon(expanded ? Icons.arrow_drop_up : Icons.arrow_drop_down),
            ],
          ),
        ),
      ),
    );
  }
}

/// What the open chip shows in the drawer. A column: the drawer scrolls it.
class ServerSwitcherList extends StatelessWidget {
  const ServerSwitcherList({
    super.key,
    required this.area,
    required this.servers,
    required this.onSelect,
    required this.onAdd,
    required this.onManage,
  });

  final String area;
  final List<ServerItem> servers;
  final ValueChanged<String> onSelect;
  final VoidCallback onAdd;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = ServerLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DashSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final server in servers)
            _ServerTile(
              id: '$area.server_select',
              name: server.name,
              subtitle: switch (server.localInUse) {
                null => server.host,
                true => l10n.serverLocalInUse,
                false => l10n.serverDefaultInUse,
              },
              selected: server.selected,
              trailing: [
                if (server.selected)
                  Icon(Icons.check_rounded, color: t.accentInk),
              ],
              onTap: () => onSelect(server.id),
            ),
          const Divider(
            indent: DashSpace.md,
            endIndent: DashSpace.md,
            height: DashSpace.lg,
          ),
          _ServerTile(
            id: '$area.add_server',
            name: l10n.serverAddServer,
            icon: Icons.add_rounded,
            onTap: onAdd,
          ),
          _ServerTile(
            id: '$area.manage_servers',
            name: l10n.serverManage,
            icon: Icons.settings_outlined,
            onTap: onManage,
          ),
        ],
      ),
    );
  }
}

class _ServerTile extends StatelessWidget {
  const _ServerTile({
    required this.id,
    required this.name,
    required this.onTap,
    this.subtitle,
    this.icon = Icons.dns_outlined,
    this.selected,
    this.trailing = const [],
  });

  final String id;
  final String name;
  final String? subtitle;
  final IconData icon;
  final bool? selected;
  final List<Widget> trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return logTag(
      id,
      selected: selected,
      Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DashRadius.lg),
          child: Padding(
            padding: const EdgeInsets.all(DashSpace.md),
            child: Row(
              children: [
                DashIconTile(
                  icon: icon,
                  size: DashSize.d48,
                  radius: DashRadius.lg,
                  iconSize: DashIcon.md,
                ),
                const SizedBox(width: DashSpace.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: t.titleMd),
                      if (subtitle case final subtitle?) ...[
                        const SizedBox(height: DashSpace.xs),
                        Text(subtitle, style: t.labelSoft),
                      ],
                    ],
                  ),
                ),
                ...trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
