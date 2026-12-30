import 'package:app_usage/app_usage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

/// The tests build without `USAGE_APP_KEY` and `USAGE_HOST`, as a fork would.
void main() {
  test('a build with nowhere to send reads no stored consent', () async {
    expect(UsageConfig.isConfigured, isFalse);
    final storage = FakeStorage()..value = '{"consent":"granted","days":{}}';

    final reporter = await UsageStats.open(storage);

    expect(reporter.consent, UsageConsent.unknown);
    expect(UsageStats.reporter, isNull);
  });

  test('an inert reporter takes everything and keeps nothing', () async {
    final reporter = UsageStats.inert();

    reporter.use('screen:/');
    await reporter.flush();

    expect(reporter.consent, UsageConsent.unknown);
  });
}
