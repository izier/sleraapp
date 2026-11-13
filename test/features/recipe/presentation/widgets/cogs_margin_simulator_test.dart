import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/presentation/widgets/catering_quotation_sheet.dart';
import 'package:slera/features/recipe/presentation/widgets/recipe_cost_tier_breakdown_sheet.dart';
import 'package:slera/features/shopping/domain/services/ingredient_cost_resolver.dart';
import 'package:slera/l10n/app_localizations.dart';

void main() {
  group('COGS & Profit Margin Simulator Logic', () {
    test('calculates correct portion cost, margins and batch profit', () {
      const grandTotal = 60000.0;
      const scaledServings = 4;
      const cogsPerServing = grandTotal / scaledServings; // 15,000

      expect(cogsPerServing, 15000.0);

      // Scenario A: Healthy margin (30% food cost target)
      const sellingPriceHealthy = 50000.0;
      const foodCostHealthy = (cogsPerServing / sellingPriceHealthy) * 100;
      const grossProfitHealthy = sellingPriceHealthy - cogsPerServing;
      const grossMarginHealthy = (grossProfitHealthy / sellingPriceHealthy) * 100;
      const batchProfitHealthy = grossProfitHealthy * scaledServings;

      expect(foodCostHealthy, 30.0);
      expect(grossProfitHealthy, 35000.0);
      expect(grossMarginHealthy, 70.0);
      expect(batchProfitHealthy, 140000.0);
      expect(foodCostHealthy <= 30.0, isTrue); // Healthy category

      // Scenario B: Standard margin (33.3% food cost)
      const sellingPriceStandard = 45000.0;
      const foodCostStandard = (cogsPerServing / sellingPriceStandard) * 100;
      expect(foodCostStandard, closeTo(33.33, 0.05));
      expect(foodCostStandard > 30.0 && foodCostStandard <= 35.0, isTrue); // Standard category

      // Scenario C: Thin margin (40% food cost)
      const sellingPriceThin = 37500.0;
      const foodCostThin = (cogsPerServing / sellingPriceThin) * 100;
      expect(foodCostThin, 40.0);
      expect(foodCostThin > 35.0, isTrue); // Thin category
    });

    test('orders Pareto 80/20 cost drivers accurately by total expenditure', () {
      const scale = 2.0; // scaled for party
      const breakdowns = [
        IngredientTierBreakdown(
          ingredientId: 'salt',
          ingredientName: 'Garam',
          quantityLabel: '1 sdt',
          localPrice: 1000,
          currency: 'IDR',
          activeSource: IngredientCostSource.localIndex,
        ),
        IngredientTierBreakdown(
          ingredientId: 'chicken',
          ingredientName: 'Daging Ayam',
          quantityLabel: '500 g',
          localPrice: 25000,
          currency: 'IDR',
          activeSource: IngredientCostSource.localIndex,
        ),
        IngredientTierBreakdown(
          ingredientId: 'shallot',
          ingredientName: 'Bawang Merah',
          quantityLabel: '100 g',
          localPrice: 6000,
          currency: 'IDR',
          activeSource: IngredientCostSource.localIndex,
        ),
      ];

      // Sort descending by cost
      final sorted = List<IngredientTierBreakdown>.from(breakdowns)
        ..sort((a, b) {
          final aCost = (a.activePrice ?? 0.0) * scale;
          final bCost = (b.activePrice ?? 0.0) * scale;
          return bCost.compareTo(aCost);
        });

      expect(sorted.first.ingredientName, 'Daging Ayam');
      expect((sorted.first.activePrice! * scale), 50000.0);
      expect(sorted[1].ingredientName, 'Bawang Merah');
      expect(sorted[2].ingredientName, 'Garam');

      final totalExpenditure = sorted.fold<double>(
        0.0,
        (acc, b) => acc + ((b.activePrice ?? 0.0) * scale),
      ); // 50000 + 12000 + 2000 = 64000

      expect(totalExpenditure, 64000.0);
      final chickenShare = (sorted[0].activePrice! * scale) / totalExpenditure;
      expect(chickenShare, closeTo(0.781, 0.01)); // ~78.1% of cost
    });

    test('supports commercial batch scaling ratios from 4 to 100 servings', () {
      final recipe = Recipe(
        id: 'r1',
        title: 'Nasi Goreng Spesial',
        description: 'Enak dan lezat',
        authorId: 'u1',
        sourceType: 'manual',
        originalLanguage: 'id',
        servings: 4,
        ingredients: const [],
        steps: const [],
        createdAt: DateTime.now(),
      );

      final presets = [4, 10, 25, 50, 100];
      final scales = presets.map((p) => p / recipe.servings).toList();

      expect(scales[0], 1.0); // Family (4)
      expect(scales[1], 2.5); // Party (10)
      expect(scales[2], 6.25); // Event (25)
      expect(scales[3], 12.5); // Catering (50)
      expect(scales[4], 25.0); // Commercial Bulk (100)
    });

    testWidgets('renders CateringQuotationSheet with commercial quotation and copy action', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          theme: ThemeData.light().copyWith(
            extensions: const [AppThemeExtension.light],
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: CateringQuotationSheet(
                recipeTitle: 'Rendang Sapi Katering',
                servings: 50,
                sellingPricePerServing: 35000,
                cogsPerServing: 10500,
                grandTotalCogs: 525000,
                currency: 'IDR',
                personalization: UserPersonalization.empty(),
                topCostDrivers: const [
                  IngredientTierBreakdown(
                    ingredientId: 'beef',
                    ingredientName: 'Daging Sapi Gandik',
                    quantityLabel: '5 kg',
                    localPrice: 350000,
                    currency: 'IDR',
                    activeSource: IngredientCostSource.localIndex,
                  ),
                ],
                scale: 12.5,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Rendang Sapi Katering'), findsOneWidget);
      expect(find.text('50 porsi'), findsOneWidget);
      expect(find.text('Harga Jual / Porsi'), findsOneWidget);
      expect(find.text('Total Nilai Penawaran'), findsOneWidget);
      expect(find.text('Ringkasan Keuangan Internal'), findsOneWidget);
      expect(find.text('Salin Ringkasan'), findsOneWidget);
      expect(find.text('Bagikan Penawaran'), findsOneWidget);
    });
  });
}
