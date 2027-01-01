// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'server_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class ServerLocalizationsPt extends ServerLocalizations {
  ServerLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get serverNameLabel => 'Nome';

  @override
  String get serverAddresses => 'Endereços';

  @override
  String get serverAddress => 'Endereço do servidor';

  @override
  String get serverDefault => 'Predefinido';

  @override
  String get serverLocal => 'Local';

  @override
  String get serverAddLocal => 'Adicionar endereço local';

  @override
  String get serverAddLocalNote => 'Usado no Wi-Fi de casa';

  @override
  String get serverInUse => 'em uso';

  @override
  String get serverReasonNotHome => 'Local não usado: não é uma rede de casa';

  @override
  String get serverReasonNoAnswer => 'Local não usado: não respondeu';

  @override
  String get serverReasonNoNetworks =>
      'Local não usado: adicione uma rede de casa';

  @override
  String get serverReasonUnavailable =>
      'Local não usado: não é possível ler o nome do Wi-Fi';

  @override
  String get serverNoLocation => 'Sem acesso à localização';

  @override
  String get serverNoBackgroundLocation =>
      'Sem acesso à localização em segundo plano';

  @override
  String get serverAllow => 'Permitir';

  @override
  String get serverLocationOff => 'A localização está desativada';

  @override
  String get serverTurnOn => 'Ativar';

  @override
  String get serverHomeNetworks => 'Redes Wi-Fi de casa';

  @override
  String get serverAddCurrentNetwork => 'Adicionar rede atual';

  @override
  String get serverTypeNetwork => 'Escrever o nome da rede';

  @override
  String serverRemoveNetwork(String name) {
    return 'Remover a rede $name';
  }

  @override
  String get serverNetworkName => 'Nome da rede';

  @override
  String get serverNetworkTooLong => 'Demasiado longo: 32 bytes no máximo';

  @override
  String get serverNetworkDuplicate => 'Já está na lista';

  @override
  String get serverAdd => 'Adicionar';

  @override
  String get serverSignOutRemove => 'Terminar sessão e remover';

  @override
  String get serverRemoveTitle => 'Terminar sessão e remover este servidor?';

  @override
  String get serverRemoveMessage =>
      'Este telemóvel esquece os endereços do servidor, as redes de casa e o seu início de sessão.';

  @override
  String get serverLocalTitle => 'Endereço local';

  @override
  String get serverDefaultTitle => 'Endereço predefinido';

  @override
  String get serverUrlLabel => 'Endereço';

  @override
  String get serverUrlInvalid =>
      'Introduza o endereço completo, começando por http:// ou https://';

  @override
  String get serverProblemNoAnswer =>
      'O servidor não respondeu. Nada foi guardado.';

  @override
  String get serverProblemCertificate =>
      'O certificado não foi aceite. Nada foi guardado.';

  @override
  String get serverProblemGateway =>
      'O gateway de início de sessão recusou. Nada foi guardado.';

  @override
  String get serverProblemNotServer =>
      'Este endereço não responde como o seu servidor. Nada foi guardado.';

  @override
  String get serverSave => 'Guardar';

  @override
  String get serverSaveAnyway => 'Guardar mesmo assim';

  @override
  String get serverRemoveLocal => 'Remover endereço local';

  @override
  String get serverServers => 'Servidores';

  @override
  String get serverAddServer => 'Adicionar servidor';

  @override
  String get serverManage => 'Gerir servidores';

  @override
  String get serverLocalInUse => 'Endereço local';

  @override
  String get serverDefaultInUse => 'Endereço predefinido';

  @override
  String get serverSelectedLocal => 'Selecionado · endereço local';

  @override
  String get serverSelectedDefault => 'Selecionado · endereço predefinido';

  @override
  String get serverSelected => 'Selecionado';

  @override
  String get serverMuted => 'Notificações desativadas';

  @override
  String get serverStepIntro =>
      'Opcional: um segundo endereço, usado apenas no Wi-Fi de casa.';

  @override
  String get serverStepNeedsNetwork =>
      'Adicione uma rede de casa para guardar.';

  @override
  String get serverSkip => 'Ignorar';

  @override
  String get serverLocationTitle => 'Localização para o Wi-Fi de casa';

  @override
  String get serverBackgroundTitle => 'Localização em segundo plano';

  @override
  String serverLocationMessage(String app, String features) {
    return '$app recolhe dados de localização para que $features possam usar o endereço de casa do seu servidor, mesmo quando a app está fechada ou não está a ser utilizada.\n\nO Android só indica o nome do seu Wi-Fi a uma app com localização exata. $app lê esse nome para saber que está em casa. Nunca lê onde está. O nome da rede fica no seu telemóvel e não é enviado a ninguém.\n\nSem esta autorização, a app usa apenas o endereço predefinido.';
  }

  @override
  String serverBackgroundMessage(String app, String features, String option) {
    return '$app recolhe dados de localização para que $features possam usar o endereço de casa do seu servidor, mesmo quando a app está fechada ou não está a ser utilizada.\n\nPara ver o nome do Wi-Fi em segundo plano, escolha «$option» no ecrã seguinte. A sua posição nunca é lida e o nome da rede fica no telemóvel.\n\nSe ignorar este passo, o endereço local só é usado com a app aberta.';
  }

  @override
  String get serverAllTheTime => 'Permitir sempre';

  @override
  String get serverNotNow => 'Agora não';

  @override
  String get serverAgree => 'Aceito';
}

/// The translations for Portuguese, as used in Brazil (`pt_BR`).
class ServerLocalizationsPtBr extends ServerLocalizationsPt {
  ServerLocalizationsPtBr() : super('pt_BR');

  @override
  String get serverNameLabel => 'Nome';

  @override
  String get serverAddresses => 'Endereços';

  @override
  String get serverAddress => 'Endereço do servidor';

  @override
  String get serverDefault => 'Padrão';

  @override
  String get serverLocal => 'Local';

  @override
  String get serverAddLocal => 'Adicionar endereço local';

  @override
  String get serverAddLocalNote => 'Usado no Wi-Fi de casa';

  @override
  String get serverInUse => 'em uso';

  @override
  String get serverReasonNotHome =>
      'Local não usado: esta não é uma rede de casa';

  @override
  String get serverReasonNoAnswer => 'Local não usado: não respondeu';

  @override
  String get serverReasonNoNetworks =>
      'Local não usado: adicione uma rede de casa';

  @override
  String get serverReasonUnavailable =>
      'Local não usado: não é possível ler o nome do Wi-Fi';

  @override
  String get serverNoLocation => 'Sem acesso à localização';

  @override
  String get serverNoBackgroundLocation =>
      'Sem acesso à localização em segundo plano';

  @override
  String get serverAllow => 'Permitir';

  @override
  String get serverLocationOff => 'A localização está desativada';

  @override
  String get serverTurnOn => 'Ativar';

  @override
  String get serverHomeNetworks => 'Redes Wi-Fi de casa';

  @override
  String get serverAddCurrentNetwork => 'Adicionar rede atual';

  @override
  String get serverTypeNetwork => 'Digitar o nome da rede';

  @override
  String serverRemoveNetwork(String name) {
    return 'Remover a rede $name';
  }

  @override
  String get serverNetworkName => 'Nome da rede';

  @override
  String get serverNetworkTooLong => 'Longo demais: no máximo 32 bytes';

  @override
  String get serverNetworkDuplicate => 'Já está na lista';

  @override
  String get serverAdd => 'Adicionar';

  @override
  String get serverSignOutRemove => 'Sair e remover';

  @override
  String get serverRemoveTitle => 'Sair e remover este servidor?';

  @override
  String get serverRemoveMessage =>
      'Este celular esquece os endereços do servidor, as redes de casa e o seu login.';

  @override
  String get serverLocalTitle => 'Endereço local';

  @override
  String get serverDefaultTitle => 'Endereço padrão';

  @override
  String get serverUrlLabel => 'Endereço';

  @override
  String get serverUrlInvalid =>
      'Digite o endereço completo, começando com http:// ou https://';

  @override
  String get serverProblemNoAnswer =>
      'O servidor não respondeu. Nada foi salvo.';

  @override
  String get serverProblemCertificate =>
      'O certificado não foi aceito. Nada foi salvo.';

  @override
  String get serverProblemGateway =>
      'O gateway de login recusou. Nada foi salvo.';

  @override
  String get serverProblemNotServer =>
      'Este endereço não responde como o seu servidor. Nada foi salvo.';

  @override
  String get serverSave => 'Salvar';

  @override
  String get serverSaveAnyway => 'Salvar mesmo assim';

  @override
  String get serverRemoveLocal => 'Remover endereço local';

  @override
  String get serverServers => 'Servidores';

  @override
  String get serverAddServer => 'Adicionar servidor';

  @override
  String get serverManage => 'Gerenciar servidores';

  @override
  String get serverLocalInUse => 'Endereço local';

  @override
  String get serverDefaultInUse => 'Endereço padrão';

  @override
  String get serverSelectedLocal => 'Selecionado · endereço local';

  @override
  String get serverSelectedDefault => 'Selecionado · endereço padrão';

  @override
  String get serverSelected => 'Selecionado';

  @override
  String get serverMuted => 'Notificações desativadas';

  @override
  String get serverStepIntro =>
      'Opcional: um segundo endereço, usado apenas no Wi-Fi de casa.';

  @override
  String get serverStepNeedsNetwork => 'Adicione uma rede de casa para salvar.';

  @override
  String get serverSkip => 'Pular';

  @override
  String get serverLocationTitle => 'Localização para o Wi-Fi de casa';

  @override
  String get serverBackgroundTitle => 'Localização em segundo plano';

  @override
  String serverLocationMessage(String app, String features) {
    return '$app coleta dados de localização para que $features possam usar o endereço de casa do seu servidor, mesmo quando o app está fechado ou não está em uso.\n\nO Android só informa o nome do seu Wi-Fi a um app com localização precisa. $app lê esse nome para saber que você está em casa. Ele nunca lê onde você está. O nome da rede fica no seu celular e não é enviado a ninguém.\n\nSem essa permissão, o app usa apenas o endereço padrão.';
  }

  @override
  String serverBackgroundMessage(String app, String features, String option) {
    return '$app coleta dados de localização para que $features possam usar o endereço de casa do seu servidor, mesmo quando o app está fechado ou não está em uso.\n\nPara ver o nome do Wi-Fi em segundo plano, escolha “$option” na próxima tela. Sua posição nunca é lida e o nome da rede fica no seu celular.\n\nSe você pular esta etapa, o endereço local só é usado com o app aberto.';
  }

  @override
  String get serverAllTheTime => 'Permitir o tempo todo';

  @override
  String get serverNotNow => 'Agora não';

  @override
  String get serverAgree => 'Concordo';
}
