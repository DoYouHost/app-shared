// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'server_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class ServerLocalizationsEs extends ServerLocalizations {
  ServerLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get serverNameLabel => 'Nombre';

  @override
  String get serverAddresses => 'Direcciones';

  @override
  String get serverAddress => 'Dirección del servidor';

  @override
  String get serverDefault => 'Predeterminada';

  @override
  String get serverLocal => 'Local';

  @override
  String get serverAddLocal => 'Añadir dirección local';

  @override
  String get serverAddLocalNote => 'Se usa en tu Wi-Fi de casa';

  @override
  String get serverInUse => 'en uso';

  @override
  String get serverReasonNotHome => 'No se usa la local: no es una red de casa';

  @override
  String get serverReasonNoAnswer => 'No se usa la local: no respondió';

  @override
  String get serverReasonNoNetworks =>
      'No se usa la local: añade una red de casa';

  @override
  String get serverReasonUnavailable =>
      'No se usa la local: no se puede leer el nombre de la Wi-Fi';

  @override
  String get serverNoLocation => 'Sin acceso a la ubicación';

  @override
  String get serverNoBackgroundLocation =>
      'Sin acceso a la ubicación en segundo plano';

  @override
  String get serverAllow => 'Permitir';

  @override
  String get serverLocationOff => 'La ubicación está desactivada';

  @override
  String get serverTurnOn => 'Activar';

  @override
  String get serverHomeNetworks => 'Redes Wi-Fi de casa';

  @override
  String get serverAddCurrentNetwork => 'Añadir la red actual';

  @override
  String get serverTypeNetwork => 'Escribir el nombre de una red';

  @override
  String serverRemoveNetwork(String name) {
    return 'Quitar la red $name';
  }

  @override
  String get serverNetworkName => 'Nombre de la red';

  @override
  String get serverNetworkTooLong => 'Demasiado largo: 32 bytes como máximo';

  @override
  String get serverNetworkDuplicate => 'Ya está en la lista';

  @override
  String get serverAdd => 'Añadir';

  @override
  String get serverSignOutRemove => 'Cerrar sesión y eliminar';

  @override
  String get serverRemoveTitle => '¿Cerrar sesión y eliminar este servidor?';

  @override
  String get serverRemoveMessage =>
      'Este teléfono olvidará las direcciones del servidor, sus redes de casa y tu inicio de sesión.';

  @override
  String get serverLocalTitle => 'Dirección local';

  @override
  String get serverDefaultTitle => 'Dirección predeterminada';

  @override
  String get serverUrlLabel => 'Dirección';

  @override
  String get serverUrlInvalid =>
      'Escribe la dirección completa, empezando por http:// o https://';

  @override
  String get serverProblemNoAnswer =>
      'El servidor no respondió. No se guardó nada.';

  @override
  String get serverProblemCertificate =>
      'No se aceptó el certificado. No se guardó nada.';

  @override
  String get serverProblemGateway =>
      'La puerta de enlace rechazó el acceso. No se guardó nada.';

  @override
  String get serverProblemNotServer =>
      'Esta dirección no responde como tu servidor. No se guardó nada.';

  @override
  String get serverSave => 'Guardar';

  @override
  String get serverSaveAnyway => 'Guardar de todos modos';

  @override
  String get serverRemoveLocal => 'Quitar la dirección local';

  @override
  String get serverServers => 'Servidores';

  @override
  String get serverAddServer => 'Añadir servidor';

  @override
  String get serverManage => 'Gestionar servidores';

  @override
  String get serverLocalInUse => 'Dirección local';

  @override
  String get serverDefaultInUse => 'Dirección predeterminada';

  @override
  String get serverSelectedLocal => 'Seleccionado · dirección local';

  @override
  String get serverSelectedDefault => 'Seleccionado · dirección predeterminada';

  @override
  String get serverSelected => 'Seleccionado';

  @override
  String get serverMuted => 'Notificaciones desactivadas';

  @override
  String get serverStepIntro =>
      'Opcional: una segunda dirección, usada solo en tu Wi-Fi de casa.';

  @override
  String get serverStepNeedsNetwork => 'Añade una red de casa para guardar.';

  @override
  String get serverSkip => 'Omitir';

  @override
  String get serverLocationTitle => 'Ubicación para la Wi-Fi de casa';

  @override
  String get serverBackgroundTitle => 'Ubicación en segundo plano';

  @override
  String serverLocationMessage(String app, String features) {
    return '$app recopila datos de ubicación para que $features puedan usar la dirección de casa de tu servidor, incluso cuando la app está cerrada o no se está usando.\n\nAndroid solo le dice a una app el nombre de tu Wi-Fi si tiene la ubicación precisa. $app lee ese nombre para saber que estás en casa. Nunca lee dónde estás. El nombre de la red se queda en tu teléfono y no se envía a nadie.\n\nSin este permiso, la app solo usa tu dirección predeterminada.';
  }

  @override
  String serverBackgroundMessage(String app, String features, String option) {
    return '$app recopila datos de ubicación para que $features puedan usar la dirección de casa de tu servidor, incluso cuando la app está cerrada o no se está usando.\n\nPara ver el nombre de tu Wi-Fi en segundo plano, elige «$option» en la siguiente pantalla. Tu posición nunca se lee y el nombre de la red se queda en tu teléfono.\n\nSi lo omites, tu dirección local solo se usa mientras la app está abierta.';
  }

  @override
  String get serverAllTheTime => 'Permitir todo el tiempo';

  @override
  String get serverNotNow => 'Ahora no';

  @override
  String get serverAgree => 'Acepto';
}
