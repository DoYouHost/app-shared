import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'server_localizations_cs.dart';
import 'server_localizations_de.dart';
import 'server_localizations_en.dart';
import 'server_localizations_es.dart';
import 'server_localizations_fr.dart';
import 'server_localizations_pl.dart';
import 'server_localizations_pt.dart';
import 'server_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of ServerLocalizations
/// returned by `ServerLocalizations.of(context)`.
///
/// Applications need to include `ServerLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/server_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: ServerLocalizations.localizationsDelegates,
///   supportedLocales: ServerLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the ServerLocalizations.supportedLocales
/// property.
abstract class ServerLocalizations {
  ServerLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static ServerLocalizations of(BuildContext context) {
    return Localizations.of<ServerLocalizations>(context, ServerLocalizations)!;
  }

  static const LocalizationsDelegate<ServerLocalizations> delegate =
      _ServerLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('cs'),
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('pl'),
    Locale('pt'),
    Locale('pt', 'BR'),
    Locale('zh'),
  ];

  /// No description provided for @serverNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get serverNameLabel;

  /// No description provided for @serverAddresses.
  ///
  /// In en, this message translates to:
  /// **'Addresses'**
  String get serverAddresses;

  /// No description provided for @serverAddress.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get serverAddress;

  /// No description provided for @serverDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get serverDefault;

  /// No description provided for @serverLocal.
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get serverLocal;

  /// No description provided for @serverAddLocal.
  ///
  /// In en, this message translates to:
  /// **'Add local address'**
  String get serverAddLocal;

  /// No description provided for @serverAddLocalNote.
  ///
  /// In en, this message translates to:
  /// **'Used on your home Wi-Fi'**
  String get serverAddLocalNote;

  /// No description provided for @serverInUse.
  ///
  /// In en, this message translates to:
  /// **'in use'**
  String get serverInUse;

  /// No description provided for @serverReasonNotHome.
  ///
  /// In en, this message translates to:
  /// **'Local not used: this is not a home network'**
  String get serverReasonNotHome;

  /// No description provided for @serverReasonNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'Local not used: it did not answer'**
  String get serverReasonNoAnswer;

  /// No description provided for @serverReasonNoNetworks.
  ///
  /// In en, this message translates to:
  /// **'Local not used: add a home network'**
  String get serverReasonNoNetworks;

  /// No description provided for @serverReasonUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Local not used: the Wi-Fi name cannot be read'**
  String get serverReasonUnavailable;

  /// No description provided for @serverNoLocation.
  ///
  /// In en, this message translates to:
  /// **'No location access'**
  String get serverNoLocation;

  /// No description provided for @serverNoBackgroundLocation.
  ///
  /// In en, this message translates to:
  /// **'No location access in the background'**
  String get serverNoBackgroundLocation;

  /// No description provided for @serverAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get serverAllow;

  /// No description provided for @serverLocationOff.
  ///
  /// In en, this message translates to:
  /// **'Location is off'**
  String get serverLocationOff;

  /// No description provided for @serverTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get serverTurnOn;

  /// No description provided for @serverHomeNetworks.
  ///
  /// In en, this message translates to:
  /// **'Home Wi-Fi networks'**
  String get serverHomeNetworks;

  /// No description provided for @serverAddCurrentNetwork.
  ///
  /// In en, this message translates to:
  /// **'Add current network'**
  String get serverAddCurrentNetwork;

  /// No description provided for @serverTypeNetwork.
  ///
  /// In en, this message translates to:
  /// **'Type a network name'**
  String get serverTypeNetwork;

  /// No description provided for @serverRemoveNetwork.
  ///
  /// In en, this message translates to:
  /// **'Remove network {name}'**
  String serverRemoveNetwork(String name);

  /// No description provided for @serverNetworkName.
  ///
  /// In en, this message translates to:
  /// **'Network name'**
  String get serverNetworkName;

  /// No description provided for @serverNetworkTooLong.
  ///
  /// In en, this message translates to:
  /// **'Too long: 32 bytes at most'**
  String get serverNetworkTooLong;

  /// No description provided for @serverNetworkDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Already on the list'**
  String get serverNetworkDuplicate;

  /// No description provided for @serverAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get serverAdd;

  /// No description provided for @serverSignOutRemove.
  ///
  /// In en, this message translates to:
  /// **'Sign out and remove'**
  String get serverSignOutRemove;

  /// No description provided for @serverRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out and remove this server?'**
  String get serverRemoveTitle;

  /// No description provided for @serverRemoveMessage.
  ///
  /// In en, this message translates to:
  /// **'This phone forgets the server’s addresses, its home networks and your sign-in.'**
  String get serverRemoveMessage;

  /// No description provided for @serverLocalTitle.
  ///
  /// In en, this message translates to:
  /// **'Local address'**
  String get serverLocalTitle;

  /// No description provided for @serverDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Default address'**
  String get serverDefaultTitle;

  /// No description provided for @serverUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get serverUrlLabel;

  /// No description provided for @serverUrlInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a full address, starting with http:// or https://'**
  String get serverUrlInvalid;

  /// No description provided for @serverPlainHttpTitle.
  ///
  /// In en, this message translates to:
  /// **'Connection not encrypted'**
  String get serverPlainHttpTitle;

  /// No description provided for @serverPlainHttpBody.
  ///
  /// In en, this message translates to:
  /// **'Someone on the network can see your sign-in.'**
  String get serverPlainHttpBody;

  /// No description provided for @serverProblemNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'The server did not answer. Nothing was saved.'**
  String get serverProblemNoAnswer;

  /// No description provided for @serverProblemCertificate.
  ///
  /// In en, this message translates to:
  /// **'The certificate was not accepted. Nothing was saved.'**
  String get serverProblemCertificate;

  /// No description provided for @serverProblemGateway.
  ///
  /// In en, this message translates to:
  /// **'The login gateway refused. Nothing was saved.'**
  String get serverProblemGateway;

  /// No description provided for @serverProblemNotServer.
  ///
  /// In en, this message translates to:
  /// **'This address does not answer like your server. Nothing was saved.'**
  String get serverProblemNotServer;

  /// No description provided for @serverSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get serverSave;

  /// No description provided for @serverSaveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Save anyway'**
  String get serverSaveAnyway;

  /// No description provided for @serverRemoveLocal.
  ///
  /// In en, this message translates to:
  /// **'Remove local address'**
  String get serverRemoveLocal;

  /// No description provided for @serverServers.
  ///
  /// In en, this message translates to:
  /// **'Servers'**
  String get serverServers;

  /// No description provided for @serverAddServer.
  ///
  /// In en, this message translates to:
  /// **'Add server'**
  String get serverAddServer;

  /// No description provided for @serverManage.
  ///
  /// In en, this message translates to:
  /// **'Manage servers'**
  String get serverManage;

  /// No description provided for @serverLocalInUse.
  ///
  /// In en, this message translates to:
  /// **'Local address'**
  String get serverLocalInUse;

  /// No description provided for @serverDefaultInUse.
  ///
  /// In en, this message translates to:
  /// **'Default address'**
  String get serverDefaultInUse;

  /// No description provided for @serverSelectedLocal.
  ///
  /// In en, this message translates to:
  /// **'Selected · local address'**
  String get serverSelectedLocal;

  /// No description provided for @serverSelectedDefault.
  ///
  /// In en, this message translates to:
  /// **'Selected · default address'**
  String get serverSelectedDefault;

  /// No description provided for @serverSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get serverSelected;

  /// No description provided for @serverMuted.
  ///
  /// In en, this message translates to:
  /// **'Notifications off'**
  String get serverMuted;

  /// No description provided for @serverStepIntro.
  ///
  /// In en, this message translates to:
  /// **'Optional: a second address, used only on your home Wi-Fi.'**
  String get serverStepIntro;

  /// No description provided for @serverStepNeedsNetwork.
  ///
  /// In en, this message translates to:
  /// **'Add a home network to save.'**
  String get serverStepNeedsNetwork;

  /// No description provided for @serverSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get serverSkip;

  /// No description provided for @serverLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Recognise your home Wi-Fi?'**
  String get serverLocationTitle;

  /// No description provided for @serverBackgroundTitle.
  ///
  /// In en, this message translates to:
  /// **'Also when the app is closed?'**
  String get serverBackgroundTitle;

  /// No description provided for @serverLocationMessage.
  ///
  /// In en, this message translates to:
  /// **'Android lets an app read the Wi-Fi name only with location access. {app} uses the name to know when to use your server\'s home address, even when the app is closed or not in use.\n\nThis access is not used to find or send your location.'**
  String serverLocationMessage(String app);

  /// No description provided for @serverBackgroundMessage.
  ///
  /// In en, this message translates to:
  /// **'On the next screen, choose \"{option}\".\n\nLocation access in the background lets {features} use the home address when the app is closed or not in use. {app} reads only the Wi-Fi name. This access is not used to find or send your location.'**
  String serverBackgroundMessage(String app, String features, String option);

  /// No description provided for @serverAllTheTime.
  ///
  /// In en, this message translates to:
  /// **'Allow all the time'**
  String get serverAllTheTime;

  /// No description provided for @serverNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get serverNotNow;

  /// No description provided for @serverAgree.
  ///
  /// In en, this message translates to:
  /// **'Agree'**
  String get serverAgree;
}

class _ServerLocalizationsDelegate
    extends LocalizationsDelegate<ServerLocalizations> {
  const _ServerLocalizationsDelegate();

  @override
  Future<ServerLocalizations> load(Locale locale) {
    return SynchronousFuture<ServerLocalizations>(
      lookupServerLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'cs',
    'de',
    'en',
    'es',
    'fr',
    'pl',
    'pt',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_ServerLocalizationsDelegate old) => false;
}

ServerLocalizations lookupServerLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'pt':
      {
        switch (locale.countryCode) {
          case 'BR':
            return ServerLocalizationsPtBr();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'cs':
      return ServerLocalizationsCs();
    case 'de':
      return ServerLocalizationsDe();
    case 'en':
      return ServerLocalizationsEn();
    case 'es':
      return ServerLocalizationsEs();
    case 'fr':
      return ServerLocalizationsFr();
    case 'pl':
      return ServerLocalizationsPl();
    case 'pt':
      return ServerLocalizationsPt();
    case 'zh':
      return ServerLocalizationsZh();
  }

  throw FlutterError(
    'ServerLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
