import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_usage/app_usage.dart';
import 'package:app_usage_ui/app_usage_ui.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Keeps the consent and the ledger in memory.
class FakeStorage implements UsageStorage {
  String? value;
  bool failWrites = false;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String v) async {
    if (failWrites) throw StateError('disk full');
    value = v;
  }
}

/// Records what is handed over, and what is thrown away.
class FakeTransport implements UsageTransport {
  final sent = <String>[];
  int discards = 0;

  /// Holds each send until it completes.
  Future<void>? gate;

  @override
  Future<void> send(String id, {required String day}) async {
    await gate;
    sent.add(id);
  }

  @override
  Future<void> discardQueued() async => discards++;
}

class Value<T> extends Notifier<T> {
  Value(this.initial);

  final T initial;

  @override
  T build() => initial;

  void set(T value) => state = value;
}

/// Stands in for an application's own answers.
final demo = NotifierProvider<Value<bool>, bool>(() => Value(false));
final answered = NotifierProvider<Value<UsageServer?>, UsageServer?>(
  () => Value((version: '1.7.4', family: null)),
);

/// Derived, as an application's is from its server's answer: such a provider
/// recomputes only for a listener that is awake.
final server = Provider<UsageServer?>((ref) => ref.watch(answered));

const texts = (
  promptBody: 'No plates.',
  screensExample: 'e.g., Garage',
  tapsExample: 'e.g., Add vehicle',
  writesExample: 'e.g., Add fuel record',
  sentServer: 'Version of the server',
  notSentNames: 'Vehicle names',
  notSentSecrets: 'API keys',
);

final bindings = UsageBindings(
  isDemo: demo,
  server: server,
  texts: (_) => texts,
  exampleIds: [
    UsageRouteTracker.idOf('/vehicle/:id'),
    UsageServerTracker.idOf('1.7.4'),
  ],
  decompose: (id) => (id: id.split('@').first, fields: const {}),
);

/// One application's worth of statistics, real but for its storage and network.
class Rig {
  final storage = FakeStorage();
  final transport = FakeTransport();
  late final reporter = UsageReporter(storage: storage, transport: transport);

  ProviderContainer container({bool available = true}) => ProviderContainer(
    overrides: [
      usageReporterProvider.overrideWithValue(reporter),
      usageAvailableProvider.overrideWithValue(available),
      // Without it a build that cannot send would fail here, were it read.
      if (available) usageBindingsProvider.overrideWithValue(bindings),
    ],
  );
}

final _theme = buildDashThemeData(
  Brightness.light,
  brand: const DashBrand(
    dark: DashAccent(fill: Color(0xFF5FE08A), ink: Color(0xFF5FE08A)),
    light: DashAccent(fill: Color(0xFF34C46E), ink: Color(0xFF15713B)),
    onAccent: Color(0xFF0A0C08),
  ),
);

Future<void> pumpApp(
  WidgetTester tester,
  ProviderContainer container,
  Widget home, {
  Locale locale = const Locale('en'),
}) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: _theme,
        locale: locale,
        localizationsDelegates: [
          UsageLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: UsageLocalizations.supportedLocales,
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The tap probe holds a semantics handle until the controller is disposed, and
/// a test may not end with one open.
Future<void> close(WidgetTester tester, ProviderContainer container) async {
  await tester.pumpWidget(const SizedBox.shrink());
  container.dispose();
}

/// A control tagged the way an application tags one.
Widget taggedButton(String id) => Scaffold(
  body: Center(
    child: TextButton(onPressed: () {}, child: const Text('press')).tagged(id),
  ),
);
