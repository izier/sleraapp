import 'culinary_quantity_terms.dart';
import 'unit_converter.dart';

enum QuantityDisplayStyle {
  fraction,
  decimal;

  static QuantityDisplayStyle fromName(String? value) {
    return switch (value) {
      'decimal' => QuantityDisplayStyle.decimal,
      _ => QuantityDisplayStyle.fraction,
    };
  }
}

class CulinaryQuantityFormatter {
  const CulinaryQuantityFormatter._();

  static const _fractionDenominators = [2, 3, 4, 5, 8];

  static String displayIngredient({
    required String name,
    required String displayName,
    required double quantity,
    required String unit,
    required bool isMetric,
    required String region,
    String? languageCode,
    QuantityDisplayStyle style = QuantityDisplayStyle.fraction,
  }) {
    final cleanName = _titleCaseIngredient(
      CulinaryQuantityTerms.stripAsNeededPhrases(
        name.trim().isEmpty ? displayName : name,
      ),
    );
    final fallbackName = cleanName.isEmpty ? displayName : cleanName;

    if (_isAsNeeded(quantity, unit, name)) {
      return '$fallbackName ${asNeededLabel(region, languageCode: languageCode)}'
          .trim();
    }

    final amount = displayAmount(
      quantity: quantity,
      unit: unit,
      isMetric: isMetric,
      region: region,
      languageCode: languageCode,
      style: style,
    );

    if (amount.isEmpty) return fallbackName;
    return '$amount $fallbackName'.trim();
  }

  static String displayStoredQuantity({
    required String quantity,
    required bool isMetric,
    required String region,
    String? languageCode,
    QuantityDisplayStyle style = QuantityDisplayStyle.fraction,
  }) {
    final parsed = UnitConverter.parseSmart(quantity);
    if (parsed.name.isNotEmpty && parsed.quantity == 1 && parsed.unit.isEmpty) {
      return quantity;
    }
    return displayAmount(
      quantity: parsed.quantity,
      unit: parsed.unit,
      isMetric: isMetric,
      region: region,
      languageCode: languageCode,
      style: style,
    );
  }

  static String displayAmount({
    required double quantity,
    required String unit,
    required bool isMetric,
    required String region,
    String? languageCode,
    QuantityDisplayStyle style = QuantityDisplayStyle.fraction,
    bool showDualUnit = true,
  }) {
    if (_isAsNeeded(quantity, unit, '')) {
      return asNeededLabel(region, languageCode: languageCode);
    }
    if (quantity <= 0) return '';

    final detailed = UnitConverter.convertForUserDetailed(
      quantity,
      unit,
      metricNormForRegion(region, fallback: isMetric),
    );

    final convUnit = displayUnitForRegion(
      detailed.convertedUnit,
      region,
      languageCode: languageCode,
    );
    final effectiveStyle = _effectiveStyleForUnit(
      detailed.convertedUnit,
      style,
      isMetric: metricNormForRegion(region, fallback: isMetric),
    );
    final convQtyStr = formatNumber(
      detailed.convertedQuantity,
      style: effectiveStyle,
    );
    if (convQtyStr.isEmpty) return '';
    final convLabel = '$convQtyStr $convUnit'.trim();

    if (!showDualUnit || !detailed.isConverted) {
      return convLabel;
    }

    final origUnit = displayUnitForRegion(
      detailed.originalUnit,
      region,
      languageCode: languageCode,
    );
    final origEffectiveStyle = _effectiveStyleForUnit(
      detailed.originalUnit,
      style,
      isMetric: metricNormForRegion(region, fallback: isMetric),
    );
    final origQtyStr = formatNumber(
      detailed.originalQuantity,
      style: origEffectiveStyle,
    );
    if (origQtyStr.isEmpty) return convLabel;
    final origLabel = '$origQtyStr $origUnit'.trim();

    if (convQtyStr == origQtyStr && convUnit == origUnit) {
      return convLabel;
    }

    return '$origLabel (~$convLabel)';
  }

  static String formatNumber(
    double value, {
    QuantityDisplayStyle style = QuantityDisplayStyle.fraction,
    String? unit,
  }) {
    if (value <= 0) return '';
    final effectiveStyle = unit != null && unit.trim().isNotEmpty
        ? _effectiveStyleForUnit(unit, style, isMetric: true)
        : style;
    if (effectiveStyle == QuantityDisplayStyle.decimal) {
      return _formatDecimal(value);
    }
    return _formatFraction(value);
  }

  static String asNeededLabel(String region, {String? languageCode}) {
    final language = _displayLanguage(region, languageCode);
    return language == 'id' ? 'secukupnya' : 'to taste';
  }

  static String displayUnitForRegion(
    String unit,
    String region, {
    String? languageCode,
  }) {
    final u = unit.trim();
    final lower = u.toLowerCase();
    final language = _displayLanguage(region, languageCode);
    if (language == 'id') {
      return switch (lower) {
        'tbsp' => 'sdm',
        'tablespoon' => 'sdm',
        'tablespoons' => 'sdm',
        'tsp' => 'sdt',
        'teaspoon' => 'sdt',
        'teaspoons' => 'sdt',
        'clove' => 'siung',
        'cloves' => 'siung',
        'pcs' => 'buah',
        'piece' => 'buah',
        'pieces' => 'buah',
        'bh' => 'buah',
        'btr' => 'butir',
        'lbr' => 'lembar',
        'btg' => 'batang',
        'bks' => 'bungkus',
        'ptg' => 'potong',
        'gr' => 'g',
        'grm' => 'g',
        'cc' => 'ml',
        'bunch' => 'ikat',
        'bunches' => 'ikat',
        'pack' => 'bungkus',
        'packs' => 'bungkus',
        'bag' => 'bungkus',
        'bags' => 'bungkus',
        'sack' => 'karung',
        'sacks' => 'karung',
        'carton' => 'karton',
        'cartons' => 'karton',
        'box' => 'kotak',
        'boxes' => 'kotak',
        'bulb' => 'bonggol',
        'bulbs' => 'bonggol',
        'head' => 'bonggol',
        'heads' => 'bonggol',
        'dozen' => 'lusin',
        'bottle' => 'botol',
        'bottles' => 'botol',
        'can' => 'kaleng',
        'cans' => 'kaleng',
        'jar' => 'toples',
        'jars' => 'toples',
        _ => u,
      };
    }

    return switch (lower) {
      'tbsp' => 'tbsp',
      'sdm' => 'tbsp',
      'tablespoon' || 'tablespoons' => 'tbsp',
      'tsp' => 'tsp',
      'sdt' => 'tsp',
      'teaspoon' || 'teaspoons' => 'tsp',
      'siung' => 'clove',
      'cloves' => 'clove',
      'buah' || 'bh' || 'butir' || 'btr' => 'pcs',
      'piece' || 'pieces' => 'pcs',
      'lbr' || 'lembar' => 'leaf',
      'btg' || 'batang' => 'stalk',
      'bks' || 'bungkus' => 'pack',
      'ptg' || 'potong' => 'slice',
      'gr' || 'grm' => 'g',
      'cc' => 'ml',
      'ikat' => 'bunch',
      'bunches' => 'bunch',
      'packs' => 'pack',
      'karung' => 'sack',
      'sacks' => 'sack',
      'karton' => 'carton',
      'cartons' => 'carton',
      'kotak' => 'box',
      'boxes' => 'box',
      'bonggol' => 'bulb',
      'bulbs' => 'bulb',
      'heads' => 'head',
      'lusin' => 'dozen',
      'botol' => 'bottle',
      'bottles' => 'bottle',
      'kaleng' => 'can',
      'cans' => 'can',
      'toples' => 'jar',
      'jars' => 'jar',
      'cubit' => 'pinch',
      'genggam' => 'handful',
      _ => u,
    };
  }

  static String _displayLanguage(String region, String? languageCode) {
    final code = languageCode?.trim().toLowerCase();
    if (code != null && code.isNotEmpty) {
      return code.startsWith('id') ? 'id' : 'en';
    }
    return region.toLowerCase().contains('indonesia') ? 'id' : 'en';
  }

  static bool metricNormForRegion(String region, {required bool fallback}) {
    final normalized = region.trim().toLowerCase();
    if (normalized.isEmpty) return fallback;
    if (normalized.contains('indonesia') ||
        normalized.contains('india') ||
        normalized.contains('japan') ||
        normalized.contains('korea') ||
        normalized.contains('singapore') ||
        normalized.contains('malaysia') ||
        normalized.contains('australia') ||
        normalized.contains('canada') ||
        normalized.contains('europe') ||
        normalized.contains('uk') ||
        normalized.contains('united kingdom') ||
        normalized.contains('mexico')) {
      return true;
    }
    if (normalized.contains('united states') ||
        normalized == 'usa' ||
        normalized == 'us') {
      return false;
    }
    return fallback;
  }

  static QuantityDisplayStyle _effectiveStyleForUnit(
    String unit,
    QuantityDisplayStyle requestedStyle, {
    required bool isMetric,
  }) {
    if (requestedStyle == QuantityDisplayStyle.decimal) {
      return QuantityDisplayStyle.decimal;
    }
    final normalized = unit.trim().toLowerCase();
    // Never render awkward mixed fractions for metric mass/volume (e.g. "187 1/2 g").
    if (normalized == 'g' ||
        normalized == 'gr' ||
        normalized == 'grm' ||
        normalized == 'gram' ||
        normalized == 'grams' ||
        normalized == 'kg' ||
        normalized == 'ml' ||
        normalized == 'cc' ||
        normalized == 'l' ||
        (isMetric && normalized == 'ons')) {
      return QuantityDisplayStyle.decimal;
    }
    return requestedStyle;
  }

  static bool _isAsNeeded(double quantity, String unit, String text) {
    return (quantity == 0 && CulinaryQuantityTerms.isAsNeededUnit(unit)) ||
        CulinaryQuantityTerms.isAsNeededUnit(unit) ||
        CulinaryQuantityTerms.containsAsNeededPhrase(text);
  }

  static final RegExp _trailingZerosRegex = RegExp(r'0+$');
  static final RegExp _trailingDotRegex = RegExp(r'\.$');

  static String _formatDecimal(double value) {
    if ((value - value.roundToDouble()).abs() < 0.005) {
      return value.round().toString();
    }
    return value
        .toStringAsFixed(2)
        .replaceAll(_trailingZerosRegex, '')
        .replaceAll(_trailingDotRegex, '');
  }

  static String _formatFraction(double value) {
    if (!value.isFinite || value <= 0) return '';
    final whole = value.floor();
    final fraction = value - whole;
    if (fraction < 0.01) return whole.toString();
    // Avoid snapping small decimals (e.g. 0.02 kg or 0.05 l) up to 1/5 (0.20).
    if (whole == 0 && value < 0.1) return _formatDecimal(value);

    var bestNumerator = 0;
    var bestDenominator = 1;
    var bestDelta = double.infinity;
    for (final denominator in _fractionDenominators) {
      final numerator = (fraction * denominator).round();
      final delta = (fraction - numerator / denominator).abs();
      if (delta < bestDelta) {
        bestDelta = delta;
        bestNumerator = numerator;
        bestDenominator = denominator;
      }
    }

    if (bestNumerator <= 0) {
      return _formatDecimal(value);
    }

    if (bestNumerator >= bestDenominator) {
      return (whole + 1).toString();
    }

    final reduced = _reduce(bestNumerator, bestDenominator);
    if (whole == 0) return '${reduced.$1}/${reduced.$2}';
    return '$whole ${reduced.$1}/${reduced.$2}';
  }

  static (int, int) _reduce(int numerator, int denominator) {
    var a = numerator.abs();
    var b = denominator.abs();
    while (b != 0) {
      final temp = b;
      b = a % b;
      a = temp;
    }
    if (a <= 1) return (numerator, denominator);
    return (numerator ~/ a, denominator ~/ a);
  }

  static String _titleCaseIngredient(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return '';
    return trimmed[0].toUpperCase() + trimmed.substring(1);
  }
}
