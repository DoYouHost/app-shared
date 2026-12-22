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

class _DashSliderState extends State<DashSlider>
    with SingleTickerProviderStateMixin {
  /// A finger is on the thumb: the owner's value is followed, not glided to.
  bool _dragging = false;

  /// The finger reported a value that the owner has not yet rebuilt the slider
  /// for: the next [value] is the finger's, where it put or dropped the thumb.
  bool _unseenChange = false;

  // The glide is owned here, not left to a `TweenAnimationBuilder`: a finger
  // landing on a thumb that is on its way, or a range that changes under it,
  // has to end the glide at once, and a builder only restarts on a new target.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    value: 1,
  );
  late double _from = _target;
  late double _to = _target;

  double get _target => widget.value.clamp(widget.min, widget.max);

  /// Where the thumb is now, inside the range even when the range has just
  /// shrunk below where the glide began.
  double get _shown {
    final t = DashMotion.curve.transform(_controller.value);
    return (_from + (_to - _from) * t).clamp(widget.min, widget.max);
  }

  /// The thumb stands at [at], with no glide left.
  void _stand(double at) {
    _controller.stop();
    _from = _to = at;
    _controller.value = 1;
  }

  /// From where the thumb is to the owner's value; at once where the system
  /// turned animations off.
  void _glideToTarget() {
    final from = _shown;
    final duration = DashMotion.of(context, DashMotion.value);
    if (duration == Duration.zero) {
      _stand(_target);
      return;
    }
    _from = from;
    _to = _target;
    _controller
      ..duration = duration
      ..forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Animations turned off while a glide runs: it ends here, not 450 ms later.
    if (DashMotion.reduced(context) && _controller.isAnimating) {
      _stand(_target);
    }
  }

  @override
  void didUpdateWidget(DashSlider old) {
    super.didUpdateWidget(old);
    // A slider locked under a finger never hears the finger leave, and would
    // stay "dragging" for good.
    if (widget.onChanged == null) {
      _dragging = false;
      _unseenChange = false;
    }
    final followed = _unseenChange;
    _unseenChange = false;
    if (old.min != widget.min || old.max != widget.max || followed) {
      // A new range is not a value moving, and what the finger reported is
      // where the thumb is: neither is glided to.
      _stand(_target);
    } else if (!_dragging && _target != _to) {
      // A held thumb stays under the finger whatever else changes; it goes to
      // the value once the finger lifts.
      _glideToTarget();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// An owner that does not take what the finger reported never rebuilds the
  /// slider for it; after the frame the report is stale, and the thumb goes to
  /// the value it was held off.
  void _afterOwnerRebuild() {
    if (!_unseenChange) return;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted || !_unseenChange || _dragging) return;
        _unseenChange = false;
        if (_to != _target) _glideToTarget();
      })
      ..scheduleFrame();
  }

  String _said(double value) =>
      widget.semanticFormatterCallback?.call(value) ??
      (widget.max <= widget.min
          ? '0%'
          : '${((value - widget.min) / (widget.max - widget.min) * 100).round()}%');

  @override
  Widget build(BuildContext context) {
    final callback = widget.onChanged;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final shown = _shown;
        // While it glides the thumb is not where the value is. What a reader is
        // told is worked out from the thumb (on its division, if it has them,
        // as the slider itself rounds) and carried over to the value the slider
        // is going to.
        double snap(double v) {
          final steps = widget.divisions;
          // A range of no width has no divisions to snap to.
          if (steps == null || widget.max <= widget.min) return v;
          final span = widget.max - widget.min;
          return ((v - widget.min) / span * steps).round() / steps * span +
              widget.min;
        }

        double said(double v) =>
            (_target + (v - snap(shown))).clamp(widget.min, widget.max);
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
              : (_) {
                  // A finger on a thumb that is on its way holds it where it
                  // is; it is the finger that moves it from here.
                  _dragging = true;
                  _unseenChange = false;
                  _stand(_shown);
                },
          onChanged: callback == null
              ? null
              : (v) {
                  _unseenChange = true;
                  callback(v);
                },
          onChangeEnd: callback == null
              ? null
              : (v) {
                  _dragging = false;
                  widget.onChangeEnd?.call(v);
                  // Lifted with nothing reported: the thumb was held off the
                  // owner's value, and goes there now. When something was, the
                  // owner's rebuild for it is on its way and decides.
                  if (!_unseenChange && _to != _target) _glideToTarget();
                  _afterOwnerRebuild();
                },
        );
      },
    );
  }
}
