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
  String get serverLocationTitle => 'Poloha pro domácí Wi-Fi';

  @override
  String get serverBackgroundTitle => 'Poloha na pozadí';

  @override
  String serverLocationMessage(String app, String features) {
    return '$app shromažďuje údaje o poloze, aby $features mohly používat domácí adresu vašeho serveru, i když je aplikace zavřená nebo se nepoužívá.\n\nAndroid sdělí aplikaci název vaší Wi-Fi jen tehdy, když má přesnou polohu. $app tento název čte, aby poznal, že jste doma. Nikdy nečte, kde jste. Název sítě zůstává v telefonu a nikomu se neposílá.\n\nBez tohoto souhlasu aplikace používá jen výchozí adresu.';
  }

  @override
  String serverBackgroundMessage(String app, String features, String option) {
    return '$app shromažďuje údaje o poloze, aby $features mohly používat domácí adresu vašeho serveru, i když je aplikace zavřená nebo se nepoužívá.\n\nAby bylo možné zjistit název Wi-Fi na pozadí, vyberte na další obrazovce „$option“. Vaše poloha se nikdy nečte a název sítě zůstává v telefonu.\n\nPokud tento krok přeskočíte, místní adresa se bude používat jen při otevřené aplikaci.';
  }

  @override
  String get serverAllTheTime => 'Povolit vždy';

  @override
  String get serverNotNow => 'Teď ne';

  @override
  String get serverAgree => 'Souhlasím';
}
