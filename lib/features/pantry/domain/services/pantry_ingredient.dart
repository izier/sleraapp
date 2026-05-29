/// Stable local ingredient ID mapping with logical multilingual alias matching.
abstract final class PantryIngredientIds {
  /// Deterministic ID per normalized display name (one line per logical ingredient).
  static String localFromDisplayName(String displayName) {
    final n = displayName.toLowerCase().trim();
    if (n.isEmpty) return 'unknown_ingredient';

    // Logical Multilingual Alias Translation (No redundancy)
    if (n == 'egg' || n == 'eggs' || n == 'telur' || n == 'telur ayam') {
      return 'chicken_egg';
    }
    if (n == 'mie' ||
        n == 'mi' ||
        n == 'noodle' ||
        n == 'noodles' ||
        n == 'mie instan') {
      return 'instant_noodles';
    }
    if (n == 'bawang putih' || n == 'garlic' || n == 'garlic clove') {
      return 'garlic';
    }
    if (n == 'bawang merah' || n == 'shallot' || n == 'shallots') {
      return 'shallot';
    }
    if (n == 'cabe' || n == 'chili' || n == 'chili pepper' || n == 'cabai') {
      return 'chili';
    }
    if (n == 'susu' || n == 'milk' || n == 'cow milk') return 'milk';
    if (n == 'beras' || n == 'rice' || n == 'white rice') return 'rice';
    if (n == 'tepung' || n == 'flour' || n == 'wheat flour') return 'flour';

    // Standard Slugify
    final slug = n
        .replaceAll(RegExp(r'[^a-z0-9\s_]'), '')
        .replaceAll(RegExp(r'\s+'), '_');

    return slug.isEmpty ? 'unknown_ingredient' : slug;
  }
}
