import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/recipe/presentation/widgets/catering_quotation_sheet.dart';
import 'package:slera/features/recipe/presentation/widgets/recipe_cost_tier_breakdown_sheet.dart';
import 'package:slera/features/shopping/domain/services/ingredient_cost_resolver.dart';

void main() {
  group('CateringQuotationSheet - Business Costing Logic', () {
    test('renders catering quotation widget without errors', () {
      final personalization = UserPersonalization.empty();
      final topDrivers = [
        const IngredientTierBreakdown(
          ingredientId: 'chicken_egg',
          ingredientName: 'Telur Ayam',
          quantityLabel: '10 pcs',
          localPrice: 28500.0,
          currency: 'IDR',
          activeSource: IngredientCostSource.localIndex,
        ),
      ];

      final sheet = CateringQuotationSheet(
        recipeTitle: 'Nasi Goreng Spesial',
        servings: 100,
        sellingPricePerServing: 35000.0,
        cogsPerServing: 18000.0,
        grandTotalCogs: 1800000.0,
        currency: 'IDR',
        personalization: personalization,
        topCostDrivers: topDrivers,
        scale: 1.0,
      );

      expect(sheet.recipeTitle, equals('Nasi Goreng Spesial'));
      expect(sheet.servings, equals(100));
      expect(sheet.cogsPerServing, equals(18000.0));
      expect(sheet.sellingPricePerServing, equals(35000.0));
      expect(sheet.topCostDrivers.length, equals(1));
    });
  });
}
