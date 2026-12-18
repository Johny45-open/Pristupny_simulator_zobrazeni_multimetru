import '../models.dart';
import 'app_localizations.dart';

/// Převod zobrazených jednotek na podobu vhodnou pro hlasový výstup a čtečku
/// obrazovky: „mV“ → „milivolt“, „kΩ“ → „kiloohm“, „µF“ → „mikrofarad“.
///
/// Předpona se nejdřív ověří ve slovníku [quantityPrefixes] – když pro dané
/// měření neplatí, vrátí se původní symbol beze změny.
extension SpokenUnits on AppLocalizations {
  /// Vyslovení předpony („m“ → „mili“). Neznámá předpona zůstane beze změny.
  String spokenPrefix(String prefix) {
    switch (prefix) {
      case '':
        return '';
      case 'm':
        return prefixMilli;
      case 'k':
        return prefixKilo;
      case 'M':
        return prefixMega;
      case 'µ':
        return prefixMicro;
      case 'n':
        return prefixNano;
      default:
        return prefix;
    }
  }

  /// Jednotka ve vyslovené podobě, např. „mV“ → „milivolt“.
  ///
  /// Dioda, kontinuita a teplota mají vlastní vysazené názvy
  /// ([AppLocalizations.unitDiode], `unitContinuity`, `unitCelsius`).
  String spokenUnit(MeasurementQuantity quantity, String unit) {
    switch (quantity) {
      case MeasurementQuantity.diode:
        return unitDiode;
      case MeasurementQuantity.continuity:
        return unitContinuity;
      case MeasurementQuantity.temperature:
        return unitCelsius;
      default:
        break;
    }
    final base = quantityBaseUnit[quantity]!;
    if (!unit.endsWith(base)) return unit;
    final prefix = unit.substring(0, unit.length - base.length);
    if (!quantity.prefixes.contains(prefix)) return unit;
    return '${spokenPrefix(prefix)}${_baseUnitName(quantity)}';
  }

  /// Název základní jednotky bez předpony („V“ → „volt“).
  String _baseUnitName(MeasurementQuantity quantity) {
    switch (quantity) {
      case MeasurementQuantity.voltage:
        return unitVolt;
      case MeasurementQuantity.current:
        return unitAmpere;
      case MeasurementQuantity.resistance:
        return unitOhm;
      case MeasurementQuantity.capacitance:
        return unitFarad;
      case MeasurementQuantity.frequency:
        return unitHertz;
      default:
        return '';
    }
  }
}
