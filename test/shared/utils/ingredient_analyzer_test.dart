import 'package:flutter_test/flutter_test.dart';
import 'package:slera/shared/utils/ingredient_analyzer.dart';

void main() {
  group('IngredientAnalyzer Classification Traps & Boundary Matching', () {
    test('classifies eggplant as Produce instead of Protein (egg trap)', () {
      final analysis = IngredientAnalyzer.analyze('eggplant');
      expect(analysis.category, 'Produce');
      expect(analysis.storageType, 'Fridge');
      expect(analysis.shelfLifeDays, 10);
    });

    test('classifies terong (eggplant) as Produce', () {
      final analysis = IngredientAnalyzer.analyze('terong ungu segar');
      expect(analysis.category, 'Produce');
      expect(analysis.storageType, 'Fridge');
    });

    test('classifies watermelon as Produce instead of Beverages (water trap)', () {
      final analysis = IngredientAnalyzer.analyze('watermelon');
      expect(analysis.category, 'Produce');
    });

    test('classifies semangka as Produce', () {
      final analysis = IngredientAnalyzer.analyze('semangka merah');
      expect(analysis.category, 'Produce');
    });

    test('classifies peanut butter as Pantry instead of Dairy (butter trap)', () {
      final analysis = IngredientAnalyzer.analyze('peanut butter');
      expect(analysis.category, 'Pantry');
      expect(analysis.storageType, 'Dry');
    });

    test('classifies bean sprouts and green beans as Produce instead of Protein', () {
      final sprouts = IngredientAnalyzer.analyze('bean sprouts');
      expect(sprouts.category, 'Produce');

      final greenBeans = IngredientAnalyzer.analyze('green beans');
      expect(greenBeans.category, 'Produce');

      final tauge = IngredientAnalyzer.analyze('tauge');
      expect(tauge.category, 'Produce');

      final buncis = IngredientAnalyzer.analyze('buncis');
      expect(buncis.category, 'Produce');
    });

    test('classifies chicken egg and duck egg as Protein with extended fridge life', () {
      final egg = IngredientAnalyzer.analyze('egg');
      expect(egg.category, 'Protein');
      expect(egg.storageType, 'Fridge');
      expect(egg.shelfLifeDays, 21);

      final telur = IngredientAnalyzer.analyze('telur ayam negeri');
      expect(telur.category, 'Protein');
      expect(telur.storageType, 'Fridge');
      expect(telur.shelfLifeDays, 21);
    });

    test('classifies alliums and root vegetables to Pantry storage by default', () {
      final garlic = IngredientAnalyzer.analyze('garlic');
      expect(garlic.category, 'Produce');
      expect(garlic.storageType, 'Pantry');
      expect(garlic.shelfLifeDays, 30);

      final shallot = IngredientAnalyzer.analyze('bawang merah');
      expect(shallot.category, 'Produce');
      expect(shallot.storageType, 'Pantry');
      expect(shallot.shelfLifeDays, 30);

      final potato = IngredientAnalyzer.analyze('kentang');
      expect(potato.category, 'Produce');
      expect(potato.storageType, 'Pantry');
      expect(potato.shelfLifeDays, 30);
    });

    test('classifies delicate produce with shorter shelf life', () {
      final spinach = IngredientAnalyzer.analyze('spinach');
      expect(spinach.category, 'Produce');
      expect(spinach.shelfLifeDays, 5);

      final bayam = IngredientAnalyzer.analyze('bayam segar');
      expect(bayam.category, 'Produce');
      expect(bayam.shelfLifeDays, 5);
    });
  });

  group('IngredientAnalyzer Storage-Aware Shelf Life', () {
    test('chicken shelf life scales drastically between Fridge, Freezer, and Pantry', () {
      final freshChicken = IngredientAnalyzer.analyze('chicken', storageType: 'Fridge');
      expect(freshChicken.shelfLifeDays, 3);

      final frozenChicken = IngredientAnalyzer.analyze('chicken', storageType: 'Freezer');
      expect(frozenChicken.shelfLifeDays, 120);

      final pantryChicken = IngredientAnalyzer.analyze('chicken', storageType: 'Pantry');
      expect(pantryChicken.shelfLifeDays, 1);
    });

    test('beef shelf life respects Indonesian storage labels', () {
      final bekuBeef = IngredientAnalyzer.analyze('daging sapi', storageType: 'beku');
      expect(bekuBeef.storageType, 'Freezer');
      expect(bekuBeef.shelfLifeDays, 120);

      final kulkasBeef = IngredientAnalyzer.analyze('daging sapi', storageType: 'kulkas');
      expect(kulkasBeef.storageType, 'Fridge');
      expect(kulkasBeef.shelfLifeDays, 3);
    });

    test('dairy shelf life adjusts between Fridge, Freezer, and Pantry', () {
      final milk = IngredientAnalyzer.analyze('fresh milk', storageType: 'Fridge');
      expect(milk.category, 'Dairy');
      expect(milk.shelfLifeDays, 10);

      final uht = IngredientAnalyzer.analyze('uht milk', storageType: 'Pantry');
      expect(uht.category, 'Dairy');
      expect(uht.shelfLifeDays, 180);

      final butter = IngredientAnalyzer.analyze('butter', storageType: 'Fridge');
      expect(butter.category, 'Dairy');
      expect(butter.shelfLifeDays, 30);

      final frozenButter = IngredientAnalyzer.analyze('butter', storageType: 'Freezer');
      expect(frozenButter.shelfLifeDays, 60);
    });

    test('spices have extended 2-year shelf life', () {
      final pepper = IngredientAnalyzer.analyze('black pepper');
      expect(pepper.category, 'Pantry');
      expect(pepper.shelfLifeDays, 730);

      final garam = IngredientAnalyzer.analyze('garam');
      expect(garam.category, 'Pantry');
      expect(garam.shelfLifeDays, 730);
    });
  });

  group('IngredientAnalyzer calculateEffectiveConfidence', () {
    test('applies quadratic confidence decay accurately', () {
      final now = DateTime.now();

      // Brand new item: 0 days old -> confidence matches initial
      final brandNew = IngredientAnalyzer.calculateEffectiveConfidence(
        initialConfidence: 0.95,
        lastUpdatedAt: now,
        shelfLifeDays: 10,
      );
      expect(brandNew, closeTo(0.95, 0.01));

      // Halfway expired: 5 days old with 10 day shelf life -> factor is (1 - 0.5)^2 = 0.25 -> 0.95 * 0.25 = 0.2375
      final halfway = IngredientAnalyzer.calculateEffectiveConfidence(
        initialConfidence: 0.95,
        lastUpdatedAt: now.subtract(const Duration(days: 5)),
        shelfLifeDays: 10,
      );
      expect(halfway, closeTo(0.2375, 0.02));

      // Completely expired: 10 days old with 10 day shelf life -> drops to 0.2 floor
      final expired = IngredientAnalyzer.calculateEffectiveConfidence(
        initialConfidence: 0.95,
        lastUpdatedAt: now.subtract(const Duration(days: 10)),
        shelfLifeDays: 10,
      );
      expect(expired, 0.2);

      // Past expiration: 15 days old with 10 day shelf life -> floor of 0.2
      final pastExpired = IngredientAnalyzer.calculateEffectiveConfidence(
        initialConfidence: 0.95,
        lastUpdatedAt: now.subtract(const Duration(days: 15)),
        shelfLifeDays: 10,
      );
      expect(pastExpired, 0.2);
    });
  });

  group('IngredientAnalyzer toDepartment and Refined Canonical Classification', () {
    test('maps canonical categories to standard supermarket departments', () {
      expect(IngredientAnalyzer.toDepartment('proteins'), 'Protein');
      expect(IngredientAnalyzer.toDepartment('tofu_tempeh'), 'Protein');
      expect(IngredientAnalyzer.toDepartment('dairy_eggs', ingredientId: 'chicken_egg'), 'Protein');
      expect(IngredientAnalyzer.toDepartment('dairy_eggs', ingredientId: 'fresh_milk'), 'Dairy');
      expect(IngredientAnalyzer.toDepartment('vegetables'), 'Produce');
      expect(IngredientAnalyzer.toDepartment('fruits'), 'Produce');
      expect(IngredientAnalyzer.toDepartment('chilies'), 'Produce');
      expect(IngredientAnalyzer.toDepartment('aromatics', subCategory: 'alliums'), 'Produce');
      expect(IngredientAnalyzer.toDepartment('aromatics', subCategory: 'dry_spices'), 'Pantry');
      expect(IngredientAnalyzer.toDepartment('staples'), 'Pantry');
      expect(IngredientAnalyzer.toDepartment('seasonings'), 'Pantry');
      expect(IngredientAnalyzer.toDepartment('packaged', ingredientId: 'tea'), 'Beverages');
      expect(IngredientAnalyzer.toDepartment('packaged', ingredientId: 'instant_noodles'), 'Pantry');
    });

    test('analyzes ayam kampung (whole_chicken) and broiler chicken accurately', () {
      final nativeChicken = IngredientAnalyzer.analyze('ayam kampung');
      expect(nativeChicken.category, 'Protein');
      expect(nativeChicken.storageType, 'Fridge');
      expect(nativeChicken.shelfLifeDays, 3);

      final broiler = IngredientAnalyzer.analyze('ayam broiler');
      expect(broiler.category, 'Protein');
      expect(broiler.storageType, 'Fridge');
    });

    test('analyzes fish and seafood correctly as Protein', () {
      final snakehead = IngredientAnalyzer.analyze('ikan gabus');
      expect(snakehead.category, 'Protein');

      final squid = IngredientAnalyzer.analyze('cumi');
      expect(squid.category, 'Protein');
    });
  });
}
