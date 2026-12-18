// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Accessible Multimeter Display Simulator';

  @override
  String get displayLabel => 'Multimeter display';

  @override
  String displayValueSemantics(Object unit, Object value) {
    return 'Display shows $value $unit';
  }

  @override
  String get displayOverload => 'Overload, out of range';

  @override
  String displayOverloadValue(Object display, Object unit, Object value) {
    return 'Value $value $unit is out of range for display $display';
  }

  @override
  String get quantityVoltage => 'Voltage';

  @override
  String get quantityCurrent => 'Current';

  @override
  String get quantityResistance => 'Resistance';

  @override
  String get quantityCapacitance => 'Capacitance';

  @override
  String get quantityFrequency => 'Frequency';

  @override
  String get quantityTemperature => 'Temperature';

  @override
  String get quantityDiode => 'Diode';

  @override
  String get quantityContinuity => 'Continuity';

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
  String get rangeManual => 'Manual';

  @override
  String get rangeLabel => 'Range';

  @override
  String get inputLabel => 'Input value';

  @override
  String get inputHint => 'Enter numeric value, e.g. 12.34';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsDisplayType => 'Display type';

  @override
  String get settingsQuantity => 'Measured quantity';

  @override
  String get settingsTheme => 'App theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get ttsEnabled => 'Voice output';

  @override
  String get ttsDisabled => 'Voice off';

  @override
  String get screenReaderAuto => 'Auto by screen reader';

  @override
  String get screenReaderOn => 'Screen reader on';

  @override
  String get screenReaderOff => 'Screen reader off';

  @override
  String get autoEnabled => 'Auto range enabled';

  @override
  String autoDisabled(Object range) {
    return 'Auto range disabled, manual range $range';
  }

  @override
  String valueChanged(Object unit, Object value) {
    return 'Value $value $unit';
  }

  @override
  String quantityChanged(Object quantity) {
    return 'Quantity changed to $quantity';
  }

  @override
  String displayTypeChanged(Object type) {
    return 'Display set to $type';
  }

  @override
  String rangeChanged(Object range) {
    return 'Range changed to $range';
  }

  @override
  String themeChanged(Object theme) {
    return 'Theme set to $theme';
  }

  @override
  String get helpTitle => 'Help';

  @override
  String get helpText =>
      'Simulator shows how a real multimeter would display the entered value on a seven-segment display.\\n\\nKeyboard:\\n- Digits, dot, minus: enter value\\n- V, A, R, C, F, T, D, K: quantity\\n- Ctrl+1..5: display 1999/3999/5999/9999/19999\\n- PageUp/PageDown: range\\n- M: toggle AUTO/manual\\n- Arrows up/down: step value\\n- Ctrl+comma: settings\\n- Ctrl+T: theme\\n- F1: help\\n- Escape: clear\\n\\nIn continuity mode it beeps when the entered resistance is below 10 ohms.';

  @override
  String get close => 'Close';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get helpTooltip => 'Help';

  @override
  String get settingsTooltip => 'Settings';

  @override
  String get decreaseValue => 'Decrease value';

  @override
  String get increaseValue => 'Increase value';

  @override
  String get unitVolt => 'volt';

  @override
  String get unitAmpere => 'ampere';

  @override
  String get unitOhm => 'ohm';

  @override
  String get unitFarad => 'farad';

  @override
  String get unitHertz => 'hertz';

  @override
  String get unitCelsius => 'degree Celsius';

  @override
  String get unitDiode => 'volt diode drop';

  @override
  String get unitContinuity => 'ohm continuity';

  @override
  String get overloadShort => 'OL';

  @override
  String get minusOverloadShort => '-OL';

  @override
  String get cleared => 'Cleared';

  @override
  String get deleted => 'Deleted';

  @override
  String get beepTitle => 'Beep';

  @override
  String get beepEnabled => 'Beep enabled';

  @override
  String get beepDisabled => 'Beep disabled';

  @override
  String get beepModeSingle => 'Single on overload and continuity';

  @override
  String get beepModePeriodic => 'Periodic on overload and continuity';

  @override
  String beepPeriod(Object seconds) {
    return 'Repeat period $seconds s';
  }

  @override
  String get beepPeriodLabel => 'Beep period (s)';

  @override
  String get engineeringScalingTitle => 'Engineering scaling 1000 → 1';

  @override
  String get engineeringScalingOn => 'On (1000 mV = 1 V)';

  @override
  String get engineeringScalingOff => 'Off';

  @override
  String get settling => 'Measuring…';

  @override
  String get prefixMilli => 'milli';

  @override
  String get prefixKilo => 'kilo';

  @override
  String get prefixMega => 'mega';

  @override
  String get prefixMicro => 'micro';

  @override
  String get prefixNano => 'nano';
}
