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
  String get serverLocationTitle => 'Position pour le Wi-Fi domestique';

  @override
  String get serverBackgroundTitle => 'Position en arrière-plan';

  @override
  String serverLocationMessage(String app, String features) {
    return '$app collecte des données de localisation pour permettre à $features d’utiliser l’adresse domestique de votre serveur, même lorsque l’application est fermée ou n’est pas utilisée.\n\nAndroid ne communique le nom de votre Wi-Fi qu’aux applications ayant la position précise. $app lit ce nom pour savoir que vous êtes chez vous. Il ne lit jamais où vous êtes. Le nom du réseau reste sur votre téléphone et n’est envoyé à personne.\n\nSans cette autorisation, l’application utilise uniquement votre adresse par défaut.';
  }

  @override
  String serverBackgroundMessage(String app, String features, String option) {
    return '$app collecte des données de localisation pour permettre à $features d’utiliser l’adresse domestique de votre serveur, même lorsque l’application est fermée ou n’est pas utilisée.\n\nPour voir le nom de votre Wi-Fi en arrière-plan, choisissez « $option » sur l’écran suivant. Votre position n’est jamais lue et le nom du réseau reste sur votre téléphone.\n\nSi vous ignorez cette étape, votre adresse locale n’est utilisée que lorsque l’application est ouverte.';
  }

  @override
  String get serverAllTheTime => 'Toujours autoriser';

  @override
  String get serverNotNow => 'Pas maintenant';

  @override
  String get serverAgree => 'J’accepte';
}
