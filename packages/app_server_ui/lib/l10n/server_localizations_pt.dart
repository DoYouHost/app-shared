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
  String get serverPlainHttpTitle => 'Ligação não encriptada';

  @override
  String get serverPlainHttpBody =>
      'Alguém na rede pode ver o seu início de sessão.';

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
  String get serverLocationTitle => 'Reconhecer o Wi-Fi de casa?';

  @override
  String get serverBackgroundTitle => 'Também com a app fechada?';

  @override
  String serverLocationMessage(String app) {
    return 'O Android só deixa uma app ler o nome do Wi-Fi com acesso à localização. Com esse nome, $app sabe quando usar o endereço de casa do seu servidor, mesmo quando a app está fechada ou não está a ser utilizada.\n\nEste acesso não serve para determinar nem enviar a sua localização.';
  }

  @override
  String serverBackgroundMessage(String app, String features, String option) {
    return 'No ecrã seguinte, escolha «$option».\n\nCom o acesso à localização em segundo plano, $features podem usar o endereço de casa quando a app está fechada ou não está a ser utilizada. $app lê apenas o nome do Wi-Fi. Este acesso não serve para determinar nem enviar a sua localização.';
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
  String get serverPlainHttpTitle => 'Conexão sem criptografia';

  @override
  String get serverPlainHttpBody => 'Alguém na rede pode ver seu login.';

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
  String get serverLocationTitle => 'Reconhecer o Wi-Fi de casa?';

  @override
  String get serverBackgroundTitle => 'Também com o app fechado?';

  @override
  String serverLocationMessage(String app) {
    return 'O Android só permite que um app leia o nome do Wi-Fi com acesso à localização. Com esse nome, $app sabe quando usar o endereço de casa do seu servidor, mesmo quando o app está fechado ou não está em uso.\n\nEsse acesso não serve para descobrir nem enviar sua localização.';
  }

  @override
  String serverBackgroundMessage(String app, String features, String option) {
    return 'Na próxima tela, escolha “$option”.\n\nCom o acesso à localização em segundo plano, $features podem usar o endereço de casa quando o app está fechado ou não está em uso. $app lê apenas o nome do Wi-Fi. Esse acesso não serve para descobrir nem enviar sua localização.';
  }

  @override
  String get serverAllTheTime => 'Permitir o tempo todo';

  @override
  String get serverNotNow => 'Agora não';

  @override
  String get serverAgree => 'Concordo';
}
