import 'package:dash_ui/dash_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The app's slider: a Material [Slider] whose thumb and track glide to a new
/// [value] instead of jumping, the way [DashProgressBar] does for a bar.
///
/// Like [Slider] it is controlled: [value] is what the thumb shows, so an owner
/// that clamps or refuses what [onChanged] reports keeps the thumb where it
/// says. What changes is how it gets there. Under a finger the thumb follows at
/// once (a glide would trail behind it); any other new [value], a preset, a
/// reset or the printer's own number, is glided to on [DashMotion.value]. The
/// first [value] is shown as it is. A screen reader is told the value the slider
/// is going to, never the ones it passes. A step by keyboard or by a reader's
/// increase action inside those 450 ms counts from the thumb, not from the
/// value: Flutter reports a step and a tap on the track the same way, so the two
/// cannot be told apart to correct the step. For the same reason the values a
/// reader hears for a step up or down are the thumb's, carried over to the
/// target, and a step that would leave the range is announced as the value
/// itself. Where the system turned animations off it jumps.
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

  /// Called with the thumb's position while it is dragged, for a tap on the
  /// track and for a step by keyboard or by a reader. Null makes the slider a
  /// reading, as with [Slider].
  final ValueChanged<double>? onChanged;

  /// Called once, with where the finger left the thumb.
  final ValueChanged<double>? onChangeEnd;

  final double min;
  final double max;
  final int? divisions;
  final String? label;

  /// The theme's slider colour when null.
  final Color? activeColor;

  /// What a screen reader says for a value; it is given the value the slider is
  /// going to, and the ones a step up or down from it. The default is the
  /// percentage of the range.
  final SemanticFormatterCallback? semanticFormatterCallback;

  @override
  State<DashSlider> createState() => _DashSliderState();
}

class _DashSliderState extends State<DashSlider> {
  /// A finger is on the thumb: the owner's value is followed, not glided to.
  bool _dragging = false;

  @override
  void didUpdateWidget(DashSlider old) {
    super.didUpdateWidget(old);
    // A slider locked under a finger never hears the finger leave, and would
    // stay "dragging" for good.
    if (widget.onChanged == null) _dragging = false;
  }

  String _said(double value) =>
      widget.semanticFormatterCallback?.call(value) ??
      (widget.max <= widget.min
          ? '0%'
          : '${((value - widget.min) / (widget.max - widget.min) * 100).round()}%');

  @override
  Widget build(BuildContext context) {
    final target = widget.value.clamp(widget.min, widget.max);
    final callback = widget.onChanged;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: target),
      // Under a finger the thumb is the finger's, not an animation's.
      duration: _dragging
          ? Duration.zero
          : DashMotion.of(context, DashMotion.value),
      curve: DashMotion.curve,
      builder: (context, shownRaw, _) {
        // The range may shrink under a thumb that is on its way (a heater's
        // ceiling arrives after the sheet opened): the glide starts from where
        // the thumb was, which can lie outside the new range.
        final shown = shownRaw.clamp(widget.min, widget.max);
        // While it glides the thumb is not where the value is. What a reader is
        // told is worked out from the thumb (on its division, if it has them)
        // and carried over to the value the slider is going to.
        double snap(double v) {
          final steps = widget.divisions;
          // A range of no width has no divisions to snap to.
          if (steps == null || widget.max <= widget.min) return v;
          final unit = (widget.max - widget.min) / steps;
          return widget.min + ((v - widget.min) / unit).round() * unit;
        }

        double said(double v) =>
            (target + (v - snap(shown))).clamp(widget.min, widget.max);
        return Slider(
          value: shown,
          min: widget.min,
          max: widget.max,
          divisions: widget.divisions,
          label: widget.label,
          activeColor: widget.activeColor,
          semanticFormatterCallback: (v) => _said(said(v)),
          onChangeStart: callback == null
              ? null
              : (_) => setState(() => _dragging = true),
          onChanged: callback,
          onChangeEnd: callback == null
              ? null
              : (v) {
                  setState(() => _dragging = false);
                  widget.onChangeEnd?.call(v);
                },
        );
      },
    );
  }
}
