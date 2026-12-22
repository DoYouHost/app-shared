import 'package:dash_ui/dash_ui.dart';
import 'package:material_ui/material_ui.dart';

/// [showDialog] whose dialog fades in and grows from [_from] to full size over
/// [DashMotion.dialog]. Where the system turned animations off it simply is
/// there. Closing is the fade alone: a dialog shrinking away reads as hesitation.
///
/// Flutter's dialog route only fades, and its [AnimationStyle] changes the time
/// and the curve, not the shape, so the grow lives in the content: it reads the
/// route's own animation. Both run on [DashMotion.enterCurve]: the route's fade
/// takes it from the style, the grow applies it to the route's raw value.
Future<T?> dashDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) => showDialog<T>(
  context: context,
  barrierDismissible: barrierDismissible,
  animationStyle: DashMotion.reduced(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: DashMotion.dialog,
          curve: DashMotion.enterCurve,
        ),
  builder: (dialogContext) => _Grow(child: builder(dialogContext)),
);

/// Scale a dialog starts from.
const double _from = 0.9;

class _Grow extends StatefulWidget {
  const _Grow({required this.child});

  final Widget child;

  @override
  State<_Grow> createState() => _GrowState();
}

class _GrowState extends State<_Grow> {
  /// Where the grow had got to. Leaving freezes it there instead of running
  /// back or jumping to full size when the dialog is closed halfway in.
  double _t = 0;

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context)?.animation;
    if (route == null) return widget.child;
    final insets = MediaQuery.viewInsetsOf(context);
    return AnimatedBuilder(
      animation: route,
      child: widget.child,
      builder: (context, child) {
        if (route.status != AnimationStatus.reverse) {
          _t = DashMotion.enterCurve.transform(route.value);
        }
        return Transform.scale(
          scale: _from + (1 - _from) * _t,
          // The dialog is centred in what the keyboard leaves free, not on the
          // screen, so the pivot moves with it or the card drifts as it grows.
          origin: Offset(
            (insets.left - insets.right) / 2,
            (insets.top - insets.bottom) / 2,
          ),
          child: child,
        );
      },
    );
  }
}
