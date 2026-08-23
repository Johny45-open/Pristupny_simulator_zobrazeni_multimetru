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
  test('19999 displays 15000', () {
    final r = FormattingService.format(rawValue: 15000, displayType: MultimeterDisplayType.c19999, quantity: MeasurementQuantity.voltage, autoRange: false, manualRange: const RangeOption('V', 1.0, ''));
    expect(r.isOverload, false);
    expect(r.segmentText, isNot('OL'));
  });
}
