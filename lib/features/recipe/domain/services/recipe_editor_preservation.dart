import '../entities/ingredient.dart';
import '../entities/recipe.dart';
import '../entities/step.dart';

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
    nutrition: existing?.nutrition,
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
