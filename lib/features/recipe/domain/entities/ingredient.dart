class Ingredient {
  const Ingredient({
    required this.id,
    required this.name,
    required this.displayName,
    required this.quantity,
    required this.unit,
    this.note,
    this.canonicalId,
  });
  final String id;
  final String name;
  final String displayName;
  final double quantity;
  final String unit;
  final String? note;
  final String? canonicalId;

  bool get isAsNeeded => quantity == 0.0 && unit.toLowerCase() == 'secukupnya';

  String get formattedDisplayName {
    var formattedName = name.trim();
    if (formattedName.isNotEmpty) {
      formattedName =
          formattedName[0].toUpperCase() + formattedName.substring(1);
    }

    final formattedUnit = unit.trim().toLowerCase();

    String? formattedQty;
    if (quantity > 0.0) {
      formattedQty = _formatQuantity(quantity);
    }

    if (formattedUnit == 'secukupnya' ||
        formattedUnit == 'to taste' ||
        formattedName.toLowerCase().contains('secukupnya')) {
      return '$formattedName secukupnya';
    }

    final parts = <String>[];
    if (formattedQty != null && formattedQty.isNotEmpty) {
      parts.add(formattedQty);
    }
    if (formattedUnit.isNotEmpty && formattedUnit != 'unit') {
      parts.add(formattedUnit);
    }
    if (formattedName.isNotEmpty) {
      parts.add(formattedName);
    }

    if (parts.isEmpty) return displayName;
    return parts.join(' ');
  }

  static String _formatQuantity(double value) {
    if (value <= 0) return '';
    if (value == value.toInt()) return value.toInt().toString();

    final fraction = value - value.toInt();
    final whole = value.toInt();
    final wholeStr = whole == 0 ? '' : '$whole ';

    // Common vulgar fractions with small epsilon for float precision
    if ((fraction - 0.5).abs() < 0.001) return '${wholeStr}1/2';
    if ((fraction - 0.25).abs() < 0.001) return '${wholeStr}1/4';
    if ((fraction - 0.75).abs() < 0.001) return '${wholeStr}3/4';
    if ((fraction - 0.333).abs() < 0.005) return '${wholeStr}1/3';
    if ((fraction - 0.666).abs() < 0.005) return '${wholeStr}2/3';
    if ((fraction - 0.125).abs() < 0.001) return '${wholeStr}1/8';
    if ((fraction - 0.375).abs() < 0.001) return '${wholeStr}3/8';
    if ((fraction - 0.625).abs() < 0.001) return '${wholeStr}5/8';
    if ((fraction - 0.875).abs() < 0.001) return '${wholeStr}7/8';

    final str = value.toStringAsFixed(2);
    if (str.endsWith('.00')) return value.toInt().toString();
    if (str.endsWith('0')) return value.toStringAsFixed(1);
    return str;
  }

  Ingredient copyWith({
    String? id,
    String? name,
    String? displayName,
    double? quantity,
    String? unit,
    String? note,
    String? canonicalId,
  }) {
    return Ingredient(
      id: id ?? this.id,
      name: name ?? this.name,
      displayName: displayName ?? this.displayName,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      note: note ?? this.note,
      canonicalId: canonicalId ?? this.canonicalId,
    );
  }
}
