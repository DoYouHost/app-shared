// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'usage_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Czech (`cs`).
class UsageLocalizationsCs extends UsageLocalizations {
  UsageLocalizationsCs([String locale = 'cs']) : super(locale);

  @override
  String get usageSectionTitle => 'Statistiky používání';

  @override
  String get usageSwitchTitle => 'Anonymní statistiky používání';

  @override
  String get usageDetailsTitle => 'Co se odesílá';

  @override
  String get usageDetailsSubtitle => 'Seznam a příklad';

  @override
  String get usagePromptTitle => 'Pomoci zlepšit aplikaci?';

  @override
  String get usagePromptDetails => 'Co přesně se odesílá';

  @override
  String get usagePromptAllow => 'Souhlasím';

  @override
  String get usagePromptDecline => 'Ne, děkuji';

  @override
  String get usageSentHeader => 'Odesílá se';

  @override
  String get usageSentScreens => 'Otevřené obrazovky';

  @override
  String get usageSentTaps => 'Stisknutá tlačítka';

  @override
  String get usageSentWrites => 'Zápisy přijaté serverem';

  @override
  String get usageSentSystem => 'Verze aplikace a Androidu, jazyk';

  @override
  String get usageSentNote =>
      'Nejvýše jednou denně, bez počtu použití a časových údajů.';

  @override
  String get usageExampleHeader => 'Příklad: jeden den';

  @override
  String get usageNotSentHeader => 'Neodesílá se';

  @override
  String get usageNotSentDevice => 'Model telefonu';

  @override
  String get usageServerNote =>
      'Počítáno pomocí otevřeného softwaru Aptabase na vlastním serveru vývojáře.';
}
