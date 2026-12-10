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

  /// Bumped by every answer. A flush that started under one answer must not go
  /// on under another: withdrawing and agreeing again empties the ledger, and the
  /// days the flush still holds are the ones that were thrown away.
  int _epoch = 0;
  Future<void>? _flushing;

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
    _epoch++;
    if (value != UsageConsent.granted) {
      _ledger.clear();
      final emptying = _discarding = _discard(_discarding);
      try {
        await emptying;
      } finally {
        if (identical(_discarding, emptying)) _discarding = null;
      }
    }
    await _save();
  }

  // The queue being emptied for a withdrawn answer. A flush that starts after the
  // user agreed again waits for it, or it would queue events the emptying then
  // throws out.
  Future<void>? _discarding;

  Future<void> _discard(Future<void>? earlier) async {
    // Taken now, before any await: a flush that starts later waits for this very
    // emptying, so waiting for that one here would wait for ourselves.
    final underWay = _flushing;
    // One emptying at a time, so the marker above is only cleared by the last.
    try {
      await earlier;
    } on Object {
      // That answer's own failure is not this one's.
    }
    // A send already under way finishes first, or its event would be queued
    // after the queue was emptied and leave once the user had said no.
    try {
      await underWay;
    } on Object {
      // The flush's own failure is not the answer's.
    }
    await transport.discardQueued();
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
  ///
  /// One at a time: a launch and a resume can both ask, and two loops over the
  /// same days would queue every event twice.
  Future<void> flush() => _flushing ??= _flush().whenComplete(() {
    _flushing = null;
  });

  Future<void> _flush() async {
    try {
      await _discarding;
    } on Object {
      // Its failure is reported to the caller of setConsent, not to a flush.
    }
    final epoch = _epoch;
    bool answered() => _epoch != epoch || _consent != UsageConsent.granted;
    if (answered()) return;
    for (final (:day, :ids) in _ledger.finishedDays(clock.now())) {
      try {
        for (final id in ids) {
          // After every await, not once at the door: the user may have taken the
          // consent back while the previous event was on its way.
          if (answered()) return;
          await transport.send(id, day: day);
        }
      } on Object {
        return;
      }
      if (answered()) return;
      _ledger.drop(day);
      await _save();
    }
  }

  // Writes go one after the other and each takes the state as it is when its turn
  // comes, so a slow write of an older answer can never land after a newer one.
  // Null until the first write, not an already completed future: one made when the
  // reporter is built would belong to whatever zone that was, and a test running
  // on fake time would never see its callbacks run.
  Future<void>? _saving;

  Future<void> _save() {
    final write = (_saving ?? Future<void>.value()).then(
      (_) => storage.write(
        jsonEncode({'consent': _consent.name, 'days': _ledger.toJson()}),
      ),
    );
    // A failed write is the caller's to hear about, not a reason to stop the next.
    _saving = write.catchError((_) {});
    return write;
  }
}
