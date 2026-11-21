import '../../../recipe/domain/entities/ingredient.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/domain/entities/step.dart';

final RegExp _languageSeparatorRegex = RegExp('[-_]');

Recipe cookingVoiceRecipeForLanguage(Recipe recipe, String languageCode) {
  final targetLanguage = languageCode
      .trim()
      .toLowerCase()
      .split(_languageSeparatorRegex)
      .first;
  if (targetLanguage.isEmpty ||
      targetLanguage == recipe.originalLanguage.trim().toLowerCase()) {
    return recipe;
  }

  final cached = recipe.translations[targetLanguage];
  if (cached is! Map) return recipe;

  return _recipeFromTranslationCache(recipe, Map<String, dynamic>.from(cached));
}

Recipe _recipeFromTranslationCache(Recipe original, Map<String, dynamic> data) {
  return original.copyWith(
    title: _stringOrNull(data['title']) ?? original.title,
    description: _stringOrNull(data['description']) ?? original.description,
    ingredients: _ingredientsFromCache(data['ingredients'], original),
    steps: _stepsFromCache(data['steps'], original),
    tags: _stringListFrom(data['tags']) ?? original.tags,
  );
}

List<Ingredient> _ingredientsFromCache(Object? raw, Recipe original) {
  if (raw is! List) return original.ingredients;

  return [
    for (var i = 0; i < original.ingredients.length; i++)
      _ingredientFromCache(
        i < raw.length && raw[i] is Map ? raw[i] as Map : const {},
        original.ingredients[i],
      ),
  ];
}

Ingredient _ingredientFromCache(Map raw, Ingredient fallback) {
  return Ingredient(
    id: _stringOrNull(raw['id']) ?? fallback.id,
    name: _stringOrNull(raw['name']) ?? fallback.name,
    displayName: _stringOrNull(raw['displayName']) ?? fallback.displayName,
    quantity: raw['quantity'] is num
        ? (raw['quantity'] as num).toDouble()
        : fallback.quantity,
    unit: _stringOrNull(raw['unit']) ?? fallback.unit,
    note: _stringOrNull(raw['note']) ?? fallback.note,
    ingredientId: _stringOrNull(raw['ingredientId']) ?? fallback.ingredientId,
  );
}

List<Step> _stepsFromCache(Object? raw, Recipe original) {
  if (raw is! List) return original.steps;

  return [
    for (var i = 0; i < original.steps.length; i++)
      _stepFromCache(
        i < raw.length && raw[i] is Map ? raw[i] as Map : const {},
        original.steps[i],
        i,
      ),
  ];
}

Step _stepFromCache(Map raw, Step fallback, int index) {
  return Step(
    index: raw['index'] is num ? (raw['index'] as num).toInt() : index,
    instruction: _stringOrNull(raw['instruction']) ?? fallback.instruction,
    timers: _intListFrom(raw['timers']) ?? fallback.timers,
    imageUrls: _stringListFrom(raw['imageUrls']) ?? fallback.imageUrls,
    videoUrls: _stringListFrom(raw['videoUrls']) ?? fallback.videoUrls,
    videoTimestamp: raw['videoTimestamp'] is num
        ? (raw['videoTimestamp'] as num).toInt()
        : fallback.videoTimestamp,
  );
}

String? _stringOrNull(Object? value) {
  final text = value?.toString().trim();
  if (text == null || text.isEmpty) return null;
  return text;
}

List<int>? _intListFrom(Object? raw) {
  if (raw is! List) return null;
  final values = raw
      .map((value) {
        if (value is num) return value.toInt();
        return int.tryParse(value.toString());
      })
      .whereType<int>()
      .where((value) => value > 0)
      .toList();
  return values.isEmpty ? null : values;
}

List<String>? _stringListFrom(Object? raw) {
  if (raw is! List) return null;
  final values = raw
      .map((value) => value.toString().trim())
      .where((value) => value.isNotEmpty)
      .toList();
  return values.isEmpty ? null : values;
}
