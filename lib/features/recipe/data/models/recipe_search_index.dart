import '../../domain/entities/recipe.dart';

class RecipeSearchIndex {
  const RecipeSearchIndex._();

  static const Set<String> _stopwords = {
    'the', 'and', 'for', 'with', 'that', 'this', 'from', 'into', 'only',
    'very', 'your', 'you', 'are', 'was', 'were', 'make', 'made', 'takes',
    'without', 'then', 'than', 'some', 'more', 'most', 'all', 'can', 'will',
    'just', 'like', 'over', 'such', 'have', 'has', 'had', 'not', 'but',
    'dan', 'yang', 'dengan', 'untuk', 'dari', 'ini', 'itu', 'atau', 'pada',
    'dalam', 'bisa', 'saja', 'juga', 'lagi', 'akan', 'agar', 'karena',
    'secukupnya', 'sesuai', 'selera',
  };

  static Map<String, dynamic> fieldsFor(Recipe recipe) {
    final tagSlugs = recipe.tags.map(slug).where((value) => value.isNotEmpty);
    final hardwareSlugs = recipe.hardware
        .map(slug)
        .where((value) => value.isNotEmpty);

    final primaryFields = [
      recipe.title,
      ...recipe.ingredients.map((ingredient) => ingredient.name),
      ...recipe.tags,
      recipe.sourceAuthor,
      recipe.originRegion,
      ...recipe.hardware,
    ].whereType<String>().join(' ');

    final prefixFields = [
      recipe.title,
      ...recipe.tags,
      ...recipe.ingredients.map((ingredient) => ingredient.name),
    ].whereType<String>().join(' ');

    return {
      'titleLower': recipe.title.trim().toLowerCase(),
      'searchTokens': _buildPrioritizedTokens(
        primaryText: primaryFields,
        prefixText: prefixFields,
        maxTokens: 100,
      ),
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
  static final RegExp _unicodeWordRegex = RegExp(
    r'[\p{L}\p{N}]+',
    unicode: true,
  );
  static final RegExp _cjkRegex = RegExp(
    r'[\u4e00-\u9fff\u3040-\u30ff\uac00-\ud7af]',
  );
  static final RegExp _edgeHyphensRegex = RegExp(r'^-+|-+$');

  static String slug(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll(_nonAlnumRegex, '-')
        .replaceAll(_edgeHyphensRegex, '');
  }

  static Iterable<String> _extractWords(String text) {
    final lower = text.trim().toLowerCase();
    if (lower.isEmpty) return const [];
    return _unicodeWordRegex.allMatches(lower).map((m) => m.group(0)!).where((
      word,
    ) {
      if (_stopwords.contains(word)) return false;
      if (_cjkRegex.hasMatch(word)) return word.isNotEmpty;
      return word.length >= 2;
    });
  }

  static List<String> _buildPrioritizedTokens({
    required String primaryText,
    required String prefixText,
    int maxTokens = 100,
  }) {
    final tokens = <String>{};

    // Pass 1: Add all whole words from title, ingredients, tags, author, region, hardware
    // so prose or prefix bloat never pushes ingredients out of the token budget.
    for (final word in _extractWords(primaryText)) {
      tokens.add(word);
      if (tokens.length >= maxTokens) break;
    }

    // Pass 2: Add bounded prefix n-grams (3..8 chars) for title, tags, and ingredients.
    if (tokens.length < maxTokens) {
      for (final word in _extractWords(prefixText)) {
        if (tokens.length >= maxTokens) break;
        if (word.length < 4 || _cjkRegex.hasMatch(word)) continue;
        final prefixLimit = word.length < 8 ? word.length : 8;
        for (var end = 3; end <= prefixLimit; end++) {
          tokens.add(word.substring(0, end));
          if (tokens.length >= maxTokens) break;
        }
      }
    }

    return tokens.take(maxTokens).toList(growable: false);
  }

  static List<String> tokensForText(
    String text, {
    bool includePrefixes = true,
    int maxTokens = 80,
  }) {
    final words = _extractWords(text).toList(growable: false);
    if (words.isEmpty) return const [];

    final tokens = <String>{};
    for (final word in words) {
      tokens.add(word);
      if (tokens.length >= maxTokens) break;
    }

    if (includePrefixes && tokens.length < maxTokens) {
      for (final word in words) {
        if (tokens.length >= maxTokens) break;
        if (word.length < 4 || _cjkRegex.hasMatch(word)) continue;
        final prefixLimit = word.length < 8 ? word.length : 8;
        for (var end = 3; end <= prefixLimit; end++) {
          tokens.add(word.substring(0, end));
          if (tokens.length >= maxTokens) break;
        }
      }
    }

    return tokens.take(maxTokens).toList(growable: false);
  }
}
