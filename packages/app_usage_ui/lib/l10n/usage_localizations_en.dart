// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'usage_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class UsageLocalizationsEn extends UsageLocalizations {
  UsageLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get usageSectionTitle => 'Usage statistics';

  @override
  String get usageSwitchTitle => 'Anonymous usage statistics';

  @override
  String get usageDetailsTitle => 'What is sent';

  @override
  String get usageDetailsSubtitle => 'The list and an example';

  @override
  String get usagePromptTitle => 'Help improve the app?';

  @override
  String get usagePromptDetails => 'What exactly is sent';

  @override
  String get usagePromptAllow => 'I agree';

  @override
  String get usagePromptDecline => 'No, thanks';

  @override
  String get usageSentHeader => 'Sent';

  @override
  String get usageSentScreens => 'Opened screens';

  @override
  String get usageSentTaps => 'Pressed buttons';

  @override
  String get usageSentWrites => 'Writes the server accepted';

  @override
  String get usageSentSystem => 'App and Android version, language';

  @override
  String get usageSentNote =>
      'Once a day at most, with no count or time of use.';

  @override
  String get usageExampleHeader => 'Example: one day';

  @override
  String get usageNotSentHeader => 'Not sent';

  @override
  String get usageNotSentDevice => 'Phone model';

  @override
  String get usageServerNote =>
      'Counted with Aptabase, open-source software, on the developer\'s own server.';
}
