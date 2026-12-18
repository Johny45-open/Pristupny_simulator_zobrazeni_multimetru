import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pristupny_simulator_zobrazeni_multimetru/l10n/app_localizations.dart';
import 'package:pristupny_simulator_zobrazeni_multimetru/l10n/spoken_units.dart';
import 'package:pristupny_simulator_zobrazeni_multimetru/models.dart';

void main() {
  late AppLocalizations cs;
  late AppLocalizations en;

  setUpAll(() async {
    cs = await AppLocalizations.delegate.load(const Locale('cs'));
    en = await AppLocalizations.delegate.load(const Locale('en'));
  });

  group('spokenUnit – česky', () {
    test('napětí', () {
      expect(cs.spokenUnit(MeasurementQuantity.voltage, 'mV'), 'milivolt');
      expect(cs.spokenUnit(MeasurementQuantity.voltage, 'V'), 'volt');
      expect(cs.spokenUnit(MeasurementQuantity.voltage, 'kV'), 'kilovolt');
    });

    test('proud', () {
      expect(cs.spokenUnit(MeasurementQuantity.current, 'µA'), 'mikroampér');
      expect(cs.spokenUnit(MeasurementQuantity.current, 'mA'), 'miliampér');
      expect(cs.spokenUnit(MeasurementQuantity.current, 'A'), 'ampér');
    });

    test('odpor', () {
      expect(cs.spokenUnit(MeasurementQuantity.resistance, 'Ω'), 'ohm');
      expect(cs.spokenUnit(MeasurementQuantity.resistance, 'kΩ'), 'kiloohm');
      expect(cs.spokenUnit(MeasurementQuantity.resistance, 'MΩ'), 'megaohm');
    });

    test('kapacita a frekvence', () {
      expect(cs.spokenUnit(MeasurementQuantity.capacitance, 'nF'), 'nanofarad');
      expect(cs.spokenUnit(MeasurementQuantity.capacitance, 'µF'), 'mikrofarad');
      expect(cs.spokenUnit(MeasurementQuantity.frequency, 'Hz'), 'hertz');
      expect(cs.spokenUnit(MeasurementQuantity.frequency, 'kHz'), 'kilohertz');
      expect(cs.spokenUnit(MeasurementQuantity.frequency, 'MHz'), 'megahertz');
    });

    test('teplota, dioda a kontinuita mají vlastní název', () {
      expect(cs.spokenUnit(MeasurementQuantity.temperature, '°C'), 'stupeň Celsia');
      expect(cs.spokenUnit(MeasurementQuantity.diode, 'V'), 'volt úbytek diody');
      expect(cs.spokenUnit(MeasurementQuantity.continuity, 'Ω'), 'ohm kontinuita');
    });

    test('neplatná nebo cizí předpona se vrátí beze změny', () {
      expect(cs.spokenUnit(MeasurementQuantity.voltage, 'dV'), 'dV');
      expect(cs.spokenUnit(MeasurementQuantity.voltage, 'X'), 'X');
      expect(cs.spokenUnit(MeasurementQuantity.voltage, ''), '');
    });
  });

  group('spokenUnit – anglicky', () {
    test('předpony se lokalizují', () {
      expect(en.spokenUnit(MeasurementQuantity.voltage, 'mV'), 'millivolt');
      expect(en.spokenUnit(MeasurementQuantity.current, 'µA'), 'microampere');
      expect(en.spokenUnit(MeasurementQuantity.resistance, 'kΩ'), 'kiloohm');
      expect(en.spokenUnit(MeasurementQuantity.temperature, '°C'), 'degree Celsius');
    });
  });

  group('slovník přípon', () {
    test('přesně odpovídá předponám z QuantityRanges', () {
      quantityPrefixes.forEach((quantity, prefixes) {
        final fromRanges = QuantityRanges.forQuantity(quantity)
            .map((r) => r.prefix)
            .where((p) => p.isNotEmpty)
            .toSet();
        final fromDictionary = prefixes.where((p) => p.isNotEmpty).toSet();
        expect(fromDictionary, fromRanges, reason: 'měření $quantity');
      });
    });

    test('každé měření má záznam', () {
      for (final q in MeasurementQuantity.values) {
        expect(quantityPrefixes.containsKey(q), isTrue, reason: 'měření $q');
        expect(quantityBaseUnit.containsKey(q), isTrue, reason: 'měření $q');
      }
    });

    test('unitCs skládá jednotku ze slovníku', () {
      expect(MeasurementQuantity.voltage.unitCs('m'), 'mV');
      expect(MeasurementQuantity.resistance.unitCs('k'), 'kΩ');
      // měření bez předpon předponu ignoruje
      expect(MeasurementQuantity.temperature.unitCs(''), '°C');
      expect(MeasurementQuantity.diode.unitCs('m'), 'V');
      expect(MeasurementQuantity.continuity.unitCs(''), 'Ω');
    });
  });
}
