import 'dart:async';

import 'package:clock/clock.dart';

/// Calls [onNewDay] a few seconds after every local midnight, for as long as it
/// runs.
///
/// Nothing else in the application wakes at midnight: a wall-mode phone stays
/// on one screen with the app in front all week, so no resume and no navigation
/// ever tells the statistics that a day has passed. The seconds past midnight
/// keep the call from racing the clock's own tick over the date line.
class UsageDayTicker {
  UsageDayTicker(this.onNewDay);

  final void Function() onNewDay;

  static const _pastMidnight = Duration(seconds: 5);
  static const _floor = Duration(seconds: 1);

  Timer? _timer;

  bool get isRunning => _timer != null;

  void start() {
    _timer?.cancel();
    final now = clock.now();
    // Midnight is the *local* one, whatever zone the clock reports in: building
    // it from a UTC clock's own fields lands an hour or more off, which for a
    // zone ahead of UTC is a moment already past. The constructor rolls the day
    // over, so a month's last day and a daylight saving change need no
    // arithmetic of ours.
    final local = now.toLocal();
    final next = DateTime(local.year, local.month, local.day + 1);
    // Never sooner than a second: a delay of zero would re-arm itself at once,
    // forever, and a hot loop on a phone is a worse fault than a late midnight.
    final wait = next.add(_pastMidnight).difference(now);
    _timer = Timer(wait < _floor ? _floor : wait, () {
      _timer = null;
      onNewDay();
      start();
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }
}
