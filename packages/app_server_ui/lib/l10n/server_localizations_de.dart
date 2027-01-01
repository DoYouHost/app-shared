// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'server_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class ServerLocalizationsDe extends ServerLocalizations {
  ServerLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get serverNameLabel => 'Name';

  @override
  String get serverAddresses => 'Adressen';

  @override
  String get serverAddress => 'Serveradresse';

  @override
  String get serverDefault => 'Standard';

  @override
  String get serverLocal => 'Lokal';

  @override
  String get serverAddLocal => 'Lokale Adresse hinzufügen';

  @override
  String get serverAddLocalNote => 'Wird in deinem Heim-WLAN verwendet';

  @override
  String get serverInUse => 'aktiv';

  @override
  String get serverReasonNotHome => 'Lokal nicht verwendet: kein Heimnetz';

  @override
  String get serverReasonNoAnswer => 'Lokal nicht verwendet: keine Antwort';

  @override
  String get serverReasonNoNetworks =>
      'Lokal nicht verwendet: füge ein Heimnetz hinzu';

  @override
  String get serverReasonUnavailable =>
      'Lokal nicht verwendet: WLAN-Name nicht lesbar';

  @override
  String get serverNoLocation => 'Kein Standortzugriff';

  @override
  String get serverNoBackgroundLocation =>
      'Kein Standortzugriff im Hintergrund';

  @override
  String get serverAllow => 'Erlauben';

  @override
  String get serverLocationOff => 'Standort ist aus';

  @override
  String get serverTurnOn => 'Einschalten';

  @override
  String get serverHomeNetworks => 'Heim-WLANs';

  @override
  String get serverAddCurrentNetwork => 'Aktuelles Netz hinzufügen';

  @override
  String get serverTypeNetwork => 'Netzwerknamen eingeben';

  @override
  String serverRemoveNetwork(String name) {
    return 'Netz $name entfernen';
  }

  @override
  String get serverNetworkName => 'Netzwerkname';

  @override
  String get serverNetworkTooLong => 'Zu lang: höchstens 32 Bytes';

  @override
  String get serverNetworkDuplicate => 'Bereits in der Liste';

  @override
  String get serverAdd => 'Hinzufügen';

  @override
  String get serverSignOutRemove => 'Abmelden und entfernen';

  @override
  String get serverRemoveTitle => 'Abmelden und diesen Server entfernen?';

  @override
  String get serverRemoveMessage =>
      'Dieses Telefon vergisst die Adressen des Servers, seine Heimnetze und deine Anmeldung.';

  @override
  String get serverLocalTitle => 'Lokale Adresse';

  @override
  String get serverDefaultTitle => 'Standardadresse';

  @override
  String get serverUrlLabel => 'Adresse';

  @override
  String get serverUrlInvalid =>
      'Gib die vollständige Adresse ein, beginnend mit http:// oder https://';

  @override
  String get serverProblemNoAnswer =>
      'Der Server hat nicht geantwortet. Nichts wurde gespeichert.';

  @override
  String get serverProblemCertificate =>
      'Das Zertifikat wurde nicht akzeptiert. Nichts wurde gespeichert.';

  @override
  String get serverProblemGateway =>
      'Das Login-Gateway hat abgelehnt. Nichts wurde gespeichert.';

  @override
  String get serverProblemNotServer =>
      'Diese Adresse antwortet nicht wie dein Server. Nichts wurde gespeichert.';

  @override
  String get serverSave => 'Speichern';

  @override
  String get serverSaveAnyway => 'Trotzdem speichern';

  @override
  String get serverRemoveLocal => 'Lokale Adresse entfernen';

  @override
  String get serverServers => 'Server';

  @override
  String get serverAddServer => 'Server hinzufügen';

  @override
  String get serverManage => 'Server verwalten';

  @override
  String get serverLocalInUse => 'Lokale Adresse';

  @override
  String get serverDefaultInUse => 'Standardadresse';

  @override
  String get serverSelectedLocal => 'Ausgewählt · lokale Adresse';

  @override
  String get serverSelectedDefault => 'Ausgewählt · Standardadresse';

  @override
  String get serverSelected => 'Ausgewählt';

  @override
  String get serverMuted => 'Benachrichtigungen aus';

  @override
  String get serverStepIntro =>
      'Optional: eine zweite Adresse, die nur in deinem Heim-WLAN verwendet wird.';

  @override
  String get serverStepNeedsNetwork => 'Füge zum Speichern ein Heimnetz hinzu.';

  @override
  String get serverSkip => 'Überspringen';

  @override
  String get serverLocationTitle => 'Standort für das Heim-WLAN';

  @override
  String get serverBackgroundTitle => 'Standort im Hintergrund';

  @override
  String serverLocationMessage(String app, String features) {
    return '$app erfasst Standortdaten, damit $features die Heimadresse deines Servers verwenden können, auch wenn die App geschlossen ist oder nicht verwendet wird.\n\nAndroid verrät einer App den Namen deines WLANs nur, wenn sie den genauen Standort kennt. $app liest diesen Namen, um zu erkennen, dass du zu Hause bist. Es liest nie, wo du bist. Der Netzwerkname bleibt auf deinem Telefon und wird an niemanden gesendet.\n\nOhne diese Berechtigung verwendet die App nur deine Standardadresse.';
  }

  @override
  String serverBackgroundMessage(String app, String features, String option) {
    return '$app erfasst Standortdaten, damit $features die Heimadresse deines Servers verwenden können, auch wenn die App geschlossen ist oder nicht verwendet wird.\n\nUm deinen WLAN-Namen im Hintergrund zu sehen, wähle auf dem nächsten Bildschirm „$option“. Dein Standort wird nie gelesen, und der Netzwerkname bleibt auf deinem Telefon.\n\nWenn du das überspringst, wird deine lokale Adresse nur verwendet, solange die App geöffnet ist.';
  }

  @override
  String get serverAllTheTime => 'Immer zulassen';

  @override
  String get serverNotNow => 'Nicht jetzt';

  @override
  String get serverAgree => 'Zustimmen';
}
