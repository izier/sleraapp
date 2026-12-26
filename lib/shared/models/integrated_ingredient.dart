import '../../features/pantry/domain/entities/pantry_line.dart';
import '../../features/recipe/domain/entities/ingredient.dart';
import '../utils/culinary_quantity_formatter.dart';
import '../utils/culinary_quantity_terms.dart';
import '../utils/ingredient_name_cleaner.dart';
import '../utils/unit_converter.dart';

class IntegratedIngredient {
  const IntegratedIngredient({
    required this.name,
    required this.normalizedName,
    required this.quantity,
    required this.unit,
    required this.source,
  });

  factory IntegratedIngredient.fromRecipeIngredient(Ingredient ingredient) {
    var name = ingredient.name.isEmpty
        ? ingredient.displayName
        : ingredient.name;
    var quantity = ingredient.quantity;
    var unit = ingredient.unit;

    // Heuristic: if name starts with quantity/unit that matches the parsed fields, strip it.
    // Or if name contains quantity and fields are empty, extract them.
    final match = _leadingQuantityUnitRegex.firstMatch(name);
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

    // Strip any stray leading unit tokens (e.g. "Bh pala", "Btr kemiri", "BhPala")
    final cleaned = IngredientNameCleaner.clean(name);
    name = cleaned.name;
    if (cleaned.extractedUnit != null &&
        (unit.trim().isEmpty ||
            unit.toLowerCase() == 'pcs' ||
            unit.toLowerCase() == 'piece')) {
      unit = cleaned.extractedUnit!;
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

  static final RegExp _leadingQuantityUnitRegex = RegExp(
    r'^(\d+(?:[\.,]\d+)?)\s*([a-zA-Z]*)\s+(.+)$',
  );
  static final RegExp _nonAlnumSpaceRegex = RegExp(r'[^a-z0-9\s]');
  static final RegExp _whitespaceRegex = RegExp(r'\s+');
  static final Map<String, String> _normalizeNameCache = {};

  final String name;
  final String normalizedName;
  final double quantity;
  final String unit;
  final IngredientSource source;

  IntegratedIngredient copyWith({
    String? name,
    String? normalizedName,
    double? quantity,
    String? unit,
    IngredientSource? source,
  }) {
    return IntegratedIngredient(
      name: name ?? this.name,
      normalizedName: normalizedName ?? this.normalizedName,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      source: source ?? this.source,
    );
  }

  bool get isAsNeeded =>
      quantity == 0.0 || CulinaryQuantityTerms.isAsNeededUnit(unit);

  String get quantityLabel {
    if (isAsNeeded) return CulinaryQuantityTerms.asNeededUnit;
    if (quantity <= 0) return '';
    return CulinaryQuantityFormatter.displayAmount(
      quantity: quantity,
      unit: unit,
      isMetric: true,
      region: '',
    );
  }

  static String normalizeName(String value) {
    final cached = _normalizeNameCache[value];
    if (cached != null) return cached;
    final normalized = value
        .toLowerCase()
        .replaceAll(_nonAlnumSpaceRegex, ' ')
        .replaceAll(_whitespaceRegex, ' ')
        .trim();
    if (_normalizeNameCache.length >= 2048) {
      _normalizeNameCache.clear();
    }
    return _normalizeNameCache[value] = normalized;
  }

  static ({double quantity, String unit}) parseQuantity(String value) {
    final parsed = UnitConverter.parseSmart(value);
    return (quantity: parsed.quantity, unit: parsed.unit);
  }
}

enum IngredientSource { recipe, pantry, shopping }
