import 'package:material_ui/material_ui.dart';

import 'package:dash_ui/dash_ui.dart';

/// The app's linear progress bar: rounded ends, the gauge track behind, the
/// accent in front. A null [value] leaves it indeterminate.
///
/// [height] and [radius] stay with the call site — the bars run from 4 px in a
/// list row to 8 px on a card — and [color] is for a bar that means
/// something other than progress towards done: an interval running out, a
/// supply running low.
///
/// A new [value] glides there on [DashMotion.value] instead of jumping, from
/// wherever the bar is; the first one is shown as it is. A screen reader is told
/// the value the bar is going to, never the ones it passes. Where the system
/// turns animations off it jumps.
class DashProgressBar extends StatelessWidget {
  const DashProgressBar({
    super.key,
    required this.value,
    required this.height,
    this.radius = 4,
    this.color,
  });

  final double? value;
  final double height;
  final double radius;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final target = value;
    Widget bar(double? shown) => LinearProgressIndicator(
      value: shown,
      minHeight: height,
      backgroundColor: t.gaugeTrack,
      color: color ?? t.accent,
      semanticsValue: target == null ? null : '${(target * 100).round()}%',
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: target == null
          ? bar(null)
          : TweenAnimationBuilder<double>(
              tween: Tween(end: target),
              duration: DashMotion.of(context, DashMotion.value),
              curve: DashMotion.curve,
              builder: (context, shown, _) => bar(shown),
            ),
    );
  }
}
