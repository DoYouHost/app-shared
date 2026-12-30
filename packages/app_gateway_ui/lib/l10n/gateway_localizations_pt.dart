// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'gateway_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class GatewayLocalizationsPt extends GatewayLocalizations {
  GatewayLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get gatewayFormTitle => 'Credenciais fixas do gateway';

  @override
  String get gatewayFormKind => 'Tipo de gateway';

  @override
  String get gatewayFormOther => 'Outro';

  @override
  String get gatewayFormUserName => 'Nome de utilizador';

  @override
  String get gatewayFormPassword => 'Palavra-passe';

  @override
  String get gatewayFormAppPassword => 'Palavra-passe de aplicação';

  @override
  String get gatewayFormClientId => 'ID do cliente';

  @override
  String get gatewayFormClientSecret => 'Segredo do cliente';

  @override
  String get gatewayFormTokenId => 'ID do token de acesso';

  @override
  String get gatewayFormToken => 'Token de acesso';

  @override
  String get gatewayFormHeaderName => 'Nome do cabeçalho';

  @override
  String get gatewayFormHeaderValue => 'Valor';

  @override
  String get gatewayFormNoteAuthentik =>
      'A palavra-passe habitual não funciona. Crie uma palavra-passe de aplicação nas definições da sua conta Authentik.';

  @override
  String get gatewayFormNoteSecondFactor =>
      'Não funciona em contas com um segundo fator.';

  @override
  String get gatewayFormNoteOauth2Proxy =>
      'Apenas para utilizadores do ficheiro htpasswd do oauth2-proxy.';

  @override
  String get gatewayFormNoteCloudflare =>
      'Crie um token de serviço no Cloudflare Zero Trust.';

  @override
  String get gatewayFormNotePangolin =>
      'Crie uma ligação de partilha no Pangolin e use o respetivo token de acesso.';

  @override
  String get gatewayFormNoteOther =>
      'Ambos estão nas definições do seu gateway.';

  @override
  String get gatewayFormPasswordSignIn =>
      'Este gateway precisa do cabeçalho usado pelo início de sessão com palavra-passe. Mude primeiro para uma chave de API.';

  @override
  String get gatewayFormRefused => 'O gateway recusou estas credenciais.';

  @override
  String get gatewayFormNoAnswer =>
      'O servidor não respondeu. Nada foi guardado.';

  @override
  String get gatewayFormSave => 'Guardar e ligar';

  @override
  String get gatewayFormErrorName => 'Nome de cabeçalho inválido.';

  @override
  String get gatewayFormErrorReserved =>
      'A própria ligação precisa deste cabeçalho.';

  @override
  String get gatewayFormErrorValue =>
      'Contém um carácter que não pode ser enviado.';

  @override
  String get gatewayFormErrorColon =>
      'Um nome de utilizador não pode conter dois pontos.';
}

/// The translations for Portuguese, as used in Brazil (`pt_BR`).
class GatewayLocalizationsPtBr extends GatewayLocalizationsPt {
  GatewayLocalizationsPtBr() : super('pt_BR');

  @override
  String get gatewayFormTitle => 'Credenciais fixas do gateway';

  @override
  String get gatewayFormKind => 'Tipo de gateway';

  @override
  String get gatewayFormOther => 'Outro';

  @override
  String get gatewayFormUserName => 'Nome de usuário';

  @override
  String get gatewayFormPassword => 'Senha';

  @override
  String get gatewayFormAppPassword => 'Senha de app';

  @override
  String get gatewayFormClientId => 'ID do cliente';

  @override
  String get gatewayFormClientSecret => 'Segredo do cliente';

  @override
  String get gatewayFormTokenId => 'ID do token de acesso';

  @override
  String get gatewayFormToken => 'Token de acesso';

  @override
  String get gatewayFormHeaderName => 'Nome do cabeçalho';

  @override
  String get gatewayFormHeaderValue => 'Valor';

  @override
  String get gatewayFormNoteAuthentik =>
      'Sua senha normal não funciona. Crie uma senha de app nas configurações da sua conta Authentik.';

  @override
  String get gatewayFormNoteSecondFactor =>
      'Não funciona em contas com um segundo fator.';

  @override
  String get gatewayFormNoteOauth2Proxy =>
      'Somente para usuários do arquivo htpasswd do oauth2-proxy.';

  @override
  String get gatewayFormNoteCloudflare =>
      'Crie um token de serviço no Cloudflare Zero Trust.';

  @override
  String get gatewayFormNotePangolin =>
      'Crie um link de compartilhamento no Pangolin e use o token de acesso dele.';

  @override
  String get gatewayFormNoteOther =>
      'Os dois estão nas configurações do seu gateway.';

  @override
  String get gatewayFormPasswordSignIn =>
      'Este gateway precisa do cabeçalho usado pelo login com senha. Mude primeiro para uma chave de API.';

  @override
  String get gatewayFormRefused => 'O gateway recusou essas credenciais.';

  @override
  String get gatewayFormNoAnswer => 'O servidor não respondeu. Nada foi salvo.';

  @override
  String get gatewayFormSave => 'Salvar e conectar';

  @override
  String get gatewayFormErrorName => 'Nome de cabeçalho inválido.';

  @override
  String get gatewayFormErrorReserved =>
      'A própria conexão precisa deste cabeçalho.';

  @override
  String get gatewayFormErrorValue =>
      'Contém um caractere que não pode ser enviado.';

  @override
  String get gatewayFormErrorColon =>
      'Um nome de usuário não pode conter dois-pontos.';
}
