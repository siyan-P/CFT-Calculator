class CftCalculator {
  CftCalculator._();

  /// Calculates the timber volume in Cubic Feet (CFT) using the Hoppus Quarter Girth Formula.
  ///
  /// Formula:
  ///   CFT = ((Quarter Girth)^2 * Length) / 144
  ///   Where:
  ///   - Quarter Girth = Circumference in inches / 4
  ///   - Length = Length of the log in feet
  ///
  /// Worked Example:
  ///   circumference = 40 inches
  ///   length = 10 feet
  ///   Quarter Girth = 40 / 4 = 10
  ///   CFT = (10^2 * 10) / 144 = 1000 / 144 = 6.9444...
  ///
  /// Returns the volume rounded to exactly 4 decimal places.
  /// Throws [ArgumentError] if [circumferenceInches] or [lengthFeet] is less than or equal to 0.
  static double calculateCFT(double circumferenceInches, double lengthFeet) {
    if (circumferenceInches <= 0) {
      throw ArgumentError.value(
        circumferenceInches,
        'circumferenceInches',
        'Circumference must be greater than zero.',
      );
    }
    if (lengthFeet <= 0) {
      throw ArgumentError.value(
        lengthFeet,
        'lengthFeet',
        'Length must be greater than zero.',
      );
    }

    final quarterGirth = circumferenceInches / 4.0;
    final rawCFT = (quarterGirth * quarterGirth * lengthFeet) / 144.0;

    // Rounding to exactly 4 decimal places
    return double.parse(rawCFT.toStringAsFixed(4));
  }
}
