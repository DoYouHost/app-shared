/// The screens of `app_server`.
///
/// The application puts `ServerLocalizations.delegate` in its
/// `MaterialApp.localizationsDelegates`, beside material_ui's
/// `GlobalMaterialLocalizations.delegates`. Everything takes plain values and
/// answers through callbacks; nothing here stores, probes or calls a plugin.
///
/// Each widget takes an `area`, the prefix of its diagnostic ids. No id carries
/// a network name, an address or a server name.
library;

export 'l10n/server_localizations.dart';
export 'src/address_sheet.dart';
export 'src/checked_url.dart' show AddressCheckProblem, serverUrlOf;
export 'src/home_networks.dart';
export 'src/home_wifi_flow.dart';
export 'src/local_address_step.dart';
export 'src/plain_http_banner.dart';
export 'src/row.dart' show ServerRow;
export 'src/server_list.dart';
export 'src/server_page.dart';
