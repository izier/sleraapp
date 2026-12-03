// ignore_for_file: experimental_member_use

import 'dart:convert';
import 'package:firebase_ai/firebase_ai.dart';
import '../../features/recipe/domain/entities/ingredient.dart';
import '../../features/recipe/domain/entities/recipe.dart';
import '../../features/recipe/domain/entities/step.dart';

class RecipeAdaptationService {
  RecipeAdaptationService(this._model, this._templateId);

  final TemplateGenerativeModel _model;
  final String _templateId;

  static const _relationshipGrades = {
    'template_variation',
    'custom_variation',
    'major_adaptation',
    'new_recipe_candidate',
  };

  Future<Recipe> adaptRecipe(Recipe recipe, String goal) async {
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
      'hardware': recipe.hardware,
      'originRegion': recipe.originRegion,
      'sourceType': recipe.sourceType,
      'sourceUrl': recipe.sourceUrl,
      'sourceAuthor': recipe.sourceAuthor,
      'originalLanguage': recipe.originalLanguage,
      'visibility': recipe.visibility,
    };

    final response = await _model.generateContent(
      _templateId,
      inputs: {'goal': goal, 'payload': json.encode(payload)},
    );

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
    return buildAdaptedRecipe(recipe, result, goal);
  }

  /// Validates and maps raw Gemini JSON into an adapted [Recipe].
  static Recipe validateAndBuildAdaptedRecipe(
    Recipe recipe,
    Map<String, dynamic> result,
    String goal,
  ) {
    final helper = _AdaptationMapper();
    return helper._buildAdaptedRecipe(recipe, result, goal);
  }

  Recipe buildAdaptedRecipe(
    Recipe recipe,
    Map<String, dynamic> result,
    String goal,
  ) => validateAndBuildAdaptedRecipe(recipe, result, goal);
}

class _AdaptationMapper {
  static const _relationshipGrades = RecipeAdaptationService._relationshipGrades;

  Recipe _buildAdaptedRecipe(
    Recipe recipe,
    Map<String, dynamic> result,
    String goal,
  ) {
    _validateDishIdentity(recipe, result, goal);

    final relationshipGrade =
        _normalizedRelationshipGrade(result['relationshipGrade']) ??
        _fallbackRelationshipGrade(recipe, result, goal);
    final relationshipReason =
        _safeString(result['relationshipReason'], maxLength: 240) ??
        _fallbackRelationshipReason(relationshipGrade);

    return recipe.copyWith(
      title: result['title']?.toString() ?? recipe.title,
      description: result['description']?.toString() ?? recipe.description,
      ingredients: _adaptedIngredients(result, recipe),
      steps: _adaptedSteps(result, recipe),
      tags: _stringListFrom(result['tags']) ?? recipe.tags,
      hardware: _stringListFrom(result['hardware']) ?? recipe.hardware,
      originRegion: result['originRegion']?.toString() ?? recipe.originRegion,
      relationshipGrade: relationshipGrade,
      relationshipReason: relationshipReason,
    );
  }

  static const Set<String> _dishIdentityStopwords = {
    'the',
    'and',
    'with',
    'for',
    'from',
    'style',
    'recipe',
    'version',
    'easy',
    'best',
    'homemade',
    'classic',
    'halal',
    'vegan',
    'vegetarian',
    'budget',
    'cheap',
    'low',
    'calorie',
    'calories',
    'gluten',
    'dairy',
    'free',
    'high',
    'protein',
    'resep',
    'versi',
    'dan',
    'dengan',
    'untuk',
    'ala',
  };

  Set<String> _meaningfulTitleTokens(String title) {
    return title
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .split(RegExp(r'\s+'))
        .where(
          (token) =>
              token.length >= 2 && !_dishIdentityStopwords.contains(token),
        )
        .toSet();
  }

  void _validateDishIdentity(
    Recipe original,
    Map<String, dynamic> result,
    String goal,
  ) {
    final normalizedGoal = goal.toLowerCase();
    final isIdentityPreservingGoal =
        _isTemplateGoal(goal) ||
        normalizedGoal.contains('vegetarian') ||
        normalizedGoal.contains('gluten') ||
        normalizedGoal.contains('dairy') ||
        normalizedGoal.contains('protein');
    if (!isIdentityPreservingGoal || _hasNewRecipeLanguage(goal)) {
      return;
    }

    final originalTokens = _meaningfulTitleTokens(original.title);
    final nextTitle = result['title']?.toString() ?? '';
    final nextTokens = _meaningfulTitleTokens(nextTitle);
    if (originalTokens.isEmpty || nextTokens.isEmpty) return;

    final titleOverlap = originalTokens.intersection(nextTokens).length;
    final ingOverlap = _ingredientOverlap(
      original.ingredients.map((ingredient) => ingredient.name),
      (result['ingredients'] as List? ?? const []).map(
        (ingredient) => ingredient is Map ? ingredient['name'] : null,
      ),
    );

    if (titleOverlap == 0 &&
        (original.ingredients.length < 2 || ingOverlap < 0.20)) {
      throw const FormatException(
        'Adapted recipe drifted from source dish identity',
      );
    }
  }

  List<Ingredient> _adaptedIngredients(
    Map<String, dynamic> result,
    Recipe fallback,
  ) {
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
    final rawName = raw['name']?.toString().trim();
    final hasNewName = rawName != null && rawName.isNotEmpty;
    final matchesFallback =
        hasNewName &&
        fallback != null &&
        rawName.toLowerCase() == fallback.name.trim().toLowerCase();
    final safeFallback = (!hasNewName || matchesFallback) ? fallback : null;

    return Ingredient(
      id:
          raw['id']?.toString() ??
          (fallback?.id ?? DateTime.now().millisecondsSinceEpoch.toString()),
      name: hasNewName ? rawName : (fallback?.name ?? ''),
      displayName:
          raw['displayName']?.toString() ?? (safeFallback?.displayName ?? ''),
      quantity: raw['quantity'] is num
          ? (raw['quantity'] as num).toDouble()
          : (safeFallback?.quantity ?? 0.0),
      unit: raw['unit']?.toString() ?? (safeFallback?.unit ?? ''),
      note: raw['note']?.toString() ?? (safeFallback?.note ?? ''),
      ingredientId: raw['ingredientId']?.toString() ?? safeFallback?.ingredientId,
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

  String? _normalizedRelationshipGrade(dynamic raw) {
    final normalized = raw
        ?.toString()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    if (normalized == null || normalized.isEmpty) return null;
    return _relationshipGrades.contains(normalized) ? normalized : null;
  }

  String _fallbackRelationshipGrade(
    Recipe original,
    Map<String, dynamic> result,
    String goal,
  ) {
    if (_isTemplateGoal(goal)) return 'template_variation';
    if (_hasNewRecipeLanguage(goal)) return 'new_recipe_candidate';

    final overlap = _ingredientOverlap(
      original.ingredients.map((ingredient) => ingredient.name),
      (result['ingredients'] as List? ?? const []).map(
        (ingredient) => ingredient is Map ? ingredient['name'] : null,
      ),
    );
    if (overlap < 0.25 && original.ingredients.length >= 3) {
      return 'new_recipe_candidate';
    }
    if (overlap < 0.45 && original.ingredients.length >= 3) {
      return 'major_adaptation';
    }
    return 'custom_variation';
  }

  bool _isTemplateGoal(String goal) {
    final normalized = goal.toLowerCase();
    return normalized.contains('halal') ||
        normalized.contains('vegan') ||
        normalized.contains('low cal') ||
        normalized.contains('calorie') ||
        normalized.contains('budget') ||
        normalized.contains('cheap');
  }

  bool _hasNewRecipeLanguage(String goal) {
    final normalized = goal.toLowerCase();
    return const [
      'different cuisine',
      'different dish',
      'turn into',
      'convert into',
      'make it dessert',
      'make this dessert',
      'replace all',
      'change everything',
      'completely different',
      'new recipe',
    ].any(normalized.contains);
  }

  double _ingredientOverlap(
    Iterable<dynamic> original,
    Iterable<dynamic> next,
  ) {
    final originalTerms = original
        .map(_ingredientKey)
        .where((value) => value.isNotEmpty)
        .toSet();
    final nextTerms = next
        .map(_ingredientKey)
        .where((value) => value.isNotEmpty)
        .toSet();
    if (originalTerms.isEmpty || nextTerms.isEmpty) return 1;

    final shared = originalTerms.intersection(nextTerms).length;
    final denominator = originalTerms.length < nextTerms.length
        ? originalTerms.length
        : nextTerms.length;
    return denominator == 0 ? 1 : shared / denominator;
  }

  String _ingredientKey(dynamic value) {
    final text = value?.toString().toLowerCase() ?? '';
    return text.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
  }

  String _fallbackRelationshipReason(String grade) {
    switch (grade) {
      case 'template_variation':
        return 'Template goal keeps the dish identity close to the original.';
      case 'major_adaptation':
        return 'The result changes a major part of the recipe but remains connected.';
      case 'new_recipe_candidate':
        return 'The result changes enough of the dish to be treated as inspired.';
      case 'custom_variation':
      default:
        return 'Custom goal keeps the dish identity close to the original.';
    }
  }

  String? _safeString(dynamic value, {required int maxLength}) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty) return null;
    return text.length <= maxLength ? text : text.substring(0, maxLength);
  }
}
