import '../../../../shared/utils/unit_converter.dart';

class Ingredient {
  const Ingredient({
    required this.id,
    required this.name,
    required this.displayName,
    required this.quantity,
    required this.unit,
    this.note,
    this.ingredientId,
  });
  final String id;
  final String name;
  final String displayName;
  final double quantity;
  final String unit;
  final String? note;
  final String? ingredientId;

  bool get isAsNeeded => quantity == 0.0 && unit.toLowerCase() == 'secukupnya';

  String localizedDisplayName(bool isMetric) {
    var formattedName = name.trim();
    if (formattedName.isNotEmpty) {
      formattedName =
          formattedName[0].toUpperCase() + formattedName.substring(1);
    }

    final converted = UnitConverter.convertForUser(quantity, unit, isMetric);
    var displayQty = converted.quantity;
    var displayUnit = converted.unit.trim().toLowerCase();

    String? formattedQty;
    if (displayQty > 0.0) {
      formattedQty = formatQuantity(displayQty, displayUnit);
    }

    if (displayUnit == 'secukupnya' ||
        displayUnit == 'to taste' ||
        formattedName.toLowerCase().contains('secukupnya')) {
      return '$formattedName secukupnya';
    }

    final parts = <String>[];
    if (formattedQty != null && formattedQty.isNotEmpty) {
      parts.add(formattedQty);
    }
    // Only add unit if it's not empty and not 'unit' AND not already included in formattedQty
    if (displayUnit.isNotEmpty &&
        displayUnit != 'unit' &&
        !(formattedQty?.contains(displayUnit) ?? false)) {
      parts.add(displayUnit);
    }
    if (formattedName.isNotEmpty) {
      parts.add(formattedName);
    }

    if (parts.isEmpty) return displayName;
    return parts.join(' ');
  }

  String get formattedDisplayName =>
      localizedDisplayName(true); // Default to metric

  static String formatQuantity(double value, String unit) {
    if (value <= 0) return '';
    if (value == value.toInt()) return '${value.toInt().toString()} $unit'.trim();

    final fraction = value - value.toInt();
    final whole = value.toInt();
    final wholeStr = whole == 0 ? '' : '$whole ';

    String? fractionStr;
    // Common vulgar fractions with small epsilon for float precision
    if ((fraction - 0.5).abs() < 0.001) {
      fractionStr = '${wholeStr}1/2';
    } else if ((fraction - 0.25).abs() < 0.001) {
      fractionStr = '${wholeStr}1/4';
    } else if ((fraction - 0.75).abs() < 0.001) {
      fractionStr = '${wholeStr}3/4';
    } else if ((fraction - 0.333).abs() < 0.01) {
      fractionStr = '${wholeStr}1/3';
    } else if ((fraction - 0.666).abs() < 0.01) {
      fractionStr = '${wholeStr}2/3';
    } else if ((fraction - 0.125).abs() < 0.001) {
      fractionStr = '${wholeStr}1/8';
    } else if ((fraction - 0.375).abs() < 0.001) {
      fractionStr = '${wholeStr}3/8';
    } else if ((fraction - 0.625).abs() < 0.001) {
      fractionStr = '${wholeStr}5/8';
    } else if ((fraction - 0.875).abs() < 0.001) {
      fractionStr = '${wholeStr}7/8';
    }

    if (fractionStr != null) {
      return '$fractionStr $unit'.trim();
    }

    final str = value.toStringAsFixed(2);
    if (str.endsWith('.00')) return '${value.toInt().toString()} $unit'.trim();
    return '$str $unit'.trim();
  }

  Ingredient copyWith({
    String? id,
    String? name,
    String? displayName,
    double? quantity,
    String? unit,
    String? note,
    String? ingredientId,
  }) {
    return Ingredient(
      id: id ?? this.id,
      name: name ?? this.name,
      displayName: displayName ?? this.displayName,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      note: note ?? this.note,
      ingredientId: ingredientId ?? this.ingredientId,
    );
  }
}
