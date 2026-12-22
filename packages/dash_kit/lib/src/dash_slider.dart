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
///
/// What the owner does with a report is read from its rebuild in the frame of
/// [onChanged]. A value that moved, or is the one reported, is taken; under the
/// finger any value is, a ceiling the owner already had included. An owner that
/// takes no report must not rebuild the slider in that frame while the finger
/// is down, or its value is where the thumb goes; lifted in that frame, the
/// thumb glides to a ceiling instead of standing on it. The two cannot be told
/// apart from an owner that ignored the report and kept its value.
class DashSlider extends StatefulWidget {
  const DashSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeStart,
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

  /// Called once, with where the finger took the thumb. A thumb that was on its
  /// way is taken where it is, not where the owner's [value] is going: an owner
  /// that shows the value elsewhere (a reading beside the slider) shows the
  /// thumb's from here, as nothing is reported until a division is crossed.
  final ValueChanged<double>? onChangeStart;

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

  /// What the finger last reported, until the owner has rebuilt the slider for
  /// it (or the frame is over): the next [value] is the finger's, where it put
  /// or dropped the thumb, if the owner took it.
  double? _reported;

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
      _reported = null;
    }
    // A value of the owner's own that lands in the frame of a report cannot be
    // told from its answer to it; as with a plain [Slider], what the owner says
    // is where the thumb goes.
    final reported = _reported;
    _reported = null;
    // Under the finger what the owner answers is the thumb's, a ceiling it
    // already had included. Lifted, the report was taken if the value moved or
    // is the one reported: an owner that kept its old value (an edit it commits
    // on lifting) did not, and the thumb glides to it.
    final followed =
        reported != null &&
        (_dragging || old.value != widget.value || reported == _target);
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

  /// A report is for the owner's rebuild in the frame it was made: an owner that
  /// does not take it (a value it already has, a draft it keeps for the end)
  /// never rebuilds the slider for it, and a report left standing would turn
  /// the owner's next rebuild, whenever it came, into a leap. After the frame it
  /// is stale; a thumb that is not held goes on to the owner's value.
  void _settleAfterFrame() {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted) return;
        _reported = null;
        if (!_dragging && _to != _target) _glideToTarget();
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
              : (v) {
                  // A finger on a thumb that is on its way holds it where it
                  // is; it is the finger that moves it from here.
                  _dragging = true;
                  _reported = null;
                  _stand(_shown);
                  widget.onChangeStart?.call(v);
                },
          onChanged: callback == null
              ? null
              : (v) {
                  _reported = v;
                  callback(v);
                  _settleAfterFrame();
                },
          onChangeEnd: callback == null
              ? null
              : (v) {
                  _dragging = false;
                  widget.onChangeEnd?.call(v);
                  // Lifted with nothing taken by the owner: the thumb was held
                  // off its value and goes there, after the owner's own rebuild
                  // for the lift, which may move the value first.
                  _settleAfterFrame();
                },
        );
      },
    );
  }
}
