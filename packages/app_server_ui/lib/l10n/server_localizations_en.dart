// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'server_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class ServerLocalizationsEn extends ServerLocalizations {
  ServerLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get serverNameLabel => 'Name';

  @override
  String get serverAddresses => 'Addresses';

  @override
  String get serverAddress => 'Server address';

  @override
  String get serverDefault => 'Default';

  @override
  String get serverLocal => 'Local';

  @override
  String get serverAddLocal => 'Add local address';

  @override
  String get serverAddLocalNote => 'Used on your home Wi-Fi';

  @override
  String get serverInUse => 'in use';

  @override
  String get serverReasonNotHome =>
      'Local not used: this is not a home network';

  @override
  String get serverReasonNoAnswer => 'Local not used: it did not answer';

  @override
  String get serverReasonNoNetworks => 'Local not used: add a home network';

  @override
  String get serverReasonUnavailable =>
      'Local not used: the Wi-Fi name cannot be read';

  @override
  String get serverNoLocation => 'No location access';

  @override
  String get serverNoBackgroundLocation =>
      'No location access in the background';

  @override
  String get serverAllow => 'Allow';

  @override
  String get serverLocationOff => 'Location is off';

  @override
  String get serverTurnOn => 'Turn on';

  @override
  String get serverHomeNetworks => 'Home Wi-Fi networks';

  @override
  String get serverAddCurrentNetwork => 'Add current network';

  @override
  String get serverTypeNetwork => 'Type a network name';

  @override
  String serverRemoveNetwork(String name) {
    return 'Remove network $name';
  }

  @override
  String get serverNetworkName => 'Network name';

  @override
  String get serverNetworkTooLong => 'Too long: 32 bytes at most';

  @override
  String get serverNetworkDuplicate => 'Already on the list';

  @override
  String get serverAdd => 'Add';

  @override
  String get serverSignOutRemove => 'Sign out and remove';

  @override
  String get serverRemoveTitle => 'Sign out and remove this server?';

  @override
  String get serverRemoveMessage =>
      'This phone forgets the server’s addresses, its home networks and your sign-in.';

  @override
  String get serverLocalTitle => 'Local address';

  @override
  String get serverDefaultTitle => 'Default address';

  @override
  String get serverUrlLabel => 'Address';

  @override
  String get serverUrlInvalid =>
      'Enter a full address, starting with http:// or https://';

  @override
  String get serverProblemNoAnswer =>
      'The server did not answer. Nothing was saved.';

  @override
  String get serverProblemCertificate =>
      'The certificate was not accepted. Nothing was saved.';

  @override
  String get serverProblemGateway =>
      'The login gateway refused. Nothing was saved.';

  @override
  String get serverProblemNotServer =>
      'This address does not answer like your server. Nothing was saved.';

  @override
  String get serverSave => 'Save';

  @override
  String get serverSaveAnyway => 'Save anyway';

  @override
  String get serverRemoveLocal => 'Remove local address';

  @override
  String get serverServers => 'Servers';

  @override
  String get serverAddServer => 'Add server';

  @override
  String get serverManage => 'Manage servers';

  @override
  String get serverLocalInUse => 'Local address';

  @override
  String get serverDefaultInUse => 'Default address';

  @override
  String get serverSelectedLocal => 'Selected · local address';

  @override
  String get serverSelectedDefault => 'Selected · default address';

  @override
  String get serverSelected => 'Selected';

  @override
  String get serverMuted => 'Notifications off';

  @override
  String get serverStepIntro =>
      'Optional: a second address, used only on your home Wi-Fi.';

  @override
  String get serverStepNeedsNetwork => 'Add a home network to save.';

  @override
  String get serverSkip => 'Skip';

  @override
  String get serverLocationTitle => 'Location for home Wi-Fi';

  @override
  String get serverBackgroundTitle => 'Location in the background';

  @override
  String serverLocationMessage(String app, String features) {
    return '$app collects location data to enable $features to use your server\'s home address even when the app is closed or not in use.\n\nAndroid only tells an app the name of your Wi-Fi if it has precise location. $app reads that name to know you are at home. It never reads where you are. The network name stays on your phone and is not sent to anyone.\n\nWithout it, the app uses only your default address.';
  }

  @override
  String serverBackgroundMessage(String app, String features, String option) {
    return '$app collects location data to enable $features to use your server\'s home address even when the app is closed or not in use.\n\nTo see your Wi-Fi name in the background, choose \"$option\" on the next screen. Your position is never read, and the network name stays on your phone.\n\nIf you skip this, your local address is used only while the app is open.';
  }

  @override
  String get serverAllTheTime => 'Allow all the time';

  @override
  String get serverNotNow => 'Not now';

  @override
  String get serverAgree => 'Agree';
}
