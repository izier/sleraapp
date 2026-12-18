import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

import 'ai_model_router.dart';

import '../../core/utils/logger.dart';
import '../../features/nutrition/domain/entities/nutrition_info.dart';
import '../../features/pantry/domain/entities/pantry_line.dart';
import '../../features/personalization/presentation/providers/personalization_provider.dart';
import '../../features/recipe/domain/entities/ingredient.dart';
import '../../features/recipe/domain/entities/recipe.dart';
import '../../features/recipe/domain/entities/step.dart' as recipe_step;

class PantryChefResponse {
  const PantryChefResponse({
    required this.message,
    this.recipeCandidate,
  });

  final String message;
  final Recipe? recipeCandidate;
}

class PantryChefService {
  PantryChefService(this._ai, {AiModelRouter? modelRouter})
      : _modelRouter = modelRouter ?? AiModelRouter();

  final FirebaseAI _ai;
  final AiModelRouter _modelRouter;

  static const Duration modelAttemptTimeout = Duration(seconds: 24);

  Future<PantryChefResponse> chatWithChef({
    required List<PantryLine> pantryItems,
    required bool isStrict,
    required List<({String role, String text})> history,
    required String userPrompt,
    UserPersonalization? personalization,
    Recipe? activeDraftRecipe,
    String locale = 'en',
  }) async {
    final fullPrompt = buildPrompt(
      pantryItems: pantryItems,
      isStrict: isStrict,
      history: history,
      userPrompt: userPrompt,
      personalization: personalization,
      activeDraftRecipe: activeDraftRecipe,
      locale: locale,
    );

    Object? lastError;
    for (final modelName in _modelRouter.resolveModels(AiModelTask.balanced)) {
      try {
        final model = _ai.generativeModel(
          model: modelName,
          generationConfig: GenerationConfig(
            responseMimeType: 'application/json',
          ),
        );

        final response = await model
            .generateContent([
              Content.multi([TextPart(fullPrompt)]),
            ])
            .timeout(modelAttemptTimeout);

        final text = response.text;
        if (text == null || text.trim().isEmpty) {
          throw const FormatException('Empty response from AI Chef');
        }

        return parseResponse(text, locale: locale);
      } catch (e, st) {
        lastError = e;
        if (AiModelRouter.isUnsupportedModelError(e)) {
          _modelRouter.markModelUnsupported(modelName);
        }
        Logger.log(
          'PantryChefService ($modelName) failed: $e\n$st',
        );
      }
    }

    if (lastError != null) {
      throw lastError;
    }
    throw StateError('No Gemini model succeeded for PantryChefService');
  }

  @visibleForTesting
  static String buildPrompt({
    required List<PantryLine> pantryItems,
    required bool isStrict,
    required List<({String role, String text})> history,
    required String userPrompt,
    UserPersonalization? personalization,
    Recipe? activeDraftRecipe,
    String locale = 'en',
    DateTime? now,
  }) {
    final referenceNow = now ?? DateTime.now();
    final pantrySummary = pantryItems.isEmpty
        ? 'None specified'
        : pantryItems.map((item) {
            final base =
                '${item.displayName} (${_formatQty(item.quantityValue)} ${item.quantityUnit})'
                    .trim();
            final exp = item.expirationExpected;
            if (exp != null && exp.difference(referenceNow).inDays <= 3) {
              return '$base [EXPIRING SOON]';
            }
            return base;
          }).join(', ');

    final modeInstruction = isStrict
        ? 'STRICT PANTRY-ONLY MODE: You MUST use ONLY ingredients from the provided pantry list plus basic household staples (water, salt, black pepper, cooking oil, sugar). Do NOT introduce extra ingredients that require shopping.'
        : 'FLEXIBLE PANTRY-INSPIRED MODE: Prioritize the provided pantry list (especially [EXPIRING SOON] items) as primary ingredients. You may include 1 to 3 complementary optional ingredients if they meaningfully elevate the dish.';

    final personalizationBlock = _buildPersonalizationBlock(personalization);
    final draftBlock = _buildActiveDraftBlock(activeDraftRecipe);
    final conversationText = history.isEmpty
        ? 'None (this is the first culinary request)'
        : history.map((msg) => '${msg.role.toUpperCase()}: ${msg.text}').join('\n');

    final normalizedLocale = locale.toLowerCase().startsWith('id') ? 'id' : locale;
    final languageInstruction = normalizedLocale == 'id'
        ? 'Indonesian (Bahasa Indonesia)'
        : 'English ($normalizedLocale)';

    return '''
You are Chef Slera, an expert personal culinary AI assistant for the Slera cooking app.
Your job is to craft practical, delicious home-cooked recipes tailored to the user's selected ingredients, personal dietary profile, available kitchen appliances, and conversational feedback.

$modeInstruction

Pantry Ingredients Available:
$pantrySummary

$personalizationBlock
$draftBlock
Conversation History:
$conversationText

User Request: "$userPrompt"
Target Output Language: $languageInstruction (write ALL human-readable fields: message, title, description, ingredient displayNames/units/notes, step instructions, notes, and tags in this language).

Output Requirement:
Return ONLY a valid JSON object (no markdown fences, no commentary) with this exact structure:
{
  "message": "Friendly, concise explanation of the dish (or what you changed in this tweak) and any key tips",
  "hasRecipe": true,
  "recipe": {
    "title": "Recipe Title",
    "description": "Short appetizing 1-2 sentence description",
    "servings": 2,
    "portionSize": "1 bowl (~350g)",
    "prepTimeMinutes": 10,
    "cookTimeMinutes": 15,
    "hardware": ["Skillet"],
    "notes": "Helpful prep, storage, or substitution tip tailored to the user.",
    "ingredients": [
      {
        "name": "canonical ingredient name",
        "displayName": "200 g chicken breast, diced",
        "quantity": 200,
        "unit": "g",
        "note": "diced"
      }
    ],
    "steps": [
      {
        "instruction": "Heat oil in a skillet over medium heat and sear chicken for 5 minutes until golden.",
        "timerSeconds": 300
      }
    ],
    "tags": ["Chef Slera", "Quick", "High Protein"],
    "nutrition": {
      "calories": 420,
      "protein": 34,
      "carbohydrates": 28,
      "fat": 18,
      "fiber": 4,
      "sodium": 520,
      "basis": "per_serving",
      "source": "ai_estimate",
      "confidence": "medium"
    }
  }
}

Rules:
- Prioritize ingredients marked [EXPIRING SOON] whenever they fit naturally.
- Include realistic per-serving "nutrition" (`calories`, `protein`, `carbohydrates`, `fat`, `fiber`, `sodium`, `basis: "per_serving"`, `source: "ai_estimate"`, `confidence`) when ingredient quantities allow a reasonable estimate, or omit/null it otherwise.
- If Active Recipe Draft is provided and the user asks to adjust/tweak/substitute/scale it, return the COMPLETE modified recipe in "recipe" (keeping good unchanged details intact) and summarize the changes in "message".
- If the request is a general cooking question that does not ask for or modify a recipe, set "hasRecipe": false and omit "recipe".
''';
  }

  static String _buildPersonalizationBlock(UserPersonalization? p) {
    if (p == null) {
      return 'User Personalization: Guest mode (no personal restrictions active; default to 2 servings).';
    }

    final lines = <String>[
      'User Personalization (MUST RESPECT):',
      '- Allergies (STRICTLY EXCLUDE): ${p.allergies.isEmpty ? 'None' : p.allergies.join(', ')}',
      '- Food Prohibitions (STRICTLY EXCLUDE): ${p.foodProhibitions.isEmpty ? 'None' : p.foodProhibitions.join(', ')}',
      '- Dietary Preferences: ${p.dietaryPreferences.isEmpty ? 'None' : p.dietaryPreferences.join(', ')}',
      '- Household Servings Target: ${p.householdSize} servings${p.householdAudience.isNotEmpty ? ' (cooking for: ${p.householdAudience.join(', ')})' : ''}',
      '- Kitchen Appliances Available: ${p.appliances.isEmpty ? 'Standard stovetop & basic cookware' : p.appliances.join(', ')}',
      '- Preferred Unit System: ${p.unitSystem.isEmpty ? 'Metric' : p.unitSystem}',
    ];
    if (p.cuisinePreferences.isNotEmpty) {
      lines.add('- Favorite Cuisines: ${p.cuisinePreferences.join(', ')}');
    }
    if (p.primaryGoals.isNotEmpty) {
      lines.add('- Cooking Goals: ${p.primaryGoals.join(', ')}');
    }
    if (p.mealFocus.isNotEmpty) {
      lines.add('- Meal Focus: ${p.mealFocus.join(', ')}');
    }
    if (p.customTags.isNotEmpty) {
      lines.add('- Custom Notes/Tags: ${p.customTags.join(', ')}');
    }
    return lines.join('\n');
  }

  static String _buildActiveDraftBlock(Recipe? draft) {
    if (draft == null) return '';
    final ingredients = draft.ingredients
        .map(
          (i) =>
              '- ${i.displayName.isNotEmpty ? i.displayName : '${_formatQty(i.quantity)} ${i.unit} ${i.name}'.trim()}',
        )
        .join('\n');
    final steps = draft.steps
        .map((s) {
          final timer = s.timers.isNotEmpty ? ' [timer: ${s.timers.first}s]' : '';
          return '${s.index + 1}. ${s.instruction}$timer';
        })
        .join('\n');

    return '''
Active Recipe Draft (for iterative tweaking):
Title: ${draft.title}
Description: ${draft.description}
Servings: ${draft.servings}
Hardware: ${draft.hardware.join(', ')}
Ingredients:
$ingredients
Steps:
$steps
''';
  }

  @visibleForTesting
  static PantryChefResponse parseResponse(
    String rawText, {
    String locale = 'en',
  }) {
    final jsonStr = _extractJson(rawText);
    final data = json.decode(jsonStr) as Map<String, dynamic>;

    final message =
        (data['message'] as String?)?.trim().isNotEmpty == true
            ? (data['message'] as String).trim()
            : 'Here is a custom recipe idea for you!';
    final hasRecipe = data['hasRecipe'] as bool? ?? (data['recipe'] is Map);

    Recipe? recipe;
    if (hasRecipe && data['recipe'] is Map<String, dynamic>) {
      final r = data['recipe'] as Map<String, dynamic>;
      final rawIngredients = r['ingredients'] as List? ?? [];
      final ingredientsList = <Ingredient>[];
      final nowMicros = DateTime.now().microsecondsSinceEpoch;

      for (int i = 0; i < rawIngredients.length; i++) {
        final rawItem = rawIngredients[i];
        if (rawItem is! Map<String, dynamic>) continue;
        final ingName = (rawItem['name'] as String?)?.trim().isNotEmpty == true
            ? (rawItem['name'] as String).trim()
            : 'Ingredient ${i + 1}';
        final rawDisplay = (rawItem['displayName'] as String?)?.trim();
        ingredientsList.add(
          Ingredient(
            id: 'ing_${nowMicros}_$i',
            name: ingName,
            displayName: (rawDisplay != null && rawDisplay.isNotEmpty)
                ? rawDisplay
                : ingName,
            quantity: (rawItem['quantity'] as num? ?? 1.0).toDouble(),
            unit: (rawItem['unit'] as String?)?.trim() ?? '',
            note: (rawItem['note'] as String?)?.trim(),
          ),
        );
      }

      final rawSteps = r['steps'] as List? ?? [];
      final stepsList = <recipe_step.Step>[];
      for (int i = 0; i < rawSteps.length; i++) {
        final rawStep = rawSteps[i];
        if (rawStep is Map<String, dynamic>) {
          final instruction =
              (rawStep['instruction'] as String?)?.trim() ?? '';
          if (instruction.isEmpty) continue;
          final timerSec = (rawStep['timerSeconds'] as num?)?.toInt() ?? 0;
          stepsList.add(
            recipe_step.Step(
              index: stepsList.length,
              instruction: instruction,
              timers: timerSec > 0 ? [timerSec] : const [],
            ),
          );
        } else {
          final instruction = rawStep.toString().trim();
          if (instruction.isEmpty) continue;
          stepsList.add(
            recipe_step.Step(
              index: stepsList.length,
              instruction: instruction,
            ),
          );
        }
      }

      final rawTags = (r['tags'] as List? ?? [])
          .map((t) => t.toString().trim())
          .where((t) => t.isNotEmpty)
          .toList();
      if (!rawTags.any((t) => t.toLowerCase() == 'chef slera')) {
        rawTags.insert(0, 'Chef Slera');
      }

      final hardware = (r['hardware'] as List? ?? [])
          .map((h) => h.toString().trim())
          .where((h) => h.isNotEmpty)
          .toList();

      final normalizedLang = locale.trim().isEmpty ? 'en' : locale.trim();
      final nutrition = NutritionInfo.tryFromMap(
        r['nutrition'],
        fallbackBasis: 'per_serving',
        fallbackSource: 'ai_estimate',
        fallbackConfidence: 'medium',
      );

      recipe = Recipe(
        id: 'pantry_chef_$nowMicros',
        title: (r['title'] as String?)?.trim().isNotEmpty == true
            ? (r['title'] as String).trim()
            : 'Pantry Special',
        description: (r['description'] as String?)?.trim() ?? '',
        ingredients: ingredientsList,
        steps: stepsList,
        authorId: 'chef_slera_ai',
        createdAt: DateTime.now(),
        servings: ((r['servings'] as num?)?.toInt() ?? 2).clamp(1, 100),
        sourceType: 'manual',
        originalLanguage: normalizedLang,
        visibility: 'private',
        portionSize: (r['portionSize'] as String?)?.trim(),
        notes: (r['notes'] as String?)?.trim(),
        hardware: hardware,
        tags: rawTags,
        nutrition: nutrition,
      );
    }

    return PantryChefResponse(
      message: message,
      recipeCandidate: recipe,
    );
  }

  static String _formatQty(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(1);
  }

  static String _extractJson(String rawText) {
    final text = rawText.trim();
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
