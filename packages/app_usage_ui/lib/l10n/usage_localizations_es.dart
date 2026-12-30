// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'usage_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class UsageLocalizationsEs extends UsageLocalizations {
  UsageLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get usageSectionTitle => 'Estadísticas de uso';

  @override
  String get usageSwitchTitle => 'Estadísticas de uso anónimas';

  @override
  String get usageDetailsTitle => 'Qué se envía';

  @override
  String get usageDetailsSubtitle => 'La lista y un ejemplo';

  @override
  String get usagePromptTitle => '¿Ayudar a mejorar la app?';

  @override
  String get usagePromptDetails => 'Qué se envía exactamente';

  @override
  String get usagePromptAllow => 'Acepto';

  @override
  String get usagePromptDecline => 'No, gracias';

  @override
  String get usageSentHeader => 'Se envía';

  @override
  String get usageSentScreens => 'Pantallas abiertas';

  @override
  String get usageSentTaps => 'Botones pulsados';

  @override
  String get usageSentWrites => 'Cambios aceptados por el servidor';

  @override
  String get usageSentSystem => 'Versión de la app y de Android, idioma';

  @override
  String get usageSentNote =>
      'Como máximo una vez al día, sin recuento ni hora de uso.';

  @override
  String get usageExampleHeader => 'Ejemplo: un día';

  @override
  String get usageNotSentHeader => 'No se envía';

  @override
  String get usageNotSentDevice => 'Modelo del teléfono';

  @override
  String get usageServerNote =>
      'Se cuenta con Aptabase, software de código abierto, en el servidor propio del desarrollador.';
}
