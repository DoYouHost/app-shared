import 'dart:convert';

/// The ids used on each local day — a set per day, nothing else.
///
/// Deliberately not a counter: "opened the queue today" is what answers "which
/// parts are used", and a count would add how intensely one person used it,
/// which is the part that starts to look like watching them.
class UsageLedger {
  UsageLedger._(this._days);

  UsageLedger.empty() : _days = {};

  /// A day that was never sent (no network, consent withdrawn and given again)
  /// is dropped after this many days rather than kept forever.
  static const maxDays = 14;

  /// More distinct ids than the apps have screens: the ceiling is a guard
  /// against a bug that mints ids, not a limit anyone meets.
  static const maxIdsPerDay = 200;

  /// Longest id Aptabase accepts as an event name.
  static const maxIdLength = 60;

  static final _idShape = RegExp(r'^[A-Za-z0-9_./:\-]+$');

  // A server's version is numbers: a hostname or an address in its place is the
  // user's own, and the flat alphabet alone would let it through. A server that
  // is not the application's main one may name its family first, one short
  // lowercase token (`server:printbuddy:0.2.5.7`); a hostname has dots and
  // digits, an address has both, so neither reads as one.
  static final _serverShape = RegExp(
    r'^server:([a-z]{3,16}:)?\d{1,5}(\.\d{1,5}){1,3}$',
  );
  static final _actionShape = RegExp(r'^action:[A-Z]{3,7}:/');

  /// An id carries no user data by construction: a short token from a fixed
  /// alphabet, and for the kinds this package names, the shape of that kind.
  /// Anything else (a space, a query string, a name, a hostname after `server:`)
  /// is refused.
  static bool isValidId(String id) {
    if (id.isEmpty || id.length > maxIdLength || !_idShape.hasMatch(id)) {
      return false;
    }
    if (id.startsWith('server:')) return _serverShape.hasMatch(id);
    if (id.startsWith('action:')) return _actionShape.hasMatch(id);
    if (id.startsWith('screen:')) return id.startsWith('screen:/');
    if (id.startsWith('tap:')) return id.length > 'tap:'.length;
    return true;
  }

  final Map<String, Set<String>> _days;

  /// The local calendar day, `2026-12-10`.
  static String dayOf(DateTime now) {
    final local = now.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year.toString().padLeft(4, '0')}-${two(local.month)}-${two(local.day)}';
  }

  /// True when [id] is new for today's set, i.e. when the ledger changed.
  bool mark(String id, DateTime now) {
    if (!isValidId(id)) return false;
    final today = _days.putIfAbsent(dayOf(now), () => {});
    if (today.length >= maxIdsPerDay) return false;
    final added = today.add(id);
    if (added) _forgetOldest();
    return added;
  }

  /// Days before today, oldest first, each with its ids sorted so the order
  /// carries nothing.
  List<({String day, List<String> ids})> finishedDays(DateTime now) {
    final today = dayOf(now);
    final days = _days.keys.where((d) => d.compareTo(today) < 0).toList()
      ..sort();
    return [
      for (final day in days) (day: day, ids: _days[day]!.toList()..sort()),
    ];
  }

  void drop(String day) => _days.remove(day);

  void clear() => _days.clear();

  bool get isEmpty => _days.isEmpty;

  void _forgetOldest() {
    while (_days.length > maxDays) {
      final oldest = (_days.keys.toList()..sort()).first;
      _days.remove(oldest);
    }
  }

  Map<String, Object?> toJson() => {
    for (final e in _days.entries) e.key: (e.value.toList()..sort()),
  };

  /// Tolerant: a stored blob from another version, or a damaged one, reads as
  /// the days it still holds rather than failing the app's start.
  factory UsageLedger.fromJson(Object? json) {
    final days = <String, Set<String>>{};
    if (json is Map) {
      for (final e in json.entries) {
        final ids = e.value;
        if (e.key is! String || ids is! List) continue;
        final valid = {
          for (final id in ids)
            if (id is String && isValidId(id)) id,
        };
        if (valid.isNotEmpty) days[e.key as String] = valid;
      }
    }
    return UsageLedger._(days).._forgetOldest();
  }

  static UsageLedger decode(String? raw) {
    if (raw == null) return UsageLedger.empty();
    try {
      return UsageLedger.fromJson(jsonDecode(raw));
    } on FormatException {
      return UsageLedger.empty();
    }
  }
}
