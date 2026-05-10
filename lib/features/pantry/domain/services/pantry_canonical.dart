/// Stable local canonical id until AI / catalog resolution exists.
abstract final class PantryCanonicalIds {
  /// Deterministic id per normalized display name (one line per logical ingredient).
  static String localFromDisplayName(String displayName) {
    final n = displayName.toLowerCase().trim();
    final h = n.hashCode.abs();
    return 'local_$h';
  }
}
