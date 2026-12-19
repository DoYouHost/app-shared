import 'package:dash_ui/dash_ui.dart';
import 'package:flutter/widgets.dart';

/// A section of a card that grows to its height while it fades in and rises a
/// few dp, and shrinks while it fades out (sinking the same few dp, under the
/// clip), instead of being there or not from one frame to the next. Everything
/// below it moves with it, so nothing jumps.
///
/// A non-null [child] shows it; null hides it. The last child stays on screen
/// while it leaves: the section's data is usually gone by then (a print that
/// ended has no file name left), and a panel that emptied itself while shrinking
/// would look like a glitch. A section that is not there on the first build
/// stays out of the tree and one that is there appears at once: a card's own
/// entrance is [DashRiseIn]'s. While it leaves it is out of semantics and takes
/// no taps, and once it is gone the child is let go of. With animations off, or
/// turned off while it is on its way, it is plain presence.
///
/// Give each one a key when the widgets around it come and go: a section matched
/// by place would be built again at once instead of leaving.
class DashSectionReveal extends StatefulWidget {
  const DashSectionReveal({super.key, required this.child, this.gap = 0});

  final Widget? child;

  /// Room above the section, inside the part that grows, so a section that is
  /// not shown leaves no gap behind.
  final double gap;

  @override
  State<DashSectionReveal> createState() => _DashSectionRevealState();
}

class _DashSectionRevealState extends State<DashSectionReveal>
    with SingleTickerProviderStateMixin {
  /// How far below its place the content starts.
  static const _rise = DashSpace.sm;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: DashMotion.value,
    value: widget.child == null ? 0 : 1,
  );

  // Driven, not a `CurvedAnimation`, which owns a listener on the controller
  // and would need a dispose of its own.
  late final Animation<double> _eased = _controller.drive(
    CurveTween(curve: DashMotion.enterCurve),
  );

  Widget? _last;

  @override
  void initState() {
    super.initState();
    _last = widget.child;
    _controller.addStatusListener(_onStatus);
  }

  // The frame after the section has finished leaving builds without it, so the
  // child (and everything it keeps ticking) is let go of.
  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && mounted) setState(() {});
  }

  // The system turning animations off under a section that is on its way: let
  // it arrive or go now.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (DashMotion.reduced(context) && _controller.isAnimating) {
      _controller.value = widget.child == null ? 0 : 1;
    }
  }

  @override
  void didUpdateWidget(DashSectionReveal old) {
    super.didUpdateWidget(old);
    final was = old.child != null;
    final now = widget.child != null;
    if (was == now) return;
    _controller.duration = DashMotion.of(context, DashMotion.value);
    if (now) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = widget.child;
    if (child != null) _last = child;
    final leaving = child == null;
    if (leaving && _controller.isDismissed) {
      _last = null;
      return const SizedBox.shrink();
    }
    final shown = _last;
    if (shown == null) return const SizedBox.shrink();
    return ExcludeSemantics(
      excluding: leaving,
      child: IgnorePointer(
        ignoring: leaving,
        child: SizeTransition(
          sizeFactor: _eased,
          alignment: AlignmentDirectional.topStart,
          child: FadeTransition(
            opacity: _eased,
            child: AnimatedBuilder(
              animation: _eased,
              // The same offset in both directions, so a section turned round
              // half-way continues from where it is instead of snapping.
              builder: (context, child) => Transform.translate(
                offset: Offset(0, (1 - _eased.value) * _rise),
                child: child,
              ),
              child: Padding(
                padding: EdgeInsets.only(top: widget.gap),
                child: shown,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
