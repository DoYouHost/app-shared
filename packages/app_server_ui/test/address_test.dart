import 'dart:async';

import 'package:app_server_ui/app_server_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

class Rig {
  final checked = <String>[];
  final saved = <String>[];
  final answers = <bool>[];
  int removed = 0;
  int skipped = 0;
  int rowTaps = 0;
  int networkRemovals = 0;
  int done = 0;
  AddressCheckProblem? problem;
  Completer<void>? checkGate;
  Completer<void>? saveGate;
  Object? saveError;

  Future<AddressCheckProblem?> check(String url) async {
    checked.add(url);
    await checkGate?.future;
    return problem;
  }

  Future<void> save(String url) async {
    await saveGate?.future;
    if (saveError case final error?) throw error;
    saved.add(url);
  }
}

final _url = byLogId('a.address_url');
final _save = byLogId('a.address_save');

Future<Rig> openSheet(
  WidgetTester tester, {
  String? initial = 'http://192.168.1.20:8000',
  bool local = true,
  double scale = 1,
  Size size = const Size(360, 800),
  bool warnPlainHttp = true,
}) async {
  final rig = Rig();
  await pumpBody(
    tester,
    Builder(
      builder: (context) => TextButton(
        onPressed: () async => rig.answers.add(
          await showServerAddressSheet(
            context,
            area: 'a',
            local: local,
            initialUrl: initial,
            check: rig.check,
            save: rig.save,
            remove: () async => rig.removed++,
            warnPlainHttp: warnPlainHttp,
            rows: (_, url) => [
              ListTile(
                title: const Text('Certificate'),
                subtitle: const Text('-'),
                onTap: () => rig.rowTaps++,
              ),
              const ListTile(title: Text('Login gateway'), subtitle: Text('-')),
            ],
          ),
        ),
        child: const Text('open'),
      ),
    ),
    scale: scale,
    size: size,
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return rig;
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

void main() {
  group('the warning about plain http', () {
    final banner = find.byType(PlainHttpBanner);

    testWidgets('follows what is typed and does not stop the save', (
      tester,
    ) async {
      final rig = await openSheet(tester, local: false);
      expect(banner, findsOneWidget);
      for (final (typed, warned) in [
        ('https://host', false),
        ('HTTP://host', true),
        ('http://', false),
        ('host:8000', false),
        ('', false),
        ('http://host', true),
      ]) {
        await tester.enterText(_url, typed);
        await tester.pump();
        expect(banner, warned ? findsOneWidget : findsNothing, reason: typed);
      }
      await tap(tester, _save);
      await tester.pumpAndSettle();
      expect(rig.saved, ['http://host']);
    });

    testWidgets('is not for a local address', (tester) async {
      await openSheet(tester);
      expect(banner, findsNothing);
    });

    testWidgets('can be left out', (tester) async {
      await openSheet(tester, local: false, warnPlainHttp: false);
      expect(banner, findsNothing);
    });

    for (final scale in scales) {
      testWidgets('fits a phone at $scale', (tester) async {
        await openSheet(tester, local: false, scale: scale);
        expect(banner, findsOneWidget);
        expect(tester.takeException(), isNull);
        await expectGuidelines(tester);
      });
    }
  });

  test('what counts as an address', () {
    expect(serverUrlOf(' http://host:8000/ '), 'http://host:8000');
    expect(serverUrlOf('https://a.example/sub//'), 'https://a.example/sub');
    for (final bad in [
      '',
      '   ',
      'host:8000',
      '192.168.1.20',
      'ftp://host',
      'http://',
      'http://ho st',
      'http://host:65536',
      'http://host:99999999999999999999',
    ]) {
      expect(serverUrlOf(bad), isNull, reason: bad);
    }
  });

  testWidgets('a good address is checked, saved and the sheet closes', (
    tester,
  ) async {
    final rig = await openSheet(tester, initial: ' http://host/ ');
    await tap(tester, _save);
    await tester.pumpAndSettle();
    expect(rig.checked, ['http://host']);
    expect(rig.saved, ['http://host']);
    expect(rig.answers, [true]);
  });

  testWidgets('nonsense is not even checked', (tester) async {
    final rig = await openSheet(tester, initial: 'nonsense');
    await tap(tester, _save);
    expect(find.text(l10n.serverUrlInvalid), findsOneWidget);
    expect(rig.checked, isEmpty);
    expect(rig.saved, isEmpty);
  });

  testWidgets('a failed check saves nothing until save is repeated', (
    tester,
  ) async {
    final rig = await openSheet(tester);
    rig.problem = AddressCheckProblem.noAnswer;
    await tap(tester, _save);
    expect(find.text(l10n.serverProblemNoAnswer), findsOneWidget);
    expect(rig.saved, isEmpty);
    expect(find.text(l10n.serverSaveAnyway), findsOneWidget);
    await tap(tester, _save);
    await tester.pumpAndSettle();
    expect(rig.checked, hasLength(1));
    expect(rig.saved, ['http://192.168.1.20:8000']);
  });

  testWidgets('an address where something else answers is never kept', (
    tester,
  ) async {
    final rig = await openSheet(tester);
    rig.problem = AddressCheckProblem.notServer;
    await tap(tester, _save);
    expect(find.text(l10n.serverProblemNotServer), findsOneWidget);
    expect(find.text(l10n.serverSaveAnyway), findsNothing);
    await tap(tester, _save);
    expect(rig.checked, hasLength(2));
    expect(rig.saved, isEmpty);

    rig.problem = null;
    await tap(tester, _save);
    await tester.pumpAndSettle();
    expect(rig.saved, hasLength(1));
  });

  testWidgets('what the check depends on is fixed until the save', (
    tester,
  ) async {
    final rig = await openSheet(tester);
    await tester.tap(find.text('Certificate'));
    expect(rig.rowTaps, 1);
    rig.checkGate = Completer();
    await tap(tester, _save);
    await tester.tap(find.text('Certificate'), warnIfMissed: false);
    expect(rig.rowTaps, 1);
    rig.checkGate!.complete();
    await tester.pumpAndSettle();
    expect(rig.answers, [true]);
  });

  testWidgets('dragged down while saving, it comes back', (tester) async {
    final rig = await openSheet(tester);
    rig.saveGate = Completer();
    await tap(tester, _save);
    final sheet = tester.getRect(find.byType(BottomSheet));
    // By its handle: the form scrolls under a finger instead.
    await tester.flingFrom(
      sheet.topLeft + const Offset(180, 12),
      const Offset(0, 600),
      3000,
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(tester.getRect(find.byType(BottomSheet)), sheet);
    expect(rig.answers, isEmpty);

    rig.saveGate!.complete();
    await tester.pumpAndSettle();
    expect(rig.answers, [true]);
  });

  testWidgets('a change after a failure is checked again', (tester) async {
    final rig = await openSheet(tester);
    rig.problem = AddressCheckProblem.certificate;
    await tap(tester, _save);
    await tester.enterText(find.byType(TextField), 'http://other');
    await tester.pump();
    expect(find.text(l10n.serverSave), findsOneWidget);
    await tap(tester, _save);
    // So is one made in the application's rows.
    await tap(tester, find.text('Certificate'));
    await tap(tester, _save);
    expect(rig.checked, hasLength(3));
    expect(rig.saved, isEmpty);
  });

  testWidgets('double tap checks and saves once', (tester) async {
    final rig = await openSheet(tester);
    rig.checkGate = Completer();
    await tap(tester, _save);
    await tester.tap(_save, warnIfMissed: false);
    rig.checkGate!.complete();
    await tester.pumpAndSettle();
    expect(rig.checked, hasLength(1));
    expect(rig.saved, hasLength(1));
  });

  testWidgets('leaving during the check saves nothing', (tester) async {
    final rig = await openSheet(tester);
    rig.checkGate = Completer();
    await tap(tester, _save);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));
    rig.checkGate!.complete();
    await tester.pumpAndSettle();
    expect(rig.saved, isEmpty);
    expect(rig.answers, [false]);
  });

  testWidgets('back is held while the write runs', (tester) async {
    final rig = await openSheet(tester);
    rig.saveGate = Completer();
    await tap(tester, _save);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));
    expect(_url, findsOneWidget);
    rig.saveGate!.complete();
    await tester.pumpAndSettle();
    expect(rig.answers, [true]);
  });

  testWidgets('a save that throws leaves the sheet usable', (tester) async {
    final rig = await openSheet(tester);
    rig.saveError = StateError('disk');
    final reported = <Object>[];
    await runZonedGuarded(() async {
      tester
          .widget<FilledButton>(
            find.descendant(of: _save, matching: find.byType(FilledButton)),
          )
          .onPressed!();
      await tester.pumpAndSettle();
    }, (error, _) => reported.add(error));
    expect(reported, [isStateError]);
    rig.saveError = null;
    await tap(tester, _save);
    await tester.pumpAndSettle();
    expect(rig.saved, hasLength(1));
  });

  testWidgets('only a local address can be removed', (tester) async {
    await openSheet(tester, local: false);
    expect(byLogId('a.address_remove'), findsNothing);
  });

  testWidgets('remove calls once and closes', (tester) async {
    final rig = await openSheet(tester);
    await tap(tester, byLogId('a.address_remove'));
    await tester.pumpAndSettle();
    expect(rig.removed, 1);
    expect(rig.answers, [true]);
  });

  for (final scale in scales) {
    testWidgets('sheet with a failure fits at $scale', (tester) async {
      final semantics = tester.ensureSemantics();
      final rig = await openSheet(tester, scale: scale);
      // Its button has the longer label.
      rig.problem = AddressCheckProblem.noAnswer;
      await tap(tester, _save);
      await tester.pumpAndSettle();
      // The whole sheet at once: a target cut by its scroll view measures
      // short.
      tester.view.physicalSize = const Size(360, 2000);
      await tester.pumpAndSettle();
      await expectGuidelines(tester);
      semantics.dispose();
    });
  }

  group('local address step', () {
    Future<Rig> pumpStep(
      WidgetTester tester, {
      List<String> networks = const [],
      double scale = 1,
    }) async {
      final rig = Rig();
      await pumpBody(
        tester,
        LocalAddressStep(
          area: 'a',
          networks: networks,
          onAddCurrentNetwork: () async {},
          onAddTypedNetwork: (_) {},
          onRemoveNetwork: (_) => rig.networkRemovals++,
          check: rig.check,
          save: rig.save,
          onSaved: () => rig.done++,
          onSkip: () => rig.skipped++,
        ),
        scale: scale,
      );
      return rig;
    }

    testWidgets('one tap skips', (tester) async {
      final rig = await pumpStep(tester);
      await tap(tester, byLogId('a.local_skip'));
      expect(rig.skipped, 1);
    });

    testWidgets('an address without a network is not saved', (tester) async {
      final rig = await pumpStep(tester);
      await tester.enterText(find.byType(TextField), 'http://host');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(find.text(l10n.serverStepNeedsNetwork), findsOneWidget);
      expect(rig.checked, isEmpty);
    });

    testWidgets('its networks stay as they were checked', (tester) async {
      final rig = await pumpStep(tester, networks: const ['Home']);
      await tester.enterText(find.byType(TextField), 'http://host');
      await tester.pump();
      rig.checkGate = Completer();
      await tap(tester, byLogId('a.local_save'));
      await tester.tap(byLogId('a.network_remove'), warnIfMissed: false);
      await tester.tap(byLogId('a.local_skip'), warnIfMissed: false);
      expect((rig.networkRemovals, rig.skipped), (0, 0));
      rig.checkGate!.complete();
      await tester.pumpAndSettle();
      await tester.tap(byLogId('a.network_remove'));
      expect(rig.networkRemovals, 1);
    });

    testWidgets('with a network it saves', (tester) async {
      final rig = await pumpStep(tester, networks: const ['Home']);
      await tester.enterText(find.byType(TextField), 'http://host');
      await tester.pump();
      await tap(tester, byLogId('a.local_save'));
      await tester.pumpAndSettle();
      expect(rig.saved, ['http://host']);
      expect(rig.done, 1);
    });

    for (final scale in scales) {
      testWidgets('fits at $scale', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpStep(tester, networks: const ['Home'], scale: scale);
        await expectGuidelines(tester);
        await tester.drag(find.byType(ListView), const Offset(0, -2000));
        await tester.pumpAndSettle();
        await expectGuidelines(tester);
        semantics.dispose();
      });
    }
  });
}
