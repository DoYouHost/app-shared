import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_util/app_util.dart';
import 'package:dash_ui/dash_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A segment for [DashSegToggle].
typedef DashSegment<T> = ({T value, String label, IconData? icon});

/// Horizontal pill toggle (Specific/Any, Inherit/On/Off, Now/Later).
/// The selected segment wears the accent fill; the rest are neutral. Where a
/// label would be cut side by side (large text, a narrow screen) the segments
/// stack at full width instead. It measures through a [LayoutBuilder], so like
/// `ButtonPair` it cannot sit under a parent that asks for intrinsic sizes.
class DashSegToggle<T> extends StatelessWidget {
  const DashSegToggle({
    super.key,
    required this.id,
    required this.selected,
    required this.segments,
    required this.onChanged,
  });

  /// Log identifier, required from the call site: several toggles on one screen
  /// set different things, and one tag written into `build` would make a report
  /// say only that "a segment" was pressed.
  final String id;

  final T selected;
  final List<DashSegment<T>> segments;
  final ValueChanged<T> onChanged;

  /// Room a label needs beyond its measured width: layout rounds, and a word
  /// short by a fraction of a pixel would break.
  static const double _slack = 4;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final style = DefaultTextStyle.of(context).style.merge(t.bodyBold);
    final needed = [
      for (final seg in segments)
        // Padding, border and the icon with its gap, around the word.
        textWidth(context, seg.label, style) +
            _slack +
            2 * DashSpace.sm +
            2 +
            (seg.icon == null ? 0 : DashIcon.sm + DashSpace.sm),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        // No width to share out: side by side, each as wide as its word.
        if (!constraints.hasBoundedWidth) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < segments.length; i++) ...[
                if (i > 0) const SizedBox(width: DashSpace.sm),
                _segButton(t, segments[i]),
              ],
            ],
          );
        }
        final each =
            (constraints.maxWidth - DashSpace.sm * (segments.length - 1)) /
            segments.length;
        if (needed.every((w) => w <= each)) {
          return Row(
            children: [
              for (var i = 0; i < segments.length; i++) ...[
                if (i > 0) const SizedBox(width: DashSpace.sm),
                Expanded(child: _segButton(t, segments[i])),
              ],
            ],
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < segments.length; i++) ...[
              if (i > 0) const SizedBox(height: DashSpace.sm),
              _segButton(t, segments[i]),
            ],
          ],
        );
      },
    );
  }

  Widget _segButton(DashTokens t, DashSegment<T> seg) {
    final isSel = seg.value == selected;
    return Material(
      color: isSel ? t.accent : t.groupCard,
      borderRadius: BorderRadius.circular(DashRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(DashRadius.md),
        onTap: () => onChanged(seg.value),
        child: Container(
          // No `alignment`: it would fill whatever height the parent offers.
          constraints: const BoxConstraints(minHeight: DashSize.d48),
          padding: const EdgeInsets.symmetric(
            horizontal: DashSpace.sm,
            vertical: DashSpace.xs,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(DashRadius.md),
            border: Border.all(
              color: isSel ? Colors.transparent : t.groupCardBorder,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (seg.icon != null) ...[
                Icon(
                  seg.icon,
                  size: DashIcon.sm,
                  color: isSel ? t.onAccent : t.textSecondary,
                ),
                const SizedBox(width: DashSpace.sm),
              ],
              Flexible(
                child: Text(
                  seg.label,
                  textAlign: TextAlign.center,
                  style: t.bodyBold.copyWith(
                    color: isSel ? t.onAccent : t.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
        // The fill is the only thing that says which segment is on.
      ).tagged(id, selected: isSel),
    );
  }
}
