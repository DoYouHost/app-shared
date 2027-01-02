// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'server_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Czech (`cs`).
class ServerLocalizationsCs extends ServerLocalizations {
  ServerLocalizationsCs([String locale = 'cs']) : super(locale);

  @override
  String get serverNameLabel => 'Název';

  @override
  String get serverAddresses => 'Adresy';

  @override
  String get serverAddress => 'Adresa serveru';

  @override
  String get serverDefault => 'Výchozí';

  @override
  String get serverLocal => 'Místní';

  @override
  String get serverAddLocal => 'Přidat místní adresu';

  @override
  String get serverAddLocalNote => 'Používá se v domácí síti Wi-Fi';

  @override
  String get serverInUse => 'používá se';

  @override
  String get serverReasonNotHome => 'Místní se nepoužívá: toto není domácí síť';

  @override
  String get serverReasonNoAnswer => 'Místní se nepoužívá: neodpověděla';

  @override
  String get serverReasonNoNetworks =>
      'Místní se nepoužívá: přidejte domácí síť';

  @override
  String get serverReasonUnavailable =>
      'Místní se nepoužívá: název Wi-Fi nelze přečíst';

  @override
  String get serverNoLocation => 'Chybí přístup k poloze';

  @override
  String get serverNoBackgroundLocation => 'Chybí přístup k poloze na pozadí';

  @override
  String get serverAllow => 'Povolit';

  @override
  String get serverLocationOff => 'Poloha je vypnutá';

  @override
  String get serverTurnOn => 'Zapnout';

  @override
  String get serverHomeNetworks => 'Domácí sítě Wi-Fi';

  @override
  String get serverAddCurrentNetwork => 'Přidat aktuální síť';

  @override
  String get serverTypeNetwork => 'Zadat název sítě';

  @override
  String serverRemoveNetwork(String name) {
    return 'Odebrat síť $name';
  }

  @override
  String get serverNetworkName => 'Název sítě';

  @override
  String get serverNetworkTooLong => 'Příliš dlouhý: nejvýše 32 bajtů';

  @override
  String get serverNetworkDuplicate => 'Už je v seznamu';

  @override
  String get serverAdd => 'Přidat';

  @override
  String get serverSignOutRemove => 'Odhlásit a odebrat';

  @override
  String get serverRemoveTitle => 'Odhlásit a odebrat tento server?';

  @override
  String get serverRemoveMessage =>
      'Telefon zapomene adresy serveru, jeho domácí sítě a vaše přihlášení.';

  @override
  String get serverLocalTitle => 'Místní adresa';

  @override
  String get serverDefaultTitle => 'Výchozí adresa';

  @override
  String get serverUrlLabel => 'Adresa';

  @override
  String get serverUrlInvalid =>
      'Zadejte celou adresu začínající http:// nebo https://';

  @override
  String get serverPlainHttpTitle => 'Nešifrované připojení';

  @override
  String get serverPlainHttpBody => 'Někdo v síti může vidět vaše přihlášení.';

  @override
  String get serverProblemNoAnswer => 'Server neodpověděl. Nic se neuložilo.';

  @override
  String get serverProblemCertificate =>
      'Certifikát nebyl přijat. Nic se neuložilo.';

  @override
  String get serverProblemGateway =>
      'Přihlašovací brána odmítla. Nic se neuložilo.';

  @override
  String get serverProblemNotServer =>
      'Tato adresa neodpovídá jako váš server. Nic se neuložilo.';

  @override
  String get serverSave => 'Uložit';

  @override
  String get serverSaveAnyway => 'Přesto uložit';

  @override
  String get serverRemoveLocal => 'Odebrat místní adresu';

  @override
  String get serverServers => 'Servery';

  @override
  String get serverAddServer => 'Přidat server';

  @override
  String get serverManage => 'Spravovat servery';

  @override
  String get serverLocalInUse => 'Místní adresa';

  @override
  String get serverDefaultInUse => 'Výchozí adresa';

  @override
  String get serverSelectedLocal => 'Vybraný · místní adresa';

  @override
  String get serverSelectedDefault => 'Vybraný · výchozí adresa';

  @override
  String get serverSelected => 'Vybraný';

  @override
  String get serverMuted => 'Oznámení vypnuta';

  @override
  String get serverStepIntro =>
      'Volitelné: druhá adresa, používaná jen v domácí síti Wi-Fi.';

  @override
  String get serverStepNeedsNetwork => 'Pro uložení přidejte domácí síť.';

  @override
  String get serverSkip => 'Přeskočit';

  @override
  String get serverLocationTitle => 'Rozpoznávat domácí Wi-Fi?';

  @override
  String get serverBackgroundTitle => 'I při zavřené aplikaci?';

  @override
  String serverLocationMessage(String app) {
    return 'Android dovolí aplikaci přečíst název Wi-Fi jen s přístupem k poloze. $app podle něj pozná, kdy použít domácí adresu vašeho serveru, i když je aplikace zavřená nebo se nepoužívá.\n\nTento přístup neslouží ke zjišťování ani odesílání vaší polohy.';
  }

  @override
  String serverBackgroundMessage(String app, String features, String option) {
    return 'Na další obrazovce vyberte „$option“.\n\nDíky přístupu k poloze na pozadí mohou $features používat domácí adresu, když je aplikace zavřená nebo se nepoužívá. $app čte jen název Wi-Fi. Tento přístup neslouží ke zjišťování ani odesílání vaší polohy.';
  }

  @override
  String get serverAllTheTime => 'Povolit vždy';

  @override
  String get serverNotNow => 'Teď ne';

  @override
  String get serverAgree => 'Souhlasím';
}
