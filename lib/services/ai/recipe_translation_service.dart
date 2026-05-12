import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';

import '../../features/recipe/domain/entities/ingredient.dart';
import '../../features/recipe/domain/entities/recipe.dart';
import '../../features/recipe/domain/entities/step.dart';

class RecipeTranslationService {
  RecipeTranslationService(this._model);

  final GenerativeModel _model;

  Future<Recipe> translateRecipe(Recipe recipe, String targetLanguage) async {
    final payload = {
      'title': recipe.title,
      'description': recipe.description,
      'ingredients': recipe.ingredients
          .map(
            (ingredient) => {
              'id': ingredient.id,
              'name': ingredient.name,
              'displayName': ingredient.displayName,
              'quantity': ingredient.quantity,
              'unit': ingredient.unit,
              'note': ingredient.note,
            },
          )
          .toList(),
      'steps': recipe.steps
          .map(
            (step) => {
              'index': step.index,
              'instruction': step.instruction,
              'duration': step.duration,
            },
          )
          .toList(),
    };

    final response = await _model.generateContent([
      Content.text('''
Translate this recipe JSON into "$targetLanguage" for display only.
Keep quantities, units, ids, step indexes, and durations unchanged.
Return valid JSON with exactly: title, description, ingredients, steps.
Each ingredient must include id, name, displayName, quantity, unit, and note.
Each step must include index, instruction, and duration.
'''),
      Content.text(json.encode(payload)),
    ]);

    final text = response.text;
    if (text == null) throw Exception('Empty translation response');

    final jsonMatch = RegExp(r'\{.*\}', dotAll: true).stringMatch(text);
    if (jsonMatch == null) throw Exception('Could not find translated JSON');

    final result = json.decode(jsonMatch) as Map<String, dynamic>;
    return recipe.copyWith(
      title: result['title']?.toString() ?? recipe.title,
      description: result['description']?.toString() ?? recipe.description,
      ingredients: _translatedIngredients(result, recipe),
      steps: _translatedSteps(result, recipe),
    );
  }

  List<Ingredient> _translatedIngredients(
    Map<String, dynamic> result,
    Recipe fallback,
  ) {
    final raw = result['ingredients'];
    if (raw is! List) return fallback.ingredients;

    return [
      for (var i = 0; i < fallback.ingredients.length; i++)
        _ingredientFromMap(
          i < raw.length && raw[i] is Map ? raw[i] as Map : const {},
          fallback.ingredients[i],
        ),
    ];
  }

  Ingredient _ingredientFromMap(Map raw, Ingredient fallback) {
    return Ingredient(
      id: raw['id']?.toString() ?? fallback.id,
      name: raw['name']?.toString() ?? fallback.name,
      displayName: raw['displayName']?.toString() ?? fallback.displayName,
      quantity: raw['quantity'] is num
          ? (raw['quantity'] as num).toDouble()
          : fallback.quantity,
      unit: raw['unit']?.toString() ?? fallback.unit,
      note: raw['note']?.toString() ?? fallback.note,
    );
  }

  List<Step> _translatedSteps(Map<String, dynamic> result, Recipe fallback) {
    final raw = result['steps'];
    if (raw is! List) return fallback.steps;

    return [
      for (var i = 0; i < fallback.steps.length; i++)
        _stepFromMap(
          i < raw.length && raw[i] is Map ? raw[i] as Map : const {},
          fallback.steps[i],
        ),
    ];
  }

  Step _stepFromMap(Map raw, Step fallback) {
    return Step(
      index: raw['index'] is num
          ? (raw['index'] as num).toInt()
          : fallback.index,
      instruction: raw['instruction']?.toString() ?? fallback.instruction,
      duration: raw['duration'] is num
          ? (raw['duration'] as num).toInt()
          : fallback.duration,
    );
  }
}
