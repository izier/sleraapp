import '../../../nutrition/domain/entities/nutrition_info.dart';
import '../entities/ingredient.dart';
import '../entities/recipe.dart';
import '../entities/step.dart';

String formatRecipeEditorNutritionNumber(double? value) {
  if (value == null || !value.isFinite) return '';
  if (value == value.roundToDouble()) {
    return value.round().toString();
  }
  return value.toStringAsFixed(1);
}

({NutritionInfo? nutrition, bool clearNutrition})
resolveRecipeEditorNutrition({
  required NutritionInfo? existing,
  required String caloriesText,
  required String proteinText,
  required String carbohydratesText,
  required String fatText,
  required String fiberText,
  String? portionSize,
}) {
  final rawCal = caloriesText.trim();
  final rawProt = proteinText.trim();
  final rawCarb = carbohydratesText.trim();
  final rawFat = fatText.trim();
  final rawFiber = fiberText.trim();

  final allEmpty =
      rawCal.isEmpty &&
      rawProt.isEmpty &&
      rawCarb.isEmpty &&
      rawFat.isEmpty &&
      rawFiber.isEmpty;
  if (allEmpty) {
    return (nutrition: null, clearNutrition: existing != null);
  }

  double? parseNum(String raw, double max) {
    if (raw.isEmpty) return null;
    final parsed = double.tryParse(raw.replaceAll(',', '.'));
    if (parsed == null || !parsed.isFinite || parsed < 0) return null;
    return parsed > max ? max : parsed;
  }

  final cal = parseNum(rawCal, 100000);
  final prot = parseNum(rawProt, 10000);
  final carb = parseNum(rawCarb, 10000);
  final fat = parseNum(rawFat, 10000);
  final fiber = parseNum(rawFiber, 5000);

  if (cal == null && prot == null && carb == null && fat == null && fiber == null) {
    return (nutrition: existing, clearNutrition: false);
  }

  final trimmedServing = portionSize?.trim();
  final nextCalories = cal ?? 0.0;
  final nextProtein = prot ?? 0.0;
  final nextCarbs = carb ?? 0.0;
  final nextFat = fat ?? 0.0;

  if (existing != null) {
    final valuesChanged =
        existing.calories != nextCalories ||
        existing.protein != nextProtein ||
        existing.carbohydrates != nextCarbs ||
        existing.fat != nextFat ||
        existing.fiber != fiber;
    return (
      nutrition: NutritionInfo(
        calories: nextCalories,
        protein: nextProtein,
        carbohydrates: nextCarbs,
        fat: nextFat,
        saturatedFat: existing.saturatedFat,
        fiber: fiber,
        sugar: existing.sugar,
        sodium: existing.sodium,
        nutriScore: existing.nutriScore,
        novaGroup: existing.novaGroup,
        ecoScore: existing.ecoScore,
        servingSize: existing.servingSize ??
            (trimmedServing != null && trimmedServing.isNotEmpty
                ? trimmedServing
                : null),
        basis: existing.basis ?? 'per_serving',
        source: valuesChanged ? 'manual' : (existing.source ?? 'manual'),
        confidence: valuesChanged ? 'high' : (existing.confidence ?? 'high'),
      ),
      clearNutrition: false,
    );
  }

  return (
    nutrition: NutritionInfo(
      calories: nextCalories,
      protein: nextProtein,
      carbohydrates: nextCarbs,
      fat: nextFat,
      fiber: fiber,
      servingSize: trimmedServing != null && trimmedServing.isNotEmpty
          ? trimmedServing
          : null,
      basis: 'per_serving',
      source: 'manual',
      confidence: 'high',
    ),
    clearNutrition: false,
  );
}

List<String> recipeEditorImageUrlsFor(Recipe recipe) {
  return _deduplicateNonEmpty([
    if (recipe.mainImageUrl != null) recipe.mainImageUrl!,
    ...recipe.imageUrls,
  ]);
}

Recipe buildRecipeEditorSnapshot({
  required Recipe? existing,
  required String id,
  required String authorId,
  required String title,
  required String description,
  required String notes,
  required String portionSize,
  required String videoUrl,
  required List<Ingredient> ingredients,
  required List<Step> steps,
  required int servings,
  required List<String> editorImageUrls,
  required List<String> tags,
  required String languageCode,
  String? visibility,
  NutritionInfo? nutrition,
  bool clearNutrition = false,
}) {
  final normalizedImageUrls = _deduplicateNonEmpty(editorImageUrls);
  final mainImageUrl = normalizedImageUrls.isEmpty
      ? null
      : normalizedImageUrls.first;
  final secondaryImageUrls = normalizedImageUrls.length <= 1
      ? const <String>[]
      : normalizedImageUrls.skip(1).toList(growable: false);
  final existingAuthorId = existing?.authorId.trim();
  final resolvedAuthorId =
      existingAuthorId != null && existingAuthorId.isNotEmpty
      ? existingAuthorId
      : authorId;

  return Recipe(
    id: id,
    title: title.trim(),
    description: description.trim(),
    notes: _optionalText(notes),
    portionSize: _optionalText(portionSize),
    videoUrl: _optionalText(videoUrl),
    ingredients: List.unmodifiable(ingredients),
    steps: List.unmodifiable(steps),
    authorId: resolvedAuthorId,
    createdAt: existing?.createdAt ?? DateTime.now(),
    servings: servings,
    sourceType: existing?.sourceType ?? 'manual',
    sourceUrl: existing?.sourceUrl,
    sourceAuthor: existing?.sourceAuthor,
    originalLanguage: existing?.originalLanguage ?? languageCode,
    visibility: visibility ?? existing?.visibility ?? 'public',
    imageUrls: List.unmodifiable(secondaryImageUrls),
    tags: List.unmodifiable(tags),
    mainImageUrl: mainImageUrl,
    thumbnailUrl: existing?.thumbnailUrl,
    hardware: existing?.hardware ?? const [],
    originRegion: existing?.originRegion,
    likesCount: existing?.likesCount ?? 0,
    commentsCount: existing?.commentsCount ?? 0,
    savesCount: existing?.savesCount ?? 0,
    plansCount: existing?.plansCount ?? 0,
    ratingAverage: existing?.ratingAverage ?? 0,
    ratingCount: existing?.ratingCount ?? 0,
    isLikedByMe: existing?.isLikedByMe ?? false,
    isSavedByMe: existing?.isSavedByMe ?? false,
    isPlanned: existing?.isPlanned ?? false,
    translations: existing?.translations ?? const {},
    variations: existing?.variations ?? const {},
    parentRecipeId: existing?.parentRecipeId,
    variationKind: existing?.variationKind,
    goalKey: existing?.goalKey,
    generatedGoalSummary: existing?.generatedGoalSummary,
    relationshipGrade: existing?.relationshipGrade,
    relationshipReason: existing?.relationshipReason,
    inspiredByRecipeId: existing?.inspiredByRecipeId,
    inspiredByVariationRequest: existing?.inspiredByVariationRequest,
    nutrition: clearNutrition ? null : (nutrition ?? existing?.nutrition),
  );
}

String? _optionalText(String value) {
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

List<String> _deduplicateNonEmpty(Iterable<String> values) {
  final result = <String>[];
  final seen = <String>{};
  for (final value in values) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) continue;
    if (seen.add(trimmed)) {
      result.add(trimmed);
    }
  }
  return result;
}
