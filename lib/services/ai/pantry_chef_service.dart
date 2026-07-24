// ignore_for_file: experimental_member_use

import 'dart:convert';
import 'package:firebase_ai/firebase_ai.dart';
import '../../core/utils/logger.dart';
import '../../features/recipe/domain/entities/ingredient.dart';
import '../../features/recipe/domain/entities/recipe.dart';
import '../../features/recipe/domain/entities/step.dart' as recipe_step;
import '../../features/pantry/domain/entities/pantry_line.dart';

class PantryChefResponse {
  const PantryChefResponse({
    required this.message,
    this.recipeCandidate,
  });

  final String message;
  final Recipe? recipeCandidate;
}

class PantryChefService {
  PantryChefService(this._model, [this._templateId]);

  final TemplateGenerativeModel _model;
  final String? _templateId;

  Future<PantryChefResponse> chatWithChef({
    required List<PantryLine> pantryItems,
    required bool isStrict,
    required List<({String role, String text})> history,
    required String userPrompt,
    String locale = 'en',
  }) async {
    final pantrySummary = pantryItems.isEmpty
        ? 'None specified'
        : pantryItems.map((item) {
            return '${item.displayName} (${item.quantityValue} ${item.quantityUnit})';
          }).join(', ');

    final modeInstruction = isStrict
        ? 'STRICT PANTRY-ONLY MODE: You MUST use ONLY ingredients from the provided pantry list plus basic household staples (water, salt, pepper, cooking oil, sugar). Do NOT include any extra ingredients that need to be purchased.'
        : 'FLEXIBLE PANTRY-INSPIRED MODE: Prioritize the provided pantry list as primary ingredients. You may include 1 to 3 optional extra ingredients if they greatly elevate the dish.';

    final conversationText = history.map((msg) => '${msg.role.toUpperCase()}: ${msg.text}').join('\n');

    final fullPrompt = '''
You are Chef Slera, an expert friendly culinary AI assistant.
Your goal is to suggest a delicious recipe based on the user's pantry ingredients and culinary requests.

$modeInstruction

Pantry Ingredients Available:
$pantrySummary

Conversation History:
$conversationText

User Request: "$userPrompt"
Target Output Language: $locale

Output Requirement:
Return ONLY a valid JSON object with the following structure:
{
  "message": "Friendly, encouraging chat response explaining the recipe choice and culinary tips",
  "hasRecipe": true,
  "recipe": {
    "title": "Recipe Title",
    "description": "Short appetizing description",
    "servings": 2,
    "prepTimeMinutes": 10,
    "cookTimeMinutes": 15,
    "ingredients": [
      {
        "name": "ingredient name",
        "displayName": "1 cup ingredient name",
        "quantity": 1.0,
        "unit": "cup",
        "note": "sliced / optional"
      }
    ],
    "steps": [
      "Step 1 description",
      "Step 2 description"
    ],
    "tags": ["PantryChef", "Quick", "Easy"]
  }
}

If the request does NOT require generating a new recipe (e.g. general cooking question or greeting), set "hasRecipe": false and omit "recipe".
''';

    try {
      final tid = _templateId;
      final response = (tid != null && tid.isNotEmpty)
          ? await _model.generateContent(
              tid,
              inputs: {
                'recipeEvidence': fullPrompt,
                'locale': locale,
              },
            )
          : await _model.generateContent(
              '',
              inputs: {
                'recipeEvidence': fullPrompt,
                'locale': locale,
              },
            );

      final text = response.text;
      if (text == null || text.trim().isEmpty) {
        throw const FormatException('Empty response from AI Chef');
      }

      return _parseResponse(text);
    } catch (e) {
      Logger.log('PantryChefService error: $e');
      return const PantryChefResponse(
        message:
            'Chef Slera is ready! I can help you create a delicious meal using your pantry ingredients. What kind of dish are you craving today?',
      );
    }
  }

  PantryChefResponse _parseResponse(String rawText) {
    final jsonStr = _extractJson(rawText);
    final data = json.decode(jsonStr) as Map<String, dynamic>;

    final message =
        data['message'] as String? ?? 'Here is a custom recipe idea for you!';
    final hasRecipe = data['hasRecipe'] as bool? ?? false;

    Recipe? recipe;
    if (hasRecipe && data['recipe'] is Map<String, dynamic>) {
      final r = data['recipe'] as Map<String, dynamic>;
      final rawIngredients = r['ingredients'] as List? ?? [];
      final ingredientsList = <Ingredient>[];

      for (int i = 0; i < rawIngredients.length; i++) {
        final map = rawIngredients[i] as Map<String, dynamic>;
        final ingName = map['name'] as String? ?? 'Ingredient ${i + 1}';
        ingredientsList.add(
          Ingredient(
            id: 'ing_${DateTime.now().microsecondsSinceEpoch}_$i',
            name: ingName,
            displayName: map['displayName'] as String? ?? ingName,
            quantity: (map['quantity'] as num? ?? 1.0).toDouble(),
            unit: map['unit'] as String? ?? '',
            note: map['note'] as String?,
          ),
        );
      }

      final rawSteps = r['steps'] as List? ?? [];
      final stepsList = <recipe_step.Step>[];
      for (int i = 0; i < rawSteps.length; i++) {
        stepsList.add(
          recipe_step.Step(
            index: i,
            instruction: rawSteps[i].toString(),
          ),
        );
      }

      recipe = Recipe(
        id: 'pantry_chef_${DateTime.now().millisecondsSinceEpoch}',
        title: r['title'] as String? ?? 'Pantry Special',
        description: r['description'] as String? ?? '',
        ingredients: ingredientsList,
        steps: stepsList,
        authorId: 'chef_slera_ai',
        createdAt: DateTime.now(),
        servings: (r['servings'] as num? ?? 2).toInt(),
        sourceType: 'ai_generated',
        originalLanguage: 'en',
        tags: (r['tags'] as List? ?? []).map((t) => t.toString()).toList(),
      );
    }

    return PantryChefResponse(
      message: message,
      recipeCandidate: recipe,
    );
  }

  String _extractJson(String rawText) {
    var text = rawText.trim();
    final fenceMatch = RegExp(
      r'```(?:json)?\s*([\s\S]*?)\s*```',
      caseSensitive: false,
    ).firstMatch(text);
    if (fenceMatch != null) {
      final fenced = fenceMatch.group(1)?.trim();
      if (fenced != null && fenced.isNotEmpty) return fenced;
    }
    final firstBrace = text.indexOf('{');
    final lastBrace = text.lastIndexOf('}');
    if (firstBrace != -1 && lastBrace != -1 && lastBrace > firstBrace) {
      return text.substring(firstBrace, lastBrace + 1);
    }
    return text;
  }
}
