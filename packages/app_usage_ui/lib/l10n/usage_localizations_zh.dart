// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'usage_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class UsageLocalizationsZh extends UsageLocalizations {
  UsageLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get usageSectionTitle => '使用统计';

  @override
  String get usageSwitchTitle => '匿名使用统计';

  @override
  String get usageDetailsTitle => '发送的内容';

  @override
  String get usageDetailsSubtitle => '清单和示例';

  @override
  String get usagePromptTitle => '帮助改进应用？';

  @override
  String get usagePromptDetails => '具体发送哪些内容';

  @override
  String get usagePromptAllow => '同意';

  @override
  String get usagePromptDecline => '不用了';

  @override
  String get usageSentHeader => '发送';

  @override
  String get usageSentScreens => '打开过的界面';

  @override
  String get usageSentTaps => '按下过的按钮';

  @override
  String get usageSentWrites => '服务器接受的写入操作';

  @override
  String get usageSentSystem => '应用和 Android 版本、语言';

  @override
  String get usageSentNote => '每天最多一次，不含次数和使用时间。';

  @override
  String get usageExampleHeader => '示例：一天';

  @override
  String get usageNotSentHeader => '不发送';

  @override
  String get usageNotSentDevice => '手机型号';

  @override
  String get usageServerNote => '使用开源软件 Aptabase 统计，数据保存在开发者自己的服务器上。';
}
