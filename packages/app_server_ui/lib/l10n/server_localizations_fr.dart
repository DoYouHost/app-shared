// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'server_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class ServerLocalizationsFr extends ServerLocalizations {
  ServerLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get serverNameLabel => 'Nom';

  @override
  String get serverAddresses => 'Adresses';

  @override
  String get serverAddress => 'Adresse du serveur';

  @override
  String get serverDefault => 'Par défaut';

  @override
  String get serverLocal => 'Locale';

  @override
  String get serverAddLocal => 'Ajouter une adresse locale';

  @override
  String get serverAddLocalNote => 'Utilisée sur votre Wi-Fi domestique';

  @override
  String get serverInUse => 'utilisée';

  @override
  String get serverReasonNotHome =>
      'Locale non utilisée : ce n’est pas un réseau domestique';

  @override
  String get serverReasonNoAnswer => 'Locale non utilisée : aucune réponse';

  @override
  String get serverReasonNoNetworks =>
      'Locale non utilisée : ajoutez un réseau domestique';

  @override
  String get serverReasonUnavailable =>
      'Locale non utilisée : nom du Wi-Fi illisible';

  @override
  String get serverNoLocation => 'Pas d’accès à la position';

  @override
  String get serverNoBackgroundLocation =>
      'Pas d’accès à la position en arrière-plan';

  @override
  String get serverAllow => 'Autoriser';

  @override
  String get serverLocationOff => 'La localisation est désactivée';

  @override
  String get serverTurnOn => 'Activer';

  @override
  String get serverHomeNetworks => 'Réseaux Wi-Fi domestiques';

  @override
  String get serverAddCurrentNetwork => 'Ajouter le réseau actuel';

  @override
  String get serverTypeNetwork => 'Saisir un nom de réseau';

  @override
  String serverRemoveNetwork(String name) {
    return 'Supprimer le réseau $name';
  }

  @override
  String get serverNetworkName => 'Nom du réseau';

  @override
  String get serverNetworkTooLong => 'Trop long : 32 octets au maximum';

  @override
  String get serverNetworkDuplicate => 'Déjà dans la liste';

  @override
  String get serverAdd => 'Ajouter';

  @override
  String get serverSignOutRemove => 'Se déconnecter et supprimer';

  @override
  String get serverRemoveTitle => 'Se déconnecter et supprimer ce serveur ?';

  @override
  String get serverRemoveMessage =>
      'Ce téléphone oublie les adresses du serveur, ses réseaux domestiques et votre connexion.';

  @override
  String get serverLocalTitle => 'Adresse locale';

  @override
  String get serverDefaultTitle => 'Adresse par défaut';

  @override
  String get serverUrlLabel => 'Adresse';

  @override
  String get serverUrlInvalid =>
      'Saisissez l’adresse complète, commençant par http:// ou https://';

  @override
  String get serverPlainHttpTitle => 'Connexion non chiffrée';

  @override
  String get serverPlainHttpBody =>
      'Quelqu’un sur le réseau peut voir vos identifiants.';

  @override
  String get serverProblemNoAnswer =>
      'Le serveur n’a pas répondu. Rien n’a été enregistré.';

  @override
  String get serverProblemCertificate =>
      'Le certificat n’a pas été accepté. Rien n’a été enregistré.';

  @override
  String get serverProblemGateway =>
      'La passerelle de connexion a refusé. Rien n’a été enregistré.';

  @override
  String get serverProblemNotServer =>
      'Cette adresse ne répond pas comme votre serveur. Rien n’a été enregistré.';

  @override
  String get serverSave => 'Enregistrer';

  @override
  String get serverSaveAnyway => 'Enregistrer quand même';

  @override
  String get serverRemoveLocal => 'Supprimer l’adresse locale';

  @override
  String get serverServers => 'Serveurs';

  @override
  String get serverAddServer => 'Ajouter un serveur';

  @override
  String get serverManage => 'Gérer les serveurs';

  @override
  String get serverLocalInUse => 'Adresse locale';

  @override
  String get serverDefaultInUse => 'Adresse par défaut';

  @override
  String get serverSelectedLocal => 'Sélectionné · adresse locale';

  @override
  String get serverSelectedDefault => 'Sélectionné · adresse par défaut';

  @override
  String get serverSelected => 'Sélectionné';

  @override
  String get serverMuted => 'Notifications désactivées';

  @override
  String get serverStepIntro =>
      'Facultatif : une seconde adresse, utilisée uniquement sur votre Wi-Fi domestique.';

  @override
  String get serverStepNeedsNetwork =>
      'Ajoutez un réseau domestique pour enregistrer.';

  @override
  String get serverSkip => 'Passer';

  @override
  String get serverLocationTitle => 'Reconnaître votre Wi-Fi domestique ?';

  @override
  String get serverBackgroundTitle => 'Même quand l’application est fermée ?';

  @override
  String serverLocationMessage(String app) {
    return 'Android ne laisse une application lire le nom du Wi-Fi qu’avec l’accès à la position. Grâce à ce nom, $app sait quand utiliser l’adresse domestique de votre serveur, même lorsque l’application est fermée ou n’est pas utilisée.\n\nCet accès ne sert ni à déterminer ni à envoyer votre position.';
  }

  @override
  String serverBackgroundMessage(String app, String features, String option) {
    return 'Sur l’écran suivant, choisissez « $option ».\n\nL’accès à la position en arrière-plan permet à $features d’utiliser l’adresse domestique lorsque l’application est fermée ou n’est pas utilisée. $app lit uniquement le nom du Wi-Fi. Cet accès ne sert ni à déterminer ni à envoyer votre position.';
  }

  @override
  String get serverAllTheTime => 'Toujours autoriser';

  @override
  String get serverNotNow => 'Pas maintenant';

  @override
  String get serverAgree => 'J’accepte';
}
