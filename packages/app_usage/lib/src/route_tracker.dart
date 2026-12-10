import 'package:go_router/go_router.dart';

import 'usage_reporter.dart';

/// Reports each screen the router shows, by its route *pattern*.
///
/// `/controller/:id`, never `/controller/42`: the pattern is the same for every
/// user and says nothing about their printers, so it needs no redaction.
/// Screens only — a sheet or a dialog is pushed by hand and has no pattern.
class UsageRouteTracker {
  UsageRouteTracker(this.reporter);

  final UsageReporter reporter;

  GoRouterDelegate? _delegate;
  String? _last;
  void Function()? _forget;

  /// Event name for a screen. A prefix, so a later kind of id (a sheet, a
  /// setting) cannot collide with a route.
  static String idOf(String pattern) => 'screen:$pattern';

  void watch(GoRouter router) {
    unwatch();
    // A screen left up all night is still the screen in use on the next day.
    _forget = reporter.keep(() => _last == null ? null : idOf(_last!));
    _delegate = router.routerDelegate..addListener(_onChanged);
    _onChanged();
  }

  void unwatch() {
    _forget?.call();
    _forget = null;
    _delegate?.removeListener(_onChanged);
    _delegate = null;
  }

  void _onChanged() {
    final delegate = _delegate;
    // Empty until the first frame, and `state` throws on an empty configuration.
    if (delegate == null || delegate.currentConfiguration.isEmpty) return;
    final pattern = delegate.state.fullPath;
    if (pattern == null || pattern == _last) return;
    _last = pattern;
    reporter.use(idOf(pattern));
  }
}
