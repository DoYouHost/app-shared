// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'report_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Czech (`cs`).
class ReportLocalizationsCs extends ReportLocalizations {
  ReportLocalizationsCs([String locale = 'cs']) : super(locale);

  @override
  String get bugReportTitle => 'Nahlásit chybu nebo nápad';

  @override
  String get bugReportIntroHeader => 'Jak to funguje';

  @override
  String get bugReportStepRecord => 'Spusťte nahrávání';

  @override
  String get bugReportStepReproduce => 'Zopakujte problém';

  @override
  String get bugReportStepFinish => 'Vraťte se sem a dokončete';

  @override
  String get bugReportReviewFirst => 'Vše si přečtete, než to opustí telefon.';

  @override
  String get bugReportPrivacyHeader => 'Co se ukládá do protokolu';

  @override
  String get bugReportStart => 'Spustit nahrávání';

  @override
  String get bugReportRecordingHeader => 'Probíhá nahrávání';

  @override
  String get bugReportRecordingBody =>
      'Vraťte se do aplikace a zopakujte problém. Lišta nahrávání zůstává s vámi – pokud překáží, odtáhněte ji nebo sbalte. Označte jí okamžik chyby a ukončete nahrávání.';

  @override
  String get bugReportMark => 'Označit okamžik';

  @override
  String get bugReportMarked => 'Okamžik označen';

  @override
  String get bugReportStop => 'Ukončit nahrávání';

  @override
  String get bugReportStopShort => 'Ukončit';

  @override
  String get bugReportBannerLabel => 'Nahrávání';

  @override
  String get bugReportBarMove => 'Přesunout lištu nahrávání';

  @override
  String get bugReportBarCollapse => 'Sbalit lištu nahrávání';

  @override
  String get bugReportBarExpand => 'Rozbalit lištu nahrávání';

  @override
  String get bugReportReviewHeader => 'Zkontrolujte před odesláním';

  @override
  String get bugReportReviewBody =>
      'Toto je vše, co se nahrálo. Projděte si to – níže zvolíte, zda to zůstane v telefonu, nebo se odešle jako veřejné hlášení.';

  @override
  String bugReportSummary(int records, int errors, int warnings) {
    return 'Záznamy: $records · chyby: $errors · varování: $warnings';
  }

  @override
  String bugReportMarkers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count označených okamžiků',
      few: '$count označené okamžiky',
      one: '1 označený okamžik',
    );
    return '$_temp0';
  }

  @override
  String get bugReportTruncated =>
      'Relace byla dlouhá – nejstarší záznamy byly zahozeny.';

  @override
  String get bugReportEmpty => 'Nic se nenahrálo.';

  @override
  String get bugReportShowRaw => 'Zobrazit surový protokol';

  @override
  String get bugReportHideRaw => 'Skrýt surový protokol';

  @override
  String bugReportRawClipped(int kb) {
    return 'Prvních $kb kB se zde nezobrazuje. Uložený soubor obsahuje celou relaci.';
  }

  @override
  String get bugReportSave => 'Uložit do souboru';

  @override
  String get bugReportSaveShort => 'Uložit';

  @override
  String get bugReportSaved => 'Protokol uložen do souboru';

  @override
  String get bugReportSaveFailed => 'Protokol se nepodařilo uložit.';

  @override
  String get bugReportDiscard => 'Zahodit';

  @override
  String get bugReportDiscardQuestion => 'Zahodit toto nahrání?';

  @override
  String get bugReportDiscardBody => 'Protokol bude z telefonu smazán.';

  @override
  String get bugReportDiscardBodyQueued =>
      'Protokol bude z telefonu smazán a hlášení ve frontě zrušeno.';

  @override
  String bugReportLimit(int minutes) {
    return 'Nahrávání se samo zastaví po $minutes min.';
  }

  @override
  String bugReportLimitReached(int minutes) {
    return 'Nahrávání ukončeno – bylo dosaženo limitu $minutes min.';
  }

  @override
  String bugReportSizeLimitReached(int megabytes) {
    return 'Nahrávání ukončeno – protokol dosáhl limitu $megabytes MB.';
  }

  @override
  String get bugReportShow => 'Zobrazit';

  @override
  String get bugReportRecoveredHeader => 'Nahrávka přežila pád aplikace';

  @override
  String get bugReportRecoveredBody =>
      'Aplikace se zavřela během nahrávání. Co stihla zapsat, je stále v telefonu – prohlédněte si to, nebo zahoďte.';

  @override
  String get bugReportDestinationFile => 'Uložit do souboru';

  @override
  String get bugReportDestinationIssue => 'Nahlásit na GitHubu';

  @override
  String get bugReportDestinationFileBody =>
      'Protokol se uloží tam, kam určíte, a zůstane v telefonu. Sami rozhodnete, zda jej někam pošlete.';

  @override
  String get bugReportDestinationIssueBody =>
      'Protokol a váš popis se zveřejní jako hlášení na GitHubu, kde je může číst kdokoli a zůstanou tam natrvalo. Nejprve si níže projděte protokol.';

  @override
  String get bugReportDescriptionLabel => 'Co se pokazilo?';

  @override
  String get bugReportDescriptionHint =>
      'Co jste dělali, co jste čekali a co se stalo místo toho.';

  @override
  String bugReportDescriptionRequired(int min) {
    return 'Popište, co se pokazilo, alespoň $min znaků – protokol bez popisu je téměř k ničemu.';
  }

  @override
  String get bugReportSend => 'Nahlásit';

  @override
  String get bugReportSending => 'Odesílání…';

  @override
  String bugReportSendWaiting(String clock) {
    return 'Odeslání za $clock';
  }

  @override
  String get bugReportSendWaitingBody =>
      'Relay rozkládá hlášení v čase. Tuto obrazovku můžete zavřít – odešle se samo.';

  @override
  String get bugReportSent => 'Hlášení odesláno';

  @override
  String get bugReportSentBody =>
      'Děkujeme. Hlášení je založeno a protokol je k němu přiložen.';

  @override
  String get bugReportOpenIssue => 'Otevřít hlášení';

  @override
  String get bugReportDone => 'Hotovo';

  @override
  String get bugReportSendFailedNotYet =>
      'Relay teď hlášení nepřijímá. Zkuste to později nebo uložte protokol do souboru.';

  @override
  String get bugReportSendFailedRefused =>
      'Relay toto hlášení odmítl. Uložte protokol do souboru a přiložte jej ručně.';

  @override
  String get bugReportSendFailedDuplicate => 'Toto už bylo nahlášeno.';

  @override
  String get bugReportSendFailedUnreachable =>
      'K relayi se nepodařilo připojit. Zkontrolujte připojení nebo uložte protokol do souboru.';

  @override
  String get bugReportSendFailedRejected =>
      'Relay toto hlášení zamítl. Uložte protokol do souboru a přiložte jej ručně.';

  @override
  String get bugReportSendFailedDemo =>
      'V ukázkovém režimu se hlášení nezveřejňují. Uložte protokol do souboru.';

  @override
  String get bugReportKindQuestion => 'Co hlásíte?';

  @override
  String get bugReportKindBug => 'Chybu';

  @override
  String get bugReportKindChange => 'Změnu';

  @override
  String get bugReportKindFeature => 'Funkci';

  @override
  String get bugReportChangeHeader => 'Žádost o změnu';

  @override
  String get bugReportChangeBody => 'Něco funguje, ale ne tak, jak by mělo.';

  @override
  String get bugReportChangeLabel => 'Co se má změnit?';

  @override
  String get bugReportChangeHint =>
      'Co to dělá teď a co by to mělo dělat místo toho.';

  @override
  String get bugReportFeatureHeader => 'Návrh funkce';

  @override
  String get bugReportFeatureBody => 'Něco, co aplikace zatím neumí.';

  @override
  String get bugReportFeatureLabel => 'Co chybí?';

  @override
  String get bugReportFeatureHint =>
      'Co chcete dělat a proč vám to aplikace neumožňuje.';

  @override
  String get bugReportRequestPrivacyHeader => 'Co se odešle';

  @override
  String get bugReportRequestWhatYouWrite => 'To, co napíšete';

  @override
  String get bugReportRequestVersions => 'Verze aplikace a serveru';

  @override
  String get bugReportRequestNoLog => 'Žádný protokol ani nahrávání';

  @override
  String get bugReportRequestPublic =>
      'Vznikne veřejné hlášení na GitHubu – může si ho přečíst kdokoli a zůstane tam.';

  @override
  String bugReportRequestRequired(int min) {
    return 'Napište, o co žádáte, alespoň $min znaků – s tak krátkou žádostí se nedá nic dělat.';
  }

  @override
  String get bugReportRequestSentBody => 'Děkujeme. Hlášení je založeno.';

  @override
  String get bugReportCancelSend => 'Zrušit odeslání';

  @override
  String get bugReportRequestFailedNotYet =>
      'Relay teď hlášení nepřijímá. Zkuste to později.';

  @override
  String get bugReportRequestFailedRefused =>
      'Relay tuto žádost odmítl. Hlášení můžete založit sami na GitHubu.';

  @override
  String get bugReportRequestFailedUnreachable =>
      'K relayi se nepodařilo připojit. Zkontrolujte připojení a zkuste to znovu.';

  @override
  String get bugReportRequestFailedDemo =>
      'V ukázkovém režimu se hlášení nezveřejňují.';

  @override
  String get bugReportRequestNotPrepared =>
      'Aplikaci se nepodařilo hlášení sestavit. Nic se neodeslalo – zkuste to znovu.';

  @override
  String get bugReportQueuedBug =>
      'Toto odpočítávání patří k hlášení chyby, které jste už odeslali.';

  @override
  String get bugReportQueuedChange =>
      'Toto odpočítávání patří k žádosti o změnu, kterou jste už odeslali.';

  @override
  String get bugReportQueuedFeature =>
      'Toto odpočítávání patří k návrhu funkce, který jste už odeslali.';
}
