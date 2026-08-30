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
  });

  /// Deserializes from Map.
  factory NutritionInfo.fromMap(Map<String, dynamic> map) {
    return NutritionInfo(
      calories: (map['calories'] as num?)?.toDouble() ?? 0.0,
      protein: (map['protein'] as num?)?.toDouble() ?? 0.0,
      carbohydrates: (map['carbohydrates'] as num?)?.toDouble() ?? 0.0,
      fat: (map['fat'] as num?)?.toDouble() ?? 0.0,
      saturatedFat: (map['saturatedFat'] as num?)?.toDouble(),
      fiber: (map['fiber'] as num?)?.toDouble(),
      sugar: (map['sugar'] as num?)?.toDouble(),
      sodium: (map['sodium'] as num?)?.toDouble(),
      nutriScore: map['nutriScore'] as String?,
      novaGroup: (map['novaGroup'] as num?)?.toInt(),
      ecoScore: map['ecoScore'] as String?,
      servingSize: map['servingSize'] as String?,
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
    return {
      'calories': calories,
      'protein': protein,
      'carbohydrates': carbohydrates,
      'fat': fat,
      if (saturatedFat != null) 'saturatedFat': saturatedFat,
      if (fiber != null) 'fiber': fiber,
      if (sugar != null) 'sugar': sugar,
      if (sodium != null) 'sodium': sodium,
      if (nutriScore != null) 'nutriScore': nutriScore,
      if (novaGroup != null) 'novaGroup': novaGroup,
      if (ecoScore != null) 'ecoScore': ecoScore,
      if (servingSize != null) 'servingSize': servingSize,
    };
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
      ];
}
