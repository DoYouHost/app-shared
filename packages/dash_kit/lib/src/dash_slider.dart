import 'package:dash_ui/dash_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The app's slider: a Material [Slider] whose thumb and track glide to a new
/// [value] instead of jumping, the way [DashProgressBar] does for a bar.
///
/// [value] is the settled one, what the printer or the server says. While a
/// finger is on the thumb the slider follows it at once (a glide would trail
/// behind the finger) and [onChanged] reports where it is; the moment the finger
/// leaves, the thumb is wherever the caller's [value] now says, and glides there
/// only if that differs from where it was dropped. The first [value] is shown as
/// it is. A screen reader is told the value the slider is going to, never the
/// ones it passes. Where the system turned animations off it jumps.
class DashSlider extends StatefulWidget {
  const DashSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.label,
    this.activeColor,
    this.semanticFormatterCallback,
  });

  final double value;

  /// Called with the thumb's position while it is dragged, and for a tap on the
  /// track. Null makes the slider a reading, as with [Slider].
  final ValueChanged<double>? onChanged;

  /// Called once, with where the finger left the thumb.
  final ValueChanged<double>? onChangeEnd;

  final double min;
  final double max;
  final int? divisions;
  final String? label;

  /// The theme's slider colour when null.
  final Color? activeColor;

  /// What a screen reader says for a value; it is only ever given the value the
  /// slider is going to. The default is the percentage of the range.
  final SemanticFormatterCallback? semanticFormatterCallback;

  @override
  State<DashSlider> createState() => _DashSliderState();
}

class _DashSliderState extends State<DashSlider> {
  /// Where the thumb is under a finger; null the rest of the time.
  double? _drag;

  String _said(double value) =>
      widget.semanticFormatterCallback?.call(value) ??
      '${((value - widget.min) / (widget.max - widget.min) * 100).round()}%';

  @override
  Widget build(BuildContext context) {
    final dragging = _drag != null;
    final target = (_drag ?? widget.value).clamp(widget.min, widget.max);
    final live = widget.onChanged != null;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: target),
      // Under a finger the thumb is the finger's, not an animation's.
      duration: dragging
          ? Duration.zero
          : DashMotion.of(context, DashMotion.value),
      curve: DashMotion.curve,
      builder: (context, shown, _) => Slider(
        value: shown,
        min: widget.min,
        max: widget.max,
        divisions: widget.divisions,
        label: widget.label,
        activeColor: widget.activeColor,
        semanticFormatterCallback: (_) => _said(target),
        onChanged: live
            ? (v) {
                setState(() => _drag = v);
                widget.onChanged?.call(v);
              }
            : null,
        onChangeEnd: live
            ? (v) {
                setState(() => _drag = null);
                widget.onChangeEnd?.call(v);
              }
            : null,
      ),
    );
  }
}
