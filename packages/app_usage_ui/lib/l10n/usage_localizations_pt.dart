// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'usage_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class UsageLocalizationsPt extends UsageLocalizations {
  UsageLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get usageSectionTitle => 'Estatísticas de utilização';

  @override
  String get usageSwitchTitle => 'Estatísticas de utilização anónimas';

  @override
  String get usageDetailsTitle => 'O que é enviado';

  @override
  String get usageDetailsSubtitle => 'A lista e um exemplo';

  @override
  String get usagePromptTitle => 'Ajudar a melhorar a aplicação?';

  @override
  String get usagePromptDetails => 'O que é enviado exatamente';

  @override
  String get usagePromptAllow => 'Aceito';

  @override
  String get usagePromptDecline => 'Não, obrigado';

  @override
  String get usageSentHeader => 'Enviado';

  @override
  String get usageSentScreens => 'Ecrãs abertos';

  @override
  String get usageSentTaps => 'Botões premidos';

  @override
  String get usageSentWrites => 'Gravações aceites pelo servidor';

  @override
  String get usageSentSystem => 'Versão da aplicação e do Android, idioma';

  @override
  String get usageSentNote =>
      'No máximo uma vez por dia, sem contagem nem hora de uso.';

  @override
  String get usageExampleHeader => 'Exemplo: um dia';

  @override
  String get usageNotSentHeader => 'Não enviado';

  @override
  String get usageNotSentDevice => 'Modelo do telemóvel';

  @override
  String get usageServerNote =>
      'Contado com o Aptabase, software de código aberto, no servidor do próprio programador.';
}

/// The translations for Portuguese, as used in Brazil (`pt_BR`).
class UsageLocalizationsPtBr extends UsageLocalizationsPt {
  UsageLocalizationsPtBr() : super('pt_BR');

  @override
  String get usageSectionTitle => 'Estatísticas de uso';

  @override
  String get usageSwitchTitle => 'Estatísticas de uso anônimas';

  @override
  String get usageDetailsTitle => 'O que é enviado';

  @override
  String get usageDetailsSubtitle => 'A lista e um exemplo';

  @override
  String get usagePromptTitle => 'Ajudar a melhorar o app?';

  @override
  String get usagePromptDetails => 'O que exatamente é enviado';

  @override
  String get usagePromptAllow => 'Concordo';

  @override
  String get usagePromptDecline => 'Não, obrigado';

  @override
  String get usageSentHeader => 'Enviado';

  @override
  String get usageSentScreens => 'Telas abertas';

  @override
  String get usageSentTaps => 'Botões pressionados';

  @override
  String get usageSentWrites => 'Gravações aceitas pelo servidor';

  @override
  String get usageSentSystem => 'Versão do app e do Android, idioma';

  @override
  String get usageSentNote =>
      'No máximo uma vez por dia, sem contagem nem horário de uso.';

  @override
  String get usageExampleHeader => 'Exemplo: um dia';

  @override
  String get usageNotSentHeader => 'Não enviado';

  @override
  String get usageNotSentDevice => 'Modelo do celular';

  @override
  String get usageServerNote =>
      'Contado com o Aptabase, software de código aberto, no servidor do próprio desenvolvedor.';
}
