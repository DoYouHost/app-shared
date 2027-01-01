import 'package:app_network/app_network.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _channel = MethodChannel('dev.doyouhost.app_network');
const _events = EventChannel('dev.doyouhost.app_network/changes');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void answers(Future<Object?> Function(MethodCall) handler) =>
      messenger.setMockMethodCallHandler(_channel, handler);

  tearDown(() {
    messenger.setMockMethodCallHandler(_channel, null);
    messenger.setMockStreamHandler(_events, null);
  });

  group('read', () {
    test('returns the name', () async {
      answers((call) async {
        expect(call.method, 'readWifi');
        return {'ssid': 'Home'};
      });
      expect(await WifiNetwork.read(), const WifiSsid('Home'));
    });

    for (final reason in WifiSsidMissing.values) {
      test('returns ${reason.name}', () async {
        answers((_) async => {'reason': reason.name});
        expect(await WifiNetwork.read(), WifiNoSsid(reason));
      });
    }

    for (final (name, answer) in <(String, Object?)>[
      ('null', null),
      ('a string', 'Home'),
      ('an empty map', <String, Object?>{}),
      ('an empty name', {'ssid': ''}),
      ('a numeric name', {'ssid': 7}),
      ('an unknown reason', {'reason': 'sunspots'}),
    ]) {
      test('$name is unavailable', () async {
        answers((_) async => answer);
        expect(
          await WifiNetwork.read(),
          const WifiNoSsid(WifiSsidMissing.unavailable),
        );
      });
    }

    test('a platform error or no plugin is unavailable', () async {
      const unavailable = WifiNoSsid(WifiSsidMissing.unavailable);
      answers((_) async => throw PlatformException(code: 'x'));
      expect(await WifiNetwork.read(), unavailable);
      messenger.setMockMethodCallHandler(_channel, null);
      expect(await WifiNetwork.read(), unavailable);
    });

    test('toString hides the name', () {
      expect(const WifiSsid('Secret').toString(), isNot(contains('Secret')));
    });
  });

  group('changes', () {
    var listens = 0;
    var cancels = 0;
    MockStreamHandlerEventSink? sink;

    setUp(() {
      listens = cancels = 0;
      messenger.setMockStreamHandler(
        _events,
        MockStreamHandler.inline(
          onListen: (_, events) {
            listens++;
            sink = events;
          },
          onCancel: (_) => cancels++,
        ),
      );
    });

    test('watches the platform only while someone listens', () async {
      expect(listens, 0);
      var first = 0;
      var second = 0;
      final a = WifiNetwork.changes.listen((_) => first++);
      final b = WifiNetwork.changes.listen((_) => second++);
      await pumpEventQueue();
      expect(listens, 1);

      sink!.success(null);
      await pumpEventQueue();
      expect((first, second), (1, 1));

      await a.cancel();
      await pumpEventQueue();
      expect(cancels, 0);
      sink!.success(null);
      await pumpEventQueue();
      expect((first, second), (1, 2));

      await b.cancel();
      await pumpEventQueue();
      expect(cancels, 1);
    });

    test('can be listened to again after the last cancel', () async {
      await WifiNetwork.changes.listen((_) {}).cancel();
      var events = 0;
      final subscription = WifiNetwork.changes.listen((_) => events++);
      await pumpEventQueue();
      sink!.success(null);
      await pumpEventQueue();
      expect((listens, events), (2, 1));
      await subscription.cancel();
    });

    test('is empty on another platform', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      expect(await WifiNetwork.changes.isEmpty, isTrue);
      expect(listens, 0);
    });
  });
}
