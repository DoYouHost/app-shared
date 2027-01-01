import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';

/// One tappable row of a settings card.
class ServerRow extends StatelessWidget {
  const ServerRow({
    super.key,
    required this.id,
    required this.title,
    required this.onTap,
    this.value,
    this.detail,
    this.icon,
    this.badge,
    this.chevron = false,
    this.ink,
    this.iconInk,
  });

  final String id;
  final String title;
  final String? value;
  final String? detail;
  final IconData? icon;
  final Widget? badge;
  final bool chevron;

  /// The title's and icon's colour for an action row; null for a plain one.
  final Color? ink;
  final Color? iconInk;

  /// Null disables the row.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return logTag(
      id,
      Semantics(
        button: true,
        enabled: onTap != null,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DashRadius.lg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: DashSize.d48),
            child: Padding(
              padding: const EdgeInsets.all(DashSpace.md),
              child: Row(
                children: [
                  if (icon case final icon?) ...[
                    Icon(
                      icon,
                      size: DashIcon.md,
                      color: iconInk ?? ink ?? t.textSecondary,
                    ),
                    const SizedBox(width: DashSpace.md),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: DashSpace.sm,
                          runSpacing: DashSpace.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(title, style: t.titleSm.copyWith(color: ink)),
                            ?badge,
                          ],
                        ),
                        if (value case final value?) ...[
                          const SizedBox(height: DashSpace.xs),
                          Text(value, style: t.labelSoft),
                        ],
                        if (detail case final detail?) ...[
                          const SizedBox(height: DashSpace.xs),
                          Text(detail, style: t.label),
                        ],
                      ],
                    ),
                  ),
                  if (chevron) ...[
                    const SizedBox(width: DashSpace.sm),
                    Icon(Icons.chevron_right, color: t.textTertiary),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
