import 'package:app_usage/app_usage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('discardQueued removes queued events and nothing else', () async {
    SharedPreferences.setMockInitialValues({
      'aptabase_1_screen:/queue': '{}',
      'aptabase_2_screen:/stats': '{}',
      'unrelated': 'keep',
    });
    final transport = AptabaseTransport(
      appKey: 'A-SH-0000000000',
      host: 'https://analytics.invalid',
    );

    await transport.discardQueued();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'unrelated'});
  });

  test('the SDK is asked to tick every 15 minutes, not its 30 s default', () {
    final transport = AptabaseTransport(
      appKey: 'A-SH-0000000000',
      host: 'https://analytics.invalid',
    );
    expect(transport.initOptions.tickDuration, const Duration(minutes: 15));
    expect(transport.initOptions.host, 'https://analytics.invalid');
  });
}
