// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'server_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class ServerLocalizationsZh extends ServerLocalizations {
  ServerLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get serverNameLabel => '名称';

  @override
  String get serverAddresses => '地址';

  @override
  String get serverAddress => '服务器地址';

  @override
  String get serverDefault => '默认';

  @override
  String get serverLocal => '本地';

  @override
  String get serverAddLocal => '添加本地地址';

  @override
  String get serverAddLocalNote => '在家庭 Wi-Fi 下使用';

  @override
  String get serverInUse => '使用中';

  @override
  String get serverReasonNotHome => '未使用本地地址：当前不是家庭网络';

  @override
  String get serverReasonNoAnswer => '未使用本地地址：没有响应';

  @override
  String get serverReasonNoNetworks => '未使用本地地址：请添加家庭网络';

  @override
  String get serverReasonUnavailable => '未使用本地地址：无法读取 Wi-Fi 名称';

  @override
  String get serverNoLocation => '没有位置权限';

  @override
  String get serverNoBackgroundLocation => '没有后台位置权限';

  @override
  String get serverAllow => '允许';

  @override
  String get serverLocationOff => '定位已关闭';

  @override
  String get serverTurnOn => '开启';

  @override
  String get serverHomeNetworks => '家庭 Wi-Fi 网络';

  @override
  String get serverAddCurrentNetwork => '添加当前网络';

  @override
  String get serverTypeNetwork => '输入网络名称';

  @override
  String serverRemoveNetwork(String name) {
    return '移除网络 $name';
  }

  @override
  String get serverNetworkName => '网络名称';

  @override
  String get serverNetworkTooLong => '过长：最多 32 字节';

  @override
  String get serverNetworkDuplicate => '已在列表中';

  @override
  String get serverAdd => '添加';

  @override
  String get serverSignOutRemove => '退出并移除';

  @override
  String get serverRemoveTitle => '退出并移除此服务器？';

  @override
  String get serverRemoveMessage => '此手机将删除该服务器的地址、家庭网络和你的登录信息。';

  @override
  String get serverLocalTitle => '本地地址';

  @override
  String get serverDefaultTitle => '默认地址';

  @override
  String get serverUrlLabel => '地址';

  @override
  String get serverUrlInvalid => '请输入以 http:// 或 https:// 开头的完整地址';

  @override
  String get serverPlainHttpTitle => '连接未加密';

  @override
  String get serverPlainHttpBody => '网络中的其他人可能会看到你的登录信息。';

  @override
  String get serverProblemNoAnswer => '服务器没有响应。未保存任何内容。';

  @override
  String get serverProblemCertificate => '证书未被接受。未保存任何内容。';

  @override
  String get serverProblemGateway => '登录网关拒绝了请求。未保存任何内容。';

  @override
  String get serverProblemNotServer => '此地址的响应与你的服务器不符。未保存任何内容。';

  @override
  String get serverSave => '保存';

  @override
  String get serverSaveAnyway => '仍然保存';

  @override
  String get serverRemoveLocal => '移除本地地址';

  @override
  String get serverServers => '服务器';

  @override
  String get serverAddServer => '添加服务器';

  @override
  String get serverManage => '管理服务器';

  @override
  String get serverLocalInUse => '本地地址';

  @override
  String get serverDefaultInUse => '默认地址';

  @override
  String get serverSelectedLocal => '已选择 · 本地地址';

  @override
  String get serverSelectedDefault => '已选择 · 默认地址';

  @override
  String get serverSelected => '已选择';

  @override
  String get serverMuted => '通知已关闭';

  @override
  String get serverStepIntro => '可选：第二个地址，仅在家庭 Wi-Fi 下使用。';

  @override
  String get serverStepNeedsNetwork => '添加家庭网络后才能保存。';

  @override
  String get serverSkip => '跳过';

  @override
  String get serverLocationTitle => '识别你的家庭 Wi-Fi？';

  @override
  String get serverBackgroundTitle => '应用关闭时也使用？';

  @override
  String serverLocationMessage(String app) {
    return 'Android 只允许拥有位置权限的应用读取 Wi-Fi 名称。$app 根据该名称判断何时使用服务器的家庭地址，即使应用已关闭或未在使用。\n\n此权限不会用于确定或发送你的位置。';
  }

  @override
  String serverBackgroundMessage(String app, String features, String option) {
    return '在下一个界面选择“$option”。\n\n有了后台位置权限，$features在应用已关闭或未在使用时也能使用家庭地址。$app 只读取 Wi-Fi 名称。此权限不会用于确定或发送你的位置。';
  }

  @override
  String get serverAllTheTime => '始终允许';

  @override
  String get serverNotNow => '暂不';

  @override
  String get serverAgree => '同意';
}
