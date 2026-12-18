import '../../domain/entities/nutrition_info.dart';
import '../../domain/entities/open_food_facts_product.dart';

String? _pickLocalizedText(
  Map<String, dynamic> json,
  String baseField,
  String preferredLanguageCode,
) {
  final lang = preferredLanguageCode.trim().toLowerCase().split(RegExp(r'[-_]')).first;
  final candidates = <String>[
    if (lang.isNotEmpty) '${baseField}_$lang',
    '${baseField}_en',
    baseField,
    '${baseField}_id',
  ];
  for (final key in candidates) {
    final raw = json[key]?.toString().trim();
    if (raw != null && raw.isNotEmpty) {
      return raw;
    }
  }
  return null;
}

class OpenFoodFactsProductModel extends OpenFoodFactsProduct {
  const OpenFoodFactsProductModel({
    required super.barcode,
    required super.name,
    super.brand,
    super.category,
    super.imageUrl,
    super.quantity,
    super.ingredientsText,
    super.allergens = const [],
    super.nutriScore,
    super.novaGroup,
    super.ecoScore,
    super.nutrition,
    super.servingSize,
    super.stores = const [],
    super.labels = const [],
  });

  /// Factory constructor to parse from OpenFoodFacts product JSON object.
  factory OpenFoodFactsProductModel.fromOffJson(
    String barcode,
    Map<String, dynamic> json, {
    String preferredLanguageCode = 'en',
  }) {
    final nutriments = json['nutriments'] as Map<String, dynamic>? ?? {};

    // Energy (kcal) parsing with fallbacks
    double energyKcal = (nutriments['energy-kcal_100g'] as num?)?.toDouble() ??
        (nutriments['energy-kcal_serving'] as num?)?.toDouble() ??
        (nutriments['energy-kcal'] as num?)?.toDouble() ??
        0.0;

    // If only kJ is available, convert kJ to kcal (1 kcal = 4.184 kJ)
    if (energyKcal <= 0) {
      final energyKj = (nutriments['energy-kj_100g'] as num?)?.toDouble() ??
          (nutriments['energy_100g'] as num?)?.toDouble() ??
          0.0;
      if (energyKj > 0) {
        energyKcal = energyKj / 4.184;
      }
    }

    // Macronutrients (g)
    final protein = (nutriments['proteins_100g'] as num?)?.toDouble() ??
        (nutriments['proteins_serving'] as num?)?.toDouble() ??
        (nutriments['proteins'] as num?)?.toDouble() ??
        0.0;

    final carbs = (nutriments['carbohydrates_100g'] as num?)?.toDouble() ??
        (nutriments['carbohydrates_serving'] as num?)?.toDouble() ??
        (nutriments['carbohydrates'] as num?)?.toDouble() ??
        0.0;

    final fat = (nutriments['fat_100g'] as num?)?.toDouble() ??
        (nutriments['fat_serving'] as num?)?.toDouble() ??
        (nutriments['fat'] as num?)?.toDouble() ??
        0.0;

    final saturatedFat = (nutriments['saturated-fat_100g'] as num?)?.toDouble() ??
        (nutriments['saturated-fat_serving'] as num?)?.toDouble() ??
        (nutriments['saturated-fat'] as num?)?.toDouble();

    final fiber = (nutriments['fiber_100g'] as num?)?.toDouble() ??
        (nutriments['fiber_serving'] as num?)?.toDouble() ??
        (nutriments['fiber'] as num?)?.toDouble();

    final sugar = (nutriments['sugars_100g'] as num?)?.toDouble() ??
        (nutriments['sugars_serving'] as num?)?.toDouble() ??
        (nutriments['sugars'] as num?)?.toDouble();

    // Sodium in mg (1g salt = ~400mg sodium)
    double? sodium = (nutriments['sodium_100g'] as num?)?.toDouble() != null
        ? ((nutriments['sodium_100g'] as num).toDouble() * 1000.0)
        : null;

    if (sodium == null && nutriments['salt_100g'] != null) {
      final saltGrams = (nutriments['salt_100g'] as num).toDouble();
      sodium = (saltGrams / 2.54) * 1000.0;
    }

    final nutriScoreGrade = (json['nutriscore_grade'] as String? ?? json['nutrition_grades'] as String?)?.toLowerCase();
    final novaGroup = (json['nova_group'] as num?)?.toInt();
    final ecoScoreGrade = (json['ecoscore_grade'] as String?)?.toLowerCase();
    final servingSize = json['serving_size'] as String?;

    // Parse allergens list
    final rawAllergens = json['allergens_tags'] as List<dynamic>? ?? [];
    final allergens = rawAllergens.map((e) => e.toString()).toList();

    final hasNutritionalData = energyKcal > 0 || protein > 0 || carbs > 0 || fat > 0 || nutriScoreGrade != null;

    final nutritionInfo = hasNutritionalData
        ? NutritionInfo(
            calories: energyKcal,
            protein: protein,
            carbohydrates: carbs,
            fat: fat,
            saturatedFat: saturatedFat,
            fiber: fiber,
            sugar: sugar,
            sodium: sodium,
            nutriScore: NutritionInfo.normalizeGrade(nutriScoreGrade),
            novaGroup: novaGroup,
            ecoScore: NutritionInfo.normalizeGrade(ecoScoreGrade),
            servingSize: servingSize ?? '100g',
            basis: 'per_100g',
            source: 'off',
          )
        : null;

    // Parse stores & labels
    final stores = (json['stores'] as String?)?.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList() ?? const [];
    final labels = (json['labels_tags'] as List<dynamic>?)?.map((l) => l.toString().replaceAll('en:', '')).toList() ?? const [];

    final resolvedName =
        _pickLocalizedText(json, 'product_name', preferredLanguageCode) ??
        _pickLocalizedText(json, 'generic_name', preferredLanguageCode);
    final name = resolvedName ?? 'Unknown Food Item';
    final ingredientsText = _pickLocalizedText(
      json,
      'ingredients_text',
      preferredLanguageCode,
    );

    final brand = json['brands'] as String?;
    final categories = (json['categories'] as String?)?.split(',').map((c) => c.trim()).firstOrNull;

    final imageUrl = json['image_url'] as String? ?? json['image_front_url'] as String? ?? json['image_small_url'] as String?;

    return OpenFoodFactsProductModel(
      barcode: barcode,
      name: name,
      brand: brand,
      category: categories,
      imageUrl: imageUrl,
      quantity: json['quantity'] as String?,
      ingredientsText: ingredientsText,
      allergens: allergens,
      nutriScore: nutriScoreGrade,
      novaGroup: novaGroup,
      ecoScore: ecoScoreGrade,
      nutrition: nutritionInfo,
      servingSize: servingSize,
      stores: stores,
      labels: labels,
    );
  }
}
