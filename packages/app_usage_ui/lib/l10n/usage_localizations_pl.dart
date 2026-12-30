// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'usage_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class UsageLocalizationsPl extends UsageLocalizations {
  UsageLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get usageSectionTitle => 'Statystyki użycia';

  @override
  String get usageSwitchTitle => 'Anonimowe statystyki użycia';

  @override
  String get usageDetailsTitle => 'Co jest wysyłane';

  @override
  String get usageDetailsSubtitle => 'Lista i przykład';

  @override
  String get usagePromptTitle => 'Pomóc rozwijać aplikację?';

  @override
  String get usagePromptDetails => 'Co dokładnie jest wysyłane';

  @override
  String get usagePromptAllow => 'Zgadzam się';

  @override
  String get usagePromptDecline => 'Nie, dziękuję';

  @override
  String get usageSentHeader => 'Wysyłamy';

  @override
  String get usageSentScreens => 'Otwarte ekrany';

  @override
  String get usageSentTaps => 'Naciśnięte przyciski';

  @override
  String get usageSentWrites => 'Zapisy przyjęte przez serwer';

  @override
  String get usageSentSystem => 'Wersja aplikacji i Androida, język';

  @override
  String get usageSentNote =>
      'Najwyżej raz dziennie, bez liczby i godziny użycia.';

  @override
  String get usageExampleHeader => 'Przykład: jeden dzień';

  @override
  String get usageNotSentHeader => 'Nie wysyłamy';

  @override
  String get usageNotSentDevice => 'Modelu telefonu';

  @override
  String get usageServerNote =>
      'Liczymy to w Aptabase, otwartym oprogramowaniu, na serwerze dewelopera.';
}
