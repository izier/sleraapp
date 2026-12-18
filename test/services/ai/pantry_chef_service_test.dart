import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:slera/services/ai/pantry_chef_service.dart';

void main() {
  group('PantryChefService nutrition contract', () {
    test('buildPrompt includes nutrition schema and rules', () {
      final prompt = PantryChefService.buildPrompt(
        pantryItems: const [],
        isStrict: true,
        history: const [],
        userPrompt: 'Make a high protein chicken bowl',
        locale: 'en',
        now: DateTime.utc(2026, 6, 1),
      );

      expect(prompt, contains('"nutrition"'));
      expect(prompt, contains('"basis": "per_serving"'));
      expect(prompt, contains('"source": "ai_estimate"'));
    });

    test('parseResponse parses nutrition into Recipe.nutrition', () {
      final raw = jsonEncode({
        'message': 'Here is your chicken bowl.',
        'hasRecipe': true,
        'recipe': {
          'title': 'High Protein Chicken Bowl',
          'description': 'Simple grilled chicken bowl.',
          'servings': 2,
          'ingredients': [
            {
              'name': 'chicken breast',
              'displayName': '300 g chicken breast',
              'quantity': 300,
              'unit': 'g',
            },
          ],
          'steps': [
            {
              'instruction': 'Grill chicken for 8 minutes.',
              'timerSeconds': 480,
            },
          ],
          'tags': ['High Protein'],
          'nutrition': {
            'calories': 410,
            'protein': 42,
            'carbohydrates': 24,
            'fat': 12,
            'fiber': 3.5,
            'sodium': 480,
            'basis': 'per_serving',
            'source': 'ai_estimate',
            'confidence': 'medium',
          },
        },
      });

      final parsed = PantryChefService.parseResponse(raw, locale: 'en');
      expect(parsed.recipeCandidate, isNotNull);
      expect(parsed.recipeCandidate!.nutrition, isNotNull);
      expect(parsed.recipeCandidate!.nutrition!.calories, 410.0);
      expect(parsed.recipeCandidate!.nutrition!.protein, 42.0);
      expect(parsed.recipeCandidate!.nutrition!.basis, 'per_serving');
      expect(parsed.recipeCandidate!.nutrition!.source, 'ai_estimate');
      expect(parsed.recipeCandidate!.nutrition!.confidence, 'medium');
    });
  });
}
