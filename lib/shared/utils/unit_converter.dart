import 'culinary_quantity_terms.dart';

class UnitConverter {
  /// Comprehensive canonical list of all supported kitchen units across metric, imperial,
  /// packaging, and authentic Indonesian culinary count units.
  static const List<String> allKitchenUnits = [
    // Metric mass & volume
    'g',
    'kg',
    'ml',
    'l',
    // Imperial mass & volume
    'lb',
    'oz',
    'cup',
    'tbsp',
    'tsp',
    'fl_oz',
    'pt',
    'qt',
    'gal',
    // Indonesian & culinary counts / natural units
    'pcs',
    'piece',
    'butir',
    'buah',
    'siung',
    'clove',
    'batang',
    'stalk',
    'lembar',
    'leaf',
    'ekor',
    'whole',
    'cluster',
    'dompolan',
    'papan',
    'potong',
    'slice',
    'bulb',
    'bonggol',
    'head',
    'tongkol',
    'ear',
    'sisir',
    'comb',
    'ruas',
    'tangkai',
    'sprig',
    'dozen',
    'lusin',
    'tray',
    'rak',
    // Packaging
    'pack',
    'bungkus',
    'ikat',
    'bunch',
    'bottle',
    'botol',
    'pouch',
    'sachet',
    'can',
    'kaleng',
    'jar',
    'toples',
    'carton',
    'karton',
    'box',
    'kotak',
    'bag',
    'sack',
    'karung',
    // Cooking terms / small volume
    'pinch',
    'cubit',
    'dash',
    'handful',
    'genggam',
    'secukupnya',
  ];

  static const Map<String, double> _toBase = {
    // Mass (base: g)
    'g': 1.0,
    'gr': 1.0,
    'grm': 1.0,
    'gram': 1.0,
    'grams': 1.0,
    'kg': 1000.0,
    'kilogram': 1000.0,
    'kilograms': 1000.0,
    'mg': 0.001,
    'milligram': 0.001,
    'milligrams': 0.001,
    'ons': 100.0,
    'lb': 453.59,
    'lbs': 453.59,
    'pound': 453.59,
    'pounds': 453.59,
    'oz': 28.35,
    'ounce': 28.35,
    'ounces': 28.35,
    // Volume (base: ml)
    'ml': 1.0,
    'cc': 1.0,
    'milliliter': 1.0,
    'milliliters': 1.0,
    'fl_oz': 29.5735,
    'fl oz': 29.5735,
    'l': 1000.0,
    'liter': 1000.0,
    'liters': 1000.0,
    'tsp': 5.0,
    'tsps': 5.0,
    'teaspoon': 5.0,
    'teaspoons': 5.0,
    'tbsp': 15.0,
    'tbsps': 15.0,
    'tablespoon': 15.0,
    'tablespoons': 15.0,
    'sdt': 5.0,
    'sdm': 15.0,
    'cup': 240.0,
    'cups': 240.0,
    'gelas': 240.0,
    'pt': 473.176,
    'pts': 473.176,
    'pint': 473.176,
    'pints': 473.176,
    'qt': 946.353,
    'qts': 946.353,
    'quart': 946.353,
    'quarts': 946.353,
    'gal': 3785.41,
    'gals': 3785.41,
    'gallon': 3785.41,
    'gallons': 3785.41,
    // Count (base: pcs)
    'pcs': 1.0,
    'pc': 1.0,
    'piece': 1.0,
    'pieces': 1.0,
    'item': 1.0,
    'items': 1.0,
    'buah': 1.0,
    'bh': 1.0,
    'butir': 1.0,
    'btr': 1.0,
    'ekor': 1.0,
    'siung': 1.0,
    'clove': 1.0,
    'cloves': 1.0,
    'bunch': 1.0,
    'bunches': 1.0,
    'ikat': 1.0,
    'pack': 1.0,
    'packs': 1.0,
    'bungkus': 1.0,
    'bks': 1.0,
    'bag': 1.0,
    'bags': 1.0,
    'sack': 1.0,
    'sacks': 1.0,
    'karung': 1.0,
    'sachet': 1.0,
    'sachets': 1.0,
    'pouch': 1.0,
    'pouches': 1.0,
    'carton': 1.0,
    'cartons': 1.0,
    'karton': 1.0,
    'box': 1.0,
    'boxes': 1.0,
    'kotak': 1.0,
    'bulb': 1.0,
    'bulbs': 1.0,
    'bonggol': 1.0,
    'head': 1.0,
    'heads': 1.0,
    'dozen': 12.0,
    'dozens': 12.0,
    'lusin': 12.0,
    'slice': 1.0,
    'slices': 1.0,
    'potong': 1.0,
    'ptg': 1.0,
    'can': 1.0,
    'cans': 1.0,
    'kaleng': 1.0,
    'jar': 1.0,
    'jars': 1.0,
    'toples': 1.0,
    'botol': 1.0,
    'bottle': 1.0,
    'bottles': 1.0,
    'cluster': 1.0,
    'clusters': 1.0,
    'dompolan': 1.0,
    'leaf': 1.0,
    'leaves': 1.0,
    'lembar': 1.0,
    'lbr': 1.0,
    'stalk': 1.0,
    'stalks': 1.0,
    'batang': 1.0,
    'btg': 1.0,
    'ruas': 1.0,
    'tangkai': 1.0,
    'sprig': 1.0,
    'sprigs': 1.0,
    'papan': 1.0,
    'sisir': 1.0,
    'comb': 1.0,
    'combs': 1.0,
    'tongkol': 1.0,
    'ear': 1.0,
    'ears': 1.0,
    'tray': 30.0,
    'trays': 30.0,
    'rak': 30.0,
    // Small volume
    'pinch': 0.3,
    'pinches': 0.3,
    'cubit': 0.3,
    'dash': 0.6,
    'dashes': 0.6,
    'handful': 30.0,
    'handfuls': 30.0,
    'genggam': 30.0,
    'secukupnya': 0.0,
    'as needed': 0.0,
    'to taste': 0.0,
    'sesuai selera': 0.0,
  };

  static const Map<String, String> _type = {
    'g': 'mass',
    'gr': 'mass',
    'grm': 'mass',
    'gram': 'mass',
    'grams': 'mass',
    'kg': 'mass',
    'kilogram': 'mass',
    'kilograms': 'mass',
    'mg': 'mass',
    'milligram': 'mass',
    'milligrams': 'mass',
    'lb': 'mass',
    'lbs': 'mass',
    'pound': 'mass',
    'pounds': 'mass',
    'oz': 'mass',
    'ounce': 'mass',
    'ounces': 'mass',
    'ons': 'mass',
    'ml': 'volume',
    'cc': 'volume',
    'milliliter': 'volume',
    'milliliters': 'volume',
    'fl_oz': 'volume',
    'fl oz': 'volume',
    'l': 'volume',
    'liter': 'volume',
    'liters': 'volume',
    'tsp': 'volume',
    'tsps': 'volume',
    'teaspoon': 'volume',
    'teaspoons': 'volume',
    'tbsp': 'volume',
    'tbsps': 'volume',
    'tablespoon': 'volume',
    'tablespoons': 'volume',
    'sdt': 'volume',
    'sdm': 'volume',
    'cup': 'volume',
    'cups': 'volume',
    'gelas': 'volume',
    'pt': 'volume',
    'pts': 'volume',
    'pint': 'volume',
    'pints': 'volume',
    'qt': 'volume',
    'qts': 'volume',
    'quart': 'volume',
    'quarts': 'volume',
    'gal': 'volume',
    'gals': 'volume',
    'gallon': 'volume',
    'gallons': 'volume',
    'pcs': 'count',
    'piece': 'count',
    'pieces': 'count',
    'item': 'count',
    'items': 'count',
    'buah': 'count',
    'bh': 'count',
    'butir': 'count',
    'btr': 'count',
    'ekor': 'count',
    'siung': 'count',
    'clove': 'count',
    'bunch': 'count',
    'ikat': 'count',
    'pack': 'count',
    'bungkus': 'count',
    'bks': 'count',
    'bag': 'count',
    'sack': 'count',
    'karung': 'count',
    'sachet': 'count',
    'pouch': 'count',
    'carton': 'count',
    'karton': 'count',
    'box': 'count',
    'kotak': 'count',
    'bulb': 'count',
    'bonggol': 'count',
    'head': 'count',
    'dozen': 'count',
    'lusin': 'count',
    'slice': 'count',
    'potong': 'count',
    'ptg': 'count',
    'plate': 'count',
    'piring': 'count',
    'bowl': 'count',
    'mangkok': 'count',
    'mangkuk': 'count',
    'can': 'count',
    'kaleng': 'count',
    'jar': 'count',
    'toples': 'count',
    'bottle': 'count',
    'botol': 'count',
    'cluster': 'count',
    'dompolan': 'count',
    'leaf': 'count',
    'leaves': 'count',
    'lembar': 'count',
    'lbr': 'count',
    'stalk': 'count',
    'stalks': 'count',
    'batang': 'count',
    'btg': 'count',
    'ruas': 'count',
    'tangkai': 'count',
    'sprig': 'count',
    'sprigs': 'count',
    'papan': 'count',
    'sisir': 'count',
    'comb': 'count',
    'tongkol': 'count',
    'ear': 'count',
    'tray': 'count',
    'rak': 'count',
    'pinch': 'volume',
    'cubit': 'volume',
    'dash': 'volume',
    'handful': 'mass',
    'genggam': 'mass',
    'secukupnya': 'count',
    'as needed': 'count',
    'to taste': 'count',
    'sesuai selera': 'count',
  };

  static String _canonicalUnit(String raw) {
    final trimmed = raw.toLowerCase().trim();
    if (_toBase.containsKey(trimmed) && _type.containsKey(trimmed)) {
      return trimmed;
    }
    return _parsedUnitAliases[trimmed] ?? _singularUnitAliases[trimmed] ?? trimmed;
  }

  static ({double quantity, String unit}) normalize(
    double quantity,
    String unit,
  ) {
    final u = _canonicalUnit(unit);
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

  static String? unitFamily(String unit) {
    final trimmed = unit.toLowerCase().trim();
    if (trimmed.isEmpty) return null;
    final direct = _type[trimmed];
    if (direct != null) return direct;
    final aliased = _parsedUnitAliases[trimmed] ?? _singularUnitAliases[trimmed];
    return aliased != null ? _type[aliased] : null;
  }

  static const Map<String, String> _singularUnitAliases = {
    'grams': 'g',
    'gram': 'g',
    'kilograms': 'kg',
    'kilogram': 'kg',
    'milliliters': 'ml',
    'millilitre': 'ml',
    'millilitres': 'ml',
    'liters': 'l',
    'litres': 'l',
    'litre': 'l',
    'cups': 'cup',
    'tablespoons': 'tbsp',
    'tablespoon': 'tbsp',
    'teaspoons': 'tsp',
    'teaspoon': 'tsp',
    'ounces': 'oz',
    'ounce': 'oz',
    'pounds': 'lb',
    'pound': 'lb',
    'lbs': 'lb',
    'plates': 'plate',
    'bowls': 'bowl',
    'pieces': 'piece',
    'eggs': 'butir',
    'egg': 'butir',
  };

  static ({double quantity, String unit}) add(
    double q1,
    String u1,
    double q2,
    String u2,
  ) {
    final n1 = _canonicalUnit(u1);
    final n2 = _canonicalUnit(u2);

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
        if (type1 == 'count') {
          if (factor1 != factor2 && (factor1 > 1 || factor2 > 1)) {
            return (quantity: base1 + base2, unit: 'pcs');
          }
          return (quantity: q1 + q2, unit: u1);
        }

        return normalize(base1 + base2, type1 == 'mass' ? 'g' : 'ml');
      }
    }

    return (quantity: q1 + q2, unit: u1);
  }

  static final Map<
    String,
    ({
      double quantity,
      String unit,
      String name,
      bool isRemove,
      double? price,
    })
  > _parseSmartCache = {};

  static final RegExp _removeCommandRegex = RegExp(
    r'^(please\s+)?(remove|delete|erase|discard|hapus|buang|hilangkan|tolong\s+hapus(kan)?|tolong\s+buang)\s+',
    caseSensitive: false,
  );
  static final RegExp _fillerPrefixRegex = RegExp(
    r'^(of|dari)\s+',
    caseSensitive: false,
  );
  static final RegExp _pricePrefixPattern = RegExp(
    r'(?:(?:(?:se)?harga|for|price|rp\.?)\s*(?:\$|rp\.?)?|\$)\s*([\d\.,]+)\s*(k|rb|ribu|thousand)?(?:\s*(?:dollars?|bucks|rupiah))?',
    caseSensitive: false,
  );
  static final RegExp _priceSuffixPattern = RegExp(
    r'\b([\d\.,]+)\s*(k|rb|ribu|thousand|dollars?|bucks)(?:\s*rupiah)?$',
    caseSensitive: false,
  );
  static final RegExp _thousandsFormatRegex = RegExp(
    r'^\d{1,3}(?:[.,]\d{3})+$',
  );
  static final RegExp _dotOrCommaRegex = RegExp(r'[.,]');
  static final RegExp _usDecimalThousandsRegex = RegExp(
    r'^\d{1,3}(?:,\d{3})+\.\d+$',
  );
  static final RegExp _euDecimalThousandsRegex = RegExp(
    r'^\d{1,3}(?:\.\d{3})+,\d+$',
  );
  static final RegExp _whitespaceRegex = RegExp(r'\s+');
  static final RegExp _mixedNumberRegex = RegExp(
    r'^(\d+)\s+(\d+/\d+|\d+(?:[.,]\d+)?)\s*([a-zA-Z]*)(?:\s+(.+))?$',
  );
  static final RegExp _standaloneFractionRegex = RegExp(
    r'^(\d+/\d+)\s*([a-zA-Z]*)(?:\s+(.+))?$',
  );
  static final RegExp _decimalOrIntQuantityRegex = RegExp(
    r'^(\d+(?:[\.,]\d+)?)\s*([a-zA-Z]+)?(?:\s+(.+))?$',
  );
  static final RegExp _postNominalQuantityRegex = RegExp(
    r'^(.+?)\s+(\d+(?:[\.,]\d+)?)\s*([a-zA-Z]+)?$',
  );
  static final RegExp _batchConjunctionRegex = RegExp(
    r'\s+(?:and|dan)\s+',
    caseSensitive: false,
  );
  static final RegExp _batchDelimiterRegex = RegExp(r'[,;\n]+');
  static final RegExp _simpleFractionTokenRegex = RegExp(r'^\d+/\d+$');
  static final RegExp _nonAlphaLowerRegex = RegExp(r'[^a-z]');

  static final List<RegExp> _leadingCommandRegexes = [
    RegExp(r'^(please\s+)?add\s+'),
    RegExp(r'^(please\s+)?put\s+'),
    RegExp(r'^(i\s+)?bought\s+'),
    RegExp(r'^(i\s+)?buy\s+'),
    RegExp(r'^(saya|aku)\s+beli\s+'),
    RegExp(r'^(tolong\s+)?tambah(kan)?\s+'),
    RegExp(r'^(tolong\s+)?masuk(kan|in)?\s+'),
  ];

  static final List<RegExp> _trailingDestinationRegexes = [
    RegExp(r'\s+to\s+(the\s+)?(pantry|shopping|shopping list)$'),
    RegExp(r'\s+ke\s+(stok|dapur|pantry|belanja|daftar belanja)$'),
  ];

  static final List<(RegExp, String)> _complexNumberReplacements = [
    // English Fractions
    (
      RegExp(
        r'\bthree\s+quarters\s+of\s+a\b|\bthree\s+quarters\s+of\b|\bthree\s+quarters\b',
        caseSensitive: false,
      ),
      '0.75',
    ),
    (
      RegExp(
        r'\btwo\s+thirds\s+of\s+a\b|\btwo\s+thirds\s+of\b|\btwo\s+thirds\b',
        caseSensitive: false,
      ),
      '0.67',
    ),
    (
      RegExp(r'\bhalf\s+a\s+kilo\b|\bhalf\s+kilo\b', caseSensitive: false),
      '0.5 kg',
    ),
    (
      RegExp(
        r'\bhalf\s+an?\s+of\b|\bhalf\s+an?\b|\bhalf\s+of\b|\bhalf\b',
        caseSensitive: false,
      ),
      '0.5',
    ),
    (
      RegExp(
        r'\bquarter\s+of\s+an?\b|\bquarter\s+of\b|\bquarter\b',
        caseSensitive: false,
      ),
      '0.25',
    ),
    (
      RegExp(
        r'\bone\s+third\s+of\s+a\b|\bone\s+third\s+of\b|\bone\s+third\b',
        caseSensitive: false,
      ),
      '0.33',
    ),

    // Indonesian Fractions
    (RegExp(r'\btiga\s+perempat\b', caseSensitive: false), '0.75'),
    (RegExp(r'\bdua\s+pertiga\b', caseSensitive: false), '0.67'),
    (
      RegExp(
        r'\bsetengah\s+kilo\b|\bseparuh\s+kilo\b|\btengah\s+kilo\b',
        caseSensitive: false,
      ),
      '0.5 kg',
    ),
    (
      RegExp(r'\bsetengah\b|\bseparuh\b|\btengah\b', caseSensitive: false),
      '0.5',
    ),
    (RegExp(r'\bseperempat\b', caseSensitive: false), '0.25'),
    (RegExp(r'\bsepertiga\b', caseSensitive: false), '0.33'),

    // Composite Teen & Tens (Indonesian)
    (RegExp(r'\bsebelas\b', caseSensitive: false), '11'),
    (RegExp(r'\bdua\s+belas\b', caseSensitive: false), '12'),
    (RegExp(r'\btiga\s+belas\b', caseSensitive: false), '13'),
    (RegExp(r'\bempat\s+belas\b', caseSensitive: false), '14'),
    (RegExp(r'\blima\s+belas\b', caseSensitive: false), '15'),
    (RegExp(r'\benam\s+belas\b', caseSensitive: false), '16'),
    (RegExp(r'\btujuh\s+belas\b', caseSensitive: false), '17'),
    (RegExp(r'\bdelapan\s+belas\b', caseSensitive: false), '18'),
    (RegExp(r'\bsembilan\s+belas\b', caseSensitive: false), '19'),
    (RegExp(r'\bdua\s+puluh\b', caseSensitive: false), '20'),
    (RegExp(r'\btiga\s+puluh\b', caseSensitive: false), '30'),
    (RegExp(r'\bempat\s+puluh\b', caseSensitive: false), '40'),
    (RegExp(r'\blima\s+puluh\b', caseSensitive: false), '50'),
    (RegExp(r'\benam\s+puluh\b', caseSensitive: false), '60'),
    (RegExp(r'\btujuh\s+puluh\b', caseSensitive: false), '70'),
    (RegExp(r'\bdelapan\s+puluh\b', caseSensitive: false), '80'),
    (RegExp(r'\bsembilan\s+puluh\b', caseSensitive: false), '90'),
    (RegExp(r'\bseratus\b', caseSensitive: false), '100'),
  ];

  static ({
    double quantity,
    String unit,
    String name,
    bool isRemove,
    double? price,
  }) parseSmart(String input) {
    final cached = _parseSmartCache[input];
    if (cached != null) return cached;

    var isRemove = false;
    var trimmed = input.trim();
    if (_removeCommandRegex.hasMatch(trimmed)) {
      isRemove = true;
      trimmed = trimmed.replaceFirst(_removeCommandRegex, '').trim();
    }

    final priceExtraction = _extractPrice(trimmed);
    trimmed = priceExtraction.cleaned;
    final extractedPrice = priceExtraction.price;

    final s = _normalizeVoiceLikeInput(trimmed);
    if (s.isEmpty) {
      final emptyResult = (
        quantity: 0.0,
        unit: '',
        name: '',
        isRemove: isRemove,
        price: extractedPrice,
      );
      if (_parseSmartCache.length >= 1024) {
        _parseSmartCache.clear();
      }
      return _parseSmartCache[input] = emptyResult;
    }

    final raw = _parseSmartRaw(s);

    var cleanedName = raw.name.trim();
    if (_fillerPrefixRegex.hasMatch(cleanedName)) {
      cleanedName = cleanedName.replaceFirst(_fillerPrefixRegex, '').trim();
    }

    final result = (
      quantity: raw.quantity,
      unit: _canonicalParsedUnit(raw.unit),
      name: cleanedName,
      isRemove: isRemove,
      price: extractedPrice,
    );
    if (_parseSmartCache.length >= 1024) {
      _parseSmartCache.clear();
    }
    return _parseSmartCache[input] = result;
  }

  static const Map<String, String> _parsedUnitAliases = {
    'bh': 'buah',
    'btr': 'butir',
    'lbr': 'lembar',
    'btg': 'batang',
    'bks': 'bungkus',
    'ptg': 'potong',
    'gr': 'g',
    'grm': 'g',
    'gram': 'g',
    'grams': 'g',
    'kilogram': 'kg',
    'kilograms': 'kg',
    'cc': 'ml',
    'cloves': 'clove',
    'bunches': 'bunch',
    'packs': 'pack',
    'bags': 'bag',
    'sacks': 'sack',
    'sachets': 'sachet',
    'pouches': 'pouch',
    'cartons': 'carton',
    'boxes': 'box',
    'bulbs': 'bulb',
    'heads': 'head',
    'dozens': 'dozen',
    'slices': 'slice',
    'cans': 'can',
    'jars': 'jar',
    'bottles': 'bottle',
    'clusters': 'cluster',
    'stalks': 'stalk',
    'sprigs': 'sprig',
    'combs': 'comb',
    'ears': 'ear',
    'trays': 'tray',
    'pinches': 'pinch',
    'dashes': 'dash',
    'handfuls': 'handful',
  };

  static String _canonicalParsedUnit(String rawUnit) {
    final lower = rawUnit.trim().toLowerCase();
    if (lower.isEmpty) return '';
    return _parsedUnitAliases[lower] ?? lower;
  }

  static ({String cleaned, double? price}) _extractPrice(String input) {
    var text = input;

    // Pattern 1: explicit prefix like "seharga 25.000", "harga 25rb", "for $15", "for 15k", "rp 25.000"
    var match = _pricePrefixPattern.firstMatch(text);
    if (match != null) {
      final parsed = _parsePriceNumber(match.group(1)!, match.group(2));
      if (parsed != null && parsed > 0) {
        text = '${text.substring(0, match.start)} ${text.substring(match.end)}'
            .trim();
        return (cleaned: text, price: parsed);
      }
    }

    // Pattern 2: trailing price suffix like "25 ribu", "25rb", "25k", "15 dollars" at end of string
    match = _priceSuffixPattern.firstMatch(text.trim());
    if (match != null) {
      final parsed = _parsePriceNumber(match.group(1)!, match.group(2));
      if (parsed != null && parsed > 0) {
        text = text.trim().substring(0, match.start).trim();
        return (cleaned: text, price: parsed);
      }
    }

    return (cleaned: text, price: null);
  }

  static double? _parsePriceNumber(String rawStr, String? multiplier) {
    final cleanStr = rawStr.trim();
    if (cleanStr.isEmpty) return null;

    final mult = multiplier?.toLowerCase();
    final isThousandMultiplier = mult == 'k' ||
        mult == 'rb' ||
        mult == 'ribu' ||
        mult == 'thousand';

    if (isThousandMultiplier) {
      final numVal = double.tryParse(cleanStr.replaceAll(',', '.')) ?? 0;
      return numVal * 1000;
    }

    // Thousands formatting with period/comma: 25.000, 25,000, 1.500.000, 1,500,000
    if (_thousandsFormatRegex.hasMatch(cleanStr)) {
      final digitsOnly = cleanStr.replaceAll(_dotOrCommaRegex, '');
      return double.tryParse(digitsOnly);
    }

    // Decimal with thousands separators: 1,250.50
    if (_usDecimalThousandsRegex.hasMatch(cleanStr)) {
      final normalized = cleanStr.replaceAll(',', '');
      return double.tryParse(normalized);
    }

    // Decimal with thousands separators (Indonesian/European): 1.250,50
    if (_euDecimalThousandsRegex.hasMatch(cleanStr)) {
      final normalized = cleanStr.replaceAll('.', '').replaceAll(',', '.');
      return double.tryParse(normalized);
    }

    // Standard decimal or integer (e.g. 15, 15.50, 15,50)
    return double.tryParse(cleanStr.replaceAll(',', '.'));
  }

  static ({double quantity, String unit, String name}) _parseSmartRaw(
    String s,
  ) {
    final lower = s.toLowerCase();
    if (CulinaryQuantityTerms.containsAsNeededPhrase(lower)) {
      final name = CulinaryQuantityTerms.stripAsNeededPhrases(lower);
      return (quantity: 0.0, unit: 'secukupnya', name: name);
    }

    // 1.1 Handle vulgar fractions (½, ¼, etc.)
    var processedInput = s;
    const vulgarFractions = {
      '½': 0.5,
      '⅓': 0.33,
      '⅔': 0.67,
      '¼': 0.25,
      '¾': 0.75,
      '⅕': 0.2,
      '⅖': 0.4,
      '⅗': 0.6,
      '⅘': 0.8,
      '⅙': 0.17,
      '⅚': 0.83,
      '⅛': 0.125,
      '⅜': 0.375,
      '⅝': 0.625,
      '⅞': 0.875,
    };
    for (final entry in vulgarFractions.entries) {
      processedInput = processedInput.replaceAll(entry.key, ' ${entry.value} ');
    }
    processedInput = processedInput.replaceAll(_whitespaceRegex, ' ').trim();

    // 2. Handle mixed numbers like "1 1/2 cups flour" or "1 0.5 cups"
    final mixedMatch = _mixedNumberRegex.firstMatch(processedInput);
    if (mixedMatch != null) {
      final whole = double.parse(mixedMatch.group(1)!);
      final fractionalPart = mixedMatch.group(2)!;
      double fraction = 0;
      if (fractionalPart.contains('/')) {
        final p = fractionalPart.split('/');
        final denom = double.tryParse(p[1]) ?? 0;
        if (denom != 0) fraction = (double.tryParse(p[0]) ?? 0) / denom;
      } else {
        fraction = double.parse(fractionalPart.replaceAll(',', '.'));
      }
      final unit = mixedMatch.group(3) ?? '';
      final name = mixedMatch.group(4)?.trim() ?? '';
      return (quantity: whole + fraction, unit: unit, name: name);
    }

    // 3. Handle standalone fractions like "1/2 cup flour"
    final fractionMatch = _standaloneFractionRegex.firstMatch(processedInput);
    if (fractionMatch != null) {
      final fracStr = fractionMatch.group(1)!;
      final parts = fracStr.split('/');
      final denom = double.tryParse(parts[1]) ?? 0;
      if (denom == 0) {
        return (quantity: 0, unit: '', name: processedInput);
      }
      final qty = (double.tryParse(parts[0]) ?? 0) / denom;
      final unit = fractionMatch.group(2) ?? '';
      final name = fractionMatch.group(3)?.trim() ?? '';
      return (quantity: qty, unit: unit, name: name);
    }

    // 4. Handle standard decimals/integers like "500g chicken" or "1.5 l water"
    final match = _decimalOrIntQuantityRegex.firstMatch(processedInput);
    if (match != null) {
      final qtyStr = match.group(1);
      if (qtyStr != null) {
        final qty = double.tryParse(qtyStr.replaceAll(',', '.')) ?? 0;
        final unitCandidate = match.group(2) ?? '';
        final remainder = match.group(3)?.trim() ?? '';

        if (unitCandidate.isNotEmpty &&
            _toBase.containsKey(unitCandidate.toLowerCase())) {
          return (quantity: qty, unit: unitCandidate, name: remainder);
        } else {
          final name = unitCandidate.isNotEmpty
              ? (remainder.isNotEmpty
                    ? '$unitCandidate $remainder'
                    : unitCandidate)
              : remainder;
          return (quantity: qty, unit: '', name: name);
        }
      }
    }

    // 4b. Handle post-nominal quantities like "telur 10 butir" or "susu 2 kotak"
    final postMatch = _postNominalQuantityRegex.firstMatch(processedInput);
    if (postMatch != null) {
      final candidateName = postMatch.group(1)?.trim() ?? '';
      final qtyStr = postMatch.group(2);
      final unitCandidate = postMatch.group(3)?.trim() ?? '';
      if (candidateName.isNotEmpty &&
          qtyStr != null &&
          unitCandidate.isNotEmpty &&
          _toBase.containsKey(unitCandidate.toLowerCase())) {
        final qty = double.tryParse(qtyStr.replaceAll(',', '.')) ?? 1;
        return (quantity: qty, unit: unitCandidate, name: candidateName);
      }
    }

    // 5. Fallback: "chicken" -> qty 1, unit "", name "chicken"
    return (quantity: 1, unit: '', name: s);
  }

  static List<({
    double quantity,
    String unit,
    String name,
    bool isRemove,
    double? price,
  })> parseSmartBatch(String input) {
    final normalized = _normalizeVoiceLikeInput(input);
    if (normalized.isEmpty) return const [];

    final initialParts = normalized
        .replaceAll(_batchConjunctionRegex, ',')
        .split(_batchDelimiterRegex)
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();

    final parts = <String>[];
    for (final part in initialParts) {
      parts.addAll(_splitByNumericTransitions(part));
    }

    final parsed = parts
        .map(parseSmart)
        .where((item) => item.name.trim().isNotEmpty)
        .toList();
    if (parsed.isNotEmpty) return parsed;

    final single = parseSmart(input);
    return single.name.trim().isEmpty ? const [] : [single];
  }

  static List<String> _splitByNumericTransitions(String text) {
    final words = text.split(' ').where((w) => w.trim().isNotEmpty).toList();
    if (words.isEmpty) return const [];

    final segments = <String>[];
    var current = <String>[];

    const prepositions = {
      'of',
      'dari',
      'with',
      'dengan',
      'or',
      'atau',
      'and',
      'dan',
    };

    const priceWords = {
      'k',
      'rb',
      'ribu',
      'thousand',
      'rupiah',
      'dollars',
      'harga',
      'seharga',
      'for',
    };

    for (var i = 0; i < words.length; i++) {
      final word = words[i];
      final cleanWord = word.replaceAll(',', '.');
      final isNumeric =
          double.tryParse(cleanWord) != null ||
          _simpleFractionTokenRegex.hasMatch(word);

      if (current.isNotEmpty && isNumeric) {
        final lastWord = current.last.toLowerCase().replaceAll(
          _nonAlphaLowerRegex,
          '',
        );
        final lastWordIsNumeric =
            double.tryParse(current.last.replaceAll(',', '.')) != null ||
            _simpleFractionTokenRegex.hasMatch(current.last);

        final nextWord = (i + 1 < words.length)
            ? words[i + 1].toLowerCase().replaceAll(_nonAlphaLowerRegex, '')
            : '';
        final isPriceTransition =
            priceWords.contains(lastWord) || priceWords.contains(nextWord);

        if (!lastWordIsNumeric &&
            !prepositions.contains(lastWord) &&
            !isPriceTransition) {
          segments.add(current.join(' '));
          current = [word];
          continue;
        }
      }
      current.add(word);
    }

    if (current.isNotEmpty) {
      segments.add(current.join(' '));
    }

    return segments;
  }

  static String _normalizeVoiceLikeInput(String input) {
    var value = input.trim().replaceAll(_whitespaceRegex, ' ');
    if (value.isEmpty) return '';

    var lower = value.toLowerCase();
    for (final command in _leadingCommandRegexes) {
      lower = lower.replaceFirst(command, '');
    }

    for (final destination in _trailingDestinationRegexes) {
      lower = lower.replaceFirst(destination, '');
    }

    for (final replacement in _complexNumberReplacements) {
      lower = lower.replaceAll(replacement.$1, replacement.$2);
    }

    final words = lower.split(' ');
    for (var i = 0; i < words.length; i++) {
      final word = words[i].trim().toLowerCase();
      if (word == 'a' || word == 'an') {
        final prev = i > 0 ? words[i - 1].trim().toLowerCase() : '';
        if (prev == 'vitamin' || prev == 'grade' || prev == 'type' || prev == 'class' || prev == 'group') {
          continue;
        }
        final next = i + 1 < words.length ? _canonicalUnit(words[i + 1]) : '';
        final looksLikeQuantity = i == 0 || _type.containsKey(next);
        if (!looksLikeQuantity) continue;
      }
      final number = _spokenNumberValue(words[i]);
      if (number != null) {
        words[i] = number.toString();
      }
    }
    lower = words.join(' ');

    return lower.trim();
  }

  static int? _spokenNumberValue(String word) {
    return const {
      'a': 1,
      'an': 1,
      'one': 1,
      'two': 2,
      'three': 3,
      'four': 4,
      'five': 5,
      'six': 6,
      'seven': 7,
      'eight': 8,
      'nine': 9,
      'ten': 10,
      'eleven': 11,
      'twelve': 12,
      'thirteen': 13,
      'fourteen': 14,
      'fifteen': 15,
      'sixteen': 16,
      'seventeen': 17,
      'eighteen': 18,
      'nineteen': 19,
      'twenty': 20,
      'thirty': 30,
      'forty': 40,
      'fifty': 50,
      'sixty': 60,
      'seventy': 70,
      'eighty': 80,
      'ninety': 90,
      'hundred': 100,
      'satu': 1,
      'sebuah': 1,
      'dua': 2,
      'tiga': 3,
      'empat': 4,
      'lima': 5,
      'enam': 6,
      'tujuh': 7,
      'delapan': 8,
      'sembilan': 9,
      'sepuluh': 10,
    }[word.trim().toLowerCase()];
  }

  static double? convert(double value, String fromUnit, String toUnit) {
    final f = _canonicalUnit(fromUnit);
    final t = _canonicalUnit(toUnit);
    if (f == t) return value;

    final factorFrom = _toBase[f];
    final factorTo = _toBase[t];
    if (factorTo == 0) return null;

    // Exact match in base map
    if (factorFrom != null && factorTo != null) {
      final typeF = _type[f];
      final typeT = _type[t];
      if (typeF == typeT) {
        return (value * factorFrom) / factorTo;
      }
    }

    // Cross-family heuristics (Water-like density)
    final isMassF = _type[f] == 'mass';
    final isVolF = _type[f] == 'volume';
    final isMassT = _type[t] == 'mass';
    final isVolT = _type[t] == 'volume';
    final isCountF = _type[f] == 'count';
    final isCountT = _type[t] == 'count';

    if ((isMassF && isVolT) || (isVolF && isMassT)) {
      // Assume 1g = 1ml (Water density)
      final baseValue = value * (factorFrom ?? 1.0);
      return baseValue / (factorTo ?? 1.0);
    }

    if ((isCountF && isMassT) || (isMassF && isCountT)) {
      // Assume 1 piece = 10 grams
      final grams = isCountF
          ? value * (factorFrom ?? 1.0) * 10.0
          : value * (factorFrom ?? 1.0);
      return grams / (isCountT ? (factorTo ?? 1.0) * 10.0 : (factorTo ?? 1.0));
    }

    if ((isCountF && isVolT) || (isVolF && isCountT)) {
      // Assume 1 piece = 10 ml
      final mls = isCountF
          ? value * (factorFrom ?? 1.0) * 10.0
          : value * (factorFrom ?? 1.0);
      return mls / (isCountT ? (factorTo ?? 1.0) * 10.0 : (factorTo ?? 1.0));
    }

    return null;
  }

  static double _roundSmart(double val) {
    if ((val - val.roundToDouble()).abs() < 0.01) {
      return val.roundToDouble();
    }
    return double.parse(val.toStringAsFixed(2));
  }

  static ({
    double originalQuantity,
    String originalUnit,
    double convertedQuantity,
    String convertedUnit,
    bool isConverted,
  }) convertForUserDetailed(
    double quantity,
    String unit,
    bool isMetric,
  ) {
    final u = _canonicalUnit(unit);
    final roundedOrig = _roundSmart(quantity);
    final type = _type[u];

    if (type == null || type == 'count') {
      return (
        originalQuantity: roundedOrig,
        originalUnit: unit,
        convertedQuantity: roundedOrig,
        convertedUnit: unit,
        isConverted: false,
      );
    }

    final commonCulinary = [
      'tbsp',
      'tsp',
      'sdt',
      'sdm',
      'pinch',
      'cubit',
      'dash',
      'handful',
      'genggam',
      'clove',
      'butir',
      'siung',
      'gelas',
    ];
    if (commonCulinary.contains(u) && quantity < 10.0) {
      return (
        originalQuantity: roundedOrig,
        originalUnit: unit,
        convertedQuantity: roundedOrig,
        convertedUnit: unit,
        isConverted: false,
      );
    }

    double convQty = quantity;
    String convUnit = unit;

    if (isMetric) {
      if (type == 'mass') {
        final g = convert(quantity, unit, 'g') ?? quantity;
        if (g >= 1000) {
          convQty = _roundSmart(g / 1000);
          convUnit = 'kg';
        } else {
          convQty = _roundSmart(g);
          convUnit = 'g';
        }
      } else {
        final ml = convert(quantity, unit, 'ml') ?? quantity;
        if (ml >= 1000) {
          convQty = _roundSmart(ml / 1000);
          convUnit = 'l';
        } else {
          convQty = _roundSmart(ml);
          convUnit = 'ml';
        }
      }
    } else {
      if (type == 'mass') {
        final lb = convert(quantity, unit, 'lb') ?? quantity;
        if (lb < 1.0) {
          final oz = convert(quantity, unit, 'oz') ?? quantity;
          convQty = _roundSmart(oz);
          convUnit = 'oz';
        } else {
          convQty = _roundSmart(lb);
          convUnit = 'lb';
        }
      } else {
        final cup = convert(quantity, unit, 'cup') ?? quantity;
        if (cup < 0.25) {
          final tbsp = convert(quantity, unit, 'tbsp') ?? quantity;
          convQty = _roundSmart(tbsp);
          convUnit = 'tbsp';
        } else {
          convQty = _roundSmart(cup);
          convUnit = 'cup';
        }
      }
    }

    final isCrossSystemConversion =
        ((u == 'lb' || u == 'oz' || u == 'cup' || u == 'pt' || u == 'qt' || u == 'gal') && isMetric) ||
        ((u == 'g' || u == 'kg' || u == 'ml' || u == 'l') && !isMetric);

    return (
      originalQuantity: roundedOrig,
      originalUnit: unit,
      convertedQuantity: convQty,
      convertedUnit: convUnit,
      isConverted: isCrossSystemConversion,
    );
  }

  static ({double quantity, String unit}) convertForUser(
    double quantity,
    String unit,
    bool isMetric,
  ) {
    final detailed = convertForUserDetailed(quantity, unit, isMetric);
    return (quantity: detailed.convertedQuantity, unit: detailed.convertedUnit);
  }

  /// Converts a quantity/unit pair according to an explicit measurement system
  /// override (`'metric'`, `'imperial'`, or `'auto'`).
  ///
  /// When [measurementSystem] is `'auto'`, respects [fallbackIsMetric].
  static ({
    double quantity,
    String unit,
    bool isMetric,
    bool isConverted,
  }) convertForMeasurementSystem(
    double quantity,
    String unit, {
    required String measurementSystem,
    required bool fallbackIsMetric,
  }) {
    final normalized = measurementSystem.trim().toLowerCase();
    final targetMetric = switch (normalized) {
      'metric' => true,
      'imperial' => false,
      _ => fallbackIsMetric,
    };
    final detailed = convertForUserDetailed(quantity, unit, targetMetric);
    return (
      quantity: detailed.convertedQuantity,
      unit: detailed.convertedUnit,
      isMetric: targetMetric,
      isConverted: detailed.isConverted,
    );
  }

  /// Converts inline oven / cooking temperatures in step text between °C and °F
  /// when [measurementSystem] is explicitly `'metric'` or `'imperial'`.
  ///
  /// Leaves text untouched when [measurementSystem] is `'auto'`.
  static String convertTemperaturesInText(
    String text, {
    required String measurementSystem,
  }) {
    final normalized = measurementSystem.trim().toLowerCase();
    if (normalized != 'metric' && normalized != 'imperial') {
      return text;
    }

    if (normalized == 'metric') {
      final fPattern = RegExp(
        r'(\d+(?:\.\d+)?)\s*(?:°|degrees?\s*)F\b',
      );
      return text.replaceAllMapped(fPattern, (match) {
        final full = match.group(0) ?? '';
        final raw = double.tryParse(match.group(1) ?? '');
        if (raw == null) return full;
        final hasDegreeMarker = full.contains('°') || full.toLowerCase().contains('degree');
        if (!hasDegreeMarker && raw < 100) return full;
        final celsius = ((raw - 32.0) * 5.0 / 9.0 / 5.0).round() * 5;
        return '$celsius°C';
      });
    }

    final cPattern = RegExp(
      r'(\d+(?:\.\d+)?)\s*(?:°|degrees?\s*)C\b',
    );
    return text.replaceAllMapped(cPattern, (match) {
      final full = match.group(0) ?? '';
      final raw = double.tryParse(match.group(1) ?? '');
      if (raw == null) return full;
      final hasDegreeMarker = full.contains('°') || full.toLowerCase().contains('degree');
      if (!hasDegreeMarker && raw < 50) return full;
      final fahrenheit = ((raw * 9.0 / 5.0 + 32.0) / 5.0).round() * 5;
      return '$fahrenheit°F';
    });
  }
}
