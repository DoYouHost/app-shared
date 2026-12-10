import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';

import 'usage_ledger.dart';

/// Where the consent and the ledger live: one string, the application's choice
/// of place (a file, a preferences key).
abstract interface class UsageStorage {
  Future<String?> read();
  Future<void> write(String value);
}

/// Where a finished day goes.
abstract interface class UsageTransport {
  /// Throws when the id could not be handed over, so the day stays in the
  /// ledger for the next flush.
  Future<void> send(String id, {required String day});

  /// Drops whatever the transport has queued and not yet delivered. Called when
  /// consent is withdrawn: an event the user said no to must not leave later.
  Future<void> discardQueued();
}

enum UsageConsent { unknown, granted, denied }

/// Consent, the ledger and the daily flush. Everything is off until the user
/// grants consent: [use] is a no-op before that, and not even the transport is
/// initialised.
class UsageReporter {
  UsageReporter({required this.storage, required this.transport});

  final UsageStorage storage;
  final UsageTransport transport;

  /// True while nothing should be recorded even with consent: a demo, where
  /// every screen and every write is the app's own fake. Read on every [use].
  bool Function() isPaused = _never;

  static bool _never() => false;

  final _standing = <String? Function()>[];

  UsageConsent _consent = UsageConsent.unknown;
  UsageLedger _ledger = UsageLedger.empty();

  UsageConsent get consent => _consent;

  Future<void> load() async {
    final raw = await storage.read();
    try {
      final json = raw == null ? null : jsonDecode(raw);
      if (json is Map) {
        _consent =
            UsageConsent.values.asNameMap()[json['consent']] ??
            UsageConsent.unknown;
        _ledger = UsageLedger.fromJson(json['days']);
      }
    } on FormatException {
      // A damaged blob reads as "never asked": the user is asked again, and
      // nothing is sent in the meantime.
    }
  }

  /// A change of mind is final on the spot: denying empties the ledger and the
  /// transport's queue, so nothing recorded before the answer is sent after it.
  Future<void> setConsent(UsageConsent value) async {
    _consent = value;
    if (value != UsageConsent.granted) {
      _ledger.clear();
      await transport.discardQueued();
    }
    await _save();
  }

  /// Marks [id] as used today. Synchronous and cheap because it is called from
  /// navigation; a failure to persist never reaches the caller.
  void use(String id) {
    if (_consent != UsageConsent.granted || isPaused()) return;
    if (_ledger.mark(id, clock.now())) unawaited(_save().catchError((_) {}));
  }

  /// Registers something that stays true across midnight without any event to
  /// say so — the screen that is still showing, the server that is still the
  /// same. [id] is asked on every [newDay]; null means "nothing to report now".
  /// Returns the call that takes it back.
  void Function() keep(String? Function() id) {
    _standing.add(id);
    return () => _standing.remove(id);
  }

  /// What a new calendar day owes. A phone left on one screen all week has no
  /// event on the second day, so the standing ids are marked for it here, and the
  /// days that are over are sent: without this a device that is never resumed
  /// sends nothing at all.
  Future<void> newDay() async {
    for (final id in _standing.toList()) {
      final standing = id();
      if (standing != null) use(standing);
    }
    await flush();
  }

  /// Sends every finished day, oldest first, and forgets each once handed over.
  /// Stops at the first failure: the rest waits for the next call.
  Future<void> flush() async {
    if (_consent != UsageConsent.granted) return;
    for (final (:day, :ids) in _ledger.finishedDays(clock.now())) {
      try {
        for (final id in ids) {
          await transport.send(id, day: day);
        }
      } on Object {
        return;
      }
      _ledger.drop(day);
      await _save();
    }
  }

  Future<void> _save() => storage.write(
    jsonEncode({'consent': _consent.name, 'days': _ledger.toJson()}),
  );
}
