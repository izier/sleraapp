class NumberUtils {
  NumberUtils._();

  /// Safely parses a value to a double.
  /// Handles String, num, and null.
  static double safeParseDouble(dynamic value, {double defaultValue = 0.0}) {
    if (value == null) return defaultValue;
    if (value is num) return value.toDouble();
    if (value is String) {
      if (value.isEmpty) return defaultValue;
      return double.tryParse(value.replaceAll(',', '.')) ?? defaultValue;
    }
    return defaultValue;
  }

  /// Safely parses a value to an int.
  /// Handles String, num, and null.
  static int safeParseInt(dynamic value, {int defaultValue = 0}) {
    if (value == null) return defaultValue;
    if (value is num) return value.toInt();
    if (value is String) {
      if (value.isEmpty) return defaultValue;
      return int.tryParse(value) ??
          double.tryParse(value.replaceAll(',', '.'))?.toInt() ??
          defaultValue;
    }
    return defaultValue;
  }
}
