// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'gateway_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class GatewayLocalizationsEn extends GatewayLocalizations {
  GatewayLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get gatewayFormTitle => 'Fixed gateway credentials';

  @override
  String get gatewayFormKind => 'Gateway type';

  @override
  String get gatewayFormOther => 'Other';

  @override
  String get gatewayFormUserName => 'User name';

  @override
  String get gatewayFormPassword => 'Password';

  @override
  String get gatewayFormAppPassword => 'App password';

  @override
  String get gatewayFormClientId => 'Client ID';

  @override
  String get gatewayFormClientSecret => 'Client secret';

  @override
  String get gatewayFormTokenId => 'Access token ID';

  @override
  String get gatewayFormToken => 'Access token';

  @override
  String get gatewayFormHeaderName => 'Header name';

  @override
  String get gatewayFormHeaderValue => 'Value';

  @override
  String get gatewayFormNoteAuthentik =>
      'Your usual password will not work. Create an app password in your Authentik account settings.';

  @override
  String get gatewayFormNoteSecondFactor =>
      'Does not work for an account with a second factor.';

  @override
  String get gatewayFormNoteOauth2Proxy =>
      'Only for users in oauth2-proxy\'s htpasswd file.';

  @override
  String get gatewayFormNoteCloudflare =>
      'Create a service token in Cloudflare Zero Trust.';

  @override
  String get gatewayFormNotePangolin =>
      'Create a shareable link in Pangolin and use its access token.';

  @override
  String get gatewayFormNoteOther => 'Both are in your gateway\'s settings.';

  @override
  String get gatewayFormPasswordSignIn =>
      'This gateway needs the header your password sign-in uses. Switch to an API key first.';

  @override
  String get gatewayFormRefused => 'The gateway refused these credentials.';

  @override
  String get gatewayFormNoAnswer =>
      'The server did not answer. Nothing was saved.';

  @override
  String get gatewayFormSave => 'Save and connect';

  @override
  String get gatewayFormErrorName => 'Not a valid header name.';

  @override
  String get gatewayFormErrorReserved =>
      'The connection needs this header itself.';

  @override
  String get gatewayFormErrorValue =>
      'Contains a character that cannot be sent.';

  @override
  String get gatewayFormErrorColon => 'A user name cannot contain a colon.';
}
