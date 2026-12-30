// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'gateway_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Czech (`cs`).
class GatewayLocalizationsCs extends GatewayLocalizations {
  GatewayLocalizationsCs([String locale = 'cs']) : super(locale);

  @override
  String get gatewayFormTitle => 'Stálé údaje pro bránu';

  @override
  String get gatewayFormKind => 'Typ brány';

  @override
  String get gatewayFormOther => 'Jiná';

  @override
  String get gatewayFormUserName => 'Uživatelské jméno';

  @override
  String get gatewayFormPassword => 'Heslo';

  @override
  String get gatewayFormAppPassword => 'Heslo aplikace';

  @override
  String get gatewayFormClientId => 'ID klienta';

  @override
  String get gatewayFormClientSecret => 'Tajný klíč klienta';

  @override
  String get gatewayFormTokenId => 'ID přístupového tokenu';

  @override
  String get gatewayFormToken => 'Přístupový token';

  @override
  String get gatewayFormHeaderName => 'Název hlavičky';

  @override
  String get gatewayFormHeaderValue => 'Hodnota';

  @override
  String get gatewayFormNoteAuthentik =>
      'Vaše běžné heslo nebude fungovat. Heslo aplikace vytvoříte v nastavení účtu v Authentiku.';

  @override
  String get gatewayFormNoteSecondFactor =>
      'Nefunguje u účtu s druhým faktorem.';

  @override
  String get gatewayFormNoteOauth2Proxy =>
      'Jen pro uživatele v souboru htpasswd v oauth2-proxy.';

  @override
  String get gatewayFormNoteCloudflare =>
      'Vytvořte servisní token v Cloudflare Zero Trust.';

  @override
  String get gatewayFormNotePangolin =>
      'Vytvořte v Pangolinu odkaz ke sdílení a použijte jeho přístupový token.';

  @override
  String get gatewayFormNoteOther => 'Obojí najdete v nastavení své brány.';

  @override
  String get gatewayFormPasswordSignIn =>
      'Tato brána potřebuje hlavičku, kterou používá přihlášení heslem. Nejdřív přejděte na klíč API.';

  @override
  String get gatewayFormRefused => 'Brána tyto údaje odmítla.';

  @override
  String get gatewayFormNoAnswer => 'Server neodpověděl. Nic se neuložilo.';

  @override
  String get gatewayFormSave => 'Uložit a připojit';

  @override
  String get gatewayFormErrorName => 'Neplatný název hlavičky.';

  @override
  String get gatewayFormErrorReserved =>
      'Tuto hlavičku potřebuje samo spojení.';

  @override
  String get gatewayFormErrorValue => 'Obsahuje znak, který nelze odeslat.';

  @override
  String get gatewayFormErrorColon =>
      'Uživatelské jméno nesmí obsahovat dvojtečku.';
}
