/// The screens of `app_gateway`.
///
/// The application puts `GatewayLocalizations.delegate` in its
/// `MaterialApp.localizationsDelegates`, beside material_ui's
/// `GlobalMaterialLocalizations.delegates`, and opens [showGatewayFormSheet]
/// with its own way to try a credential and to keep it.
library;

import 'src/gateway_form_sheet.dart';

export 'l10n/gateway_localizations.dart';
export 'src/gateway_form_sheet.dart';
