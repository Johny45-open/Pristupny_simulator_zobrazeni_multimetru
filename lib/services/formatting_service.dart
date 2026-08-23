import 'dart:math' as math;
import '../models.dart';

class FormattedResult {
  final String segmentText;
  final String unitText;
  final String prefix;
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
    bool engineeringScaling = true,
  }) {
    final max = displayType.maxCount.toDouble();

    if (quantity == MeasurementQuantity.diode) {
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
      return _formatFixed(rawValue, displayType, 'V', '', manualRange, max);
    }
    if (quantity == MeasurementQuantity.continuity) {
      if (rawValue.abs() > max && !autoRange && manualRange != null) {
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
    }

    if (autoRange) {
      final ranges = QuantityRanges.forQuantity(quantity);
      if (rawValue == 0) {
        final r = ranges.first;
        return _formatWithRange(rawValue, r, displayType, max);
      }
      if (engineeringScaling) {
        final chosen = _chooseEngineeringRange(rawValue, ranges);
        final scaled = rawValue / chosen.factor;
        if (scaled.abs() > max + 1e-9) {
          final largest = ranges.reduce((a, b) => a.factor > b.factor ? a : b);
          final s = rawValue / largest.factor;
          return FormattedResult(
            segmentText: rawValue < 0 ? '-OL' : 'OL',
            unitText: largest.label,
            prefix: largest.prefix,
            isOverload: true,
            isNegativeOverload: rawValue < 0,
            scaledValue: s,
            usedRange: largest,
          );
        }
        return _formatWithRange(rawValue, chosen, displayType, max);
      }
      RangeOption? best;
      double? bestScaled;
      for (final r in ranges) {
        final scaled = rawValue / r.factor;
        if (scaled.abs() <= max) {
          if (best == null) {
            best = r;
            bestScaled = scaled;
          } else {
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

  static RangeOption _chooseEngineeringRange(double rawValue, List<RangeOption> ranges) {
    final absVal = rawValue.abs();
    if (absVal == 0) return ranges.first;
    // engineering: factor = 10^(3*floor(log10(absVal)/3))
    final log10Val = math.log(absVal) / math.ln10;
    final exp = (log10Val / 3).floor() * 3;
    final desiredFactor = math.pow(10, exp).toDouble();
    // najdi nejbližší existující factor
    RangeOption? candidate;
    // přesná shoda
    for (final r in ranges) {
      if ((r.factor - desiredFactor).abs() < 1e-12) {
        candidate = r;
        break;
      }
    }
    if (candidate == null) {
      // nejbližší nižší factor
      final sorted = List<RangeOption>.from(ranges)..sort((a, b) => a.factor.compareTo(b.factor));
      candidate = sorted.first;
      for (final r in sorted) {
        if (r.factor <= desiredFactor + 1e-12) candidate = r;
        else break;
      }
    }
    // korekce prahu 1000: pokud scaled >=1000, posuň na vyšší factor
    double scaled = absVal / candidate!.factor;
    if (scaled >= 1000 - 1e-9) {
      final sorted = List<RangeOption>.from(ranges)..sort((a, b) => a.factor.compareTo(b.factor));
      final idx = sorted.indexWhere((r) => r.factor == candidate!.factor);
      if (idx >= 0 && idx + 1 < sorted.length) {
        final next = sorted[idx + 1];
        final nextScaled = absVal / next.factor;
        if (nextScaled >= 1 - 1e-9 || absVal >= next.factor) {
          candidate = next;
        }
      }
    }
    // pro hodnoty <1: zajistit že scaled <1000 a >=1 pokud možno, jinak nejmenší
    // pro 0.5 V: desired exp -3? log10 0.5 = -0.3 floor/3 = -1*3=-3 factor 0.001 → scaled 500 <1000 OK
    return candidate;
  }

  static FormattedResult _formatWithRange(double rawValue, RangeOption range, MultimeterDisplayType type, double max) {
    final scaled = rawValue / range.factor;
    return _formatFixed(scaled, type, range.label, range.prefix, range, max);
  }

  static FormattedResult _formatFixed(double scaled, MultimeterDisplayType type, String unit, String prefix, RangeOption? range, double max) {
    final absVal = scaled.abs();
    final maxDigits = type.digitCount;
    final intPart = absVal.truncate();
    final intPartDigits = intPart == 0 ? 1 : intPart.toString().length;
    int decimalPlaces = maxDigits - intPartDigits;
    decimalPlaces = decimalPlaces.clamp(0, 4);
    String text;
    if (decimalPlaces == 0) {
      text = scaled.round().toString();
      if (text.contains('.')) text = text.split('.')[0];
    } else {
      final factor = math.pow(10, decimalPlaces).toDouble();
      final rounded = (scaled * factor).round() / factor;
      text = rounded.toStringAsFixed(decimalPlaces);
      text = _trimTrailingZeros(text);
    }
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
