import 'dart:math' as math;
import '../models.dart';
import 'formatting_service.dart';

/// Čistá logika realistického zobrazení – bez Flutter závislostí.
/// Umožňuje deterministické testování.
/// Každý "tik" (reading) volá [tick] a dostane zobrazenou hodnotu.
class RealisticDisplayController {
  final math.Random _rnd;

  RealisticDisplayController({math.Random? random}) : _rnd = random ?? math.Random();

  /// Spočítá zobrazenou surovou hodnotu pro jeden tik.
  /// [targetRaw] je cílová hodnota zadaná uživatelem.
  /// [elapsedSinceChangeMs] je doba od poslední změny target/raw/typu/rozsahu.
  /// [config] obsahuje parametry realismu.
  /// [displayType], [quantity], [autoRange], [manualRange], [engineeringScaling]
  /// jsou potřeba pro výpočet lsb a výběr rozsahu pro hunting.
  double computeDisplayedRaw({
    required double targetRaw,
    required int elapsedSinceChangeMs,
    required RealisticConfig config,
    required MultimeterDisplayType displayType,
    required MeasurementQuantity quantity,
    required bool autoRange,
    RangeOption? manualRange,
    required bool engineeringScaling,
  }) {
    if (!config.enabled) return targetRaw;
    if (elapsedSinceChangeMs >= config.settlingMs) return targetRaw;

    double displayed = targetRaw;

    // Hunting: náhodně použít vedlejší rozsah pro výpočet frakce šumu
    // Neovlivňuje finální FormattingService volání přímo, ale simuluje přeskakování
    // jednotek na displeji. Implementováno jako jitter na scaled úrovni.
    // Pro jednoduchost: hunting přidá extra náhodný offset v počtu lsb.

    if (config.jitterEnabled && config.jitterSpanCounts > 0) {
      final lsb = _computeLsb(
        targetRaw: targetRaw,
        displayType: displayType,
        quantity: quantity,
        autoRange: autoRange,
        manualRange: manualRange,
        engineeringScaling: engineeringScaling,
      );
      // span je v násobcích lsb na posledním místě displeje
      final span = config.jitterSpanCounts * lsb;
      // hunting zvětší rozkmit během první poloviny settlingu
      double factor = 1.0;
      if (config.huntingEnabled && elapsedSinceChangeMs < config.settlingMs / 2) {
        factor = 1.5 + _rnd.nextDouble(); // 1.5-2.5× větší
        // 30% šance na větší skok (simulace špatného autorange)
        if (_rnd.nextDouble() < 0.3) {
          factor *= 3;
        }
      }
      final jitter = (_rnd.nextDouble() * 2 - 1) * span * factor;
      displayed = targetRaw + jitter;
    } else if (config.huntingEnabled && elapsedSinceChangeMs < config.settlingMs / 2) {
      // i bez jitteru malý hunting šum
      final lsb = _computeLsb(
        targetRaw: targetRaw,
        displayType: displayType,
        quantity: quantity,
        autoRange: autoRange,
        manualRange: manualRange,
        engineeringScaling: engineeringScaling,
      );
      displayed = targetRaw + (_rnd.nextDouble() * 2 - 1) * lsb * 2;
    }

    return displayed;
  }

  /// Vypočítá velikost nejmenšího dílku (lsb) na displeji pro danou hodnotu.
  double _computeLsb({
    required double targetRaw,
    required MultimeterDisplayType displayType,
    required MeasurementQuantity quantity,
    required bool autoRange,
    RangeOption? manualRange,
    required bool engineeringScaling,
  }) {
    // získat FormattedResult pro target, abychom zjistili rozsah a decimalPlaces
    final f = FormattingService.format(
      rawValue: targetRaw,
      displayType: displayType,
      quantity: quantity,
      autoRange: autoRange,
      manualRange: manualRange,
      engineeringScaling: engineeringScaling,
    );
    if (f.isOverload) {
      // pro OL použij lsb z největšího rozsahu
      return (f.usedRange?.factor ?? 1.0) / math.pow(10, displayType.digitCount - 1);
    }
    final scaled = f.scaledValue;
    final absVal = scaled.abs();
    final intPart = absVal.truncate();
    final intPartDigits = intPart == 0 ? 1 : intPart.toString().length;
    int dec = (displayType.digitCount - intPartDigits).clamp(0, 4);
    double lsbScaled = dec == 0 ? 1 : 1 / math.pow(10, dec).toDouble();
    final factor = f.usedRange?.factor ?? 1.0;
    return lsbScaled * factor;
  }

  /// Pomocná: vypočítá bargraf frakci 0..1 z FormattedResult.
  static double bargraphFraction(FormattedResult f, MultimeterDisplayType type) {
    if (f.isOverload) return 1.0;
    return (f.scaledValue.abs() / type.maxCount).clamp(0.0, 1.0);
  }

  /// Počet aktivních segmentů bargrafu.
  static int activeSegments(double fraction, int total) {
    return (fraction * total).round().clamp(0, total);
  }
}
