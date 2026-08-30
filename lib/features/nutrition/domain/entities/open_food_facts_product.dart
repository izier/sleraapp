import 'package:equatable/equatable.dart';
import 'nutrition_info.dart';

/// Represents a rich food product fetched from OpenFoodFacts.
class OpenFoodFactsProduct extends Equatable {
  const OpenFoodFactsProduct({
    required this.barcode,
    required this.name,
    this.brand,
    this.category,
    this.imageUrl,
    this.quantity,
    this.ingredientsText,
    this.allergens = const [],
    this.nutriScore,
    this.novaGroup,
    this.ecoScore,
    this.nutrition,
    this.servingSize,
    this.stores = const [],
    this.labels = const [],
  });

  final String barcode;
  final String name;
  final String? brand;
  final String? category;
  final String? imageUrl;
  final String? quantity;
  final String? ingredientsText;
  final List<String> allergens;
  final String? nutriScore;
  final int? novaGroup;
  final String? ecoScore;
  final NutritionInfo? nutrition;
  final String? servingSize;
  final List<String> stores;
  final List<String> labels;

  /// User-friendly formatted display title combining brand and product name.
  String get displayName =>
      (brand != null && brand!.isNotEmpty) ? '$brand $name' : name;

  /// Checks if any product allergens intersect with user's prohibited allergens list.
  List<String> findMatchedAllergens(List<String> userProhibitions) {
    if (allergens.isEmpty || userProhibitions.isEmpty) return [];

    final matched = <String>{};
    for (final allergy in allergens) {
      final cleanAllergy = allergy.replaceAll('en:', '').replaceAll('id:', '').toLowerCase().trim();
      for (final prob in userProhibitions) {
        final cleanProb = prob.toLowerCase().trim();
        if (cleanAllergy.contains(cleanProb) || cleanProb.contains(cleanAllergy)) {
          matched.add(prob);
        }
      }
    }
    return matched.toList();
  }

  OpenFoodFactsProduct copyWith({
    String? barcode,
    String? name,
    String? brand,
    String? category,
    String? imageUrl,
    String? quantity,
    String? ingredientsText,
    List<String>? allergens,
    String? nutriScore,
    int? novaGroup,
    String? ecoScore,
    NutritionInfo? nutrition,
    String? servingSize,
    List<String>? stores,
    List<String>? labels,
  }) {
    return OpenFoodFactsProduct(
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      category: category ?? this.category,
      imageUrl: imageUrl ?? this.imageUrl,
      quantity: quantity ?? this.quantity,
      ingredientsText: ingredientsText ?? this.ingredientsText,
      allergens: allergens ?? this.allergens,
      nutriScore: nutriScore ?? this.nutriScore,
      novaGroup: novaGroup ?? this.novaGroup,
      ecoScore: ecoScore ?? this.ecoScore,
      nutrition: nutrition ?? this.nutrition,
      servingSize: servingSize ?? this.servingSize,
      stores: stores ?? this.stores,
      labels: labels ?? this.labels,
    );
  }

  @override
  List<Object?> get props => [
        barcode,
        name,
        brand,
        category,
        imageUrl,
        quantity,
        ingredientsText,
        allergens,
        nutriScore,
        novaGroup,
        ecoScore,
        nutrition,
        servingSize,
        stores,
        labels,
      ];
}
