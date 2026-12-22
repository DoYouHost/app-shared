import 'package:dash_ui/dash_ui.dart';
import 'package:flutter/widgets.dart';

import 'fade_through.dart';

/// One screen at a time, changing by Material's *fade through* like
/// [DashFadeThroughStack], for tabs that must not all stay mounted (a camera
/// view, a screen that polls): the old screen fades out and is dropped from the
/// tree as soon as it is gone, while the new one is mounted from the first frame
/// of the change, so what it loads is there when it fades in.
///
/// [child] says which screen it is by its key: a [child] that can update the
/// one on view ([Widget.canUpdate]) does, in place, with no change; any other is
/// a new screen and every [child] needs a key for that. A new [child] while a
/// change is under way sends the screen that was arriving out from however
/// visible it had got; the one it replaced is not brought back. The screen on
/// its way out takes no taps, is not read out, cannot hold focus and has its
/// tickers off. Where the system turned animations off the change is at once.
class DashFadeThroughSwitcher extends StatefulWidget {
  DashFadeThroughSwitcher({super.key, required this.child})
    : assert(child.key != null, 'every screen needs a key to be told apart');

  final Widget child;

  @override
  State<DashFadeThroughSwitcher> createState() =>
      _DashFadeThroughSwitcherState();
}

class _DashFadeThroughSwitcherState extends State<DashFadeThroughSwitcher>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: DashMotion.screen, value: 1)
        ..addListener(() {
          // Faded out: it has nothing left to show, so it goes from the tree.
          if (_leaving != null && _controller.value >= fadeThroughOutEnd) {
            setState(() => _leaving = null);
          }
        });

  /// The screen on its way out while a change runs.
  Widget? _leaving;

  /// How visible and how large it was when it began to leave: full, unless it
  /// was itself still arriving.
  double _fromOpacity = 1;
  double _fromScale = 1;

  @override
  void didUpdateWidget(DashFadeThroughSwitcher old) {
    super.didUpdateWidget(old);
    if (Widget.canUpdate(old.child, widget.child)) return;
    if (DashMotion.reduced(context)) {
      _leaving = null;
      _controller.value = 1;
      return;
    }
    // Read before the controller starts over.
    final arriving = _controller.isCompleted
        ? 1.0
        : fadeThroughArrival(_controller.value);
    _fromOpacity = arriving;
    _fromScale = fadeThroughScale(arriving);
    _leaving = old.child;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      if (_leaving case final leaving?) _slot(leaving, leaving: true),
      _slot(widget.child, leaving: false),
    ],
  );

  // The same widgets around the screen whatever it is doing, so a change never
  // builds the one that stays again. Each is told apart by its own key.
  Widget _slot(Widget child, {required bool leaving}) => KeyedSubtree(
    key: _SlotKey(child.runtimeType, child.key),
    child: TickerMode(
      enabled: !leaving,
      child: IgnorePointer(
        ignoring: leaving,
        child: ExcludeSemantics(
          excluding: leaving,
          child: ExcludeFocus(
            excluding: leaving,
            child: AnimatedBuilder(
              animation: _controller,
              child: child,
              builder: (context, child) {
                final t = _controller.value;
                final arrival = fadeThroughArrival(t);
                return Opacity(
                  opacity: leaving
                      ? fadeThroughLeaving(t, from: _fromOpacity)
                      : arrival,
                  child: Transform.scale(
                    scale: leaving ? _fromScale : fadeThroughScale(arrival),
                    child: child,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}

/// A screen's place in the stack, told apart as [Widget.canUpdate] tells widgets
/// apart: by kind and key. The screen's own key stays on the screen, so a
/// [GlobalKey] is not used twice, and two kinds of screen under one key do not
/// meet as the same place.
@immutable
class _SlotKey extends LocalKey {
  const _SlotKey(this.type, this.key);

  final Type type;
  final Key? key;

  @override
  bool operator ==(Object other) =>
      other is _SlotKey && other.type == type && other.key == key;

  @override
  int get hashCode => Object.hash(type, key);
}
