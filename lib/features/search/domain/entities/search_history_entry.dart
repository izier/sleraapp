import '../../../../app/theme/tokens/app_icons.dart';

/// Identifier for scoped search history and suggestions across the app.
enum SearchScope {
  /// Global search across Recipes, Bites, Collections, and Creators.
  explore,

  /// Strategic commodities, 9 Bahan Pokok, and market spread comparisons.
  marketRadar,

  /// Open Food Facts packaged goods, nutrition, and ingredients.
  openFoodFacts,

  /// Pantry inventory lines and staples.
  pantry,

  /// Shopping list items.
  shopping,

  /// Recipe pickers and variation linking.
  recipePicker,
}

/// A search suggestion item, either sourced from recent search history or
/// domain recommendations.
class SearchSuggestion {
  const SearchSuggestion({
    required this.query,
    this.isHistory = false,
    this.category,
    this.icon,
  });

  /// The text to populate or filter by.
  final String query;

  /// Whether this entry represents a previously executed search by the user.
  final bool isHistory;

  /// Optional contextual category badge (e.g. 'Recipe', 'Staple', 'Tag').
  final String? category;

  /// Optional custom leading icon.
  final AppIconPair? icon;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SearchSuggestion &&
          runtimeType == other.runtimeType &&
          query.toLowerCase() == other.query.toLowerCase() &&
          isHistory == other.isHistory;

  @override
  int get hashCode => Object.hash(query.toLowerCase(), isHistory);
}
