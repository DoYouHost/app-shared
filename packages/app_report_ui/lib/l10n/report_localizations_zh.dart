// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'report_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class ReportLocalizationsZh extends ReportLocalizations {
  ReportLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get bugReportTitle => '反馈问题或建议';

  @override
  String get bugReportIntroHeader => '使用方法';

  @override
  String get bugReportStepRecord => '开始录制';

  @override
  String get bugReportStepReproduce => '复现问题';

  @override
  String get bugReportStepFinish => '回到这里完成';

  @override
  String get bugReportReviewFirst => '内容离开手机前，你可以全部过目。';

  @override
  String get bugReportPrivacyHeader => '日志里记录什么';

  @override
  String get bugReportStart => '开始录制';

  @override
  String get bugReportRecordingHeader => '正在录制';

  @override
  String get bugReportRecordingBody =>
      '返回应用并复现问题。录制条会一直跟着你——如果挡住内容，可以拖到一边或收起，并用它标记出错的时刻和结束录制。';

  @override
  String get bugReportMark => '标记此刻';

  @override
  String get bugReportMarked => '已标记';

  @override
  String get bugReportStop => '结束录制';

  @override
  String get bugReportStopShort => '结束';

  @override
  String get bugReportBannerLabel => '录制中';

  @override
  String get bugReportBarMove => '移动录制条';

  @override
  String get bugReportBarCollapse => '收起录制条';

  @override
  String get bugReportBarExpand => '展开录制条';

  @override
  String get bugReportReviewHeader => '发送前检查';

  @override
  String get bugReportReviewBody =>
      '这是录制到的全部内容。请通读一遍——在下方选择是仅保存在手机上，还是作为公开议题发出。';

  @override
  String bugReportSummary(int records, int errors, int warnings) {
    return '$records 条记录 · $errors 个错误 · $warnings 个警告';
  }

  @override
  String bugReportMarkers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已标记 $count 处',
    );
    return '$_temp0';
  }

  @override
  String get bugReportTruncated => '本次录制时间较长，最早的记录已被丢弃。';

  @override
  String get bugReportEmpty => '未录制到任何内容。';

  @override
  String get bugReportShowRaw => '显示原始日志';

  @override
  String get bugReportHideRaw => '隐藏原始日志';

  @override
  String bugReportRawClipped(int kb) {
    return '此处不显示前 $kb kB。保存的文件包含完整会话。';
  }

  @override
  String get bugReportSave => '保存到文件';

  @override
  String get bugReportSaveShort => '保存';

  @override
  String get bugReportSaved => '日志已保存到文件';

  @override
  String get bugReportSaveFailed => '无法保存日志。';

  @override
  String get bugReportDiscard => '丢弃';

  @override
  String get bugReportDiscardQuestion => '丢弃这次录制？';

  @override
  String get bugReportDiscardBody => '日志将从手机中删除。';

  @override
  String get bugReportDiscardBodyQueued => '日志将从手机中删除，排队中的报告也会取消。';

  @override
  String bugReportLimit(int minutes) {
    return '录制会在 $minutes 分钟后自动停止。';
  }

  @override
  String bugReportLimitReached(int minutes) {
    return '录制已结束——达到 $minutes 分钟上限。';
  }

  @override
  String bugReportSizeLimitReached(int megabytes) {
    return '录制已结束——日志达到 $megabytes MB 上限。';
  }

  @override
  String get bugReportShow => '查看';

  @override
  String get bugReportRecoveredHeader => '崩溃前的录制仍在';

  @override
  String get bugReportRecoveredBody => '应用在录制时关闭了。已写入的内容仍在手机上——可以查看，也可以丢弃。';

  @override
  String get bugReportDestinationFile => '保存到文件';

  @override
  String get bugReportDestinationIssue => '在 GitHub 上反馈';

  @override
  String get bugReportDestinationFileBody => '日志保存到你选择的位置并留在手机上。是否发给别人由你决定。';

  @override
  String get bugReportDestinationIssueBody =>
      '日志和你的描述会作为公开议题发布到 GitHub，任何人都能查看，且会永久保留。请先检查下方的日志。';

  @override
  String get bugReportDescriptionLabel => '出了什么问题？';

  @override
  String get bugReportDescriptionHint => '你当时在做什么、期望发生什么、实际发生了什么。';

  @override
  String bugReportDescriptionRequired(int min) {
    return '请用至少 $min 个字符说明问题——没有描述的日志几乎无法使用。';
  }

  @override
  String get bugReportSend => '提交';

  @override
  String get bugReportSending => '正在发送…';

  @override
  String bugReportSendWaiting(String clock) {
    return '$clock 后发送';
  }

  @override
  String get bugReportSendWaitingBody => '中继服务会错开各条报告的发送时间。你可以离开此页面，它会自动发出。';

  @override
  String get bugReportSent => '报告已发送';

  @override
  String get bugReportSentBody => '谢谢。议题已创建，日志已附上。';

  @override
  String get bugReportOpenIssue => '打开议题';

  @override
  String get bugReportDone => '完成';

  @override
  String get bugReportSendFailedNotYet => '中继服务暂时不接收报告。请稍后再试，或将日志保存到文件。';

  @override
  String get bugReportSendFailedRefused => '中继服务拒绝了这条报告。请将日志保存到文件后自行附上。';

  @override
  String get bugReportSendFailedDuplicate => '这个问题已经提交过。';

  @override
  String get bugReportSendFailedUnreachable => '无法连接中继服务。请检查网络，或将日志保存到文件。';

  @override
  String get bugReportSendFailedRejected => '中继服务未接受这条报告。请将日志保存到文件后自行附上。';

  @override
  String get bugReportSendFailedDemo => '演示模式不会发布报告。请将日志保存到文件。';

  @override
  String get bugReportKindQuestion => '你要反馈什么？';

  @override
  String get bugReportKindBug => '问题';

  @override
  String get bugReportKindChange => '改进';

  @override
  String get bugReportKindFeature => '新功能';

  @override
  String get bugReportChangeHeader => '提出改进';

  @override
  String get bugReportChangeBody => '功能可用，但方式不理想。';

  @override
  String get bugReportChangeLabel => '应该怎么改？';

  @override
  String get bugReportChangeHint => '现在是怎样的，应该变成怎样。';

  @override
  String get bugReportFeatureHeader => '提出新功能';

  @override
  String get bugReportFeatureBody => '应用目前还做不到的事。';

  @override
  String get bugReportFeatureLabel => '缺少什么？';

  @override
  String get bugReportFeatureHint => '你想做什么，应用为什么做不到。';

  @override
  String get bugReportRequestPrivacyHeader => '将发送的内容';

  @override
  String get bugReportRequestWhatYouWrite => '你写下的内容';

  @override
  String get bugReportRequestVersions => '应用和服务器版本';

  @override
  String get bugReportRequestNoLog => '不含日志，不做录制';

  @override
  String get bugReportRequestPublic => '它会成为 GitHub 上的公开议题，任何人都能查看，且会一直保留。';

  @override
  String bugReportRequestRequired(int min) {
    return '请用至少 $min 个字符写明你的需求——太短的内容无法处理。';
  }

  @override
  String get bugReportRequestSentBody => '谢谢。议题已创建。';

  @override
  String get bugReportCancelSend => '取消发送';

  @override
  String get bugReportRequestFailedNotYet => '中继服务暂时不接收报告。请稍后再试。';

  @override
  String get bugReportRequestFailedRefused =>
      '中继服务拒绝了这条请求。你可以自行在 GitHub 上创建议题。';

  @override
  String get bugReportRequestFailedUnreachable => '无法连接中继服务。请检查网络后重试。';

  @override
  String get bugReportRequestFailedDemo => '演示模式不会发布报告。';

  @override
  String get bugReportRequestNotPrepared => '应用无法生成报告。未发送任何内容——请重试。';

  @override
  String get bugReportQueuedBug => '这个倒计时属于你已提交的问题报告。';

  @override
  String get bugReportQueuedChange => '这个倒计时属于你已提交的改进请求。';

  @override
  String get bugReportQueuedFeature => '这个倒计时属于你已提交的功能请求。';
}
