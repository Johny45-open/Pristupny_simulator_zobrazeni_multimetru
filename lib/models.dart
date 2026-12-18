enum MultimeterDisplayType { c1999, c3999, c5999, c9999, c19999 }

extension MultimeterDisplayTypeExt on MultimeterDisplayType {
  int get maxCount {
    switch (this) {
      case MultimeterDisplayType.c1999:
        return 1999;
      case MultimeterDisplayType.c3999:
        return 3999;
      case MultimeterDisplayType.c5999:
        return 5999;
      case MultimeterDisplayType.c9999:
        return 9999;
      case MultimeterDisplayType.c19999:
        return 19999;
    }
  }

  int get digitCount {
    switch (this) {
      case MultimeterDisplayType.c1999:
      case MultimeterDisplayType.c3999:
      case MultimeterDisplayType.c5999:
      case MultimeterDisplayType.c9999:
        return 4;
      case MultimeterDisplayType.c19999:
        return 5;
    }
  }

  bool get hasHalfDigit {
    return this == MultimeterDisplayType.c1999 ||
        this == MultimeterDisplayType.c19999;
  }

  String get labelCs {
    switch (this) {
      case MultimeterDisplayType.c1999:
        return '1999 (3½ digit)';
      case MultimeterDisplayType.c3999:
        return '3999 (3¾ digit)';
      case MultimeterDisplayType.c5999:
        return '5999';
      case MultimeterDisplayType.c9999:
        return '9999 (4 digit)';
      case MultimeterDisplayType.c19999:
        return '19999 (4½ digit)';
    }
  }
}

enum MeasurementQuantity {
  voltage,
  current,
  resistance,
  capacitance,
  frequency,
  temperature,
  diode,
  continuity,
}

/// Slovník přípon pro jednotlivá měření – centrální zdroj pravdy.
/// Prázdný řetězec znamená základní jednotku bez předpony.
/// Používá se pro ověření předpon ([MeasurementQuantityExt.unitCs]) i pro
/// vyslovování jednotek v hlasovém výstupu (viz `lib/l10n/spoken_units.dart`).
const Map<MeasurementQuantity, List<String>> quantityPrefixes = {
  MeasurementQuantity.voltage: ['m', '', 'k'],
  MeasurementQuantity.current: ['µ', 'm', '', 'k'],
  MeasurementQuantity.resistance: ['', 'k', 'M'],
  MeasurementQuantity.capacitance: ['n', 'µ', 'm', ''],
  MeasurementQuantity.frequency: ['', 'k', 'M'],
  MeasurementQuantity.temperature: <String>[],
  MeasurementQuantity.diode: <String>[],
  MeasurementQuantity.continuity: <String>[],
};

/// Symboly základních (bezpredponových) jednotek pro jednotlivá měření.
const Map<MeasurementQuantity, String> quantityBaseUnit = {
  MeasurementQuantity.voltage: 'V',
  MeasurementQuantity.current: 'A',
  MeasurementQuantity.resistance: 'Ω',
  MeasurementQuantity.capacitance: 'F',
  MeasurementQuantity.frequency: 'Hz',
  MeasurementQuantity.temperature: '°C',
  MeasurementQuantity.diode: 'V',
  MeasurementQuantity.continuity: 'Ω',
};

extension MeasurementQuantityExt on MeasurementQuantity {
  /// Český název veličiny. (V UI se používají lokalizované `l10n.quantity*`,
  /// tenhle getter je zde pro případ použití mimo čtečku.)
  String labelCs() {
    switch (this) {
      case MeasurementQuantity.voltage:
        return 'Napětí';
      case MeasurementQuantity.current:
        return 'Proud';
      case MeasurementQuantity.resistance:
        return 'Odpor';
      case MeasurementQuantity.capacitance:
        return 'Kapacita';
      case MeasurementQuantity.frequency:
        return 'Frekvence';
      case MeasurementQuantity.temperature:
        return 'Teplota';
      case MeasurementQuantity.diode:
        return 'Dioda';
      case MeasurementQuantity.continuity:
        return 'Kontinuita';
    }
  }

  /// Předpony, které toto měření smí použít (viz [quantityPrefixes]).
  List<String> get prefixes => quantityPrefixes[this] ?? const <String>[];

  /// Jednotka jako symbol: `unitCs('m')` → „mV“, `unitCs('')` → „V“.
  /// Měření bez předpon (teplota, dioda, kontinuita) předponu ignoruje.
  String unitCs(String prefix) {
    final base = quantityBaseUnit[this]!;
    return prefixes.isEmpty ? base : '$prefix$base';
  }
}

enum ScreenReaderMode { auto, on, off }

enum BargraphSegments { s20, s40, s60 }

extension BargraphSegmentsExt on BargraphSegments {
  int get count {
    switch (this) {
      case BargraphSegments.s20:
        return 20;
      case BargraphSegments.s40:
        return 40;
      case BargraphSegments.s60:
        return 60;
    }
  }

  String get labelCs {
    switch (this) {
      case BargraphSegments.s20:
        return '20 dílků';
      case BargraphSegments.s40:
        return '40 dílků';
      case BargraphSegments.s60:
        return '60 dílků';
    }
  }
}

class RealisticConfig {
  final bool enabled;
  final double readingRateHz; // 1.0 – 10.0, krok 0.5
  final int settlingMs; // 300 – 1500
  final bool jitterEnabled;
  final int jitterSpanCounts; // 1 – 5
  final bool huntingEnabled;
  final bool bargraphEnabled;
  final BargraphSegments bargraphSegments;
  final bool bargraphSonification;
  final bool bargraphAutoSonification;

  const RealisticConfig({
    this.enabled = true,
    this.readingRateHz = 3.0,
    this.settlingMs = 800,
    this.jitterEnabled = true,
    this.jitterSpanCounts = 2,
    this.huntingEnabled = true,
    this.bargraphEnabled = true,
    this.bargraphSegments = BargraphSegments.s40,
    this.bargraphSonification = true,
    this.bargraphAutoSonification = true,
  });

  RealisticConfig copyWith({
    bool? enabled,
    double? readingRateHz,
    int? settlingMs,
    bool? jitterEnabled,
    int? jitterSpanCounts,
    bool? huntingEnabled,
    bool? bargraphEnabled,
    BargraphSegments? bargraphSegments,
    bool? bargraphSonification,
    bool? bargraphAutoSonification,
  }) {
    return RealisticConfig(
      enabled: enabled ?? this.enabled,
      readingRateHz: readingRateHz ?? this.readingRateHz,
      settlingMs: settlingMs ?? this.settlingMs,
      jitterEnabled: jitterEnabled ?? this.jitterEnabled,
      jitterSpanCounts: jitterSpanCounts ?? this.jitterSpanCounts,
      huntingEnabled: huntingEnabled ?? this.huntingEnabled,
      bargraphEnabled: bargraphEnabled ?? this.bargraphEnabled,
      bargraphSegments: bargraphSegments ?? this.bargraphSegments,
      bargraphSonification: bargraphSonification ?? this.bargraphSonification,
      bargraphAutoSonification: bargraphAutoSonification ?? this.bargraphAutoSonification,
    );
  }
}

class RangeOption {
  final String label;
  final double factor; // násobitel na základní jednotku
  final String prefix;
  const RangeOption(this.label, this.factor, this.prefix);
}

class QuantityRanges {
  static const Map<MeasurementQuantity, List<RangeOption>> map = {
    MeasurementQuantity.voltage: [
      RangeOption('mV', 0.001, 'm'),
      RangeOption('V', 1.0, ''),
      RangeOption('kV', 1000.0, 'k'),
    ],
    MeasurementQuantity.current: [
      RangeOption('µA', 0.000001, 'µ'),
      RangeOption('mA', 0.001, 'm'),
      RangeOption('A', 1.0, ''),
      RangeOption('kA', 1000.0, 'k'),
    ],
    MeasurementQuantity.resistance: [
      RangeOption('Ω', 1.0, ''),
      RangeOption('kΩ', 1000.0, 'k'),
      RangeOption('MΩ', 1000000.0, 'M'),
    ],
    MeasurementQuantity.capacitance: [
      RangeOption('nF', 1e-9, 'n'),
      RangeOption('µF', 1e-6, 'µ'),
      RangeOption('mF', 1e-3, 'm'),
      RangeOption('F', 1.0, ''),
    ],
    MeasurementQuantity.frequency: [
      RangeOption('Hz', 1.0, ''),
      RangeOption('kHz', 1000.0, 'k'),
      RangeOption('MHz', 1000000.0, 'M'),
    ],
    MeasurementQuantity.temperature: [
      RangeOption('°C', 1.0, ''),
    ],
    MeasurementQuantity.diode: [
      RangeOption('V', 1.0, ''),
    ],
    MeasurementQuantity.continuity: [
      RangeOption('Ω', 1.0, ''),
    ],
  };

  static List<RangeOption> forQuantity(MeasurementQuantity q) => map[q]!;
}
