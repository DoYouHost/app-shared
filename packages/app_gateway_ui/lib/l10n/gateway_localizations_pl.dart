// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'gateway_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class GatewayLocalizationsPl extends GatewayLocalizations {
  GatewayLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get gatewayFormTitle => 'Stałe dane do bramki';

  @override
  String get gatewayFormKind => 'Rodzaj bramki';

  @override
  String get gatewayFormOther => 'Inna';

  @override
  String get gatewayFormUserName => 'Nazwa użytkownika';

  @override
  String get gatewayFormPassword => 'Hasło';

  @override
  String get gatewayFormAppPassword => 'Hasło aplikacji';

  @override
  String get gatewayFormClientId => 'Identyfikator klienta';

  @override
  String get gatewayFormClientSecret => 'Sekret klienta';

  @override
  String get gatewayFormTokenId => 'Identyfikator tokenu';

  @override
  String get gatewayFormToken => 'Token dostępu';

  @override
  String get gatewayFormHeaderName => 'Nazwa nagłówka';

  @override
  String get gatewayFormHeaderValue => 'Wartość';

  @override
  String get gatewayFormNoteAuthentik =>
      'Zwykłe hasło nie zadziała. Hasło aplikacji utworzysz w ustawieniach konta w Authentiku.';

  @override
  String get gatewayFormNoteSecondFactor =>
      'Nie działa dla konta z drugim składnikiem logowania.';

  @override
  String get gatewayFormNoteOauth2Proxy =>
      'Tylko dla użytkowników z pliku htpasswd w oauth2-proxy.';

  @override
  String get gatewayFormNoteCloudflare =>
      'Utwórz token usługi w Cloudflare Zero Trust.';

  @override
  String get gatewayFormNotePangolin =>
      'Utwórz w Pangolinie link do udostępniania i użyj jego tokenu dostępu.';

  @override
  String get gatewayFormNoteOther =>
      'Oba pola znajdziesz w ustawieniach swojej bramki.';

  @override
  String get gatewayFormPasswordSignIn =>
      'Ta bramka potrzebuje nagłówka, którego używa logowanie hasłem. Przejdź najpierw na klucz API.';

  @override
  String get gatewayFormRefused => 'Bramka odrzuciła te dane.';

  @override
  String get gatewayFormNoAnswer =>
      'Serwer nie odpowiedział. Nic nie zapisano.';

  @override
  String get gatewayFormSave => 'Zapisz i połącz';

  @override
  String get gatewayFormErrorName => 'To nie jest poprawna nazwa nagłówka.';

  @override
  String get gatewayFormErrorReserved =>
      'Tego nagłówka potrzebuje samo połączenie.';

  @override
  String get gatewayFormErrorValue => 'Zawiera znak, którego nie można wysłać.';

  @override
  String get gatewayFormErrorColon =>
      'Nazwa użytkownika nie może zawierać dwukropka.';
}
