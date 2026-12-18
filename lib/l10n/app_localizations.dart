import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_cs.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('cs'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In cs, this message translates to:
  /// **'Přístupný simulátor zobrazení multimetru'**
  String get appTitle;

  /// No description provided for @displayLabel.
  ///
  /// In cs, this message translates to:
  /// **'Displej multimetru'**
  String get displayLabel;

  /// No description provided for @displayValueSemantics.
  ///
  /// In cs, this message translates to:
  /// **'Displej ukazuje {value} {unit}'**
  String displayValueSemantics(Object unit, Object value);

  /// No description provided for @displayOverload.
  ///
  /// In cs, this message translates to:
  /// **'Přetečení, mimo rozsah'**
  String get displayOverload;

  /// No description provided for @displayOverloadValue.
  ///
  /// In cs, this message translates to:
  /// **'Hodnota {value} {unit} je mimo rozsah displeje {display}'**
  String displayOverloadValue(Object display, Object unit, Object value);

  /// No description provided for @quantityVoltage.
  ///
  /// In cs, this message translates to:
  /// **'Napětí'**
  String get quantityVoltage;

  /// No description provided for @quantityCurrent.
  ///
  /// In cs, this message translates to:
  /// **'Proud'**
  String get quantityCurrent;

  /// No description provided for @quantityResistance.
  ///
  /// In cs, this message translates to:
  /// **'Odpor'**
  String get quantityResistance;

  /// No description provided for @quantityCapacitance.
  ///
  /// In cs, this message translates to:
  /// **'Kapacita'**
  String get quantityCapacitance;

  /// No description provided for @quantityFrequency.
  ///
  /// In cs, this message translates to:
  /// **'Frekvence'**
  String get quantityFrequency;

  /// No description provided for @quantityTemperature.
  ///
  /// In cs, this message translates to:
  /// **'Teplota'**
  String get quantityTemperature;

  /// No description provided for @quantityDiode.
  ///
  /// In cs, this message translates to:
  /// **'Dioda'**
  String get quantityDiode;

  /// No description provided for @quantityContinuity.
  ///
  /// In cs, this message translates to:
  /// **'Kontinuita'**
  String get quantityContinuity;

  /// No description provided for @display1999.
  ///
  /// In cs, this message translates to:
  /// **'1999 (3½ digit)'**
  String get display1999;

  /// No description provided for @display3999.
  ///
  /// In cs, this message translates to:
  /// **'3999 (3¾ digit)'**
  String get display3999;

  /// No description provided for @display5999.
  ///
  /// In cs, this message translates to:
  /// **'5999'**
  String get display5999;

  /// No description provided for @display9999.
  ///
  /// In cs, this message translates to:
  /// **'9999 (4 digit)'**
  String get display9999;

  /// No description provided for @display19999.
  ///
  /// In cs, this message translates to:
  /// **'19999 (4½ digit)'**
  String get display19999;

  /// No description provided for @rangeAuto.
  ///
  /// In cs, this message translates to:
  /// **'AUTO'**
  String get rangeAuto;

  /// No description provided for @rangeManual.
  ///
  /// In cs, this message translates to:
  /// **'Manuální'**
  String get rangeManual;

  /// No description provided for @rangeLabel.
  ///
  /// In cs, this message translates to:
  /// **'Rozsah'**
  String get rangeLabel;

  /// No description provided for @inputLabel.
  ///
  /// In cs, this message translates to:
  /// **'Zadaná hodnota'**
  String get inputLabel;

  /// No description provided for @inputHint.
  ///
  /// In cs, this message translates to:
  /// **'Zadejte číselnou hodnotu, například 12,34'**
  String get inputHint;

  /// No description provided for @settingsTitle.
  ///
  /// In cs, this message translates to:
  /// **'Nastavení'**
  String get settingsTitle;

  /// No description provided for @settingsDisplayType.
  ///
  /// In cs, this message translates to:
  /// **'Typ displeje'**
  String get settingsDisplayType;

  /// No description provided for @settingsQuantity.
  ///
  /// In cs, this message translates to:
  /// **'Měřená veličina'**
  String get settingsQuantity;

  /// No description provided for @settingsTheme.
  ///
  /// In cs, this message translates to:
  /// **'Motiv aplikace'**
  String get settingsTheme;

  /// No description provided for @themeSystem.
  ///
  /// In cs, this message translates to:
  /// **'Systémový'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In cs, this message translates to:
  /// **'Světlý'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In cs, this message translates to:
  /// **'Tmavý'**
  String get themeDark;

  /// No description provided for @ttsEnabled.
  ///
  /// In cs, this message translates to:
  /// **'Hlasový výstup'**
  String get ttsEnabled;

  /// No description provided for @ttsDisabled.
  ///
  /// In cs, this message translates to:
  /// **'Hlas vypnut'**
  String get ttsDisabled;

  /// No description provided for @screenReaderAuto.
  ///
  /// In cs, this message translates to:
  /// **'Automaticky podle čtečky'**
  String get screenReaderAuto;

  /// No description provided for @screenReaderOn.
  ///
  /// In cs, this message translates to:
  /// **'Čtečka zapnuta'**
  String get screenReaderOn;

  /// No description provided for @screenReaderOff.
  ///
  /// In cs, this message translates to:
  /// **'Čtečka vypnuta'**
  String get screenReaderOff;

  /// No description provided for @autoEnabled.
  ///
  /// In cs, this message translates to:
  /// **'Automatický rozsah zapnut'**
  String get autoEnabled;

  /// No description provided for @autoDisabled.
  ///
  /// In cs, this message translates to:
  /// **'Automatický rozsah vypnut, manuální rozsah {range}'**
  String autoDisabled(Object range);

  /// No description provided for @valueChanged.
  ///
  /// In cs, this message translates to:
  /// **'Hodnota {value} {unit}'**
  String valueChanged(Object unit, Object value);

  /// No description provided for @quantityChanged.
  ///
  /// In cs, this message translates to:
  /// **'Veličina změněna na {quantity}'**
  String quantityChanged(Object quantity);

  /// No description provided for @displayTypeChanged.
  ///
  /// In cs, this message translates to:
  /// **'Displej nastaven na {type}'**
  String displayTypeChanged(Object type);

  /// No description provided for @rangeChanged.
  ///
  /// In cs, this message translates to:
  /// **'Rozsah změněn na {range}'**
  String rangeChanged(Object range);

  /// No description provided for @themeChanged.
  ///
  /// In cs, this message translates to:
  /// **'Motiv nastaven na {theme}'**
  String themeChanged(Object theme);

  /// No description provided for @helpTitle.
  ///
  /// In cs, this message translates to:
  /// **'Nápověda'**
  String get helpTitle;

  /// No description provided for @helpText.
  ///
  /// In cs, this message translates to:
  /// **'Simulátor zobrazuje, jak by reálný multimetr zobrazil zadanou hodnotu na sedmisegmentovém displeji.\\n\\nOvládání klávesnicí:\\n- Číslice, tečka, mínus: zadání hodnoty\\n- V, A, R, C, F, T, D, K: veličina (napětí, proud, odpor, kapacita, frekvence, teplota, dioda, kontinuita)\\n- Ctrl+1 až Ctrl+5: typ displeje 1999/3999/5999/9999/19999\\n- PageUp/PageDown: přepnutí rozsahu\\n- M: přepnout AUTO/manuál\\n- Šipky nahoru/dolů: krokování hodnoty\\n- Ctrl+čárka: nastavení\\n- Ctrl+T: motiv\\n- F1: nápověda\\n- Escape: vymazat\\n\\nV režimu kontinuitě pípá, je-li zadaný odpor menší než 10 ohmů.'**
  String get helpText;

  /// No description provided for @close.
  ///
  /// In cs, this message translates to:
  /// **'Zavřít'**
  String get close;

  /// No description provided for @cancel.
  ///
  /// In cs, this message translates to:
  /// **'Zrušit'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In cs, this message translates to:
  /// **'Potvrdit'**
  String get confirm;

  /// No description provided for @helpTooltip.
  ///
  /// In cs, this message translates to:
  /// **'Nápověda'**
  String get helpTooltip;

  /// No description provided for @settingsTooltip.
  ///
  /// In cs, this message translates to:
  /// **'Nastavení'**
  String get settingsTooltip;

  /// No description provided for @decreaseValue.
  ///
  /// In cs, this message translates to:
  /// **'Snížit hodnotu'**
  String get decreaseValue;

  /// No description provided for @increaseValue.
  ///
  /// In cs, this message translates to:
  /// **'Zvýšit hodnotu'**
  String get increaseValue;

  /// No description provided for @unitVolt.
  ///
  /// In cs, this message translates to:
  /// **'volt'**
  String get unitVolt;

  /// No description provided for @unitAmpere.
  ///
  /// In cs, this message translates to:
  /// **'ampér'**
  String get unitAmpere;

  /// No description provided for @unitOhm.
  ///
  /// In cs, this message translates to:
  /// **'ohm'**
  String get unitOhm;

  /// No description provided for @unitFarad.
  ///
  /// In cs, this message translates to:
  /// **'farad'**
  String get unitFarad;

  /// No description provided for @unitHertz.
  ///
  /// In cs, this message translates to:
  /// **'hertz'**
  String get unitHertz;

  /// No description provided for @unitCelsius.
  ///
  /// In cs, this message translates to:
  /// **'stupeň Celsia'**
  String get unitCelsius;

  /// No description provided for @unitDiode.
  ///
  /// In cs, this message translates to:
  /// **'volt úbytek diody'**
  String get unitDiode;

  /// No description provided for @unitContinuity.
  ///
  /// In cs, this message translates to:
  /// **'ohm kontinuita'**
  String get unitContinuity;

  /// No description provided for @overloadShort.
  ///
  /// In cs, this message translates to:
  /// **'OL'**
  String get overloadShort;

  /// No description provided for @minusOverloadShort.
  ///
  /// In cs, this message translates to:
  /// **'-OL'**
  String get minusOverloadShort;

  /// No description provided for @cleared.
  ///
  /// In cs, this message translates to:
  /// **'Vymazáno'**
  String get cleared;

  /// No description provided for @deleted.
  ///
  /// In cs, this message translates to:
  /// **'Smazáno'**
  String get deleted;

  /// No description provided for @beepTitle.
  ///
  /// In cs, this message translates to:
  /// **'Pípání'**
  String get beepTitle;

  /// No description provided for @beepEnabled.
  ///
  /// In cs, this message translates to:
  /// **'Pípání zapnuto'**
  String get beepEnabled;

  /// No description provided for @beepDisabled.
  ///
  /// In cs, this message translates to:
  /// **'Pípání vypnuto'**
  String get beepDisabled;

  /// No description provided for @beepModeSingle.
  ///
  /// In cs, this message translates to:
  /// **'Jednorázově při přetečení a kontinuitě'**
  String get beepModeSingle;

  /// No description provided for @beepModePeriodic.
  ///
  /// In cs, this message translates to:
  /// **'Opakovaně při přetečení a kontinuitě'**
  String get beepModePeriodic;

  /// No description provided for @beepPeriod.
  ///
  /// In cs, this message translates to:
  /// **'Perioda opakování {seconds} s'**
  String beepPeriod(Object seconds);

  /// No description provided for @beepPeriodLabel.
  ///
  /// In cs, this message translates to:
  /// **'Perioda pípání (s)'**
  String get beepPeriodLabel;

  /// No description provided for @engineeringScalingTitle.
  ///
  /// In cs, this message translates to:
  /// **'Inženýrské škálování 1000 → 1'**
  String get engineeringScalingTitle;

  /// No description provided for @engineeringScalingOn.
  ///
  /// In cs, this message translates to:
  /// **'Zapnuto (1000 mV = 1 V)'**
  String get engineeringScalingOn;

  /// No description provided for @engineeringScalingOff.
  ///
  /// In cs, this message translates to:
  /// **'Vypnuto'**
  String get engineeringScalingOff;

  /// No description provided for @settling.
  ///
  /// In cs, this message translates to:
  /// **'Měření…'**
  String get settling;

  /// No description provided for @prefixMilli.
  ///
  /// In cs, this message translates to:
  /// **'mili'**
  String get prefixMilli;

  /// No description provided for @prefixKilo.
  ///
  /// In cs, this message translates to:
  /// **'kilo'**
  String get prefixKilo;

  /// No description provided for @prefixMega.
  ///
  /// In cs, this message translates to:
  /// **'mega'**
  String get prefixMega;

  /// No description provided for @prefixMicro.
  ///
  /// In cs, this message translates to:
  /// **'mikro'**
  String get prefixMicro;

  /// No description provided for @prefixNano.
  ///
  /// In cs, this message translates to:
  /// **'nano'**
  String get prefixNano;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['cs', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'cs':
      return AppLocalizationsCs();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
