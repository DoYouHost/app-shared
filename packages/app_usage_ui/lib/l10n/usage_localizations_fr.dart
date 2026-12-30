// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'usage_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class UsageLocalizationsFr extends UsageLocalizations {
  UsageLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get usageSectionTitle => 'Statistiques d’utilisation';

  @override
  String get usageSwitchTitle => 'Statistiques d’utilisation anonymes';

  @override
  String get usageDetailsTitle => 'Ce qui est envoyé';

  @override
  String get usageDetailsSubtitle => 'La liste et un exemple';

  @override
  String get usagePromptTitle => 'Aider à améliorer l’application ?';

  @override
  String get usagePromptDetails => 'Ce qui est envoyé exactement';

  @override
  String get usagePromptAllow => 'J’accepte';

  @override
  String get usagePromptDecline => 'Non, merci';

  @override
  String get usageSentHeader => 'Envoyé';

  @override
  String get usageSentScreens => 'Écrans ouverts';

  @override
  String get usageSentTaps => 'Boutons appuyés';

  @override
  String get usageSentWrites => 'Écritures acceptées par le serveur';

  @override
  String get usageSentSystem => 'Version de l’application et d’Android, langue';

  @override
  String get usageSentNote =>
      'Au plus une fois par jour, sans nombre ni heure d’usage.';

  @override
  String get usageExampleHeader => 'Exemple : une journée';

  @override
  String get usageNotSentHeader => 'Non envoyé';

  @override
  String get usageNotSentDevice => 'Modèle du téléphone';

  @override
  String get usageServerNote =>
      'Compté avec Aptabase, un logiciel libre, sur le serveur du développeur.';
}
