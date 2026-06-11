class KitchenQuantityStepper {
  const KitchenQuantityStepper._();

  static double stepForUnit(String unit) {
    final normalized = unit.trim().toLowerCase();
    return switch (normalized) {
      'mg' => 100,
      'g' || 'gram' || 'grams' => 10,
      'kg' || 'kilogram' || 'kilograms' => 0.1,
      'ons' => 0.5,
      'oz' => 0.25,
      'lb' => 0.25,
      'ml' => 10,
      'l' || 'liter' || 'liters' => 0.1,
      'tsp' || 'sdt' || 'pinch' || 'cubit' || 'dash' => 0.25,
      'tbsp' || 'sdm' => 0.5,
      'cup' || 'gelas' => 0.25,
      'pcs' ||
      'buah' ||
      'butir' ||
      'egg' ||
      'eggs' ||
      'clove' ||
      'cloves' ||
      'siung' ||
      'bunch' ||
      'ikat' ||
      'pack' ||
      'bungkus' ||
      'bag' ||
      'sack' ||
      'karung' ||
      'sachet' ||
      'pouch' ||
      'carton' ||
      'karton' ||
      'box' ||
      'kotak' ||
      'bulb' ||
      'bonggol' ||
      'head' ||
      'dozen' ||
      'lusin' ||
      'slice' ||
      'potong' ||
      'can' ||
      'kaleng' ||
      'jar' ||
      'toples' ||
      'bottle' ||
      'botol' => 1,
      '' => 1,
      _ => 0.25,
    };
  }

  static double increment(double value, String unit) {
    return _round(value + stepForUnit(unit));
  }

  static double decrement(double value, String unit) {
    return _round((value - stepForUnit(unit)).clamp(0.0, double.infinity));
  }

  static double _round(double value) {
    if ((value - value.roundToDouble()).abs() < 0.0005) {
      return value.roundToDouble();
    }
    return double.parse(value.toStringAsFixed(3));
  }
}
