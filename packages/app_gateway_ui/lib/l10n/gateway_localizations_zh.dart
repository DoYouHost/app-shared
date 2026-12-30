// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'gateway_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class GatewayLocalizationsZh extends GatewayLocalizations {
  GatewayLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get gatewayFormTitle => '网关固定凭据';

  @override
  String get gatewayFormKind => '网关类型';

  @override
  String get gatewayFormOther => '其他';

  @override
  String get gatewayFormUserName => '用户名';

  @override
  String get gatewayFormPassword => '密码';

  @override
  String get gatewayFormAppPassword => '应用专用密码';

  @override
  String get gatewayFormClientId => '客户端 ID';

  @override
  String get gatewayFormClientSecret => '客户端密钥';

  @override
  String get gatewayFormTokenId => '访问令牌 ID';

  @override
  String get gatewayFormToken => '访问令牌';

  @override
  String get gatewayFormHeaderName => '请求头名称';

  @override
  String get gatewayFormHeaderValue => '值';

  @override
  String get gatewayFormNoteAuthentik => '常用密码无法使用。请在 Authentik 账户设置中创建应用专用密码。';

  @override
  String get gatewayFormNoteSecondFactor => '不适用于启用了第二验证因素的账户。';

  @override
  String get gatewayFormNoteOauth2Proxy =>
      '仅适用于 oauth2-proxy 的 htpasswd 文件中的用户。';

  @override
  String get gatewayFormNoteCloudflare => '请在 Cloudflare Zero Trust 中创建服务令牌。';

  @override
  String get gatewayFormNotePangolin => '请在 Pangolin 中创建分享链接并使用其访问令牌。';

  @override
  String get gatewayFormNoteOther => '两者都可在网关设置中找到。';

  @override
  String get gatewayFormPasswordSignIn => '此网关需要占用密码登录所用的请求头。请先改用 API 密钥。';

  @override
  String get gatewayFormRefused => '网关拒绝了这些凭据。';

  @override
  String get gatewayFormNoAnswer => '服务器没有响应。未保存任何内容。';

  @override
  String get gatewayFormSave => '保存并连接';

  @override
  String get gatewayFormErrorName => '请求头名称无效。';

  @override
  String get gatewayFormErrorReserved => '连接本身需要使用此请求头。';

  @override
  String get gatewayFormErrorValue => '包含无法发送的字符。';

  @override
  String get gatewayFormErrorColon => '用户名不能包含冒号。';
}
