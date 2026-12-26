import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/services/recipe_dietary_tagger.dart';
import 'package:slera/shared/utils/ingredient_name_cleaner.dart';

Recipe _recipe({
  required String title,
  required List<String> ingredients,
  List<String> tags = const [],
}) {
  return Recipe(
    id: 'r1',
    title: title,
    description: '',
    ingredients: [
      for (var i = 0; i < ingredients.length; i++)
        Ingredient(
          id: 'i$i',
          displayName: ingredients[i],
          name: ingredients[i],
          quantity: 1,
          unit: 'pcs',
        ),
    ],
    steps: const [],
    authorId: 'u1',
    sourceType: 'user_created',
    originalLanguage: 'id',
    servings: 2,
    tags: tags,
    createdAt: DateTime(2026, 12, 1),
  );
}

void main() {
  group('IngredientNameCleaner', () {
    test('extracts spaced Indonesian unit prefixes', () {
      final pala = IngredientNameCleaner.clean('Bh pala');
      expect(pala.name, 'pala');
      expect(pala.extractedUnit, 'buah');

      final kemiri = IngredientNameCleaner.clean('Btr kemiri');
      expect(kemiri.name, 'kemiri');
      expect(kemiri.extractedUnit, 'butir');
    });

    test('splits legacy camelCase unit prefixes and names', () {
      final pala = IngredientNameCleaner.clean('BhPala');
      expect(pala.name, 'Pala');
      expect(pala.extractedUnit, 'buah');

      expect(IngredientNameCleaner.displayName('BawangPutih'), 'Bawang Putih');
      expect(IngredientNameCleaner.displayName('SantanEncer'), 'Santan Encer');
    });
  });

  group('RecipeDietaryTagger', () {
    test('tags pork- and alcohol-free recipes as Halal', () {
      final r = _recipe(
        title: 'Gulai Ayam Jengkol',
        ingredients: ['Daging ayam', 'Jengkol', 'Santan', 'Lengkuas'],
      );
      expect(RecipeDietaryTagger.effectiveTags(r), contains('Halal'));
    });

    test('does not tag pork or alcohol recipes as Halal', () {
      final pork = _recipe(
        title: 'Crispy Pork Belly',
        ingredients: ['Pork belly', 'Salt', 'Garlic'],
      );
      expect(RecipeDietaryTagger.effectiveTags(pork), isNot(contains('Halal')));

      final wine = _recipe(
        title: 'Braised Beef',
        ingredients: ['Beef', 'Red wine', 'Onion'],
      );
      expect(RecipeDietaryTagger.effectiveTags(wine), isNot(contains('Halal')));

      final mirin = _recipe(
        title: 'Teriyaki Chicken',
        ingredients: ['Chicken', 'Soy sauce', 'Mirin'],
      );
      expect(RecipeDietaryTagger.effectiveTags(mirin), isNot(contains('Halal')));
    });
  });
}
