import 'package:dash_ui/dash_ui.dart';
import 'package:flutter/widgets.dart';

/// Fades [child] in while it moves up a few dp, once, when it is first built,
/// and again whenever [replay] changes while [play] is true.
///
/// For the first screenful of a list: give each item a [delay] of its place in
/// the line (`DashMotion.stagger * index`) and they arrive one after another.
/// [play] false, or the system asking for no animations, shows the child as it
/// is with nothing around it. Nothing about the child's size or semantics
/// changes at any point, and neither does its state: when the rise ends the
/// wrapper around the child is taken away, and the child moves out of it with
/// its state, so a swipe or a gesture in progress inside it survives.
class DashRiseIn extends StatefulWidget {
  const DashRiseIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.play = true,
    this.rise = DashSpace.sm,
    this.replay,
  });

  final Widget child;
  final Duration delay;
  final bool play;

  /// How far below its place the child starts.
  final double rise;

  /// A token that plays the rise again when it changes, for a list that stays
  /// mounted (a tab) and comes back on screen: [DashEntrance.entranceEpoch].
  /// The child keeps its state, a swipe under way included, so this is not the
  /// same as giving the item a new key. Ignored while [play] is false or the
  /// system asks for no animations.
  final Object? replay;

  @override
  State<DashRiseIn> createState() => _DashRiseInState();
}

class _DashRiseInState extends State<DashRiseIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _eased;
  bool _started = false;

  /// Carries the child from inside the fade to outside it. Without a key of its
  /// own, taking `Opacity` and `Transform` away would build the child again.
  final _childKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    final total = widget.delay + DashMotion.enter;
    _controller = AnimationController(vsync: this, duration: total);
    _eased = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        widget.delay.inMicroseconds / total.inMicroseconds,
        1,
        curve: DashMotion.enterCurve,
      ),
    );
  }

  // The system setting is read from the context, which `initState` may not do.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.play && !DashMotion.reduced(context)) {
      _controller.forward();
    } else {
      _controller.value = 1;
    }
  }

  @override
  void didUpdateWidget(DashRiseIn old) {
    super.didUpdateWidget(old);
    if (widget.replay != old.replay &&
        widget.play &&
        !DashMotion.reduced(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _eased,
    child: KeyedSubtree(key: _childKey, child: widget.child),
    builder: (context, child) {
      if (_controller.isCompleted) return child!;
      final v = _eased.value;
      return Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, (1 - v) * widget.rise),
          child: child,
        ),
      );
    },
  );
}
