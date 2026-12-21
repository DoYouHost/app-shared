import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';

/// The first-screenful entrance of a list, for a screen that may stay mounted:
/// whether it is playing ([entranceOpen]), and a token ([entranceEpoch]) that
/// changes when it should play again. A screen mixes it into its `State`, hands
/// both to each `DashRiseIn` (`play:` and `replay:`) and calls [armEntrance]
/// from `build`, before it reads either, whenever the list is on screen and has
/// rows.
///
/// The window is open from the first frame and closes [entranceWindow] after
/// [armEntrance] is first called with the screen in front, so a row that scrolls
/// into view or arrives on a refresh is simply there: the list builds rows
/// lazily, and a rise on every build would replay while scrolling.
///
/// The tabs live in an `IndexedStack`, so a tab the user left is still mounted
/// and, without this, would play the entrance once per cold start. Coming back
/// to a tab that was out of sight for [entranceReplayAfter] opens the window
/// again and bumps [entranceEpoch] the next time [armEntrance] runs, which is
/// when the list is on screen (a tab showing another of its views waits for
/// this one); a shorter absence is still what the user just saw. The phone in a pocket counts as another tab on top. Visibility
/// comes from [TickerMode] like `RefreshWhenShown`'s, so the screen does not
/// need to know its own index.
mixin DashEntrance<T extends StatefulWidget> on State<T> {
  /// How long the first screenful may rise after the list has rows.
  Duration get entranceWindow => const Duration(seconds: 1);

  /// How long a screen has to be out of sight to rise again when it returns.
  Duration get entranceReplayAfter => const Duration(seconds: 30);

  bool _open = true;
  int _epoch = 0;
  bool _armed = false;
  bool _replayPending = false;
  bool _shown = true;

  // The two things that put a screen out of sight, kept apart: a dependency
  // change while the app is in the background must not read as coming back.
  bool _tickerEnabled = true;
  bool _resumed = true;
  DateTime? _awaySince;
  Timer? _closing;
  late final _EntranceObserver _observer = _EntranceObserver(_sawLifecycle);

  /// Whether a row built now is part of the first screenful.
  bool get entranceOpen => _open;

  /// Changes each time the entrance should play again for rows already built.
  int get entranceEpoch => _epoch;

  /// Starts the closing timer the first time the list has rows and the screen
  /// is in front, and plays a replay that came due while it was not on screen.
  /// Call it from `build` before reading [entranceOpen] and [entranceEpoch];
  /// cheap on every build.
  void armEntrance() {
    if (!_shown) return;
    if (_replayPending) {
      _replayPending = false;
      _open = true;
      _epoch++;
      _startWindow();
    } else if (!_armed) {
      _startWindow();
    }
    _armed = true;
  }

  @override
  void initState() {
    super.initState();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _resumed = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(_observer);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    _sawVisibility(rebuild: false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(_observer);
    _closing?.cancel();
    super.dispose();
  }

  void _sawLifecycle(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    _sawVisibility(rebuild: true);
  }

  void _sawVisibility({required bool rebuild}) {
    final shown = _tickerEnabled && _resumed;
    if (shown == _shown) return;
    _shown = shown;
    if (!shown) {
      _awaySince = clock.now();
      return;
    }
    final away = _awaySince;
    _awaySince = null;
    // A screen that never had rows has not played its first entrance yet: it is
    // still open, and a replay would only be a second one.
    if (!_armed || away == null) return;
    if (clock.now().difference(away) < entranceReplayAfter) return;
    _replayPending = true;
    // `didChangeDependencies` is followed by a build; a lifecycle change is not.
    if (rebuild && mounted) setState(() {});
  }

  void _startWindow() {
    _closing?.cancel();
    _closing = Timer(entranceWindow, () {
      _open = false;
      // The list reads the flag as a prop when it builds a row.
      if (mounted) setState(() {});
    });
  }
}

class _EntranceObserver with WidgetsBindingObserver {
  _EntranceObserver(this._onChange);

  final void Function(AppLifecycleState state) _onChange;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _onChange(state);
}
