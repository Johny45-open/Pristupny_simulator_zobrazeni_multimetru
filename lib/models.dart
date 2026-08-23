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

extension MeasurementQuantityExt on MeasurementQuantity {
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

  String unitCs(String prefix) {
    switch (this) {
      case MeasurementQuantity.voltage:
        return '${prefix}V';
      case MeasurementQuantity.current:
        return '${prefix}A';
      case MeasurementQuantity.resistance:
        return '${prefix}Ω';
      case MeasurementQuantity.capacitance:
        return '${prefix}F';
      case MeasurementQuantity.frequency:
        return '${prefix}Hz';
      case MeasurementQuantity.temperature:
        return '°C';
      case MeasurementQuantity.diode:
        return 'V';
      case MeasurementQuantity.continuity:
        return 'Ω';
    }
  }
}

enum ScreenReaderMode { auto, on, off }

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
