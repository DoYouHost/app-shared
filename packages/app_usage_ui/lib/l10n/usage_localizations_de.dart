// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'usage_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class UsageLocalizationsDe extends UsageLocalizations {
  UsageLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get usageSectionTitle => 'Nutzungsstatistik';

  @override
  String get usageSwitchTitle => 'Anonyme Nutzungsstatistik';

  @override
  String get usageDetailsTitle => 'Was gesendet wird';

  @override
  String get usageDetailsSubtitle => 'Die Liste und ein Beispiel';

  @override
  String get usagePromptTitle => 'Die App verbessern helfen?';

  @override
  String get usagePromptDetails => 'Was genau gesendet wird';

  @override
  String get usagePromptAllow => 'Ich stimme zu';

  @override
  String get usagePromptDecline => 'Nein, danke';

  @override
  String get usageSentHeader => 'Gesendet';

  @override
  String get usageSentScreens => 'Geöffnete Bildschirme';

  @override
  String get usageSentTaps => 'Gedrückte Schaltflächen';

  @override
  String get usageSentWrites => 'Vom Server akzeptierte Änderungen';

  @override
  String get usageSentSystem => 'App- und Android-Version, Sprache';

  @override
  String get usageSentNote =>
      'Höchstens einmal täglich, ohne Anzahl und Nutzungszeit.';

  @override
  String get usageExampleHeader => 'Beispiel: ein Tag';

  @override
  String get usageNotSentHeader => 'Nicht gesendet';

  @override
  String get usageNotSentDevice => 'Telefonmodell';

  @override
  String get usageServerNote =>
      'Gezählt mit Aptabase, Open-Source-Software, auf dem eigenen Server des Entwicklers.';
}
