import 'dart:async';
import 'dart:convert';

import 'package:app_gateway/app_gateway.dart';
import 'package:app_gateway_ui/app_gateway_ui.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _host = 'printers.example.com';
final _l10n = lookupGatewayLocalizations(const Locale('en'));

Finder byLogId(String id) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.identifier == id,
);
final _kind = byLogId('s.gateway_kind');
final _firstField = byLogId('s.gateway_first');
final _secondField = byLogId('s.gateway_second');
final _save = byLogId('s.gateway_save');
final _sheet = find.text(_l10n.gatewayFormTitle);

/// The application behind the sheet: what was tried, what was kept.
class Rig {
  final checked = <GatewayCredential>[];
  final saved = <GatewayCredential>[];
  GatewayFormProblem? problem;
  Completer<void>? checkGate;
  Completer<void>? saveGate;
  Object? checkError;
  Object? saveError;

  /// What each call of the function answered.
  final answers = <bool>[];
  late VoidCallback open;

  Future<GatewayFormProblem?> check(GatewayCredential c) async {
    checked.add(c);
    await checkGate?.future;
    if (checkError case final error?) throw error;
    return problem;
  }

  Future<void> save(GatewayCredential c) async {
    await saveGate?.future;
    if (saveError case final error?) throw error;
    saved.add(c);
  }
}

Future<Rig> pump(
  WidgetTester tester, {
  GatewayCredential? current,
  GatewayPreset? detected,
  bool passwordSignIn = false,
  Locale locale = const Locale('en'),
  double scale = 1,
}) async {
  tester.view.physicalSize = const Size(412, 892);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final rig = Rig();
  await tester.pumpWidget(
    MaterialApp(
      theme: buildDashThemeData(
        Brightness.light,
        brand: const DashBrand(
          dark: DashAccent(fill: Color(0xFF5FE08A), ink: Color(0xFF5FE08A)),
          light: DashAccent(fill: Color(0xFF34C46E), ink: Color(0xFF15713B)),
          onAccent: Color(0xFF0A0C08),
        ),
      ),
      locale: locale,
      localizationsDelegates: [
        GatewayLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: GatewayLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) {
            rig.open = () async => rig.answers.add(
              await showGatewayFormSheet(
                context,
                host: _host,
                area: 's',
                check: rig.check,
                save: rig.save,
                current: current,
                detected: detected,
                passwordSignIn: passwordSignIn,
              ),
            );
            return const Text('behind');
          },
        ),
      ),
    ),
  );
  rig.open();
  await tester.pumpAndSettle();
  return rig;
}

Future<void> pick(WidgetTester tester, GatewayPreset preset) async {
  await tester.ensureVisible(_kind);
  await tester.tap(_kind);
  await tester.pumpAndSettle();
  // The menu keeps a second, offstage copy of the rows to measure them.
  final row = byLogId('s.gateway_kind.${preset.id}').last;
  await tester.ensureVisible(row);
  await tester.tap(row);
  await tester.pumpAndSettle();
}

Future<void> fill(WidgetTester tester, String first, String second) async {
  await tester.enterText(_field(_firstField), first);
  await tester.enterText(_field(_secondField), second);
  await tester.pump();
}

Finder _field(Finder tagged) =>
    find.descendant(of: tagged, matching: find.byType(TextField));
TextField field(WidgetTester tester, Finder tagged) =>
    tester.widget<TextField>(_field(tagged));
String text(WidgetTester tester, Finder tagged) =>
    field(tester, tagged).controller!.text;

FilledButton button(WidgetTester tester) => tester.widget<FilledButton>(
  find.descendant(of: _save, matching: find.byType(FilledButton)),
);

Future<void> tapSave(WidgetTester tester) async {
  await tester.ensureVisible(_save);
  await tester.tap(_save);
  await tester.pump();
}

/// Popped from outside, as a redirect does, and as a drag does where the sheet
/// does not ask [PopScope] first.
void popUnder(WidgetTester tester) =>
    Navigator.of(tester.element(_sheet)).pop();

String basic(String pair) => 'Basic ${base64Encode(utf8.encode(pair))}';

GatewayCredential built(GatewayPreset preset, String first, String second) =>
    buildGatewayCredential(
      preset: preset,
      host: _host,
      first: first,
      second: second,
    )!;

void main() {
  final sent = <GatewayPreset, Map<String, String>>{
    GatewayPreset.cloudflare: {
      'CF-Access-Client-Id': 'ann',
      'CF-Access-Client-Secret': 'pw',
    },
    for (final preset in GatewayPreset.values)
      if (preset.fields == GatewayFields.basic)
        preset: {'Authorization': basic('ann: pw ')},
    GatewayPreset.pangolin: {
      'P-Access-Token-Id': 'ann',
      'P-Access-Token': 'pw',
    },
    GatewayPreset.other: {'X-Token': 'pw'},
  };

  for (final preset in GatewayPreset.values) {
    testWidgets('${preset.id}: what is typed is what is saved', (tester) async {
      final rig = await pump(tester);
      expect(_firstField, findsNothing);
      expect(button(tester).onPressed, isNull);

      await pick(tester, preset);
      expect(field(tester, _secondField).obscureText, isTrue);
      await fill(
        tester,
        preset == GatewayPreset.other ? ' X-Token ' : ' ann ',
        ' pw ',
      );
      await tapSave(tester);
      await tester.pumpAndSettle();

      expect(rig.saved.single.headers, sent[preset]);
      expect(rig.checked, rig.saved);
      expect(rig.answers, [true]);
      expect(_sheet, findsNothing);
    });

    for (final scale in const [1.33, 2.0]) {
      testWidgets('${preset.id} fits at text scale $scale', (tester) async {
        for (final locale in GatewayLocalizations.supportedLocales) {
          await pump(
            tester,
            detected: preset,
            scale: scale,
            locale: locale,
            passwordSignIn: true,
          );
          await fill(tester, 'a:b', 'é');
          expect(tester.takeException(), isNull, reason: '$locale');
          tester.view.viewInsets = const FakeViewPadding(bottom: 300);
          await tester.pumpAndSettle();
          await tester.ensureVisible(_save);
          expect(tester.takeException(), isNull, reason: '$locale keyboard');
          expect(tester.getSize(_save).height, greaterThanOrEqualTo(48));
          tester.view.physicalSize = const Size(892, 412);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$locale landscape');
          await tester.pumpWidget(const SizedBox.shrink());
          tester.view.reset();
        }
      });
    }
  }

  testWidgets('a refusal is shown, goes away on an edit, and can be fixed', (
    tester,
  ) async {
    final rig = await pump(tester, detected: GatewayPreset.authelia);
    rig.problem = GatewayFormProblem.refused;
    await fill(tester, 'ann', 'wrong');
    await tapSave(tester);
    await tester.pumpAndSettle();
    expect(find.text(_l10n.gatewayFormRefused), findsOneWidget);
    expect(rig.saved, isEmpty);

    await fill(tester, 'ann', 'right');
    expect(find.text(_l10n.gatewayFormRefused), findsNothing);
    rig.problem = null;
    await tapSave(tester);
    await tester.pumpAndSettle();
    expect(rig.saved.single.headers['Authorization'], basic('ann:right'));
    expect(rig.answers, [true]);
  });

  testWidgets('no answer saves nothing and leaves the sheet usable', (
    tester,
  ) async {
    final rig = await pump(tester, detected: GatewayPreset.cloudflare);
    rig.problem = GatewayFormProblem.noAnswer;
    await fill(tester, 'id', 'secret');
    await tapSave(tester);
    await tester.pumpAndSettle();

    expect(find.text(_l10n.gatewayFormNoAnswer), findsOneWidget);
    expect(rig.saved, isEmpty);
    expect(button(tester).onPressed, isNotNull);
  });

  testWidgets('a field says what is wrong with it', (tester) async {
    await pump(tester, detected: GatewayPreset.other);
    await fill(tester, 'Cookie', 'x');
    expect(find.text(_l10n.gatewayFormErrorReserved), findsOneWidget);
    expect(button(tester).onPressed, isNull);
    await fill(tester, 'a b', 'ż');
    expect(find.text(_l10n.gatewayFormErrorName), findsOneWidget);
    expect(find.text(_l10n.gatewayFormErrorValue), findsOneWidget);

    await pick(tester, GatewayPreset.tinyauth);
    await fill(tester, 'a:b', 'x');
    expect(find.text(_l10n.gatewayFormErrorColon), findsOneWidget);
    expect(button(tester).onPressed, isNull);
  });

  testWidgets('a password sign-in keeps Authorization to itself', (
    tester,
  ) async {
    await pump(tester, passwordSignIn: true);
    await pick(tester, GatewayPreset.authentik);
    await fill(tester, 'ann', 'pw');
    expect(find.text(_l10n.gatewayFormPasswordSignIn), findsOneWidget);
    expect(button(tester).onPressed, isNull);

    await pick(tester, GatewayPreset.other);
    await fill(tester, 'AUTHORIZATION', 'Bearer x');
    expect(find.text(_l10n.gatewayFormPasswordSignIn), findsOneWidget);
    expect(button(tester).onPressed, isNull);

    await fill(tester, 'X-Token', 'x');
    expect(find.text(_l10n.gatewayFormPasswordSignIn), findsNothing);
    expect(button(tester).onPressed, isNotNull);
  });

  testWidgets('changing what is asked for clears what was typed', (
    tester,
  ) async {
    await pump(tester, detected: GatewayPreset.authentik);
    await fill(tester, 'ann', 'pw');
    await pick(tester, GatewayPreset.authelia);
    expect(text(tester, _firstField), 'ann');
    expect(text(tester, _secondField), 'pw');

    await pick(tester, GatewayPreset.cloudflare);
    expect(text(tester, _firstField), isEmpty);
    expect(text(tester, _secondField), isEmpty);

    await fill(tester, 'id', 'secret');
    await pick(tester, GatewayPreset.pangolin);
    expect(text(tester, _firstField), isEmpty);
    expect(text(tester, _secondField), isEmpty);
  });

  testWidgets('starts on what is saved, without its secret', (tester) async {
    final current = built(GatewayPreset.authentik, 'ann', 's3cret');
    final rig = await pump(
      tester,
      current: current,
      detected: GatewayPreset.pangolin,
    );
    expect(text(tester, _firstField), 'ann');
    expect(text(tester, _secondField), isEmpty);
    expect(find.textContaining('s3cret', skipOffstage: false), findsNothing);
    expect(find.text(_l10n.gatewayFormNoteAuthentik), findsOneWidget);

    // The same credential typed again still counts.
    await fill(tester, 'ann', 's3cret');
    await tapSave(tester);
    await tester.pumpAndSettle();
    expect(rig.saved, [current]);
    expect(rig.answers, [true]);
  });

  testWidgets('a credential of another host is not shown', (tester) async {
    await pump(
      tester,
      current: ServiceToken(
        host: 'other.example.com',
        clientId: 'theirs',
        clientSecret: 'x',
      ),
    );
    expect(_firstField, findsNothing);
  });

  testWidgets('two taps in one frame check once', (tester) async {
    final rig = await pump(tester, detected: GatewayPreset.cloudflare);
    rig.checkGate = Completer();
    await fill(tester, 'id', 'secret');
    final press = button(tester).onPressed!;
    press();
    press();
    await tester.pump();
    expect(rig.checked, hasLength(1));
    rig.checkGate!.complete();
    await tester.pumpAndSettle();
    expect(rig.saved, hasLength(1));
  });

  testWidgets('a second call while one is open answers false', (tester) async {
    final rig = await pump(tester);
    rig.open();
    await tester.pumpAndSettle();
    expect(_sheet, findsOneWidget);
    expect(rig.answers, [false]);

    Navigator.of(tester.element(_sheet)).pop();
    await tester.pumpAndSettle();
    rig.open();
    await tester.pumpAndSettle();
    expect(_sheet, findsOneWidget, reason: 'released after closing');
  });

  testWidgets('while busy nothing can be changed or closed', (tester) async {
    final rig = await pump(tester, detected: GatewayPreset.cloudflare);
    rig.saveGate = Completer();
    await fill(tester, 'id', 'secret');
    await tapSave(tester);

    expect(find.byType(DashSpinner), findsOneWidget);
    expect(button(tester).onPressed, isNull);
    expect(field(tester, _firstField).enabled, isFalse);
    expect(field(tester, _secondField).enabled, isFalse);
    expect(
      tester
          .widget<DropdownMenu<GatewayPreset>>(
            find.byType(DropdownMenu<GatewayPreset>),
          )
          .enabled,
      isFalse,
    );
    await tester.tapAt(const Offset(20, 20));
    await tester.pump(const Duration(seconds: 1));
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));
    await tester.flingFrom(
      tester.getTopLeft(_sheet) - const Offset(0, 20),
      const Offset(0, 600),
      2000,
    );
    await tester.pump(const Duration(seconds: 1));
    expect(_sheet, findsOneWidget);

    rig.saveGate!.complete();
    await tester.pumpAndSettle();
    expect(_sheet, findsNothing);
    expect(find.text('behind'), findsOneWidget);
  });

  // Settled: the sheet is gone. One frame: it is mounted and on its way out.
  for (final settled in [true, false]) {
    final when = settled ? 'after' : 'during';

    testWidgets(
      'closed under it while checking, $when the exit: nothing saved',
      (tester) async {
        final rig = await pump(tester, detected: GatewayPreset.cloudflare);
        rig.checkGate = Completer();
        await fill(tester, 'id', 'secret');
        await tapSave(tester);

        popUnder(tester);
        settled ? await tester.pumpAndSettle() : await tester.pump();
        rig.checkGate!.complete();
        await tester.pumpAndSettle();

        expect(_sheet, findsNothing);
        expect(rig.saved, isEmpty);
        expect(rig.answers, [false]);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('closed under it while saving, $when the exit: still true', (
      tester,
    ) async {
      final rig = await pump(tester, detected: GatewayPreset.cloudflare);
      rig.saveGate = Completer();
      await fill(tester, 'id', 'secret');
      await tapSave(tester);

      popUnder(tester);
      settled ? await tester.pumpAndSettle() : await tester.pump();
      expect(rig.answers, isEmpty, reason: 'the write is waited for');
      rig.saveGate!.complete();
      await tester.pumpAndSettle();

      expect(rig.answers, [true]);
      expect(find.text('behind'), findsOneWidget, reason: 'one pop, not two');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('covered while saving: gone from under the page above it', (
    tester,
  ) async {
    final rig = await pump(tester, detected: GatewayPreset.cloudflare);
    rig.saveGate = Completer();
    await fill(tester, 'id', 'secret');
    await tapSave(tester);

    final navigator = Navigator.of(tester.element(_sheet));
    unawaited(
      navigator.push<void>(
        MaterialPageRoute(builder: (_) => const Text('above')),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    rig.saveGate!.complete();
    await tester.pumpAndSettle();

    expect(rig.answers, [true]);
    expect(find.text('above'), findsOneWidget);
    navigator.pop();
    await tester.pumpAndSettle();
    expect(_sheet, findsNothing);
    expect(find.text('behind'), findsOneWidget);
  });

  for (final inSave in [true, false]) {
    final what = inSave ? 'save' : 'check';

    testWidgets('a throwing $what releases the sheet and reaches the report', (
      tester,
    ) async {
      final rig = await pump(tester, detected: GatewayPreset.cloudflare);
      final bug = StateError('bug');
      inSave ? rig.saveError = bug : rig.checkError = bug;
      Navigator.of(tester.element(_sheet)).pop();
      await tester.pumpAndSettle();
      rig.answers.clear();

      // Opened inside the zone: an error does not cross into another one, and
      // the function waits for the write the sheet started.
      final reported = <Object>[];
      await runZonedGuarded(() async {
        rig.open();
        await tester.pumpAndSettle();
        await fill(tester, 'id', 'secret');
        button(tester).onPressed!();
        await tester.pumpAndSettle();
      }, (error, _) => reported.add(error));

      expect(reported, [bug]);
      expect(button(tester).onPressed, isNotNull);
      Navigator.of(tester.element(_sheet)).pop();
      await tester.pumpAndSettle();
      expect(rig.answers, [false]);
    });
  }
}
