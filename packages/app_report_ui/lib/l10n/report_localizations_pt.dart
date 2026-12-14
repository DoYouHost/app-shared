// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'report_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class ReportLocalizationsPt extends ReportLocalizations {
  ReportLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get bugReportTitle => 'Comunicar um erro ou uma ideia';

  @override
  String get bugReportIntroHeader => 'Como funciona';

  @override
  String get bugReportStepRecord => 'Inicie a gravação';

  @override
  String get bugReportStepReproduce => 'Reproduza o problema';

  @override
  String get bugReportStepFinish => 'Volte aqui e termine';

  @override
  String get bugReportReviewFirst =>
      'Pode ler tudo antes de sair do telemóvel.';

  @override
  String get bugReportPrivacyHeader => 'O que fica no registo';

  @override
  String get bugReportStart => 'Iniciar gravação';

  @override
  String get bugReportRecordingHeader => 'A gravar';

  @override
  String get bugReportRecordingBody =>
      'Volte à aplicação e reproduza o problema. A barra de gravação acompanha-o: arraste-a para o lado ou recolha-a se estorvar, e use-a para marcar o momento da falha e para terminar.';

  @override
  String get bugReportMark => 'Marcar o momento';

  @override
  String get bugReportMarked => 'Momento marcado';

  @override
  String get bugReportStop => 'Terminar gravação';

  @override
  String get bugReportStopShort => 'Terminar';

  @override
  String get bugReportBannerLabel => 'A gravar';

  @override
  String get bugReportBarMove => 'Mover a barra de gravação';

  @override
  String get bugReportBarCollapse => 'Recolher a barra de gravação';

  @override
  String get bugReportBarExpand => 'Expandir a barra de gravação';

  @override
  String get bugReportReviewHeader => 'Rever antes de enviar';

  @override
  String get bugReportReviewBody =>
      'Isto é tudo o que foi gravado. Leia com atenção: em baixo escolhe se fica no telemóvel ou se é enviado como um problema público.';

  @override
  String bugReportSummary(int records, int errors, int warnings) {
    return '$records registos · $errors erros · $warnings avisos';
  }

  @override
  String bugReportMarkers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count momentos marcados',
      one: '1 momento marcado',
    );
    return '$_temp0';
  }

  @override
  String get bugReportTruncated =>
      'A sessão foi longa: os registos mais antigos foram descartados.';

  @override
  String get bugReportEmpty => 'Nada foi gravado.';

  @override
  String get bugReportShowRaw => 'Mostrar o registo em bruto';

  @override
  String get bugReportHideRaw => 'Ocultar o registo em bruto';

  @override
  String bugReportRawClipped(int kb) {
    return 'Os primeiros $kb kB não são mostrados aqui. O ficheiro que guardar contém a sessão inteira.';
  }

  @override
  String get bugReportSave => 'Guardar num ficheiro';

  @override
  String get bugReportSaveShort => 'Guardar';

  @override
  String get bugReportSaved => 'Registo guardado no ficheiro';

  @override
  String get bugReportSaveFailed => 'Não foi possível guardar o registo.';

  @override
  String get bugReportDiscard => 'Descartar';

  @override
  String get bugReportDiscardQuestion => 'Descartar esta gravação?';

  @override
  String get bugReportDiscardBody => 'O registo será eliminado do telemóvel.';

  @override
  String get bugReportDiscardBodyQueued =>
      'O registo será eliminado do telemóvel e o envio em fila cancelado.';

  @override
  String bugReportLimit(int minutes) {
    return 'A gravação para sozinha ao fim de $minutes minutos.';
  }

  @override
  String bugReportLimitReached(int minutes) {
    return 'Gravação terminada: atingiu o limite de $minutes minutos.';
  }

  @override
  String bugReportSizeLimitReached(int megabytes) {
    return 'Gravação terminada: o registo atingiu o limite de $megabytes MB.';
  }

  @override
  String get bugReportShow => 'Mostrar';

  @override
  String get bugReportRecoveredHeader => 'Uma gravação sobreviveu a uma falha';

  @override
  String get bugReportRecoveredBody =>
      'A aplicação fechou enquanto gravava. O que chegou a escrever ainda está no telemóvel: veja o conteúdo ou deite-o fora.';

  @override
  String get bugReportDestinationFile => 'Guardar num ficheiro';

  @override
  String get bugReportDestinationIssue => 'Comunicar no GitHub';

  @override
  String get bugReportDestinationFileBody =>
      'O registo é guardado onde escolher e fica no telemóvel. É você que decide se o envia para algum lado.';

  @override
  String get bugReportDestinationIssueBody =>
      'O registo e a sua descrição são publicados como um problema público no GitHub, onde qualquer pessoa os pode ler e onde ficam para sempre. Reveja primeiro o registo em baixo.';

  @override
  String get bugReportDescriptionLabel => 'O que correu mal?';

  @override
  String get bugReportDescriptionHint =>
      'O que estava a fazer, o que esperava e o que aconteceu.';

  @override
  String bugReportDescriptionRequired(int min) {
    return 'Descreva o que correu mal com pelo menos $min caracteres: um registo sem descrição quase não serve.';
  }

  @override
  String get bugReportSend => 'Comunicar';

  @override
  String get bugReportSending => 'A enviar…';

  @override
  String bugReportSendWaiting(String clock) {
    return 'Envio dentro de $clock';
  }

  @override
  String get bugReportSendWaitingBody =>
      'O relay espaça os envios. Pode sair deste ecrã: segue sozinho.';

  @override
  String get bugReportSent => 'Relatório enviado';

  @override
  String get bugReportSentBody =>
      'Obrigado. O problema está aberto e o registo anexado.';

  @override
  String get bugReportOpenIssue => 'Abrir o problema';

  @override
  String get bugReportDone => 'Concluído';

  @override
  String get bugReportSendFailedNotYet =>
      'O relay não está a aceitar relatórios neste momento. Tente mais tarde ou guarde o registo num ficheiro.';

  @override
  String get bugReportSendFailedRefused =>
      'O relay recusou este relatório. Guarde o registo num ficheiro e anexe-o manualmente.';

  @override
  String get bugReportSendFailedDuplicate => 'Isto já foi comunicado.';

  @override
  String get bugReportSendFailedUnreachable =>
      'Não foi possível contactar o relay. Verifique a ligação ou guarde o registo num ficheiro.';

  @override
  String get bugReportSendFailedRejected =>
      'O relay rejeitou este relatório. Guarde o registo num ficheiro e anexe-o manualmente.';

  @override
  String get bugReportSendFailedDemo =>
      'O modo de demonstração não publica relatórios. Guarde o registo num ficheiro.';

  @override
  String get bugReportKindQuestion => 'O que está a comunicar?';

  @override
  String get bugReportKindBug => 'Erro';

  @override
  String get bugReportKindChange => 'Alteração';

  @override
  String get bugReportKindFeature => 'Funcionalidade';

  @override
  String get bugReportChangeHeader => 'Pedir uma alteração';

  @override
  String get bugReportChangeBody => 'Algo funciona, mas não como devia.';

  @override
  String get bugReportChangeLabel => 'O que deve mudar?';

  @override
  String get bugReportChangeHint =>
      'O que faz agora e o que devia fazer em vez disso.';

  @override
  String get bugReportFeatureHeader => 'Pedir uma funcionalidade';

  @override
  String get bugReportFeatureBody => 'Algo que a aplicação ainda não faz.';

  @override
  String get bugReportFeatureLabel => 'O que falta?';

  @override
  String get bugReportFeatureHint =>
      'O que quer fazer e porque é que a aplicação não deixa.';

  @override
  String get bugReportRequestPrivacyHeader => 'O que é enviado';

  @override
  String get bugReportRequestWhatYouWrite => 'O que escrever';

  @override
  String get bugReportRequestVersions => 'Versão da aplicação e do servidor';

  @override
  String get bugReportRequestNoLog => 'Sem registo nem gravação';

  @override
  String get bugReportRequestPublic =>
      'Passa a ser um problema público no GitHub: qualquer pessoa o pode ler e fica lá.';

  @override
  String bugReportRequestRequired(int min) {
    return 'Escreva o que está a pedir com pelo menos $min caracteres: com um pedido tão curto não se pode fazer nada.';
  }

  @override
  String get bugReportRequestSentBody => 'Obrigado. O problema está aberto.';

  @override
  String get bugReportCancelSend => 'Cancelar o envio';

  @override
  String get bugReportRequestFailedNotYet =>
      'O relay não está a aceitar relatórios neste momento. Tente mais tarde.';

  @override
  String get bugReportRequestFailedRefused =>
      'O relay recusou este pedido. Pode abrir o problema você mesmo no GitHub.';

  @override
  String get bugReportRequestFailedUnreachable =>
      'Não foi possível contactar o relay. Verifique a ligação e tente novamente.';

  @override
  String get bugReportRequestFailedDemo =>
      'O modo de demonstração não publica relatórios.';

  @override
  String get bugReportRequestNotPrepared =>
      'A aplicação não conseguiu preparar o relatório. Nada foi enviado: tente novamente.';

  @override
  String get bugReportQueuedBug =>
      'Esta contagem decrescente é do relatório de erro que já enviou.';

  @override
  String get bugReportQueuedChange =>
      'Esta contagem decrescente é do pedido de alteração que já enviou.';

  @override
  String get bugReportQueuedFeature =>
      'Esta contagem decrescente é do pedido de funcionalidade que já enviou.';
}

/// The translations for Portuguese, as used in Brazil (`pt_BR`).
class ReportLocalizationsPtBr extends ReportLocalizationsPt {
  ReportLocalizationsPtBr() : super('pt_BR');

  @override
  String get bugReportTitle => 'Reportar um bug ou uma ideia';

  @override
  String get bugReportIntroHeader => 'Como funciona';

  @override
  String get bugReportStepRecord => 'Inicie a gravação';

  @override
  String get bugReportStepReproduce => 'Reproduza o problema';

  @override
  String get bugReportStepFinish => 'Volte aqui e finalize';

  @override
  String get bugReportReviewFirst => 'Você lê tudo antes de sair do celular.';

  @override
  String get bugReportPrivacyHeader => 'O que vai para o log';

  @override
  String get bugReportStart => 'Iniciar gravação';

  @override
  String get bugReportRecordingHeader => 'Gravando';

  @override
  String get bugReportRecordingBody =>
      'Volte ao app e reproduza o problema. A barra de gravação acompanha você: arraste para o lado ou recolha se atrapalhar, e use para marcar o momento da falha e para finalizar.';

  @override
  String get bugReportMark => 'Marcar o momento';

  @override
  String get bugReportMarked => 'Momento marcado';

  @override
  String get bugReportStop => 'Finalizar gravação';

  @override
  String get bugReportStopShort => 'Finalizar';

  @override
  String get bugReportBannerLabel => 'Gravando';

  @override
  String get bugReportBarMove => 'Mover a barra de gravação';

  @override
  String get bugReportBarCollapse => 'Recolher a barra de gravação';

  @override
  String get bugReportBarExpand => 'Expandir a barra de gravação';

  @override
  String get bugReportReviewHeader => 'Revise antes de enviar';

  @override
  String get bugReportReviewBody =>
      'Isto é tudo o que foi gravado. Leia com atenção: abaixo você escolhe se fica no celular ou se vai como uma issue pública.';

  @override
  String bugReportSummary(int records, int errors, int warnings) {
    return '$records registros · $errors erros · $warnings avisos';
  }

  @override
  String bugReportMarkers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count momentos marcados',
      one: '1 momento marcado',
    );
    return '$_temp0';
  }

  @override
  String get bugReportTruncated =>
      'A sessão foi longa: os registros mais antigos foram descartados.';

  @override
  String get bugReportEmpty => 'Nada foi gravado.';

  @override
  String get bugReportShowRaw => 'Mostrar o log bruto';

  @override
  String get bugReportHideRaw => 'Ocultar o log bruto';

  @override
  String bugReportRawClipped(int kb) {
    return 'Os primeiros $kb kB não aparecem aqui. O arquivo que você salvar contém a sessão inteira.';
  }

  @override
  String get bugReportSave => 'Salvar em um arquivo';

  @override
  String get bugReportSaveShort => 'Salvar';

  @override
  String get bugReportSaved => 'Log salvo no arquivo';

  @override
  String get bugReportSaveFailed => 'Não foi possível salvar o log.';

  @override
  String get bugReportDiscard => 'Descartar';

  @override
  String get bugReportDiscardQuestion => 'Descartar esta gravação?';

  @override
  String get bugReportDiscardBody => 'O log será excluído do celular.';

  @override
  String get bugReportDiscardBodyQueued =>
      'O log será excluído do celular e o envio na fila cancelado.';

  @override
  String bugReportLimit(int minutes) {
    return 'A gravação para sozinha depois de $minutes minutos.';
  }

  @override
  String bugReportLimitReached(int minutes) {
    return 'Gravação finalizada: o limite de $minutes minutos foi atingido.';
  }

  @override
  String bugReportSizeLimitReached(int megabytes) {
    return 'Gravação finalizada: o log atingiu o limite de $megabytes MB.';
  }

  @override
  String get bugReportShow => 'Mostrar';

  @override
  String get bugReportRecoveredHeader => 'Uma gravação sobreviveu a uma falha';

  @override
  String get bugReportRecoveredBody =>
      'O app fechou enquanto gravava. O que ele chegou a escrever ainda está no celular: veja ou descarte.';

  @override
  String get bugReportDestinationFile => 'Salvar em um arquivo';

  @override
  String get bugReportDestinationIssue => 'Reportar no GitHub';

  @override
  String get bugReportDestinationFileBody =>
      'O log é salvo onde você escolher e fica no celular. Você decide se o envia para algum lugar.';

  @override
  String get bugReportDestinationIssueBody =>
      'O log e a sua descrição são publicados como uma issue pública no GitHub, onde qualquer pessoa pode ler e onde ficam para sempre. Revise primeiro o log abaixo.';

  @override
  String get bugReportDescriptionLabel => 'O que deu errado?';

  @override
  String get bugReportDescriptionHint =>
      'O que você estava fazendo, o que esperava e o que aconteceu.';

  @override
  String bugReportDescriptionRequired(int min) {
    return 'Descreva o que deu errado com pelo menos $min caracteres: um log sem descrição quase não serve.';
  }

  @override
  String get bugReportSend => 'Reportar';

  @override
  String get bugReportSending => 'Enviando…';

  @override
  String bugReportSendWaiting(String clock) {
    return 'Envio em $clock';
  }

  @override
  String get bugReportSendWaitingBody =>
      'O relay espaça os envios. Você pode sair desta tela: o envio acontece sozinho.';

  @override
  String get bugReportSent => 'Relatório enviado';

  @override
  String get bugReportSentBody =>
      'Obrigado. A issue está aberta e o log anexado.';

  @override
  String get bugReportOpenIssue => 'Abrir a issue';

  @override
  String get bugReportDone => 'Concluído';

  @override
  String get bugReportSendFailedNotYet =>
      'O relay não está aceitando relatórios agora. Tente mais tarde ou salve o log em um arquivo.';

  @override
  String get bugReportSendFailedRefused =>
      'O relay recusou este relatório. Salve o log em um arquivo e anexe manualmente.';

  @override
  String get bugReportSendFailedDuplicate => 'Isto já foi reportado.';

  @override
  String get bugReportSendFailedUnreachable =>
      'Não foi possível acessar o relay. Verifique a conexão ou salve o log em um arquivo.';

  @override
  String get bugReportSendFailedRejected =>
      'O relay rejeitou este relatório. Salve o log em um arquivo e anexe manualmente.';

  @override
  String get bugReportSendFailedDemo =>
      'O modo de demonstração não publica relatórios. Salve o log em um arquivo.';

  @override
  String get bugReportKindQuestion => 'O que você está reportando?';

  @override
  String get bugReportKindBug => 'Bug';

  @override
  String get bugReportKindChange => 'Mudança';

  @override
  String get bugReportKindFeature => 'Recurso';

  @override
  String get bugReportChangeHeader => 'Pedir uma mudança';

  @override
  String get bugReportChangeBody => 'Algo funciona, mas não como deveria.';

  @override
  String get bugReportChangeLabel => 'O que deve mudar?';

  @override
  String get bugReportChangeHint =>
      'O que faz agora e o que deveria fazer no lugar.';

  @override
  String get bugReportFeatureHeader => 'Pedir um recurso';

  @override
  String get bugReportFeatureBody => 'Algo que o app ainda não faz.';

  @override
  String get bugReportFeatureLabel => 'O que está faltando?';

  @override
  String get bugReportFeatureHint =>
      'O que você quer fazer e por que o app não permite.';

  @override
  String get bugReportRequestPrivacyHeader => 'O que é enviado';

  @override
  String get bugReportRequestWhatYouWrite => 'O que você escrever';

  @override
  String get bugReportRequestVersions => 'Versão do app e do servidor';

  @override
  String get bugReportRequestNoLog => 'Sem log nem gravação';

  @override
  String get bugReportRequestPublic =>
      'Vira uma issue pública no GitHub: qualquer pessoa pode ler e ela fica lá.';

  @override
  String bugReportRequestRequired(int min) {
    return 'Escreva o que você está pedindo com pelo menos $min caracteres: um pedido tão curto não permite agir.';
  }

  @override
  String get bugReportRequestSentBody => 'Obrigado. A issue está aberta.';

  @override
  String get bugReportCancelSend => 'Cancelar envio';

  @override
  String get bugReportRequestFailedNotYet =>
      'O relay não está aceitando relatórios agora. Tente mais tarde.';

  @override
  String get bugReportRequestFailedRefused =>
      'O relay recusou este pedido. Você mesmo pode abrir a issue no GitHub.';

  @override
  String get bugReportRequestFailedUnreachable =>
      'Não foi possível acessar o relay. Verifique a conexão e tente de novo.';

  @override
  String get bugReportRequestFailedDemo =>
      'O modo de demonstração não publica relatórios.';

  @override
  String get bugReportRequestNotPrepared =>
      'O app não conseguiu montar o relatório. Nada foi enviado: tente de novo.';

  @override
  String get bugReportQueuedBug =>
      'Esta contagem regressiva é do relatório de bug que você já enviou.';

  @override
  String get bugReportQueuedChange =>
      'Esta contagem regressiva é do pedido de mudança que você já enviou.';

  @override
  String get bugReportQueuedFeature =>
      'Esta contagem regressiva é do pedido de recurso que você já enviou.';
}
