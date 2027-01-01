import 'dart:async';

import 'package:app_network/app_network.dart'
    show HomeWifiPermissionStatus, LocationAccess;
import 'package:app_server_ui/app_server_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _servers = [
  ServerItem(
    id: '1',
    name: 'Home',
    host: 'bambuddy.example.com',
    localInUse: true,
    selected: true,
  ),
  ServerItem(
    id: '2',
    name: 'The office on the other side of town',
    host: 'print.company.example',
    muted: true,
  ),
];

HomeWifiPermissionStatus status(LocationAccess access, {bool ask = true}) =>
    HomeWifiPermissionStatus(
      access: access,
      locationOn: true,
      canAskAgain: ask,
    );

/// Android as the flow sees it.
class Android {
  Android(
    this.start, {
    this.granted = LocationAccess.whileInUse,
    this.background = LocationAccess.always,
  });

  final HomeWifiPermissionStatus start;
  final LocationAccess granted;
  final LocationAccess background;
  final calls = <String>[];
  HomeWifiPermissionStatus? result;

  Future<void> run(BuildContext context) async {
    result = await requestHomeWifiAccess(
      context,
      area: 'f',
      appName: 'Bambuddy',
      features: 'print alerts, widgets and your watch',
      status: () async => start,
      request: () async {
        calls.add('request');
        return status(granted);
      },
      requestBackground: () async {
        calls.add('background');
        return status(background);
      },
      openAppSettings: () async {
        calls.add('settings');
        return true;
      },
    );
  }
}

final _agree = byLogId('f.location_disclosure.confirm');
final _refuse = byLogId('f.location_disclosure.cancel');
final _agreeBg = byLogId('f.background_disclosure.confirm');
final _refuseBg = byLogId('f.background_disclosure.cancel');

Future<void> start(
  WidgetTester tester,
  Android android, {
  double scale = 1,
}) async {
  await pumpBody(
    tester,
    Builder(
      builder: (context) => TextButton(
        onPressed: () => android.run(context),
        child: const Text('go'),
      ),
    ),
    scale: scale,
  );
  await tester.tap(find.text('go'));
  await tester.pumpAndSettle();
}

Future<void> answer(WidgetTester tester, Finder button) async {
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  group('permission flow', () {
    testWidgets('both steps granted, explanation before each request', (
      tester,
    ) async {
      final android = Android(status(LocationAccess.none));
      await start(tester, android);
      expect(android.calls, isEmpty);
      expect(
        find.textContaining('not used to find or send your location'),
        findsOneWidget,
      );
      await answer(tester, _agree);
      expect(android.calls, ['request']);
      // What Google Play asks a background disclosure to say.
      for (final said in [
        '"Allow all the time"',
        'Location access in the background',
        'print alerts, widgets and your watch',
        'when the app is closed or not in use',
      ]) {
        expect(find.textContaining(said), findsOneWidget, reason: said);
      }
      await answer(tester, _agreeBg);
      expect(android.calls, ['request', 'background']);
      expect(android.result!.access, LocationAccess.always);
    });

    testWidgets('not now at the first step asks nothing', (tester) async {
      final android = Android(status(LocationAccess.none));
      await start(tester, android);
      await answer(tester, _refuse);
      expect(android.calls, isEmpty);
      expect(android.result!.access, LocationAccess.none);
    });

    testWidgets('a second call joins the first and hears its answer', (
      tester,
    ) async {
      final android = Android(status(LocationAccess.none));
      final second = Android(status(LocationAccess.none));
      await start(tester, android);
      unawaited(second.run(tester.element(find.text('go'))));
      await tester.pumpAndSettle();
      expect(_agree, findsOneWidget);
      expect(second.result, isNull);
      await answer(tester, _agree);
      await answer(tester, _agreeBg);
      expect(second.calls, isEmpty);
      expect(second.result!.access, LocationAccess.always);

      // And the next one is a flow of its own.
      unawaited(second.run(tester.element(find.text('go'))));
      await tester.pumpAndSettle();
      expect(_agree, findsOneWidget);
    });

    testWidgets('agreed after the page went away asks Android nothing', (
      tester,
    ) async {
      final android = Android(status(LocationAccess.none));
      final shown = ValueNotifier(true);
      addTearDown(shown.dispose);
      await pumpBody(
        tester,
        ValueListenableBuilder(
          valueListenable: shown,
          builder: (_, there, _) => there
              ? Builder(
                  builder: (context) => TextButton(
                    onPressed: () => android.run(context),
                    child: const Text('go'),
                  ),
                )
              : const SizedBox(),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      shown.value = false;
      await tester.pump();
      await answer(tester, _agree);
      expect(android.calls, isEmpty);
      expect(android.result!.access, LocationAccess.none);
    });

    testWidgets('back at the first step is not now', (tester) async {
      final android = Android(status(LocationAccess.none));
      await start(tester, android);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(android.calls, isEmpty);
      expect(android.result!.access, LocationAccess.none);
    });

    for (final granted in [LocationAccess.none, LocationAccess.approximate]) {
      testWidgets('${granted.name} ends the flow after the request', (
        tester,
      ) async {
        final android = Android(status(LocationAccess.none), granted: granted);
        await start(tester, android);
        await answer(tester, _agree);
        expect(android.calls, ['request']);
        expect(_agreeBg, findsNothing);
        expect(android.result!.access, granted);
      });
    }

    testWidgets('not now at the second step keeps while in use', (
      tester,
    ) async {
      final android = Android(status(LocationAccess.none));
      await start(tester, android);
      await answer(tester, _agree);
      await answer(tester, _refuseBg);
      expect(android.calls, ['request']);
      expect(android.result!.access, LocationAccess.whileInUse);
    });

    testWidgets('background refused by the system', (tester) async {
      final android = Android(
        status(LocationAccess.none),
        background: LocationAccess.whileInUse,
      );
      await start(tester, android);
      await answer(tester, _agree);
      await answer(tester, _agreeBg);
      expect(android.result!.access, LocationAccess.whileInUse);
    });

    testWidgets('while in use already: only the second step', (tester) async {
      final android = Android(status(LocationAccess.whileInUse));
      await start(tester, android);
      expect(_agree, findsNothing);
      await answer(tester, _agreeBg);
      expect(android.calls, ['background']);
    });

    testWidgets('all the time already: nothing is shown', (tester) async {
      final android = Android(status(LocationAccess.always));
      await start(tester, android);
      expect(find.byType(AlertDialog), findsNothing);
      expect(android.calls, isEmpty);
    });

    testWidgets('no more system dialog: settings after agreeing', (
      tester,
    ) async {
      final android = Android(status(LocationAccess.none, ask: false));
      await start(tester, android);
      await answer(tester, _agree);
      expect(android.calls, ['settings']);
    });

    for (final scale in scales) {
      testWidgets('both explanations fit at $scale', (tester) async {
        final semantics = tester.ensureSemantics();
        await start(tester, Android(status(LocationAccess.none)), scale: scale);
        await expectGuidelines(tester);
        await answer(tester, _agree);
        await expectGuidelines(tester);
        semantics.dispose();
      });
    }

    test('every language keeps the names it is given', () {
      for (final locale in ServerLocalizations.supportedLocales) {
        final l = lookupServerLocalizations(locale);
        for (final text in [
          l.serverLocationMessage('APP'),
          l.serverBackgroundMessage('APP', 'FEATURES', 'OPTION'),
        ]) {
          expect(text, contains('APP'), reason: '$locale');
        }
        expect(
          l.serverBackgroundMessage('a', 'FEATURES', 'OPTION'),
          allOf(contains('FEATURES'), contains('OPTION')),
        );
        expect(l.serverRemoveNetwork('NET'), contains('NET'));
      }
    });
  });

  Widget list(List<String> calls) => ListView(
    children: [
      ServerListSection(
        area: 'l',
        servers: _servers,
        onOpen: (id) => calls.add('open:$id'),
        onAdd: () => calls.add('add'),
      ),
    ],
  );

  Widget switcher(List<String> calls) => ListView(
    children: [
      ServerSwitcherChip(
        area: 'l',
        name: _servers[1].name,
        expanded: true,
        onPressed: () => calls.add('chip'),
      ),
      ServerSwitcherList(
        area: 'l',
        servers: _servers,
        onSelect: (id) => calls.add('select:$id'),
        onAdd: () => calls.add('add'),
        onManage: () => calls.add('manage'),
      ),
    ],
  );

  testWidgets('the list answers with the server id', (tester) async {
    final calls = <String>[];
    await pumpBody(tester, list(calls));
    expect(find.text(l10n.serverSelectedLocal), findsOneWidget);
    await tester.tap(byLogId('l.server_open').last);
    await tester.tap(byLogId('l.add_server'));
    expect(calls, ['open:2', 'add']);
  });

  testWidgets('the switcher marks the selected one', (tester) async {
    final semantics = tester.ensureSemantics();
    final calls = <String>[];
    await pumpBody(tester, switcher(calls));
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(
      tester.getSemantics(byLogId('l.server_select').first),
      isSemantics(isSelected: true, isButton: true),
    );
    await tester.tap(byLogId('l.switcher'));
    await tester.tap(byLogId('l.server_select').last);
    await tester.tap(byLogId('l.add_server'));
    await tester.tap(byLogId('l.manage_servers'));
    expect(calls, ['chip', 'select:2', 'add', 'manage']);
    semantics.dispose();
  });

  for (final scale in scales) {
    for (final (name, build) in [('list', list), ('switcher', switcher)]) {
      testWidgets('$name fits at $scale', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpBody(tester, build([]), scale: scale);
        await expectGuidelines(tester);
        semantics.dispose();
      });
    }
  }
}
