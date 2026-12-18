import 'package:equatable/equatable.dart';

/// Represents nutritional breakdown for recipes, ingredients, and scanned food products.
class NutritionInfo extends Equatable {
  const NutritionInfo({
    required this.calories,
    required this.protein,
    required this.carbohydrates,
    required this.fat,
    this.saturatedFat,
    this.fiber,
    this.sugar,
    this.sodium,
    this.nutriScore,
    this.novaGroup,
    this.ecoScore,
    this.servingSize,
    this.basis,
    this.source,
    this.confidence,
  });

  /// Deserializes from Map.
  factory NutritionInfo.fromMap(Map<String, dynamic> map) {
    return NutritionInfo(
      calories: _parseOptionalDouble(map['calories'], max: 100000) ?? 0.0,
      protein: _parseOptionalDouble(map['protein'], max: 10000) ?? 0.0,
      carbohydrates:
          _parseOptionalDouble(map['carbohydrates'], max: 10000) ?? 0.0,
      fat: _parseOptionalDouble(map['fat'], max: 10000) ?? 0.0,
      saturatedFat: _parseOptionalDouble(map['saturatedFat'], max: 10000),
      fiber: _parseOptionalDouble(map['fiber'], max: 5000),
      sugar: _parseOptionalDouble(map['sugar'], max: 10000),
      sodium: _parseOptionalDouble(map['sodium'], max: 100000),
      nutriScore: normalizeGrade(map['nutriScore']),
      novaGroup: _parseNovaGroup(map['novaGroup']),
      ecoScore: normalizeGrade(map['ecoScore']),
      servingSize: _normalizeServingSize(map['servingSize']),
      basis: _normalizeEnum(map['basis'], allowedBases),
      source: _normalizeEnum(map['source'], allowedSources),
      confidence: _normalizeEnum(map['confidence'], allowedConfidences),
    );
  }

  static const Set<String> allowedGrades = {'a', 'b', 'c', 'd', 'e'};
  static const Set<String> allowedBases = {
    'per_serving',
    'per_100g',
    'per_recipe',
  };
  static const Set<String> allowedSources = {
    'tkpi',
    'usda',
    'kalre_catalog',
    'off',
    'bpom_ocr',
    'ai_estimate',
    'manual',
  };
  static const Set<String> allowedConfidences = {'high', 'medium', 'low'};

  /// Normalizes a Nutri-Score or Eco-Score grade to lowercase `'a'..'e'`,
  /// returning `null` for invalid or placeholder strings (e.g. `'unknown'`).
  static String? normalizeGrade(dynamic raw) {
    final value = raw?.toString().trim().toLowerCase();
    if (value == null || !allowedGrades.contains(value)) return null;
    return value;
  }

  static String? _normalizeEnum(dynamic raw, Set<String> allowed) {
    final value = raw?.toString().trim().toLowerCase();
    if (value == null || !allowed.contains(value)) return null;
    return value;
  }

  static String? _normalizeServingSize(dynamic raw) {
    final value = raw?.toString().trim();
    if (value == null || value.isEmpty) return null;
    return value.length > 100 ? value.substring(0, 100) : value;
  }

  static double? _parseOptionalDouble(dynamic raw, {double? max}) {
    if (raw == null) return null;
    double? parsed;
    if (raw is num) {
      parsed = raw.toDouble();
    } else if (raw is String) {
      final match = RegExp(r'-?\d+(?:\.\d+)?').firstMatch(raw.trim());
      if (match != null) {
        parsed = double.tryParse(match.group(0)!);
      }
    }
    if (parsed == null || !parsed.isFinite) return null;
    final nonNegative = parsed < 0 ? 0.0 : parsed;
    if (max != null && nonNegative > max) return max;
    return nonNegative;
  }

  static int? _parseNovaGroup(dynamic raw) {
    if (raw == null) return null;
    final parsed = raw is num ? raw.toInt() : int.tryParse(raw.toString().trim());
    if (parsed == null || parsed < 1 || parsed > 4) return null;
    return parsed;
  }

  /// Attempts to parse a [NutritionInfo] from dynamic AI/JSON-LD/Firestore data.
  /// Returns `null` if [raw] is not a Map or contains no numeric nutrition metrics.
  static NutritionInfo? tryFromMap(
    dynamic raw, {
    String? fallbackBasis,
    String? fallbackSource,
    String? fallbackConfidence,
  }) {
    if (raw is! Map) return null;
    final map = <String, dynamic>{
      for (final entry in raw.entries) entry.key.toString(): entry.value,
    };

    final calories = _parseOptionalDouble(
      map['calories'] ?? map['caloriesKcal'],
      max: 100000,
    );
    final protein = _parseOptionalDouble(
      map['protein'] ?? map['proteinG'] ?? map['proteinContent'],
      max: 10000,
    );
    final carbohydrates = _parseOptionalDouble(
      map['carbohydrates'] ?? map['carbsG'] ?? map['carbohydrateContent'],
      max: 10000,
    );
    final fat = _parseOptionalDouble(
      map['fat'] ?? map['fatG'] ?? map['fatContent'],
      max: 10000,
    );
    final saturatedFat = _parseOptionalDouble(
      map['saturatedFat'] ?? map['saturatedFatContent'],
      max: 10000,
    );
    final fiber = _parseOptionalDouble(
      map['fiber'] ?? map['fiberG'] ?? map['fiberContent'],
      max: 5000,
    );
    final sugar = _parseOptionalDouble(
      map['sugar'] ?? map['sugarContent'],
      max: 10000,
    );
    final sodium = _parseOptionalDouble(
      map['sodium'] ?? map['sodiumMg'] ?? map['sodiumContent'],
      max: 100000,
    );

    final hasNumericData =
        calories != null ||
        protein != null ||
        carbohydrates != null ||
        fat != null;
    if (!hasNumericData) return null;

    return NutritionInfo(
      calories: calories ?? 0.0,
      protein: protein ?? 0.0,
      carbohydrates: carbohydrates ?? 0.0,
      fat: fat ?? 0.0,
      saturatedFat: saturatedFat,
      fiber: fiber,
      sugar: sugar,
      sodium: sodium,
      nutriScore: normalizeGrade(map['nutriScore']),
      novaGroup: _parseNovaGroup(map['novaGroup']),
      ecoScore: normalizeGrade(map['ecoScore']),
      servingSize: _normalizeServingSize(map['servingSize']),
      basis: _normalizeEnum(map['basis'] ?? fallbackBasis, allowedBases),
      source: _normalizeEnum(map['source'] ?? fallbackSource, allowedSources),
      confidence: _normalizeEnum(
        map['confidence'] ?? fallbackConfidence,
        allowedConfidences,
      ),
    );
  }

  /// Total Energy in kilocalories (kcal)
  final double calories;

  /// Protein in grams (g)
  final double protein;

  /// Carbohydrates in grams (g)
  final double carbohydrates;

  /// Total Fat in grams (g)
  final double fat;

  /// Saturated Fat in grams (g)
  final double? saturatedFat;

  /// Dietary Fiber in grams (g)
  final double? fiber;

  /// Total Sugars in grams (g)
  final double? sugar;

  /// Sodium in milligrams (mg)
  final double? sodium;

  /// Nutri-Score grade ('a', 'b', 'c', 'd', 'e')
  final String? nutriScore;

  /// NOVA ultra-processed food classification (1 = Unprocessed, 2 = Culinary ingredients, 3 = Processed, 4 = Ultra-processed)
  final int? novaGroup;

  /// Eco-Score grade ('a', 'b', 'c', 'd', 'e')
  final String? ecoScore;

  /// Standard serving description (e.g. "1 serving", "100g", "1 cup (240ml)")
  final String? servingSize;

  /// Canonical basis: `'per_serving' | 'per_100g' | 'per_recipe'`
  final String? basis;

  /// Canonical source: `'tkpi' | 'usda' | 'kalre_catalog' | 'off' | 'bpom_ocr' | 'ai_estimate' | 'manual'`
  final String? source;

  /// Estimate confidence: `'high' | 'medium' | 'low'`
  final String? confidence;

  /// Returns a scaled copy of the nutrition info (e.g. for multiple servings).
  NutritionInfo scaled(double scale) {
    if (scale <= 0) return this;
    return NutritionInfo(
      calories: calories * scale,
      protein: protein * scale,
      carbohydrates: carbohydrates * scale,
      fat: fat * scale,
      saturatedFat: saturatedFat != null ? saturatedFat! * scale : null,
      fiber: fiber != null ? fiber! * scale : null,
      sugar: sugar != null ? sugar! * scale : null,
      sodium: sodium != null ? sodium! * scale : null,
      nutriScore: nutriScore,
      novaGroup: novaGroup,
      ecoScore: ecoScore,
      servingSize: servingSize,
      basis: basis,
      source: source,
      confidence: confidence,
    );
  }

  /// Calculates the ratio of calories from Protein, Carbs, and Fat.
  /// (Protein: 4 kcal/g, Carbs: 4 kcal/g, Fat: 9 kcal/g).
  Map<String, double> get macroPercentages {
    final proteinKcal = protein * 4.0;
    final carbsKcal = carbohydrates * 4.0;
    final fatKcal = fat * 9.0;
    final totalMacroKcal = proteinKcal + carbsKcal + fatKcal;

    if (totalMacroKcal <= 0) {
      return {'protein': 0.33, 'carbs': 0.33, 'fat': 0.34};
    }

    return {
      'protein': (proteinKcal / totalMacroKcal).clamp(0.0, 1.0),
      'carbs': (carbsKcal / totalMacroKcal).clamp(0.0, 1.0),
      'fat': (fatKcal / totalMacroKcal).clamp(0.0, 1.0),
    };
  }

  /// Evaluates dietary health tags based on nutritional profile.
  List<String> get healthTags {
    final tags = <String>[];
    if (protein >= 20) tags.add('highProtein');
    if (carbohydrates <= 15 && calories > 0) tags.add('lowCarb');
    if (calories > 0 && calories <= 350) tags.add('lowCalorie');
    if ((fiber ?? 0) >= 5) tags.add('highFiber');
    if ((sodium ?? 0) > 0 && (sodium ?? 0) <= 140) tags.add('lowSodium');
    if (carbohydrates <= 10 && fat >= 15) tags.add('ketoFriendly');
    return tags;
  }

  /// Serializes to Map for Firestore and JSON storage.
  Map<String, dynamic> toMap() {
    final normalizedNutriScore = normalizeGrade(nutriScore);
    final normalizedEcoScore = normalizeGrade(ecoScore);
    final normalizedNova = _parseNovaGroup(novaGroup);
    final normalizedServing = _normalizeServingSize(servingSize);
    final normalizedBasis = _normalizeEnum(basis, allowedBases);
    final normalizedSource = _normalizeEnum(source, allowedSources);
    final normalizedConfidence = _normalizeEnum(confidence, allowedConfidences);

    return {
      'calories': _clampFinite(calories, 100000),
      'protein': _clampFinite(protein, 10000),
      'carbohydrates': _clampFinite(carbohydrates, 10000),
      'fat': _clampFinite(fat, 10000),
      if (saturatedFat != null && saturatedFat!.isFinite)
        'saturatedFat': _clampFinite(saturatedFat!, 10000),
      if (fiber != null && fiber!.isFinite)
        'fiber': _clampFinite(fiber!, 5000),
      if (sugar != null && sugar!.isFinite)
        'sugar': _clampFinite(sugar!, 10000),
      if (sodium != null && sodium!.isFinite)
        'sodium': _clampFinite(sodium!, 100000),
      'nutriScore': ?normalizedNutriScore,
      'novaGroup': ?normalizedNova,
      'ecoScore': ?normalizedEcoScore,
      'servingSize': ?normalizedServing,
      'basis': ?normalizedBasis,
      'source': ?normalizedSource,
      'confidence': ?normalizedConfidence,
    };
  }

  static double _clampFinite(double value, double max) {
    if (!value.isFinite || value < 0) return 0.0;
    return value > max ? max : value;
  }

  NutritionInfo copyWith({
    double? calories,
    double? protein,
    double? carbohydrates,
    double? fat,
    double? saturatedFat,
    double? fiber,
    double? sugar,
    double? sodium,
    String? nutriScore,
    int? novaGroup,
    String? ecoScore,
    String? servingSize,
    String? basis,
    String? source,
    String? confidence,
  }) {
    return NutritionInfo(
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbohydrates: carbohydrates ?? this.carbohydrates,
      fat: fat ?? this.fat,
      saturatedFat: saturatedFat ?? this.saturatedFat,
      fiber: fiber ?? this.fiber,
      sugar: sugar ?? this.sugar,
      sodium: sodium ?? this.sodium,
      nutriScore: nutriScore ?? this.nutriScore,
      novaGroup: novaGroup ?? this.novaGroup,
      ecoScore: ecoScore ?? this.ecoScore,
      servingSize: servingSize ?? this.servingSize,
      basis: basis ?? this.basis,
      source: source ?? this.source,
      confidence: confidence ?? this.confidence,
    );
  }

  @override
  List<Object?> get props => [
        calories,
        protein,
        carbohydrates,
        fat,
        saturatedFat,
        fiber,
        sugar,
        sodium,
        nutriScore,
        novaGroup,
        ecoScore,
        servingSize,
        basis,
        source,
        confidence,
      ];
}
