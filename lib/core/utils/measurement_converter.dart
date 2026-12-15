class MeasurementConverter {
  MeasurementConverter._();

  static const double _cmPerInch = 2.54;

  static bool isInches(String unit) {
    final u = unit.trim().toLowerCase();
    return u == 'in' || u == 'inch' || u == 'inches';
  }

  /// Converts a measurement in [unit] ('cm' or 'in') to canonical cm.
  static double toCanonicalCm(double value, {String unit = 'cm'}) {
    if (isInches(unit)) {
      return value * _cmPerInch;
    }
    return value;
  }

  /// Converts a canonical cm measurement to the display [unit] ('cm' or 'in').
  static double fromCanonicalCm(double cm, {String unit = 'cm'}) {
    if (isInches(unit)) {
      return cm / _cmPerInch;
    }
    return cm;
  }

  static String formatMeasurement(
    double cm, {
    String unit = 'cm',
    int decimals = 1,
  }) {
    final converted = fromCanonicalCm(cm, unit: unit);
    final label = isInches(unit) ? 'in' : 'cm';
    return '${converted.toStringAsFixed(decimals)} $label';
  }
}
