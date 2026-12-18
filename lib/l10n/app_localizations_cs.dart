// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Czech (`cs`).
class AppLocalizationsCs extends AppLocalizations {
  AppLocalizationsCs([String locale = 'cs']) : super(locale);

  @override
  String get appTitle => 'Přístupný simulátor zobrazení multimetru';

  @override
  String get displayLabel => 'Displej multimetru';

  @override
  String displayValueSemantics(Object unit, Object value) {
    return 'Displej ukazuje $value $unit';
  }

  @override
  String get displayOverload => 'Přetečení, mimo rozsah';

  @override
  String displayOverloadValue(Object display, Object unit, Object value) {
    return 'Hodnota $value $unit je mimo rozsah displeje $display';
  }

  @override
  String get quantityVoltage => 'Napětí';

  @override
  String get quantityCurrent => 'Proud';

  @override
  String get quantityResistance => 'Odpor';

  @override
  String get quantityCapacitance => 'Kapacita';

  @override
  String get quantityFrequency => 'Frekvence';

  @override
  String get quantityTemperature => 'Teplota';

  @override
  String get quantityDiode => 'Dioda';

  @override
  String get quantityContinuity => 'Kontinuita';

  @override
  String get display1999 => '1999 (3½ digit)';

  @override
  String get display3999 => '3999 (3¾ digit)';

  @override
  String get display5999 => '5999';

  @override
  String get display9999 => '9999 (4 digit)';

  @override
  String get display19999 => '19999 (4½ digit)';

  @override
  String get rangeAuto => 'AUTO';

  @override
  String get rangeManual => 'Manuální';

  @override
  String get rangeLabel => 'Rozsah';

  @override
  String get inputLabel => 'Zadaná hodnota';

  @override
  String get inputHint => 'Zadejte číselnou hodnotu, například 12,34';

  @override
  String get settingsTitle => 'Nastavení';

  @override
  String get settingsDisplayType => 'Typ displeje';

  @override
  String get settingsQuantity => 'Měřená veličina';

  @override
  String get settingsTheme => 'Motiv aplikace';

  @override
  String get themeSystem => 'Systémový';

  @override
  String get themeLight => 'Světlý';

  @override
  String get themeDark => 'Tmavý';

  @override
  String get ttsEnabled => 'Hlasový výstup';

  @override
  String get ttsDisabled => 'Hlas vypnut';

  @override
  String get screenReaderAuto => 'Automaticky podle čtečky';

  @override
  String get screenReaderOn => 'Čtečka zapnuta';

  @override
  String get screenReaderOff => 'Čtečka vypnuta';

  @override
  String get autoEnabled => 'Automatický rozsah zapnut';

  @override
  String autoDisabled(Object range) {
    return 'Automatický rozsah vypnut, manuální rozsah $range';
  }

  @override
  String valueChanged(Object unit, Object value) {
    return 'Hodnota $value $unit';
  }

  @override
  String quantityChanged(Object quantity) {
    return 'Veličina změněna na $quantity';
  }

  @override
  String displayTypeChanged(Object type) {
    return 'Displej nastaven na $type';
  }

  @override
  String rangeChanged(Object range) {
    return 'Rozsah změněn na $range';
  }

  @override
  String themeChanged(Object theme) {
    return 'Motiv nastaven na $theme';
  }

  @override
  String get helpTitle => 'Nápověda';

  @override
  String get helpText =>
      'Simulátor zobrazuje, jak by reálný multimetr zobrazil zadanou hodnotu na sedmisegmentovém displeji.\\n\\nOvládání klávesnicí:\\n- Číslice, tečka, mínus: zadání hodnoty\\n- V, A, R, C, F, T, D, K: veličina (napětí, proud, odpor, kapacita, frekvence, teplota, dioda, kontinuita)\\n- Ctrl+1 až Ctrl+5: typ displeje 1999/3999/5999/9999/19999\\n- PageUp/PageDown: přepnutí rozsahu\\n- M: přepnout AUTO/manuál\\n- Šipky nahoru/dolů: krokování hodnoty\\n- Ctrl+čárka: nastavení\\n- Ctrl+T: motiv\\n- F1: nápověda\\n- Escape: vymazat\\n\\nV režimu kontinuitě pípá, je-li zadaný odpor menší než 10 ohmů.';

  @override
  String get close => 'Zavřít';

  @override
  String get cancel => 'Zrušit';

  @override
  String get confirm => 'Potvrdit';

  @override
  String get helpTooltip => 'Nápověda';

  @override
  String get settingsTooltip => 'Nastavení';

  @override
  String get decreaseValue => 'Snížit hodnotu';

  @override
  String get increaseValue => 'Zvýšit hodnotu';

  @override
  String get unitVolt => 'volt';

  @override
  String get unitAmpere => 'ampér';

  @override
  String get unitOhm => 'ohm';

  @override
  String get unitFarad => 'farad';

  @override
  String get unitHertz => 'hertz';

  @override
  String get unitCelsius => 'stupeň Celsia';

  @override
  String get unitDiode => 'volt úbytek diody';

  @override
  String get unitContinuity => 'ohm kontinuita';

  @override
  String get overloadShort => 'OL';

  @override
  String get minusOverloadShort => '-OL';

  @override
  String get cleared => 'Vymazáno';

  @override
  String get deleted => 'Smazáno';

  @override
  String get beepTitle => 'Pípání';

  @override
  String get beepEnabled => 'Pípání zapnuto';

  @override
  String get beepDisabled => 'Pípání vypnuto';

  @override
  String get beepModeSingle => 'Jednorázově při přetečení a kontinuitě';

  @override
  String get beepModePeriodic => 'Opakovaně při přetečení a kontinuitě';

  @override
  String beepPeriod(Object seconds) {
    return 'Perioda opakování $seconds s';
  }

  @override
  String get beepPeriodLabel => 'Perioda pípání (s)';

  @override
  String get engineeringScalingTitle => 'Inženýrské škálování 1000 → 1';

  @override
  String get engineeringScalingOn => 'Zapnuto (1000 mV = 1 V)';

  @override
  String get engineeringScalingOff => 'Vypnuto';

  @override
  String get settling => 'Měření…';

  @override
  String get prefixMilli => 'mili';

  @override
  String get prefixKilo => 'kilo';

  @override
  String get prefixMega => 'mega';

  @override
  String get prefixMicro => 'mikro';

  @override
  String get prefixNano => 'nano';
}
