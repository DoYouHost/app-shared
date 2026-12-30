import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'gateway_localizations_cs.dart';
import 'gateway_localizations_de.dart';
import 'gateway_localizations_en.dart';
import 'gateway_localizations_es.dart';
import 'gateway_localizations_fr.dart';
import 'gateway_localizations_pl.dart';
import 'gateway_localizations_pt.dart';
import 'gateway_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of GatewayLocalizations
/// returned by `GatewayLocalizations.of(context)`.
///
/// Applications need to include `GatewayLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/gateway_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: GatewayLocalizations.localizationsDelegates,
///   supportedLocales: GatewayLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the GatewayLocalizations.supportedLocales
/// property.
abstract class GatewayLocalizations {
  GatewayLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static GatewayLocalizations of(BuildContext context) {
    return Localizations.of<GatewayLocalizations>(
      context,
      GatewayLocalizations,
    )!;
  }

  static const LocalizationsDelegate<GatewayLocalizations> delegate =
      _GatewayLocalizationsDelegate();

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

  /// No description provided for @gatewayFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Fixed gateway credentials'**
  String get gatewayFormTitle;

  /// No description provided for @gatewayFormKind.
  ///
  /// In en, this message translates to:
  /// **'Gateway type'**
  String get gatewayFormKind;

  /// No description provided for @gatewayFormOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get gatewayFormOther;

  /// No description provided for @gatewayFormUserName.
  ///
  /// In en, this message translates to:
  /// **'User name'**
  String get gatewayFormUserName;

  /// No description provided for @gatewayFormPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get gatewayFormPassword;

  /// No description provided for @gatewayFormAppPassword.
  ///
  /// In en, this message translates to:
  /// **'App password'**
  String get gatewayFormAppPassword;

  /// No description provided for @gatewayFormClientId.
  ///
  /// In en, this message translates to:
  /// **'Client ID'**
  String get gatewayFormClientId;

  /// No description provided for @gatewayFormClientSecret.
  ///
  /// In en, this message translates to:
  /// **'Client secret'**
  String get gatewayFormClientSecret;

  /// No description provided for @gatewayFormTokenId.
  ///
  /// In en, this message translates to:
  /// **'Access token ID'**
  String get gatewayFormTokenId;

  /// No description provided for @gatewayFormToken.
  ///
  /// In en, this message translates to:
  /// **'Access token'**
  String get gatewayFormToken;

  /// No description provided for @gatewayFormHeaderName.
  ///
  /// In en, this message translates to:
  /// **'Header name'**
  String get gatewayFormHeaderName;

  /// No description provided for @gatewayFormHeaderValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get gatewayFormHeaderValue;

  /// No description provided for @gatewayFormNoteAuthentik.
  ///
  /// In en, this message translates to:
  /// **'Your usual password will not work. Create an app password in your Authentik account settings.'**
  String get gatewayFormNoteAuthentik;

  /// No description provided for @gatewayFormNoteSecondFactor.
  ///
  /// In en, this message translates to:
  /// **'Does not work for an account with a second factor.'**
  String get gatewayFormNoteSecondFactor;

  /// No description provided for @gatewayFormNoteOauth2Proxy.
  ///
  /// In en, this message translates to:
  /// **'Only for users in oauth2-proxy\'s htpasswd file.'**
  String get gatewayFormNoteOauth2Proxy;

  /// No description provided for @gatewayFormNoteCloudflare.
  ///
  /// In en, this message translates to:
  /// **'Create a service token in Cloudflare Zero Trust.'**
  String get gatewayFormNoteCloudflare;

  /// No description provided for @gatewayFormNotePangolin.
  ///
  /// In en, this message translates to:
  /// **'Create a shareable link in Pangolin and use its access token.'**
  String get gatewayFormNotePangolin;

  /// No description provided for @gatewayFormNoteOther.
  ///
  /// In en, this message translates to:
  /// **'Both are in your gateway\'s settings.'**
  String get gatewayFormNoteOther;

  /// No description provided for @gatewayFormPasswordSignIn.
  ///
  /// In en, this message translates to:
  /// **'This gateway needs the header your password sign-in uses. Switch to an API key first.'**
  String get gatewayFormPasswordSignIn;

  /// No description provided for @gatewayFormRefused.
  ///
  /// In en, this message translates to:
  /// **'The gateway refused these credentials.'**
  String get gatewayFormRefused;

  /// No description provided for @gatewayFormNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'The server did not answer. Nothing was saved.'**
  String get gatewayFormNoAnswer;

  /// No description provided for @gatewayFormSave.
  ///
  /// In en, this message translates to:
  /// **'Save and connect'**
  String get gatewayFormSave;

  /// No description provided for @gatewayFormErrorName.
  ///
  /// In en, this message translates to:
  /// **'Not a valid header name.'**
  String get gatewayFormErrorName;

  /// No description provided for @gatewayFormErrorReserved.
  ///
  /// In en, this message translates to:
  /// **'The connection needs this header itself.'**
  String get gatewayFormErrorReserved;

  /// No description provided for @gatewayFormErrorValue.
  ///
  /// In en, this message translates to:
  /// **'Contains a character that cannot be sent.'**
  String get gatewayFormErrorValue;

  /// No description provided for @gatewayFormErrorColon.
  ///
  /// In en, this message translates to:
  /// **'A user name cannot contain a colon.'**
  String get gatewayFormErrorColon;
}

class _GatewayLocalizationsDelegate
    extends LocalizationsDelegate<GatewayLocalizations> {
  const _GatewayLocalizationsDelegate();

  @override
  Future<GatewayLocalizations> load(Locale locale) {
    return SynchronousFuture<GatewayLocalizations>(
      lookupGatewayLocalizations(locale),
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
  bool shouldReload(_GatewayLocalizationsDelegate old) => false;
}

GatewayLocalizations lookupGatewayLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'pt':
      {
        switch (locale.countryCode) {
          case 'BR':
            return GatewayLocalizationsPtBr();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'cs':
      return GatewayLocalizationsCs();
    case 'de':
      return GatewayLocalizationsDe();
    case 'en':
      return GatewayLocalizationsEn();
    case 'es':
      return GatewayLocalizationsEs();
    case 'fr':
      return GatewayLocalizationsFr();
    case 'pl':
      return GatewayLocalizationsPl();
    case 'pt':
      return GatewayLocalizationsPt();
    case 'zh':
      return GatewayLocalizationsZh();
  }

  throw FlutterError(
    'GatewayLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
