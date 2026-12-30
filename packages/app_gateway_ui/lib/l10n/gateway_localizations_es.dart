// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'gateway_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class GatewayLocalizationsEs extends GatewayLocalizations {
  GatewayLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get gatewayFormTitle => 'Credenciales fijas de la puerta de enlace';

  @override
  String get gatewayFormKind => 'Tipo de puerta de enlace';

  @override
  String get gatewayFormOther => 'Otra';

  @override
  String get gatewayFormUserName => 'Nombre de usuario';

  @override
  String get gatewayFormPassword => 'Contraseña';

  @override
  String get gatewayFormAppPassword => 'Contraseña de aplicación';

  @override
  String get gatewayFormClientId => 'ID de cliente';

  @override
  String get gatewayFormClientSecret => 'Secreto de cliente';

  @override
  String get gatewayFormTokenId => 'ID del token de acceso';

  @override
  String get gatewayFormToken => 'Token de acceso';

  @override
  String get gatewayFormHeaderName => 'Nombre de la cabecera';

  @override
  String get gatewayFormHeaderValue => 'Valor';

  @override
  String get gatewayFormNoteAuthentik =>
      'Tu contraseña habitual no funcionará. Crea una contraseña de aplicación en los ajustes de tu cuenta de Authentik.';

  @override
  String get gatewayFormNoteSecondFactor =>
      'No funciona con cuentas con segundo factor.';

  @override
  String get gatewayFormNoteOauth2Proxy =>
      'Solo para usuarios del archivo htpasswd de oauth2-proxy.';

  @override
  String get gatewayFormNoteCloudflare =>
      'Crea un token de servicio en Cloudflare Zero Trust.';

  @override
  String get gatewayFormNotePangolin =>
      'Crea un enlace para compartir en Pangolin y usa su token de acceso.';

  @override
  String get gatewayFormNoteOther =>
      'Encontrarás ambos en los ajustes de tu puerta de enlace.';

  @override
  String get gatewayFormPasswordSignIn =>
      'Esta puerta de enlace necesita la cabecera que usa tu inicio de sesión con contraseña. Cambia primero a una clave API.';

  @override
  String get gatewayFormRefused =>
      'La puerta de enlace rechazó estas credenciales.';

  @override
  String get gatewayFormNoAnswer =>
      'El servidor no respondió. No se guardó nada.';

  @override
  String get gatewayFormSave => 'Guardar y conectar';

  @override
  String get gatewayFormErrorName => 'No es un nombre de cabecera válido.';

  @override
  String get gatewayFormErrorReserved =>
      'La propia conexión necesita esta cabecera.';

  @override
  String get gatewayFormErrorValue =>
      'Contiene un carácter que no se puede enviar.';

  @override
  String get gatewayFormErrorColon =>
      'Un nombre de usuario no puede contener dos puntos.';
}
