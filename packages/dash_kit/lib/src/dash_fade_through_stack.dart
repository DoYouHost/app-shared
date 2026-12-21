import 'package:dash_ui/dash_ui.dart';
import 'package:flutter/widgets.dart';

/// The branches of a bottom navigation, all kept mounted, with the one on screen
/// changing by Material's *fade through*: the old screen fades out, then the new
/// one fades in while it grows from 92 % to full size.
///
/// Material names this pattern for "tapping destinations in a bottom navigation
/// bar", where the destinations have no strong relationship to each other. Every
/// child keeps its state and its place in the tree whatever [index] is, as in an
/// `IndexedStack`; a child that is not on screen has its tickers off
/// (`TickerMode`), which is how the screens inside learn they are out of sight.
/// The ticker of the one arriving is on from the first frame of the change.
///
/// A new [index] while a change is under way starts another from the screen that
/// was on its way in, which leaves from however visible it had got: the one it
/// replaced is not brought back. A screen that is out of sight takes no taps, is
/// not read out and cannot hold focus. Where the system turned animations off the
/// change is at once.
class DashFadeThroughStack extends StatefulWidget {
  const DashFadeThroughStack({
    super.key,
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  State<DashFadeThroughStack> createState() => _DashFadeThroughStackState();
}

class _DashFadeThroughStackState extends State<DashFadeThroughStack>
    with SingleTickerProviderStateMixin {
  /// The part of the change spent fading the old screen out.
  static const _outEnd = 0.3;

  late final AnimationController _controller =
      AnimationController(vsync: this, duration: DashMotion.screen, value: 1)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed && _from != null) {
            setState(() => _from = null);
          }
        });

  /// The screen on its way out while a change runs.
  int? _from;

  /// How visible and how large that screen was when it began to leave: full,
  /// unless it was itself still arriving.
  double _fromOpacity = 1;
  double _fromScale = 1;

  @override
  void didUpdateWidget(DashFadeThroughStack old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index) return;
    if (DashMotion.reduced(context)) {
      _from = null;
      _controller.value = 1;
    } else {
      // Read before the controller starts over.
      final arriving = _arrival(_controller.value);
      _fromOpacity = _from == null ? 1 : arriving;
      _fromScale = _from == null ? 1 : _scaleOf(arriving);
      _from = old.index;
      _controller.forward(from: 0);
    }
  }

  /// How far in the arriving screen is at [t]: nothing while the old one is
  /// still going out.
  static double _arrival(double t) =>
      const Interval(_outEnd, 1, curve: Curves.decelerate).transform(t);

  static double _scaleOf(double arrival) => 0.92 + 0.08 * arrival;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      for (final (i, child) in widget.children.indexed)
        _slot(i, child, active: i == widget.index, leaving: i == _from),
    ],
  );

  // The same widgets around every child whatever it is doing, so a change never
  // builds one again. A screen out of sight listens to nothing: its values stay
  // at rest.
  Widget _slot(
    int i,
    Widget child, {
    required bool active,
    required bool leaving,
  }) => TickerMode(
    enabled: active,
    child: Offstage(
      offstage: !active && !leaving,
      child: IgnorePointer(
        ignoring: !active,
        child: ExcludeSemantics(
          excluding: !active,
          child: ExcludeFocus(
            excluding: !active,
            child: AnimatedBuilder(
              animation: active || leaving
                  ? _controller
                  : kAlwaysCompleteAnimation,
              child: child,
              builder: (context, child) {
                final t = _controller.value;
                final arriving = active && _from != null;
                final opacity = leaving
                    ? _fromOpacity *
                          (1 - const Interval(0, _outEnd).transform(t))
                    : arriving
                    ? _arrival(t)
                    : 1.0;
                final scale = leaving
                    ? _fromScale
                    : arriving
                    ? _scaleOf(_arrival(t))
                    : 1.0;
                return Opacity(
                  opacity: opacity,
                  child: Transform.scale(scale: scale, child: child),
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}
