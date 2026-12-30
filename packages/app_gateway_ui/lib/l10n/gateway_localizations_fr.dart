// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'gateway_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class GatewayLocalizationsFr extends GatewayLocalizations {
  GatewayLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get gatewayFormTitle => 'Identifiants fixes de la passerelle';

  @override
  String get gatewayFormKind => 'Type de passerelle';

  @override
  String get gatewayFormOther => 'Autre';

  @override
  String get gatewayFormUserName => 'Nom d’utilisateur';

  @override
  String get gatewayFormPassword => 'Mot de passe';

  @override
  String get gatewayFormAppPassword => 'Mot de passe d’application';

  @override
  String get gatewayFormClientId => 'Identifiant client';

  @override
  String get gatewayFormClientSecret => 'Secret client';

  @override
  String get gatewayFormTokenId => 'Identifiant du jeton d’accès';

  @override
  String get gatewayFormToken => 'Jeton d’accès';

  @override
  String get gatewayFormHeaderName => 'Nom de l’en-tête';

  @override
  String get gatewayFormHeaderValue => 'Valeur';

  @override
  String get gatewayFormNoteAuthentik =>
      'Votre mot de passe habituel ne fonctionnera pas. Créez un mot de passe d’application dans les paramètres de votre compte Authentik.';

  @override
  String get gatewayFormNoteSecondFactor =>
      'Ne fonctionne pas avec un compte à second facteur.';

  @override
  String get gatewayFormNoteOauth2Proxy =>
      'Réservé aux utilisateurs du fichier htpasswd d’oauth2-proxy.';

  @override
  String get gatewayFormNoteCloudflare =>
      'Créez un jeton de service dans Cloudflare Zero Trust.';

  @override
  String get gatewayFormNotePangolin =>
      'Créez un lien de partage dans Pangolin et utilisez son jeton d’accès.';

  @override
  String get gatewayFormNoteOther =>
      'Les deux se trouvent dans les paramètres de votre passerelle.';

  @override
  String get gatewayFormPasswordSignIn =>
      'Cette passerelle a besoin de l’en-tête utilisé par votre connexion par mot de passe. Passez d’abord à une clé API.';

  @override
  String get gatewayFormRefused => 'La passerelle a refusé ces identifiants.';

  @override
  String get gatewayFormNoAnswer =>
      'Le serveur n’a pas répondu. Rien n’a été enregistré.';

  @override
  String get gatewayFormSave => 'Enregistrer et connecter';

  @override
  String get gatewayFormErrorName => 'Nom d’en-tête non valide.';

  @override
  String get gatewayFormErrorReserved =>
      'La connexion a elle-même besoin de cet en-tête.';

  @override
  String get gatewayFormErrorValue =>
      'Contient un caractère impossible à envoyer.';

  @override
  String get gatewayFormErrorColon =>
      'Un nom d’utilisateur ne peut pas contenir de deux-points.';
}
