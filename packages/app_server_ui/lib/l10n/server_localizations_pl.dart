// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'server_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class ServerLocalizationsPl extends ServerLocalizations {
  ServerLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get serverNameLabel => 'Nazwa';

  @override
  String get serverAddresses => 'Adresy';

  @override
  String get serverAddress => 'Adres serwera';

  @override
  String get serverDefault => 'Domyślny';

  @override
  String get serverLocal => 'Lokalny';

  @override
  String get serverAddLocal => 'Dodaj adres lokalny';

  @override
  String get serverAddLocalNote => 'Używany w domowej sieci Wi-Fi';

  @override
  String get serverInUse => 'w użyciu';

  @override
  String get serverReasonNotHome =>
      'Lokalny nieużywany: to nie jest sieć domowa';

  @override
  String get serverReasonNoAnswer => 'Lokalny nieużywany: nie odpowiedział';

  @override
  String get serverReasonNoNetworks => 'Lokalny nieużywany: dodaj sieć domową';

  @override
  String get serverReasonUnavailable =>
      'Lokalny nieużywany: nie można odczytać nazwy Wi-Fi';

  @override
  String get serverNoLocation => 'Brak dostępu do lokalizacji';

  @override
  String get serverNoBackgroundLocation => 'Brak dostępu do lokalizacji w tle';

  @override
  String get serverAllow => 'Zezwól';

  @override
  String get serverLocationOff => 'Lokalizacja jest wyłączona';

  @override
  String get serverTurnOn => 'Włącz';

  @override
  String get serverHomeNetworks => 'Domowe sieci Wi-Fi';

  @override
  String get serverAddCurrentNetwork => 'Dodaj obecną sieć';

  @override
  String get serverTypeNetwork => 'Wpisz nazwę sieci';

  @override
  String serverRemoveNetwork(String name) {
    return 'Usuń sieć $name';
  }

  @override
  String get serverNetworkName => 'Nazwa sieci';

  @override
  String get serverNetworkTooLong => 'Za długa: najwyżej 32 bajty';

  @override
  String get serverNetworkDuplicate => 'Ta sieć jest już na liście';

  @override
  String get serverAdd => 'Dodaj';

  @override
  String get serverSignOutRemove => 'Wyloguj i usuń';

  @override
  String get serverRemoveTitle => 'Wylogować i usunąć ten serwer?';

  @override
  String get serverRemoveMessage =>
      'Z tego telefonu znikną adresy serwera, sieci domowe i logowanie.';

  @override
  String get serverLocalTitle => 'Adres lokalny';

  @override
  String get serverDefaultTitle => 'Adres domyślny';

  @override
  String get serverUrlLabel => 'Adres';

  @override
  String get serverUrlInvalid => 'Wpisz pełny adres, od http:// lub https://';

  @override
  String get serverPlainHttpTitle => 'Połączenie bez szyfrowania';

  @override
  String get serverPlainHttpBody =>
      'Ktoś w sieci może podejrzeć Twoje logowanie.';

  @override
  String get serverProblemNoAnswer =>
      'Serwer nie odpowiedział. Nic nie zapisano.';

  @override
  String get serverProblemCertificate =>
      'Certyfikat został odrzucony. Nic nie zapisano.';

  @override
  String get serverProblemGateway =>
      'Bramka logowania odmówiła. Nic nie zapisano.';

  @override
  String get serverProblemNotServer =>
      'Ten adres nie odpowiada jak Twój serwer. Nic nie zapisano.';

  @override
  String get serverSave => 'Zapisz';

  @override
  String get serverSaveAnyway => 'Zapisz mimo to';

  @override
  String get serverRemoveLocal => 'Usuń adres lokalny';

  @override
  String get serverServers => 'Serwery';

  @override
  String get serverAddServer => 'Dodaj serwer';

  @override
  String get serverManage => 'Zarządzaj serwerami';

  @override
  String get serverLocalInUse => 'Adres lokalny';

  @override
  String get serverDefaultInUse => 'Adres domyślny';

  @override
  String get serverSelectedLocal => 'Wybrany · adres lokalny';

  @override
  String get serverSelectedDefault => 'Wybrany · adres domyślny';

  @override
  String get serverSelected => 'Wybrany';

  @override
  String get serverMuted => 'Powiadomienia wyłączone';

  @override
  String get serverStepIntro =>
      'Opcjonalnie: drugi adres, używany tylko w domowej sieci Wi-Fi.';

  @override
  String get serverStepNeedsNetwork => 'Dodaj sieć domową, aby zapisać.';

  @override
  String get serverSkip => 'Pomiń';

  @override
  String get serverLocationTitle => 'Rozpoznawać domowe Wi-Fi?';

  @override
  String get serverBackgroundTitle => 'Także przy zamkniętej aplikacji?';

  @override
  String serverLocationMessage(String app) {
    return 'Android pozwala odczytać nazwę Wi-Fi tylko z dostępem do lokalizacji. Dzięki niej $app wie, kiedy użyć domowego adresu serwera, także gdy aplikacja jest zamknięta lub nieużywana.\n\nTen dostęp nie służy do ustalania ani wysyłania Twojej lokalizacji.';
  }

  @override
  String serverBackgroundMessage(String app, String features, String option) {
    return 'Na następnym ekranie wybierz „$option”.\n\nDzięki dostępowi do lokalizacji w tle $features mogą korzystać z domowego adresu, gdy aplikacja jest zamknięta lub nieużywana. $app odczytuje tylko nazwę Wi-Fi. Ten dostęp nie służy do ustalania ani wysyłania Twojej lokalizacji.';
  }

  @override
  String get serverAllTheTime => 'Zezwalaj przez cały czas';

  @override
  String get serverNotNow => 'Nie teraz';

  @override
  String get serverAgree => 'Zgadzam się';
}
