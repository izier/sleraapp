/// Cleans legacy or parser-concatenated ingredient names such as
/// `"Bh Pala"`, `"BhPala"`, `"Btr Kemiri"`, `"BawangPutih"`, or `"SantanEncer"`.
abstract final class IngredientNameCleaner {
  static final RegExp _spacedUnitPrefix = RegExp(
    r'^(bh|btr|buah|butir|lbr|btg|bks|ptg|siung|ruas|lembar|batang|ikat|bungkus|potong)\s+(.+)$',
    caseSensitive: false,
  );

  static final RegExp _camelUnitPrefix = RegExp(
    r'^(Bh|Btr|Buah|Butir|Lbr|Btg|Bks|Ptg)([A-Z][a-zA-Z]+.*)$',
  );

  static final RegExp _camelBoundary = RegExp(r'([a-z])([A-Z])');

  /// Extracts a leading unit alias and clean ingredient name when a unit token
  /// accidentally ended up inside the name field.
  static ({String name, String? extractedUnit}) clean(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return (name: '', extractedUnit: null);

    // 1. Spaced prefix: "Bh pala", "Btr kemiri"
    final spaced = _spacedUnitPrefix.firstMatch(trimmed);
    if (spaced != null) {
      final unit = _canonicalUnit(spaced.group(1)!);
      final rest = spaced.group(2)!.trim();
      if (rest.isNotEmpty) {
        return (name: _splitCamel(rest), extractedUnit: unit);
      }
    }

    // 2. Concatenated camelCase prefix: "BhPala", "BtrKemiri"
    final camel = _camelUnitPrefix.firstMatch(trimmed);
    if (camel != null) {
      final unit = _canonicalUnit(camel.group(1)!);
      final rest = camel.group(2)!.trim();
      if (rest.isNotEmpty) {
        return (name: _splitCamel(rest), extractedUnit: unit);
      }
    }

    // 3. Plain camelCase word split: "BawangPutih" -> "Bawang Putih", "SantanEncer" -> "Santan Encer"
    return (name: _splitCamel(trimmed), extractedUnit: null);
  }

  static String displayName(String raw) => clean(raw).name;

  static String _splitCamel(String input) {
    if (!input.contains(' ') && _camelBoundary.hasMatch(input)) {
      return input.replaceAllMapped(
        _camelBoundary,
        (m) => '${m.group(1)} ${m.group(2)}',
      );
    }
    return input;
  }

  static String _canonicalUnit(String token) {
    return switch (token.toLowerCase()) {
      'bh' || 'buah' => 'buah',
      'btr' || 'butir' => 'butir',
      'lbr' || 'lembar' => 'lembar',
      'btg' || 'batang' => 'batang',
      'bks' || 'bungkus' => 'bungkus',
      'ptg' || 'potong' => 'potong',
      final other => other,
    };
  }
}
