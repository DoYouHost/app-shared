import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'usage_localizations_cs.dart';
import 'usage_localizations_de.dart';
import 'usage_localizations_en.dart';
import 'usage_localizations_es.dart';
import 'usage_localizations_fr.dart';
import 'usage_localizations_pl.dart';
import 'usage_localizations_pt.dart';
import 'usage_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of UsageLocalizations
/// returned by `UsageLocalizations.of(context)`.
///
/// Applications need to include `UsageLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/usage_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: UsageLocalizations.localizationsDelegates,
///   supportedLocales: UsageLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the UsageLocalizations.supportedLocales
/// property.
abstract class UsageLocalizations {
  UsageLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static UsageLocalizations of(BuildContext context) {
    return Localizations.of<UsageLocalizations>(context, UsageLocalizations)!;
  }

  static const LocalizationsDelegate<UsageLocalizations> delegate =
      _UsageLocalizationsDelegate();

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

  /// No description provided for @usageSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Usage statistics'**
  String get usageSectionTitle;

  /// No description provided for @usageSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Anonymous usage statistics'**
  String get usageSwitchTitle;

  /// No description provided for @usageDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'What is sent'**
  String get usageDetailsTitle;

  /// No description provided for @usageDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The list and an example'**
  String get usageDetailsSubtitle;

  /// No description provided for @usagePromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Help improve the app?'**
  String get usagePromptTitle;

  /// No description provided for @usagePromptDetails.
  ///
  /// In en, this message translates to:
  /// **'What exactly is sent'**
  String get usagePromptDetails;

  /// No description provided for @usagePromptAllow.
  ///
  /// In en, this message translates to:
  /// **'I agree'**
  String get usagePromptAllow;

  /// No description provided for @usagePromptDecline.
  ///
  /// In en, this message translates to:
  /// **'No, thanks'**
  String get usagePromptDecline;

  /// No description provided for @usageSentHeader.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get usageSentHeader;

  /// No description provided for @usageSentScreens.
  ///
  /// In en, this message translates to:
  /// **'Opened screens'**
  String get usageSentScreens;

  /// No description provided for @usageSentTaps.
  ///
  /// In en, this message translates to:
  /// **'Pressed buttons'**
  String get usageSentTaps;

  /// No description provided for @usageSentWrites.
  ///
  /// In en, this message translates to:
  /// **'Writes the server accepted'**
  String get usageSentWrites;

  /// No description provided for @usageSentSystem.
  ///
  /// In en, this message translates to:
  /// **'App and Android version, language'**
  String get usageSentSystem;

  /// No description provided for @usageSentNote.
  ///
  /// In en, this message translates to:
  /// **'Once a day at most, with no count or time of use.'**
  String get usageSentNote;

  /// No description provided for @usageExampleHeader.
  ///
  /// In en, this message translates to:
  /// **'Example: one day'**
  String get usageExampleHeader;

  /// No description provided for @usageNotSentHeader.
  ///
  /// In en, this message translates to:
  /// **'Not sent'**
  String get usageNotSentHeader;

  /// No description provided for @usageNotSentDevice.
  ///
  /// In en, this message translates to:
  /// **'Phone model'**
  String get usageNotSentDevice;

  /// No description provided for @usageServerNote.
  ///
  /// In en, this message translates to:
  /// **'Counted with Aptabase, open-source software, on the developer\'s own server.'**
  String get usageServerNote;
}

class _UsageLocalizationsDelegate
    extends LocalizationsDelegate<UsageLocalizations> {
  const _UsageLocalizationsDelegate();

  @override
  Future<UsageLocalizations> load(Locale locale) {
    return SynchronousFuture<UsageLocalizations>(
      lookupUsageLocalizations(locale),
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
  bool shouldReload(_UsageLocalizationsDelegate old) => false;
}

UsageLocalizations lookupUsageLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'pt':
      {
        switch (locale.countryCode) {
          case 'BR':
            return UsageLocalizationsPtBr();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'cs':
      return UsageLocalizationsCs();
    case 'de':
      return UsageLocalizationsDe();
    case 'en':
      return UsageLocalizationsEn();
    case 'es':
      return UsageLocalizationsEs();
    case 'fr':
      return UsageLocalizationsFr();
    case 'pl':
      return UsageLocalizationsPl();
    case 'pt':
      return UsageLocalizationsPt();
    case 'zh':
      return UsageLocalizationsZh();
  }

  throw FlutterError(
    'UsageLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
