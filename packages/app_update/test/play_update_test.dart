import 'dart:async';

import 'package:app_update/app_update.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

// The real `in_app_update` Dart side runs against mocked channels, so its
// parsing of the wire values is under test too.
const _methods = MethodChannel('de.ffuf.in_app_update/methods');
const _events = EventChannel('de.ffuf.in_app_update/stateEvents');

// InstallStatus / UpdateAvailability wire values.
const _unknown = 0, _pending = 1, _downloading = 2, _canceled = 6;
const _failed = 5, _downloaded = 11;
const _notAvailable = 1, _available = 2, _inProgress = 3;

Map<String, Object?> _info({
  int availability = _available,
  int status = _unknown,
  bool flexible = true,
}) => {
  'updateAvailability': availability,
  'immediateAllowed': false,
  'immediateAllowedPreconditions': <int>[],
  'flexibleAllowed': flexible,
  'flexibleAllowedPreconditions': <int>[],
  'availableVersionCode': 42,
  'installStatus': status,
  'packageName': 'app',
  'clientVersionStalenessDays': null,
  'updatePriority': 0,
};

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;

  late List<String> calls;
  late Map<String, Object?> info;
  late Future<Object?> Function() flexible;
  MockStreamHandlerEventSink? sink;
  late List<PlatformException> errors;
  late PlayUpdate update;

  void installedBy(String? store) => PackageInfo.setMockInitialValues(
    appName: 'app',
    packageName: 'app',
    version: '1.0.0',
    buildNumber: '1',
    buildSignature: '',
    installerStore: store,
  );

  setUp(() {
    installedBy('com.android.vending');
    calls = [];
    info = _info();
    flexible = () async => null;
    sink = null;
    errors = [];
    messenger.setMockMethodCallHandler(_methods, (call) async {
      calls.add(call.method);
      return switch (call.method) {
        'checkForUpdate' => info,
        'startFlexibleUpdate' => await flexible(),
        // The plugin never answers this one.
        _ => await Completer<Object?>().future,
      };
    });
    messenger.setMockStreamHandler(
      _events,
      MockStreamHandler.inline(onListen: (_, events) => sink = events),
    );
    update = PlayUpdate(onError: errors.add);
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(_methods, null);
    messenger.setMockStreamHandler(_events, null);
  });

  const available = PlayUpdateState(PlayUpdatePhase.available, 42);
  const downloading = PlayUpdateState(PlayUpdatePhase.downloading, 42);
  const ready = PlayUpdateState(PlayUpdatePhase.ready, 42);

  group('check', () {
    for (final store in [null, 'com.example.obtainium']) {
      test('never asks Play for an install from $store', () async {
        installedBy(store);
        await update.check();
        expect(update.value, PlayUpdateState.none);
        expect(calls, isEmpty);
      });
    }

    test('offers nothing on a host without the plugin', () async {
      messenger.setMockMethodCallHandler(_methods, null);
      await update.check();
      expect(update.value, PlayUpdateState.none);
      expect(errors, isEmpty);
    });

    test('offers a newer version', () async {
      await update.check();
      expect(update.value, available);
    });

    test('offers nothing when there is nothing newer', () async {
      info = _info(availability: _notAvailable);
      await update.check();
      expect(update.value, PlayUpdateState.none);
    });

    test('offers nothing when a flexible update is not allowed', () async {
      info = _info(flexible: false);
      await update.check();
      expect(update.value, PlayUpdateState.none);
    });

    test('finds a download an earlier process finished', () async {
      info = _info(availability: _inProgress, status: _downloaded);
      await update.check();
      expect(update.value, ready);
    });

    for (final status in [_pending, _downloading]) {
      test('follows a running download to its end (status $status)', () async {
        info = _info(availability: _inProgress, status: status);
        await update.check();
        expect(update.value, downloading);

        info = _info(availability: _inProgress, status: _downloaded);
        await update.check();
        expect(update.value, ready);
      });
    }

    test('keeps the last answer when Play cannot be asked', () async {
      await update.check();
      messenger.setMockMethodCallHandler(
        _methods,
        (_) async => throw PlatformException(code: 'TASK_FAILURE'),
      );
      await update.check();
      expect(update.value, available);
      expect(errors.single.code, 'TASK_FAILURE');
    });
  });

  group('download', () {
    setUp(() => update.check());

    test('ends ready, after asking Play anew', () async {
      calls.clear();
      await update.download();
      expect(update.value, ready);
      expect(calls, ['checkForUpdate', 'startFlexibleUpdate']);
    });

    test('goes back to the offer when the person says no', () async {
      flexible = () async =>
          throw PlatformException(code: 'USER_DENIED_UPDATE');
      await update.download();
      expect(update.value, available);
      expect(errors, isEmpty);
    });

    test('goes back to the offer when Play fails, and reports it', () async {
      flexible = () async => throw PlatformException(code: 'BROKEN');
      await update.download();
      expect(update.value, available);
      expect(errors.single.code, 'BROKEN');
    });

    for (final status in [_canceled, _failed]) {
      test('does not hang on a download that stops (status $status)', () async {
        final never = Completer<Object?>();
        flexible = () => never.future;
        final done = update.download();
        await pumpEventQueue();
        expect(update.value, downloading);

        sink!.success(status);
        await done;
        expect(update.value, available);
      });
    }

    test(
      'reports a failed download that is announced before its error',
      () async {
        final reply = Completer<Object?>();
        flexible = () => reply.future;
        final done = update.download();
        await pumpEventQueue();
        // The plugin's order: the install state first, the call's error after.
        sink!.success(_failed);
        await done;
        reply.completeError(
          PlatformException(code: 'Error during installation'),
        );
        await pumpEventQueue();
        expect(update.value, available);
        expect(errors.single.code, 'Error during installation');
      },
    );

    test('opens no dialog once disposed while asking Play', () async {
      calls.clear();
      final done = update.download();
      update.dispose();
      await done;
      expect(calls, isNot(contains('startFlexibleUpdate')));
    });

    test('a double tap before Play answers starts one flow', () async {
      calls.clear();
      await Future.wait([update.download(), update.download()]);
      expect(calls, ['checkForUpdate', 'startFlexibleUpdate']);
    });

    test('a second tap and a check leave a running download alone', () async {
      final consent = Completer<Object?>();
      flexible = () => consent.future;
      final done = update.download();
      await pumpEventQueue();
      calls.clear();

      await update.download();
      await update.check();
      expect(calls, isEmpty);
      expect(update.value, downloading);

      consent.complete(null);
      await done;
      expect(update.value, ready);
    });

    test('shows what Play says if the offer is gone', () async {
      info = _info(availability: _notAvailable);
      await update.download();
      expect(update.value, PlayUpdateState.none);
      expect(calls, isNot(contains('startFlexibleUpdate')));
    });

    test('does not touch a disposed notifier', () async {
      final consent = Completer<Object?>();
      flexible = () => consent.future;
      final done = update.download();
      await pumpEventQueue();
      update.dispose();
      consent.complete(null);
      await expectLater(done, completes);
    });
  });

  group('install', () {
    test('does nothing before the download is ready', () async {
      await update.check();
      update.install();
      await pumpEventQueue();
      expect(calls, isNot(contains('completeFlexibleUpdate')));
    });

    test('returns although the plugin never answers', () async {
      info = _info(availability: _inProgress, status: _downloaded);
      await update.check();
      update.install();
      await pumpEventQueue();
      expect(calls, contains('completeFlexibleUpdate'));
    });
  });
}
