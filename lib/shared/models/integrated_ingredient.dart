import '../../features/pantry/domain/entities/pantry_line.dart';
import '../../features/recipe/domain/entities/ingredient.dart';

class IntegratedIngredient {
  const IntegratedIngredient({
    required this.name,
    required this.normalizedName,
    required this.quantity,
    required this.unit,
    required this.source,
  });

  factory IntegratedIngredient.fromRecipeIngredient(Ingredient ingredient) {
    var name = ingredient.name.isEmpty ? ingredient.displayName : ingredient.name;
    var quantity = ingredient.quantity;
    var unit = ingredient.unit;

    // Heuristic: if name starts with quantity/unit that matches the parsed fields, strip it.
    // Or if name contains quantity and fields are empty, extract them.
    final match = RegExp(r'^(\d+(?:[\.,]\d+)?)\s*([a-zA-Z]*)\s+(.+)$').firstMatch(name);
    if (match != null) {
      final qtyStr = match.group(1);
      if (qtyStr != null) {
        final parsedQty = double.tryParse(qtyStr.replaceAll(',', '.')) ?? 0;
        final parsedUnit = match.group(2) ?? '';
        final remainder = match.group(3)?.trim() ?? '';

        if (remainder.isNotEmpty) {
          if (quantity <= 0) {
            name = remainder;
            quantity = parsedQty;
            unit = parsedUnit;
          } else if ((quantity - parsedQty).abs() < 0.01) {
            // It's the same quantity, just redundant in name
            name = remainder;
          }
        }
      }
    }

    return IntegratedIngredient(
      name: name,
      normalizedName: normalizeName(name),
      quantity: quantity,
      unit: unit,
      source: IngredientSource.recipe,
    );
  }

  factory IntegratedIngredient.fromPantryLine(PantryLine line) {
    return IntegratedIngredient(
      name: line.displayName,
      normalizedName: normalizeName(line.displayName),
      quantity: line.quantityValue,
      unit: line.quantityUnit,
      source: IngredientSource.pantry,
    );
  }

  factory IntegratedIngredient.fromShoppingFields({
    required String name,
    required String quantity,
  }) {
    final parsed = parseQuantity(quantity);
    return IntegratedIngredient(
      name: name,
      normalizedName: normalizeName(name),
      quantity: parsed.quantity,
      unit: parsed.unit,
      source: IngredientSource.shopping,
    );
  }

  final String name;
  final String normalizedName;
  final double quantity;
  final String unit;
  final IngredientSource source;

  bool get isAsNeeded => quantity == 0.0 && unit.toLowerCase() == 'secukupnya';

  String get quantityLabel {
    if (isAsNeeded) return 'secukupnya';
    if (quantity <= 0) return '';
    final amount = quantity == quantity.roundToDouble()
        ? quantity.round().toString()
        : quantity.toString();
    return unit.isEmpty ? amount : '$amount $unit';
  }

  static String normalizeName(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static ({double quantity, String unit}) parseQuantity(String value) {
    final match = RegExp(
      r'^(\d+(?:[\.,]\d+)?)\s*([^\d\s]+)?',
    ).firstMatch(value.trim());
    if (match == null) return (quantity: 0, unit: '');
    return (
      quantity: double.tryParse(match.group(1)?.replaceAll(',', '.') ?? '') ?? 0,
      unit: match.group(2) ?? '',
    );
  }
}

enum IngredientSource { recipe, pantry, shopping }
