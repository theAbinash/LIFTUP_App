class WeightConverter {
  WeightConverter._();

  static const double _kgToLbsFactor = 2.20462262185;

  static double kgToLbs(double kg) => kg * _kgToLbsFactor;

  static double lbsToKg(double lbs) => lbs / _kgToLbsFactor;

  /// Converts a user-entered weight in [unit] ('kg' or 'lbs') to canonical kg.
  static double toStorageKg(double value, {String unit = 'kg'}) {
    if (unit.toLowerCase() == 'lbs') {
      return lbsToKg(value);
    }
    return value;
  }

  /// Converts a stored weight in kg to the display [unit] ('kg' or 'lbs').
  static double fromStorageKg(double kg, {String unit = 'kg'}) {
    if (unit.toLowerCase() == 'lbs') {
      return kgToLbs(kg);
    }
    return kg;
  }

  static String formatWeight(
    double kg, {
    String unit = 'kg',
    int decimals = 1,
  }) {
    final converted = fromStorageKg(kg, unit: unit);
    return '${converted.toStringAsFixed(decimals)} $unit';
  }
}
