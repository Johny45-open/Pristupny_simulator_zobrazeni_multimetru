import 'dart:math' as math;
import '../models.dart';

class FormattedResult {
  final String segmentText; // co poslat do CustomSegmentDisplay, např. "12.34" nebo "OL" nebo "-OL"
  final String unitText; // např. "V", "mV", "kΩ"
  final String prefix; // prefix pro TTS
  final bool isOverload;
  final bool isNegativeOverload;
  final double scaledValue;
  final RangeOption? usedRange;

  const FormattedResult({
    required this.segmentText,
    required this.unitText,
    required this.prefix,
    required this.isOverload,
    required this.isNegativeOverload,
    required this.scaledValue,
    required this.usedRange,
  });
}

class FormattingService {
  static FormattedResult format({
    required double rawValue,
    required MultimeterDisplayType displayType,
    required MeasurementQuantity quantity,
    required bool autoRange,
    RangeOption? manualRange,
  }) {
    final max = displayType.maxCount.toDouble();

    // Dioda / kontinuita speciálně
    if (quantity == MeasurementQuantity.diode) {
      // typicky 0-3V, OL mimo
      if (rawValue < -0.1 || rawValue > 3.5) {
        return FormattedResult(
          segmentText: rawValue < 0 ? '-OL' : 'OL',
          unitText: 'V',
          prefix: '',
          isOverload: true,
          isNegativeOverload: rawValue < 0,
          scaledValue: rawValue,
          usedRange: manualRange,
        );
      }
      // dioda: zobraz přímo 3 desetinná místa pokud vejde
      return _formatFixed(rawValue, displayType, 'V', '', manualRange, max);
    }
    if (quantity == MeasurementQuantity.continuity) {
      // pokud OL -> velký odpor, jinak zobraz odpor
      if (rawValue.abs() > max && !autoRange && manualRange != null) {
        // manuál: OL
        return FormattedResult(
          segmentText: rawValue < 0 ? '-OL' : 'OL',
          unitText: manualRange.label,
          prefix: manualRange.prefix,
          isOverload: true,
          isNegativeOverload: rawValue < 0,
          scaledValue: rawValue / manualRange.factor,
          usedRange: manualRange,
        );
      }
      // jinak standardní odpor
    }

    // AUTO režim: hledáme vhodný prefix/rozsah aby scaledValue <= max a zároveň co největší
    if (autoRange) {
      final ranges = QuantityRanges.forQuantity(quantity);
      // Seřadit podle factor vzestupně
      // Chceme najít nejmenší factor kde abs(rawValue/factor) <= max a zároveň abs >=1 nebo co nejblíž
      // Pro hodnoty blízké nule zvol nejmenší rozsah
      if (rawValue == 0) {
        final r = ranges.first;
        return _formatWithRange(rawValue, r, displayType, max);
      }
      // Zkus všechny ranges, vyber ten kde scaled <= max a scaled >= 1 pokud možno
      RangeOption? best;
      double? bestScaled;
      for (final r in ranges) {
        final scaled = rawValue / r.factor;
        if (scaled.abs() <= max) {
          if (best == null) {
            best = r;
            bestScaled = scaled;
          } else {
            // preferujeme scaled s abs >=1 a co nejmenší počet dekadických míst navíc?
            // vyber ten kde abs(scaled) je největší ale stále <=max (tj. nejcitlivější)
            if (scaled.abs() > bestScaled!.abs()) {
              best = r;
              bestScaled = scaled;
            }
          }
        }
      }
      if (best != null) {
        return _formatWithRange(rawValue, best, displayType, max);
      } else {
        // vše přetéká -> OL na největším rozsahu (největší factor)
        final largest = ranges.reduce((a, b) => a.factor > b.factor ? a : b);
        final scaled = rawValue / largest.factor;
        return FormattedResult(
          segmentText: rawValue < 0 ? '-OL' : 'OL',
          unitText: largest.label,
          prefix: largest.prefix,
          isOverload: true,
          isNegativeOverload: rawValue < 0,
          scaledValue: scaled,
          usedRange: largest,
        );
      }
    } else {
      // Manuální rozsah
      final range = manualRange ?? QuantityRanges.forQuantity(quantity).firstWhere((r) => r.factor == 1.0, orElse: () => QuantityRanges.forQuantity(quantity).first);
      final scaled = rawValue / range.factor;
      if (scaled.abs() > max) {
        return FormattedResult(
          segmentText: rawValue < 0 ? '-OL' : 'OL',
          unitText: range.label,
          prefix: range.prefix,
          isOverload: true,
          isNegativeOverload: rawValue < 0,
          scaledValue: scaled,
          usedRange: range,
        );
      }
      return _formatWithRange(rawValue, range, displayType, max);
    }
  }

  static FormattedResult _formatWithRange(double rawValue, RangeOption range, MultimeterDisplayType type, double max) {
    final scaled = rawValue / range.factor;
    return _formatFixed(scaled, type, range.label, range.prefix, range, max);
  }

  static FormattedResult _formatFixed(double scaled, MultimeterDisplayType type, String unit, String prefix, RangeOption? range, double max) {
    // Určí počet desetinných míst tak aby se vešel do max a zachoval co nejvíc míst
    // Např. max 1999, scaled 12.345 -> "12.34" nebo "12.3" podle volného místa
    final absVal = scaled.abs();
    final isNeg = scaled < 0;
    final maxDigits = type.digitCount; // 4 resp 5 half zahrnuje "1" jako digit navíc ale počítáme jako 4
    // Pro 1999/19999 half-digit: efektivně maxDigits včetně half, ale číslice navíc je jen 1
    // Zjednodušení: pro half typy povolit jednu číslici navíc pokud je 1
    final int effectiveDigits = maxDigits;
    // Spočítat celočíselnou část
    final intPart = absVal.truncate();
    final intPartDigits = intPart == 0 ? 1 : intPart.toString().length;
    // Kolik míst zbývá pro desetinnou část (+ tečka)
    // Pokud intPartDigits > effectiveDigits => měl být OL, ale to už je ošetřeno
    int decimalPlaces = effectiveDigits - intPartDigits;
    if (isNeg) decimalPlaces -= 1; // mínus zabírá místo? Na 7-seg je mínus samostatný segment slot, neubírá digit - necháme
    // Half-digit korekce: pokud type hasHalf a intPart==1xxx a effectiveDigits==4/5, máme o 1 místo navíc?
    // Pro 1999: max 1999 = 4 znaky ale první je jen 1, takže "1999" se vejde. Pro formátování bereme effectiveDigits.
    decimalPlaces = decimalPlaces.clamp(0, 4);
    String text;
    if (decimalPlaces == 0) {
      text = scaled.round().toString();
      // odstranění .0
      if (text.contains('.')) text = text.split('.')[0];
    } else {
      // zaokrouhlit
      final factor = math.pow(10, decimalPlaces).toDouble();
      final rounded = (scaled * factor).round() / factor;
      text = rounded.toStringAsFixed(decimalPlaces);
      // odstranit trailing zeros ale nechat aspoň jednu desetinnou pokud to je 0.??
      // Pro multimetr chceme zachovat trailing zeros? raději ořež zbytečné nuly ale nechat 0.
      // Např. 12.30 => "12.3" ušetří místo, ale "12.0" => "12"
      text = _trimTrailingZeros(text);
    }
    // Pokud po zaokrouhlení přetekl (např. 1999.6 => 2000) -> OL
    final check = double.tryParse(text) ?? scaled;
    if (check.abs() > max + 1e-9) {
      return FormattedResult(
        segmentText: scaled < 0 ? '-OL' : 'OL',
        unitText: unit,
        prefix: prefix,
        isOverload: true,
        isNegativeOverload: scaled < 0,
        scaledValue: scaled,
        usedRange: range,
      );
    }
    return FormattedResult(
      segmentText: text,
      unitText: unit,
      prefix: prefix,
      isOverload: false,
      isNegativeOverload: false,
      scaledValue: scaled,
      usedRange: range,
    );
  }

  static String _trimTrailingZeros(String s) {
    if (!s.contains('.')) return s;
    s = s.replaceAll(RegExp(r'0+$'), '');
    s = s.replaceAll(RegExp(r'\.$'), '');
    if (s == '-0') s = '0';
    if (s.isEmpty || s == '-') return '0';
    return s;
  }
}
