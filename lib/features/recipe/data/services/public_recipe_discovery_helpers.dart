import '../../domain/entities/recipe.dart';
import '../models/recipe_search_index.dart';

const publicRecipeSearchPageSize = 20;
const publicRecipeFallbackMultiplier = 3;

class PublicRecipeQueryPlan {
  const PublicRecipeQueryPlan({
    required this.tokens,
    required this.tagSlugs,
    required this.hasServerFilters,
    required this.pageSize,
    required this.fallbackLimit,
  });

  final List<String> tokens;
  final List<String> tagSlugs;
  final bool hasServerFilters;
  final int pageSize;
  final int fallbackLimit;

  bool get usesTokenQuery => tokens.isNotEmpty;
  bool get usesTagQuery => !usesTokenQuery && tagSlugs.isNotEmpty;
}

PublicRecipeQueryPlan publicRecipeQueryPlan({
  required String query,
  Iterable<String> selectedTags = const [],
  int pageSize = publicRecipeSearchPageSize,
}) {
  final tokens = RecipeSearchIndex.queryTokens(query).take(10).toList();
  final tagSlugs = selectedTags
      .map(RecipeSearchIndex.slug)
      .where((slug) => slug.isNotEmpty)
      .take(10)
      .toList();
  final hasServerFilters = tokens.isNotEmpty || tagSlugs.isNotEmpty;

  return PublicRecipeQueryPlan(
    tokens: tokens,
    tagSlugs: tagSlugs,
    hasServerFilters: hasServerFilters,
    pageSize: pageSize,
    fallbackLimit: hasServerFilters
        ? pageSize * publicRecipeFallbackMultiplier
        : pageSize,
  );
}

bool shouldFallbackPublicRecipeQueryCode(String code) {
  return code == 'failed-precondition' || code == 'unavailable';
}

List<Recipe> appendUniqueRecipesById({
  required Iterable<Recipe> current,
  required Iterable<Recipe> incoming,
}) {
  final merged = <Recipe>[];
  final seenIds = <String>{};

  for (final recipe in current) {
    final key = _recipeKey(recipe);
    if (key.isEmpty || !seenIds.add(key)) continue;
    merged.add(recipe);
  }

  for (final recipe in incoming) {
    final key = _recipeKey(recipe);
    if (key.isEmpty || !seenIds.add(key)) continue;
    merged.add(recipe);
  }

  return merged;
}

String _recipeKey(Recipe recipe) {
  final id = recipe.id.trim();
  if (id.isNotEmpty) return id;

  final sourceUrl = recipe.sourceUrl?.trim();
  if (sourceUrl != null && sourceUrl.isNotEmpty) return sourceUrl;

  return recipe.title.trim().toLowerCase();
}
