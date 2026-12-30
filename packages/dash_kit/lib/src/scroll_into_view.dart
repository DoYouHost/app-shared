import 'package:material_ui/material_ui.dart';

/// Scrolls its child into view when it first appears, and again whenever
/// [trigger] changes.
///
/// For an error that shows up in the answer to a tap: the content grows below
/// the fold of the scroll view the user is in, and nothing says it is there.
/// Mount it only while there is something to show; a new mount is a new
/// scroll, a rebuild is not. An answer that repeats the previous one (the same
/// refusal twice, with no frame between) never remounts it, so pass something
/// that is new with every answer as [trigger].
class ScrollIntoView extends StatefulWidget {
  const ScrollIntoView({super.key, this.trigger, required this.child});

  final Object? trigger;
  final Widget child;

  @override
  State<ScrollIntoView> createState() => _ScrollIntoViewState();
}

class _ScrollIntoViewState extends State<ScrollIntoView> {
  @override
  void initState() {
    super.initState();
    _scroll();
  }

  @override
  void didUpdateWidget(ScrollIntoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger) _scroll();
  }

  /// After the frame: the scroll extent does not include this child yet.
  void _scroll() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) Scrollable.ensureVisible(context);
  });

  @override
  Widget build(BuildContext context) => widget.child;
}
