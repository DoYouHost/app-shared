import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:dash_ui/dash_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'confirm_dialog.dart';

/// Something the user installed (an imported certificate): what it is, and a
/// button that removes it after asking.
///
/// [id] tags the remove button; the dialog is `<id>_confirm`. A null [onRemove]
/// disables the button.
class DashInstalledRow extends StatelessWidget {
  const DashInstalledRow({
    super.key,
    required this.id,
    required this.icon,
    required this.label,
    required this.removeTooltip,
    required this.confirmTitle,
    required this.confirmMessage,
    required this.confirmLabel,
    required this.onRemove,
  });

  final String id;
  final IconData icon;
  final String label;
  final String removeTooltip;
  final String confirmTitle;
  final String confirmMessage;
  final String confirmLabel;
  final Future<void> Function()? onRemove;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final remove = onRemove;
    return Row(
      children: [
        Icon(icon, size: DashIcon.md, color: t.accent),
        const SizedBox(width: DashSpace.sm),
        Expanded(child: Text(label, style: t.body)),
        IconButton(
          onPressed: remove == null ? null : () => _remove(context, remove),
          tooltip: removeTooltip,
          // On the button, not the icon, so a disabled one still dims.
          color: t.textSecondary,
          icon: const Icon(Icons.close),
        ).tagged(id),
      ],
    );
  }

  Future<void> _remove(
    BuildContext context,
    Future<void> Function() remove,
  ) async {
    final yes = await confirmDialog(
      context,
      id: '${id}_confirm',
      title: confirmTitle,
      message: confirmMessage,
      confirmLabel: confirmLabel,
      destructive: true,
    );
    if (!yes || !context.mounted) return;
    await remove();
  }
}
