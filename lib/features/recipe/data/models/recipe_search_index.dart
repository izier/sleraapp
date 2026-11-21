import '../../domain/entities/recipe.dart';

class RecipeSearchIndex {
  const RecipeSearchIndex._();

  static Map<String, dynamic> fieldsFor(Recipe recipe) {
    final tagSlugs = recipe.tags.map(slug).where((value) => value.isNotEmpty);
    final hardwareSlugs = recipe.hardware
        .map(slug)
        .where((value) => value.isNotEmpty);

    final searchableText = [
      recipe.title,
      recipe.description,
      recipe.sourceAuthor,
      recipe.originRegion,
      recipe.originalLanguage,
      ...recipe.tags,
      ...recipe.hardware,
      ...recipe.ingredients.map((ingredient) => ingredient.name),
    ].whereType<String>().join(' ');

    return {
      'titleLower': recipe.title.trim().toLowerCase(),
      'searchTokens': tokensForText(searchableText, maxTokens: 120),
      'tagSlugs': tagSlugs.toSet().take(40).toList(),
      'hardwareSlugs': hardwareSlugs.toSet().take(40).toList(),
      'language': recipe.originalLanguage.trim().toLowerCase(),
      'visibility': recipe.visibility,
    };
  }

  static List<String> queryTokens(String query) {
    return tokensForText(query, includePrefixes: false, maxTokens: 10);
  }

  static final RegExp _nonAlnumRegex = RegExp(r'[^a-z0-9]+');
  static final RegExp _edgeHyphensRegex = RegExp(r'^-+|-+$');
  static final RegExp _whitespaceRegex = RegExp(r'\s+');

  static String slug(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll(_nonAlnumRegex, '-')
        .replaceAll(_edgeHyphensRegex, '');
  }

  static List<String> tokensForText(
    String text, {
    bool includePrefixes = true,
    int maxTokens = 80,
  }) {
    final normalized = text.trim().toLowerCase().replaceAll(
      _nonAlnumRegex,
      ' ',
    );
    if (normalized.isEmpty) return const [];

    final tokens = <String>{};
    for (final word in normalized.split(_whitespaceRegex)) {
      if (word.length < 2) continue;
      tokens.add(word);

      if (!includePrefixes || word.length < 4) continue;
      final prefixLimit = word.length < 12 ? word.length : 12;
      for (var end = 3; end <= prefixLimit; end++) {
        tokens.add(word.substring(0, end));
      }

      if (tokens.length >= maxTokens) break;
    }

    return tokens.take(maxTokens).toList(growable: false);
  }
}
