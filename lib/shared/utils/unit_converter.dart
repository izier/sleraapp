class UnitConverter {
  static const Map<String, double> _toBase = {
    // Mass (base: g)
    'g': 1.0,
    'kg': 1000.0,
    'mg': 0.001,
    'ons': 100.0,
    'lb': 453.59,
    'oz': 28.35,
    // Volume (base: ml)
    'ml': 1.0,
    'l': 1000.0,
    'liter': 1000.0,
    'tsp': 5.0,
    'tbsp': 15.0,
    'cup': 240.0,
    'pt': 473.176,
    'qt': 946.353,
    'gal': 3785.41,
    // Count (base: pcs)
    'pcs': 1.0,
    'butir': 1.0,
    'siung': 1.0,
    'clove': 1.0,
    'bunch': 1.0,
    'ikat': 1.0,
    'pack': 1.0,
    'bungkus': 1.0,
    'slice': 1.0,
    'potong': 1.0,
    'can': 1.0,
    'kaleng': 1.0,
    'jar': 1.0,
    'botol': 1.0,
    'bottle': 1.0,
    // Small volume
    'pinch': 0.3,
    'cubit': 0.3,
    'dash': 0.6,
    'handful': 30.0,
    'genggam': 30.0,
  };

  static const Map<String, String> _type = {
    'g': 'mass', 'kg': 'mass', 'mg': 'mass', 'lb': 'mass', 'oz': 'mass', 'ons': 'mass',
    'ml': 'volume', 'l': 'volume', 'liter': 'volume', 'tsp': 'volume', 'tbsp': 'volume',
    'cup': 'volume', 'pt': 'volume', 'qt': 'volume', 'gal': 'volume',
    'pcs': 'count', 'butir': 'count', 'siung': 'count', 'clove': 'count',
    'bunch': 'count', 'ikat': 'count', 'pack': 'count', 'bungkus': 'count',
    'slice': 'count', 'potong': 'count', 'can': 'count', 'kaleng': 'count',
    'jar': 'count', 'bottle': 'count', 'botol': 'count',
    'pinch': 'volume', 'cubit': 'volume', 'dash': 'volume',
    'handful': 'mass', 'genggam': 'mass',
  };

  static ({double quantity, String unit}) normalize(double quantity, String unit) {
    final u = unit.toLowerCase().trim();
    final factor = _toBase[u];
    if (factor == null) return (quantity: quantity, unit: unit);

    final baseValue = quantity * factor;
    final type = _type[u];

    if (type == 'mass') {
      if (baseValue >= 1000) return (quantity: baseValue / 1000, unit: 'kg');
      return (quantity: baseValue, unit: 'g');
    } else if (type == 'volume') {
      if (baseValue >= 1000) return (quantity: baseValue / 1000, unit: 'l');
      return (quantity: baseValue, unit: 'ml');
    }

    return (quantity: quantity, unit: unit);
  }

  static ({double quantity, String unit}) add(double q1, String u1, double q2, String u2) {
    final n1 = u1.toLowerCase().trim();
    final n2 = u2.toLowerCase().trim();

    if (n1 == n2) {
      return normalize(q1 + q2, u1);
    }

    final type1 = _type[n1];
    final type2 = _type[n2];
    
    if (type1 != null && type1 == type2) {
      final factor1 = _toBase[n1];
      final factor2 = _toBase[n2];
      
      if (factor1 != null && factor2 != null) {
        final base1 = q1 * factor1;
        final base2 = q2 * factor2;
        // For count family, we keep the original unit if they differ (best we can do without more logic)
        if (type1 == 'count') return (quantity: q1 + q2, unit: u1);
        
        return normalize(base1 + base2, type1 == 'mass' ? 'g' : 'ml');
      }
    }

    return (quantity: q1 + q2, unit: u1);
  }

  static ({double quantity, String unit, String name}) parseSmart(String input) {
    final s = input.trim();
    if (s.isEmpty) return (quantity: 0, unit: '', name: '');

    // 1. Handle fractions like "1/2 cup"
    final fractionMatch = RegExp(r'^(\d+/\d+)\s*([a-zA-Z]*)\s+(.+)$').firstMatch(s);
    if (fractionMatch != null) {
      final fracStr = fractionMatch.group(1);
      if (fracStr != null) {
        final parts = fracStr.split('/');
        final qty = double.parse(parts[0]) / double.parse(parts[1]);
        final unit = fractionMatch.group(2) ?? '';
        final name = fractionMatch.group(3)?.trim() ?? '';
        return (quantity: qty, unit: unit, name: name);
      }
    }

    // 2. Handle decimals/integers like "500g chicken" or "1.5 l water"
    final match = RegExp(r'^(\d+(?:[\.,]\d+)?)\s*([a-zA-Z]*)\s+(.+)$').firstMatch(s);
    if (match != null) {
      final qtyStr = match.group(1);
      if (qtyStr != null) {
        final qty = double.tryParse(qtyStr.replaceAll(',', '.')) ?? 0;
        final unit = match.group(2) ?? '';
        final name = match.group(3)?.trim() ?? '';
        return (quantity: qty, unit: unit, name: name);
      }
    }

    // 3. Fallback: "chicken" -> qty 1, unit "", name "chicken"
    return (quantity: 1, unit: '', name: s);
  }
}
