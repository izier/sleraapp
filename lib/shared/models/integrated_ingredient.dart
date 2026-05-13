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
    final name = ingredient.name.isEmpty
        ? ingredient.displayName
        : ingredient.name;
    return IntegratedIngredient(
      name: name,
      normalizedName: normalizeName(name),
      quantity: ingredient.quantity,
      unit: ingredient.unit,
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
      r'^(\d+(?:\.\d+)?)\s*([^\d\s]+)?',
    ).firstMatch(value.trim());
    if (match == null) return (quantity: 0, unit: '');
    return (
      quantity: double.tryParse(match.group(1) ?? '') ?? 0,
      unit: match.group(2) ?? '',
    );
  }
}

enum IngredientSource { recipe, pantry, shopping }
