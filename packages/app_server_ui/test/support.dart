import 'package:app_server/app_server.dart';
import 'package:app_server_ui/app_server_ui.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final l10n = lookupServerLocalizations(const Locale('en'));
const scales = [1.0, 1.33, 2.0];

Finder byLogId(String id) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.identifier == id,
);

const brand = DashBrand(
  dark: DashAccent(fill: Color(0xFF5FE08A), ink: Color(0xFF5FE08A)),
  light: DashAccent(fill: Color(0xFF34C46E), ink: Color(0xFF15713B)),
  onAccent: Color(0xFF0A0C08),
);

/// Pumps [body] on a 360 dp phone.
Future<void> pumpBody(
  WidgetTester tester,
  Widget body, {
  double scale = 1,
  Locale locale = const Locale('en'),
  Brightness brightness = Brightness.light,
  Size size = const Size(360, 800),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildDashThemeData(brightness, brand: brand),
      locale: locale,
      localizationsDelegates: [
        ServerLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: ServerLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(body: body),
    ),
  );
  await tester.pump();
}

/// What the page's callbacks received.
class PageRig {
  final calls = <String>[];
}

ServerPageBody page(
  PageRig rig, {
  bool local = true,
  bool? localInUse = false,
  bool backgroundMissing = false,
  WifiReading? wifi,
  bool noAnswer = false,
  List<String> networks = const ['Kowalscy_5G', 'Workshop'],
  bool several = true,
  Future<void> Function()? addCurrent,
  Future<void> Function()? signOut,
}) => ServerPageBody(
  area: 's',
  name: 'Home',
  onNameChanged: several ? (v) => rig.calls.add('name:$v') : null,
  defaultAddress: const AddressSummary(
    'https://bambuddy.example.com',
    detail: 'Login gateway',
  ),
  localAddress: local
      ? const AddressSummary(
          'http://192.168.1.20:8000',
          detail: 'Own certificate',
        )
      : null,
  localInUse: localInUse,
  backgroundLocationMissing: backgroundMissing,
  wifi: wifi,
  localDidNotAnswer: noAnswer,
  networks: networks,
  onOpenDefault: () => rig.calls.add('default'),
  onOpenLocal: () => rig.calls.add('local'),
  onAddLocal: () => rig.calls.add('addLocal'),
  onAddCurrentNetwork: addCurrent ?? () async => rig.calls.add('current'),
  onAddTypedNetwork: (n) => rig.calls.add('typed:$n'),
  onRemoveNetwork: (n) => rig.calls.add('remove:$n'),
  onAllowLocation: () => rig.calls.add('allow'),
  onTurnLocationOn: () => rig.calls.add('turnOn'),
  onAddServer: several ? null : () => rig.calls.add('addServer'),
  applicationRows: [
    SettingsSwitchRow(
      tag: 's.notifications',
      title: 'Notifications',
      subtitle: 'Alerts from this server',
      value: true,
      onChanged: (_) {},
    ),
  ],
  keptNote: 'Printers and prints stay on the server.',
  onSignOutAndRemove: signOut ?? () async => rig.calls.add('signOut'),
);

/// Scrolls until [finder] is built and in view.
Future<void> reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    100,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

/// Every tap target big enough and named, on what is on screen.
Future<void> expectGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
}
