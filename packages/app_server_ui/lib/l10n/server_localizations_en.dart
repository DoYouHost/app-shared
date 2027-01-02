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
  String get serverPlainHttpTitle => 'Connection not encrypted';

  @override
  String get serverPlainHttpBody =>
      'Someone on the network can see your sign-in.';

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
  String get serverLocationTitle => 'Recognise your home Wi-Fi?';

  @override
  String get serverBackgroundTitle => 'Also when the app is closed?';

  @override
  String serverLocationMessage(String app) {
    return 'Android lets an app read the Wi-Fi name only with location access. $app uses the name to know when to use your server\'s home address, even when the app is closed or not in use.\n\nThis access is not used to find or send your location.';
  }

  @override
  String serverBackgroundMessage(String app, String features, String option) {
    return 'On the next screen, choose \"$option\".\n\nLocation access in the background lets $features use the home address when the app is closed or not in use. $app reads only the Wi-Fi name. This access is not used to find or send your location.';
  }

  @override
  String get serverAllTheTime => 'Allow all the time';

  @override
  String get serverNotNow => 'Not now';

  @override
  String get serverAgree => 'Agree';
}
