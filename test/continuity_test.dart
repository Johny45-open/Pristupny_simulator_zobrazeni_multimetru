import 'package:flutter_test/flutter_test.dart';
import 'package:pristupny_simulator_zobrazeni_multimetru/models.dart';
import 'package:pristupny_simulator_zobrazeni_multimetru/services/continuity_service.dart';
import 'package:pristupny_simulator_zobrazeni_multimetru/services/formatting_service.dart';

void main() {
  group('ContinuityService', () {
    test('beeps below 10 ohms', () {
      expect(ContinuityService.isContinuity(0), isTrue);
      expect(ContinuityService.isContinuity(0.5), isTrue);
      expect(ContinuityService.isContinuity(9.999), isTrue);
      expect(ContinuityService.isContinuity(-9.999), isTrue);
    });

    test('does not beep at or above 10 ohms', () {
      expect(ContinuityService.isContinuity(10), isFalse);
      expect(ContinuityService.isContinuity(1000), isFalse);
      expect(ContinuityService.isContinuity(-10), isFalse);
    });
  });

  test('continuity value below threshold formats without overload', () {
    final r = FormattingService.format(
      rawValue: 5,
      displayType: MultimeterDisplayType.c1999,
      quantity: MeasurementQuantity.continuity,
      autoRange: true,
    );
    expect(r.isOverload, isFalse);
    expect(r.segmentText, '5');
  });
}