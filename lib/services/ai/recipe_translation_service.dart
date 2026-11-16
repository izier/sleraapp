// ignore_for_file: experimental_member_use

import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';

import '../../features/recipe/domain/entities/ingredient.dart';
import '../../features/recipe/domain/entities/recipe.dart';
import '../../features/recipe/domain/entities/step.dart';

class RecipeTranslationService {
  RecipeTranslationService(this._model, this._templateId);

  final TemplateGenerativeModel _model;
  final String _templateId;

  Future<Recipe> translateRecipe(Recipe recipe, String targetLanguage) async {
    final payload = {
      'title': recipe.title,
      'description': recipe.description,
      'ingredients': recipe.ingredients
          .map(
            (i) => {
              'id': i.id,
              'name': i.name,
              'displayName': i.displayName,
              'quantity': i.quantity,
              'unit': i.unit,
              'note': i.note,
              'ingredientId': i.ingredientId,
            },
          )
          .toList(),
      'steps': recipe.steps
          .map(
            (s) => {
              'index': s.index,
              'instruction': s.instruction,
              'timers': s.timers,
              'imageUrls': s.imageUrls,
              'videoUrls': s.videoUrls,
              'videoTimestamp': s.videoTimestamp,
              'videoEndTimestamp': s.videoEndTimestamp,
            },
          )
          .toList(),
      'tags': recipe.tags,
      'imageUrls': recipe.imageUrls,
      'videoUrl': recipe.videoUrl,
      'mainImageUrl': recipe.mainImageUrl,
      'thumbnailUrl': recipe.thumbnailUrl,
      'sourceType': recipe.sourceType,
      'sourceUrl': recipe.sourceUrl,
      'sourceAuthor': recipe.sourceAuthor,
      'visibility': recipe.visibility,
    };

    final response = await _model.generateContent(
      _templateId,
      inputs: {
        'targetLanguage': targetLanguage,
        'payload': json.encode(payload),
      },
    );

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
        try {
          recovered = json.decode('$text"}');
        } catch (_) {}
        if (recovered == null) {
          try {
            recovered = json.decode('$text"]}');
          } catch (_) {}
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
      tags: _stringListFrom(result['tags']) ?? recipe.tags,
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
      ingredientId: raw['ingredientId']?.toString() ?? fallback.ingredientId,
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
          i,
        ),
    ];
  }

  Step _stepFromMap(Map raw, Step? fallback, int index) {
    List<int> parsedTimers = [];
    final timersRaw = raw['timers'];
    if (timersRaw is List) {
      parsedTimers = timersRaw
          .map((e) => e is num ? e.toInt() : int.tryParse(e.toString()) ?? 0)
          .where((e) => e > 0)
          .toList();
    } else {
      parsedTimers = fallback?.timers ?? [];
    }

    return Step(
      index: raw['index'] is num
          ? (raw['index'] as num).toInt()
          : (fallback?.index ?? index),
      instruction:
          raw['instruction']?.toString() ?? (fallback?.instruction ?? ''),
      timers: parsedTimers,
      imageUrls: fallback?.imageUrls ?? [],
      videoUrls: fallback?.videoUrls ?? const [],
      videoTimestamp: fallback?.videoTimestamp,
      videoEndTimestamp: fallback?.videoEndTimestamp,
    );
  }

  List<String>? _stringListFrom(dynamic raw) {
    if (raw is! List) return null;
    return raw.map((value) => value.toString()).toList();
  }
}
