import '../../../../shared/utils/allergen_dictionary.dart';
import '../entities/recipe.dart';

/// Heuristic dietary tagger using [AllergenDictionary] pork & alcohol terms.
///
/// NOTE: Tags recipes as `Halal` only when no pork or alcohol keywords appear
/// in title, description, or ingredients. This is a convenience ingredient tag
/// and does not constitute official MUI/BPJPH halal certification.
abstract final class RecipeDietaryTagger {
  static final RegExp _porkPattern = _buildWordBoundaryRegex(
    AllergenDictionary.prohibitionTerms('pork'),
  );
  static final RegExp _alcoholPattern = _buildWordBoundaryRegex(
    AllergenDictionary.prohibitionTerms('alcohol'),
  );

  static RegExp _buildWordBoundaryRegex(List<String> terms) {
    final escaped = terms
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .map(RegExp.escape)
        .toList(growable: false);
    return RegExp('\\b(?:${escaped.join('|')})\\b', caseSensitive: false);
  }

  static bool containsPorkOrAlcohol(Recipe recipe) {
    final parts = <String>[
      recipe.title,
      recipe.description,
      ...recipe.ingredients.map((i) => i.name),
      ...recipe.ingredients.map((i) => i.displayName),
      ...recipe.tags,
    ];
    for (final raw in parts) {
      if (raw.trim().isEmpty) continue;
      if (_porkPattern.hasMatch(raw) || _alcoholPattern.hasMatch(raw)) {
        return true;
      }
    }
    return false;
  }

  static bool containsPorkOrAlcoholRaw({
    required String title,
    String description = '',
    required Iterable<String> ingredientNames,
    Iterable<String> tags = const [],
  }) {
    final parts = <String>[title, description, ...ingredientNames, ...tags];
    for (final raw in parts) {
      if (raw.trim().isEmpty) continue;
      if (_porkPattern.hasMatch(raw) || _alcoholPattern.hasMatch(raw)) {
        return true;
      }
    }
    return false;
  }

  /// Returns `recipe.tags` with `'Halal'` appended when the recipe contains
  /// ingredients and has no pork or alcohol terms (unless already marked
  /// non-halal / haram).
  static List<String> effectiveTags(Recipe recipe) {
    final lowerTags = recipe.tags.map((t) => t.trim().toLowerCase()).toSet();
    if (lowerTags.contains('halal')) return recipe.tags;
    if (lowerTags.contains('non-halal') ||
        lowerTags.contains('non halal') ||
        lowerTags.contains('haram')) {
      return recipe.tags;
    }
    if (recipe.ingredients.isEmpty) return recipe.tags;
    if (containsPorkOrAlcohol(recipe)) return recipe.tags;
    return [...recipe.tags, 'Halal'];
  }
}
