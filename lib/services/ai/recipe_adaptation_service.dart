import 'dart:convert';
import 'package:firebase_ai/firebase_ai.dart';
import '../../features/recipe/domain/entities/ingredient.dart';
import '../../features/recipe/domain/entities/recipe.dart';
import '../../features/recipe/domain/entities/step.dart';

class RecipeAdaptationService {
  RecipeAdaptationService(this._model);

  final GenerativeModel _model;

  static const systemPrompt =
      'You are a culinary expert and dietary specialist. '
      'Adapt the given recipe based on the user request (e.g., halal, vegan, lower calorie, budget-friendly). '
      'Modify ingredients and instructions as necessary to meet the goal while preserving the dish essence. '
      'IMPORTANT: Ensure all changes in the ingredients list are correctly reflected in the preparation steps instructions. '
      'If you replace an ingredient (e.g., pork with beef), the instructions must mention the new ingredient. '
      'Return only valid JSON matching the input schema exactly. No explanation.';

  Future<Recipe> adaptRecipe(Recipe recipe, String goal) async {
    final payload = {
      'title': recipe.title,
      'description': recipe.description,
      'ingredients': recipe.ingredients
          .map((i) => {
                'id': i.id,
                'name': i.name,
                'displayName': i.displayName,
                'quantity': i.quantity,
                'unit': i.unit,
                'note': i.note,
              },)
          .toList(),
      'steps': recipe.steps
          .map((s) => {
                'index': s.index,
                'instruction': s.instruction,
                'timers': s.timers,
              },)
          .toList(),
    };

    final response = await _model.generateContent([
      Content.text('Adapt this recipe for "$goal":\n${json.encode(payload)}'),
    ]);

    var text = response.text;
    if (text == null || text.trim().isEmpty) {
      throw Exception('Empty adaptation response from Gemini');
    }

    text = text.trim();
    if (text.contains('```')) {
      final match = RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```').firstMatch(text);
      if (match != null) {
        text = match.group(1)!;
      }
    }

    final result = json.decode(text) as Map<String, dynamic>;

    return recipe.copyWith(
      title: result['title']?.toString() ?? recipe.title,
      description: result['description']?.toString() ?? recipe.description,
      ingredients: _adaptedIngredients(result, recipe),
      steps: _adaptedSteps(result, recipe),
    );
  }

  List<Ingredient> _adaptedIngredients(Map<String, dynamic> result, Recipe fallback) {
    final raw = result['ingredients'];
    if (raw is! List) return fallback.ingredients;

    return [
      for (var i = 0; i < raw.length; i++)
        _ingredientFromMap(
          raw[i] is Map ? raw[i] as Map : const {},
          i < fallback.ingredients.length ? fallback.ingredients[i] : null,
        ),
    ];
  }

  Ingredient _ingredientFromMap(Map raw, Ingredient? fallback) {
    return Ingredient(
      id: raw['id']?.toString() ?? (fallback?.id ?? DateTime.now().millisecondsSinceEpoch.toString()),
      name: raw['name']?.toString() ?? (fallback?.name ?? ''),
      displayName: raw['displayName']?.toString() ?? (fallback?.displayName ?? ''),
      quantity: raw['quantity'] is num ? (raw['quantity'] as num).toDouble() : (fallback?.quantity ?? 0.0),
      unit: raw['unit']?.toString() ?? (fallback?.unit ?? ''),
      note: raw['note']?.toString() ?? (fallback?.note ?? ''),
    );
  }

  List<Step> _adaptedSteps(Map<String, dynamic> result, Recipe fallback) {
    final raw = result['steps'];
    if (raw is! List) return fallback.steps;

    return [
      for (var i = 0; i < raw.length; i++)
        _stepFromMap(
          raw[i] is Map ? raw[i] as Map : const {},
          i < fallback.steps.length ? fallback.steps[i] : null,
          i,
        ),
    ];
  }

  Step _stepFromMap(Map raw, Step? fallback, int index) {
    return Step(
      index: raw['index'] is num ? (raw['index'] as num).toInt() : (fallback?.index ?? index),
      instruction: raw['instruction']?.toString() ?? (fallback?.instruction ?? ''),
      timers: fallback?.timers ?? [],
      imageUrls: fallback?.imageUrls ?? [],
      videoUrl: fallback?.videoUrl,
      videoTimestamp: fallback?.videoTimestamp,
    );
  }
}
