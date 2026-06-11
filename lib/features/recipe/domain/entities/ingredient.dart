import '../../../../shared/utils/culinary_quantity_formatter.dart';
import '../../../../shared/utils/culinary_quantity_terms.dart';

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

  bool get isAsNeeded =>
      quantity == 0.0 && CulinaryQuantityTerms.isAsNeededUnit(unit);

  String localizedDisplayName(
    bool isMetric, {
    String region = '',
    String? languageCode,
    QuantityDisplayStyle style = QuantityDisplayStyle.fraction,
  }) {
    return CulinaryQuantityFormatter.displayIngredient(
      name: name,
      displayName: displayName,
      quantity: quantity,
      unit: unit,
      isMetric: isMetric,
      region: region,
      languageCode: languageCode,
      style: style,
    );
  }

  String get formattedDisplayName =>
      localizedDisplayName(true); // Default to metric

  static String formatQuantity(double value, String unit) {
    final quantity = CulinaryQuantityFormatter.formatNumber(value);
    if (quantity.isEmpty) return '';
    final displayUnit = unit.trim();
    return displayUnit.isEmpty ? quantity : '$quantity $displayUnit';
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
