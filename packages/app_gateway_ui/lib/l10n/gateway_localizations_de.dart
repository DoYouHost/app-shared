// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'gateway_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class GatewayLocalizationsDe extends GatewayLocalizations {
  GatewayLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get gatewayFormTitle => 'Feste Gateway-Zugangsdaten';

  @override
  String get gatewayFormKind => 'Art des Gateways';

  @override
  String get gatewayFormOther => 'Anderes';

  @override
  String get gatewayFormUserName => 'Benutzername';

  @override
  String get gatewayFormPassword => 'Passwort';

  @override
  String get gatewayFormAppPassword => 'App-Passwort';

  @override
  String get gatewayFormClientId => 'Client-ID';

  @override
  String get gatewayFormClientSecret => 'Client-Secret';

  @override
  String get gatewayFormTokenId => 'Access-Token-ID';

  @override
  String get gatewayFormToken => 'Access-Token';

  @override
  String get gatewayFormHeaderName => 'Header-Name';

  @override
  String get gatewayFormHeaderValue => 'Wert';

  @override
  String get gatewayFormNoteAuthentik =>
      'Dein normales Passwort funktioniert nicht. Erstelle in deinen Authentik-Kontoeinstellungen ein App-Passwort.';

  @override
  String get gatewayFormNoteSecondFactor =>
      'Funktioniert nicht bei Konten mit zweitem Faktor.';

  @override
  String get gatewayFormNoteOauth2Proxy =>
      'Nur für Benutzer in der htpasswd-Datei von oauth2-proxy.';

  @override
  String get gatewayFormNoteCloudflare =>
      'Erstelle in Cloudflare Zero Trust ein Service-Token.';

  @override
  String get gatewayFormNotePangolin =>
      'Erstelle in Pangolin einen Freigabelink und verwende dessen Access-Token.';

  @override
  String get gatewayFormNoteOther =>
      'Beides findest du in den Einstellungen deines Gateways.';

  @override
  String get gatewayFormPasswordSignIn =>
      'Dieses Gateway braucht den Header, den deine Passwort-Anmeldung nutzt. Wechsle zuerst zu einem API-Schlüssel.';

  @override
  String get gatewayFormRefused =>
      'Das Gateway hat diese Zugangsdaten abgelehnt.';

  @override
  String get gatewayFormNoAnswer =>
      'Der Server hat nicht geantwortet. Nichts wurde gespeichert.';

  @override
  String get gatewayFormSave => 'Speichern und verbinden';

  @override
  String get gatewayFormErrorName => 'Kein gültiger Header-Name.';

  @override
  String get gatewayFormErrorReserved =>
      'Diesen Header braucht die Verbindung selbst.';

  @override
  String get gatewayFormErrorValue =>
      'Enthält ein Zeichen, das nicht gesendet werden kann.';

  @override
  String get gatewayFormErrorColon =>
      'Ein Benutzername darf keinen Doppelpunkt enthalten.';
}
