import 'package:app_network/app_network.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _channel = MethodChannel('dev.doyouhost.app_network');

const _nothing = HomeWifiPermissionStatus(
  access: LocationAccess.none,
  locationOn: false,
  canAskAgain: false,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <String>[];

  void answers(Object? answer) =>
      messenger.setMockMethodCallHandler(_channel, (call) async {
        calls.add(call.method);
        return answer;
      });

  setUp(calls.clear);
  tearDown(() => messenger.setMockMethodCallHandler(_channel, null));

  for (final access in LocationAccess.values) {
    test('reads ${access.name}', () async {
      answers({'access': access.name, 'locationOn': true, 'canAskAgain': true});
      expect(
        await HomeWifiPermission.status(),
        HomeWifiPermissionStatus(
          access: access,
          locationOn: true,
          canAskAgain: true,
        ),
      );
    });
  }

  test('each step calls its own method', () async {
    answers(null);
    await HomeWifiPermission.status();
    await HomeWifiPermission.request();
    await HomeWifiPermission.requestBackground();
    await HomeWifiPermission.openAppSettings();
    await HomeWifiPermission.openLocationSettings();
    expect(calls, [
      'status',
      'request',
      'requestBackground',
      'openAppSettings',
      'openLocationSettings',
    ]);
  });

  test('a malformed answer grants nothing', () async {
    for (final answer in <Object?>[
      null,
      'always',
      {'access': 'everything', 'locationOn': 'yes', 'canAskAgain': 1},
    ]) {
      answers(answer);
      expect(await HomeWifiPermission.status(), _nothing, reason: '$answer');
      expect(await HomeWifiPermission.openAppSettings(), isFalse);
    }
  });

  test('without a plugin nothing is granted and nothing opens', () async {
    expect(await HomeWifiPermission.request(), _nothing);
    expect(await HomeWifiPermission.openLocationSettings(), isFalse);
  });

  test('a settings screen that opened says so', () async {
    answers(true);
    expect(await HomeWifiPermission.openAppSettings(), isTrue);
    expect(await HomeWifiPermission.openLocationSettings(), isTrue);
  });
}
