import '../../features/pantry/domain/entities/pantry_line.dart';
import '../../features/recipe/domain/entities/ingredient_substitution.dart';

class IngredientSubstitutionService {
  const IngredientSubstitutionService();

  static const Map<String, List<Map<String, String>>> _culinaryDictionary = {
    'heavy cream': [
      {
        'sub': 'Milk + Butter',
        'ratio': '3/4 cup Milk + 1/4 cup Melted Butter (for 1 cup)',
        'note': 'Simulates fat content and viscosity for sauces and soups.',
      },
      {
        'sub': 'Coconut Milk',
        'ratio': '1:1 ratio',
        'note': 'Provides rich creaminess with a slight coconut aroma.',
      },
      {
        'sub': 'Greek Yogurt',
        'ratio': '1:1 ratio',
        'note': 'Tangy substitute ideal for savory dishes and dips.',
      },
    ],
    'buttermilk': [
      {
        'sub': 'Milk + Lemon Juice',
        'ratio': '1 cup Milk + 1 tbsp Lemon Juice or Vinegar',
        'note': 'Let sit 5 mins until curdled. Perfect for baking.',
      },
      {
        'sub': 'Plain Yogurt',
        'ratio': '3/4 cup Yogurt + 1/4 cup Water',
        'note': 'Replicates acid and thickness for pancakes and batters.',
      },
    ],
    'soy sauce': [
      {
        'sub': 'Tamari',
        'ratio': '1:1 ratio',
        'note': 'Gluten-free alternative with deep umami flavor.',
      },
      {
        'sub': 'Worcestershire Sauce + Salt',
        'ratio': '1:1 ratio',
        'note': 'Rich savory profile with slight tang.',
      },
      {
        'sub': 'Coconut Aminos',
        'ratio': '1:1 ratio',
        'note': 'Slightly sweeter, soy-free alternative.',
      },
    ],
    'breadcrumbs': [
      {
        'sub': 'Rolled Oats',
        'ratio': '1:1 ratio (crushed)',
        'note': 'Hearty texture binder for meatballs and burgers.',
      },
      {
        'sub': 'Crushed Crackers',
        'ratio': '1:1 ratio',
        'note': 'Crispy topping for casseroles and coatings.',
      },
    ],
    'wine': [
      {
        'sub': 'Chicken or Vegetable Broth',
        'ratio': '1:1 ratio + 1 tsp Lemon Juice',
        'note': 'Non-alcoholic acidic deglazing liquid.',
      },
      {
        'sub': 'Apple Cider Vinegar + Water',
        'ratio': '1/2 cup Water + 1 tbsp Vinegar',
        'note': 'Tangy fruitiness for pan sauces.',
      },
    ],
    'egg': [
      {
        'sub': 'Flax Egg (Flaxseed + Water)',
        'ratio': '1 tbsp Ground Flax + 3 tbsp Water per egg',
        'note': 'Let sit 5 mins until gelatinous. Vegan baking binder.',
      },
      {
        'sub': 'Mashed Banana',
        'ratio': '1/4 cup Mashed Banana per egg',
        'note': 'Moist texture binder for sweet baking.',
      },
    ],
    'butter': [
      {
        'sub': 'Margarine',
        'ratio': '1:1 ratio',
        'note': 'Plant-based fat substitute for cooking and baking.',
      },
      {
        'sub': 'Olive Oil',
        'ratio': '3/4 cup Oil per 1 cup Butter',
        'note': 'Healthy fat swap for sauteing and roasting.',
      },
    ],
  };

  List<IngredientSubstitution> getSubstitutions(
    String targetIngredient,
    List<PantryLine> pantryLines,
  ) {
    final cleanTarget = targetIngredient.trim().toLowerCase();
    if (cleanTarget.isEmpty) return const [];

    // Check dictionary
    List<Map<String, String>> dictMatches = [];
    for (final entry in _culinaryDictionary.entries) {
      if (cleanTarget.contains(entry.key) || entry.key.contains(cleanTarget)) {
        dictMatches = entry.value;
        break;
      }
    }

    if (dictMatches.isEmpty) {
      // Default fallback
      dictMatches = [
        {
          'sub': 'Generic Pantry Staple Swap',
          'ratio': '1:1 ratio according to taste',
          'note': 'Adjust seasoning to match original flavor profile.',
        },
      ];
    }

    final pantryNames = pantryLines
        .map((l) => l.displayName.trim().toLowerCase())
        .toSet();

    final results = <IngredientSubstitution>[];
    for (final match in dictMatches) {
      final subName = match['sub']!;
      final ratio = match['ratio']!;
      final note = match['note']!;

      final isAvailable = pantryNames.any(
        (name) =>
            subName.toLowerCase().contains(name) ||
            name.contains(subName.toLowerCase().split(' ').first),
      );

      results.add(
        IngredientSubstitution(
          targetIngredient: targetIngredient,
          substitutedName: subName,
          ratio: ratio,
          culinaryNote: note,
          isAvailableInPantry: isAvailable,
        ),
      );
    }

    // Sort pantry available first
    results.sort((a, b) {
      if (a.isAvailableInPantry != b.isAvailableInPantry) {
        return a.isAvailableInPantry ? -1 : 1;
      }
      return 0;
    });

    return results;
  }
}
