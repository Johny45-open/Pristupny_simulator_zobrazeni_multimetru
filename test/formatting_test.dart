import 'package:flutter_test/flutter_test.dart';
import 'package:pristupny_simulator_zobrazeni_multimetru/models.dart';
import 'package:pristupny_simulator_zobrazeni_multimetru/services/formatting_service.dart';

void main() {
  test('1999 overload', () {
    final r = FormattingService.format(rawValue: 2000, displayType: MultimeterDisplayType.c1999, quantity: MeasurementQuantity.voltage, autoRange: false, manualRange: const RangeOption('V', 1.0, ''));
    expect(r.isOverload, true);
    expect(r.segmentText, 'OL');
  });
  test('1999 -OL', () {
    final r = FormattingService.format(rawValue: -2000, displayType: MultimeterDisplayType.c1999, quantity: MeasurementQuantity.voltage, autoRange: false, manualRange: const RangeOption('V', 1.0, ''));
    expect(r.isNegativeOverload, true);
    expect(r.segmentText, '-OL');
  });
  test('1999 ok', () {
    final r = FormattingService.format(rawValue: 1999, displayType: MultimeterDisplayType.c1999, quantity: MeasurementQuantity.voltage, autoRange: false, manualRange: const RangeOption('V', 1.0, ''));
    expect(r.isOverload, false);
  });
  test('9999 overload', () {
    final r = FormattingService.format(rawValue: 10000, displayType: MultimeterDisplayType.c9999, quantity: MeasurementQuantity.resistance, autoRange: false, manualRange: const RangeOption('Ω', 1.0, ''));
    expect(r.isOverload, true);
  });
  test('AUTO selects mV for small voltage', () {
    final r = FormattingService.format(rawValue: 0.012, displayType: MultimeterDisplayType.c1999, quantity: MeasurementQuantity.voltage, autoRange: true);
    expect(r.unitText, 'mV');
  });
  test('engineering AUTO 1000mV => 1V', () {
    final r = FormattingService.format(rawValue: 1.0, displayType: MultimeterDisplayType.c1999, quantity: MeasurementQuantity.voltage, autoRange: true, engineeringScaling: true);
    expect(r.unitText, 'V');
    expect(r.segmentText, '1');
  });
  test('engineering AUTO 999.9mV stays mV', () {
    final r = FormattingService.format(rawValue: 0.9999, displayType: MultimeterDisplayType.c1999, quantity: MeasurementQuantity.voltage, autoRange: true, engineeringScaling: true);
    expect(r.unitText, 'mV');
    expect(r.isOverload, false);
  });
  test('engineering AUTO 1500ohm => 1.5kohm', () {
    final r = FormattingService.format(rawValue: 1500, displayType: MultimeterDisplayType.c1999, quantity: MeasurementQuantity.resistance, autoRange: true, engineeringScaling: true);
    expect(r.unitText, 'kΩ');
    expect(r.segmentText, '1.5');
  });
  test('engineering manual stays', () {
    final r = FormattingService.format(rawValue: 1.0, displayType: MultimeterDisplayType.c1999, quantity: MeasurementQuantity.voltage, autoRange: false, manualRange: const RangeOption('mV', 0.001, 'm'), engineeringScaling: true);
    expect(r.unitText, 'mV');
    expect(r.segmentText, '1000');
  });
  test('engineering off 1V stays mV', () {
    final r = FormattingService.format(rawValue: 1.0, displayType: MultimeterDisplayType.c1999, quantity: MeasurementQuantity.voltage, autoRange: true, engineeringScaling: false);
    expect(r.unitText, 'mV');
  });
  test('engineering -1000mV => -1V', () {
    final r = FormattingService.format(rawValue: -1.0, displayType: MultimeterDisplayType.c1999, quantity: MeasurementQuantity.voltage, autoRange: true, engineeringScaling: true);
    expect(r.unitText, 'V');
    expect(r.segmentText, '-1');
  });
  test('19999 displays 15000', () {
    final r = FormattingService.format(rawValue: 15000, displayType: MultimeterDisplayType.c19999, quantity: MeasurementQuantity.voltage, autoRange: false, manualRange: const RangeOption('V', 1.0, ''));
    expect(r.isOverload, false);
    expect(r.segmentText, isNot('OL'));
  });
}
