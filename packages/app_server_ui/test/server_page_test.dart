import 'dart:async';

import 'package:app_server/app_server.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  final states = <String, Widget Function(PageRig)>{
    'at home': (r) => page(r, localInUse: true, wifi: const OnWifi('Workshop')),
    'away': (r) => page(r, wifi: const NotOnWifi()),
    'denied': (r) =>
        page(r, wifi: const WifiUnknown(WifiUnknownReason.permission)),
    'location off': (r) =>
        page(r, wifi: const WifiUnknown(WifiUnknownReason.locationOff)),
    'no local': (r) => page(r, local: false),
    'single': (r) => page(r, several: false),
    'long names': (r) =>
        page(r, networks: const ['A network name of 32 bytes here!']),
  };

  for (final entry in states.entries) {
    for (final scale in scales) {
      testWidgets('${entry.key} fits at $scale', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpBody(tester, entry.value(PageRig()), scale: scale);
        // Every screenful, so that lazily built rows are laid out too.
        final scrollable = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        while (true) {
          await expectGuidelines(tester);
          final at = scrollable.position.pixels;
          if (at >= scrollable.position.maxScrollExtent) break;
          scrollable.position.jumpTo(
            (at + 500).clamp(0, scrollable.position.maxScrollExtent),
          );
          await tester.pump();
        }
        semantics.dispose();
      });
    }
  }

  final reasons = <String, (WifiReading?, bool, String?)>{
    'never read': (null, false, null),
    'mobile data': (const NotOnWifi(), false, l10n.serverReasonNotHome),
    'other Wi-Fi': (const OnWifi('Cafe'), false, l10n.serverReasonNotHome),
    'other case': (const OnWifi('workshop'), false, l10n.serverReasonNotHome),
    'listed, silent': (
      const OnWifi('Workshop'),
      true,
      l10n.serverReasonNoAnswer,
    ),
    'listed, still trying': (const OnWifi('Workshop'), false, null),
    'denied': (
      const WifiUnknown(WifiUnknownReason.permission),
      false,
      l10n.serverNoLocation,
    ),
    'background': (
      const WifiUnknown(WifiUnknownReason.backgroundPermission),
      false,
      l10n.serverNoBackgroundLocation,
    ),
    'location off': (
      const WifiUnknown(WifiUnknownReason.locationOff),
      false,
      l10n.serverLocationOff,
    ),
    'unreadable': (
      const WifiUnknown(WifiUnknownReason.unavailable),
      false,
      l10n.serverReasonUnavailable,
    ),
  };
  final allReasons = {for (final r in reasons.values) ?r.$3};

  for (final MapEntry(key: name, value: (wifi, noAnswer, expected))
      in reasons.entries) {
    testWidgets('reason: $name', (tester) async {
      await pumpBody(tester, page(PageRig(), wifi: wifi, noAnswer: noAnswer));
      for (final text in allReasons) {
        expect(
          find.text(text),
          text == expected ? findsOneWidget : findsNothing,
        );
      }
    });
  }

  testWidgets('no network added is the reason, whatever the Wi-Fi', (
    tester,
  ) async {
    await pumpBody(
      tester,
      page(PageRig(), networks: const [], wifi: const OnWifi('Workshop')),
    );
    expect(find.text(l10n.serverReasonNoNetworks), findsOneWidget);
  });

  testWidgets('no reason while the local address is in use', (tester) async {
    await pumpBody(
      tester,
      page(PageRig(), localInUse: true, wifi: const NotOnWifi()),
    );
    expect(find.text(l10n.serverReasonNotHome), findsNothing);
    expect(find.text(l10n.serverInUse), findsOneWidget);
  });

  testWidgets('a missing background permission is said at home too, once', (
    tester,
  ) async {
    for (final (wifi, inUse) in <(WifiReading, bool)>[
      (const OnWifi('Workshop'), true),
      (const NotOnWifi(), false),
      (const WifiUnknown(WifiUnknownReason.backgroundPermission), false),
    ]) {
      await pumpBody(
        tester,
        page(PageRig(), localInUse: inUse, wifi: wifi, backgroundMissing: true),
      );
      expect(find.text(l10n.serverNoBackgroundLocation), findsOneWidget);
    }
    for (final empty in [
      page(PageRig(), local: false, backgroundMissing: true),
      page(PageRig(), networks: const [], backgroundMissing: true),
    ]) {
      await pumpBody(tester, empty);
      expect(find.text(l10n.serverNoBackgroundLocation), findsNothing);
    }
  });

  testWidgets('a server that is not in use: no badge and nothing about where '
      'the phone is, but a missing permission', (tester) async {
    await pumpBody(
      tester,
      page(PageRig(), localInUse: null, wifi: const OnWifi('Cafe')),
    );
    expect(find.text(l10n.serverInUse), findsNothing);
    expect(find.text(l10n.serverReasonNotHome), findsNothing);
    await pumpBody(
      tester,
      page(
        PageRig(),
        localInUse: null,
        wifi: const WifiUnknown(WifiUnknownReason.permission),
      ),
    );
    expect(find.text(l10n.serverNoLocation), findsOneWidget);
  });

  testWidgets('without a local address: no badge, no networks', (tester) async {
    await pumpBody(tester, page(PageRig(), local: false));
    expect(find.text(l10n.serverInUse), findsNothing);
    expect(find.text(l10n.serverAddress), findsOneWidget);
    expect(byLogId('s.network_type'), findsNothing);
  });

  testWidgets('rows and the name answer through their callbacks', (
    tester,
  ) async {
    final rig = PageRig();
    await pumpBody(
      tester,
      page(rig, wifi: const WifiUnknown(WifiUnknownReason.permission)),
      size: const Size(360, 2000),
    );
    await tester.tap(byLogId('s.address_default'));
    await tester.tap(byLogId('s.address_local'));
    await tester.tap(byLogId('s.location_problem'));
    await tester.enterText(find.byType(TextFormField), 'Office');
    await tester.tap(byLogId('s.network_add_current'));
    expect(rig.calls, ['default', 'local', 'allow', 'name:Office', 'current']);
  });

  testWidgets('the remove button names its network', (tester) async {
    final semantics = tester.ensureSemantics();
    final rig = PageRig();
    await pumpBody(tester, page(rig), size: const Size(360, 2000));
    final label = l10n.serverRemoveNetwork('Workshop');
    expect(find.byTooltip(label), findsOneWidget);
    await tester.tap(find.byTooltip(label));
    expect(rig.calls, ['remove:Workshop']);
    semantics.dispose();
  });

  testWidgets('no diagnostic id carries a name or an address', (tester) async {
    await pumpBody(tester, page(PageRig()), size: const Size(360, 2000));
    final ids = tester
        .widgetList<Semantics>(find.byType(Semantics))
        .map((s) => s.properties.identifier)
        .nonNulls
        .toList();
    expect(ids, isNotEmpty);
    for (final id in ids) {
      expect(id, matches(RegExp(r'^[a-z_.]+$')));
    }
  });

  testWidgets('add current ignores a second tap while it runs', (tester) async {
    final gate = Completer<void>();
    var runs = 0;
    await pumpBody(
      tester,
      page(
        PageRig(),
        addCurrent: () {
          runs++;
          return gate.future;
        },
      ),
      size: const Size(360, 2000),
    );
    await tester.tap(byLogId('s.network_add_current'));
    await tester.tap(byLogId('s.network_add_current'));
    await tester.pump();
    await tester.tap(byLogId('s.network_add_current'));
    expect(runs, 1);
    gate.complete();
    await tester.pumpAndSettle();
    await tester.tap(byLogId('s.network_add_current'));
    expect(runs, 2);
  });

  group('type a name', () {
    Future<PageRig> open(WidgetTester tester, {double scale = 1}) async {
      final rig = PageRig();
      await pumpBody(tester, page(rig), scale: scale);
      await reveal(tester, byLogId('s.network_type'));
      await tester.tap(byLogId('s.network_type'));
      await tester.pumpAndSettle();
      return rig;
    }

    bool canAdd(WidgetTester tester) =>
        tester
            .widget<FilledButton>(
              find.descendant(
                of: byLogId('s.network_confirm'),
                matching: find.byType(FilledButton),
              ),
            )
            .onPressed !=
        null;

    Future<void> type(WidgetTester tester, String name) async {
      await tester.enterText(find.byType(TextField).last, name);
      await tester.pump();
    }

    testWidgets('empty and blank cannot be added', (tester) async {
      await open(tester);
      expect(canAdd(tester), isFalse);
      await type(tester, '   ');
      expect(canAdd(tester), isFalse);
    });

    testWidgets('a duplicate is refused after trimming, by exact case', (
      tester,
    ) async {
      await open(tester);
      await type(tester, ' Workshop ');
      expect(canAdd(tester), isFalse);
      expect(find.text(l10n.serverNetworkDuplicate), findsOneWidget);
      await type(tester, 'workshop');
      expect(canAdd(tester), isTrue);
    });

    testWidgets('32 bytes fit, 33 do not, counted as UTF-8', (tester) async {
      await open(tester);
      await type(tester, 'a' * 32);
      expect(canAdd(tester), isTrue);
      await type(tester, 'a' * 33);
      expect(canAdd(tester), isFalse);
      await type(tester, 'ż' * 16);
      expect(canAdd(tester), isTrue);
      await type(tester, '${'ż' * 16}a');
      expect(canAdd(tester), isFalse);
      expect(find.text(l10n.serverNetworkTooLong), findsOneWidget);
    });

    testWidgets('adds the trimmed name once on a double tap', (tester) async {
      final rig = await open(tester);
      await type(tester, '  Garage  ');
      await tester.tap(byLogId('s.network_confirm'));
      await tester.tap(byLogId('s.network_confirm'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(rig.calls, ['typed:Garage']);
    });

    for (final scale in scales) {
      testWidgets('dialog fits at $scale', (tester) async {
        await open(tester, scale: scale);
        await type(tester, 'a' * 33);
        await expectGuidelines(tester);
      });
    }
  });

  group('sign out and remove', () {
    Future<void> open(
      WidgetTester tester,
      Widget body, {
      double scale = 1,
    }) async {
      await pumpBody(tester, body, scale: scale);
      await reveal(tester, byLogId('s.sign_out_remove'));
      await tester.tap(byLogId('s.sign_out_remove'));
      await tester.pumpAndSettle();
    }

    for (final scale in scales) {
      testWidgets('confirmation says what goes and stays, at $scale', (
        tester,
      ) async {
        await open(tester, page(PageRig()), scale: scale);
        expect(
          find.text(
            '${l10n.serverRemoveMessage}\n\n'
            'Printers and prints stay on the server.',
          ),
          findsOneWidget,
        );
        await expectGuidelines(tester);
      });
    }

    testWidgets('cancel keeps everything', (tester) async {
      final rig = PageRig();
      await open(tester, page(rig));
      await tester.tap(byLogId('s.remove_confirm.cancel'));
      await tester.pumpAndSettle();
      expect(rig.calls, isEmpty);
    });

    testWidgets('removes once, and not again while it runs', (tester) async {
      final gate = Completer<void>();
      var runs = 0;
      await open(
        tester,
        page(
          PageRig(),
          signOut: () {
            runs++;
            return gate.future;
          },
        ),
      );
      await tester.tap(byLogId('s.remove_confirm.confirm'));
      await tester.pumpAndSettle();
      await tester.tap(byLogId('s.sign_out_remove'));
      await tester.pumpAndSettle();
      expect(byLogId('s.remove_confirm.confirm'), findsNothing);
      expect(runs, 1);
      gate.complete();
    });
  });
}
