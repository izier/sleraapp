import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';

import '../../features/recipe/domain/entities/ingredient.dart';
import '../../features/recipe/domain/entities/recipe.dart';
import '../../features/recipe/domain/entities/step.dart';

class RecipeTranslationService {
  RecipeTranslationService(this._model);

  final GenerativeModel _model;

  // ---------------------------------------------------------------------------
  // System prompt — static const so ai_providers.dart can set it as
  // systemInstruction on the model level, enabling context caching.
  // Kept minimal: translation needs far fewer rules than parsing.
  // ---------------------------------------------------------------------------
  static const systemPrompt =
      'You are a recipe translator. '
      'Translate only human-readable text fields (title, description, name, displayName, instruction). '
      'Never change ids, quantities, units, indexes, or durations. '
      'Return only valid JSON matching the input schema exactly. No explanation.';

  Future<Recipe> translateRecipe(Recipe recipe, String targetLanguage) async {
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

    // Single user message: target language + payload.
    // No second Content.text() needed — system instruction is on the model.
    // responseMimeType: 'application/json' is set on the model in ai_providers.dart,
    // so response.text is already raw JSON — no regex stripping required.
    final response = await _model.generateContent([
      Content.text('Translate into "$targetLanguage":\n${json.encode(payload)}'),
    ]);

    var text = response.text;
    if (text == null || text.trim().isEmpty) {
      throw Exception('Empty translation response from Gemini');
    }

    // Defensive JSON cleaning
    text = text.trim();
    if (text.contains('```')) {
      final match = RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```').firstMatch(text);
      if (match != null) {
        text = match.group(1)!;
      }
    }

    Map<String, dynamic> result;
    try {
      result = json.decode(text) as Map<String, dynamic>;
    } catch (e) {
      if (e is FormatException && text.length > 100) {
        // Attempt recovery for truncation
        Map<String, dynamic>? recovered;
        try { recovered = json.decode('$text"}'); } catch (_) {}
        if (recovered == null) {
          try { recovered = json.decode('$text"]}'); } catch (_) {}
        }
        if (recovered != null) {
          result = recovered;
        } else {
          rethrow;
        }
      } else {
        rethrow;
      }
    }

    return recipe.copyWith(
      title: result['title']?.toString() ?? recipe.title,
      description: result['description']?.toString() ?? recipe.description,
      ingredients: _translatedIngredients(result, recipe),
      steps: _translatedSteps(result, recipe),
    );
  }

  // ---------------------------------------------------------------------------
  // Mapping helpers — fall back to original values on any missing/bad field
  // ---------------------------------------------------------------------------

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
      timers: fallback.timers,
      imageUrls: fallback.imageUrls,
      videoUrl: fallback.videoUrl,
      videoTimestamp: fallback.videoTimestamp,
    );
  }
}
