import '../../domain/entities/recipe.dart';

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
