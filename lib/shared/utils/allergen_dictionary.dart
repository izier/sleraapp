class AllergenDictionary {
  /// The 14 official BPOM / Codex Alimentarius / EU FIC major food allergens.
  static const List<String> all14MajorAllergens = [
    'gluten',
    'crustaceans',
    'eggs',
    'fish',
    'peanuts',
    'soy',
    'milk',
    'tree nuts',
    'celery',
    'mustard',
    'sesame',
    'sulphites',
    'lupin',
    'molluscs',
  ];

  static const Map<String, ({String en, String id})> majorAllergenLabels = {
    'gluten': (
      en: 'Cereals containing gluten (Wheat, Rye, Barley)',
      id: 'Serealia mengandung gluten (Gandum, Terigu, Barli)',
    ),
    'crustaceans': (
      en: 'Crustaceans (Shrimp, Crab, Lobster)',
      id: 'Krustasea (Udang, Kepiting, Lobster)',
    ),
    'eggs': (
      en: 'Eggs',
      id: 'Telur & Olahannya',
    ),
    'fish': (
      en: 'Fish',
      id: 'Ikan & Produk Olahan',
    ),
    'peanuts': (
      en: 'Peanuts',
      id: 'Kacang Tanah',
    ),
    'soy': (
      en: 'Soybeans & Soy products',
      id: 'Kedelai, Tahu & Tempe',
    ),
    'milk': (
      en: 'Milk & Dairy products',
      id: 'Susu & Produk Susu/Keju',
    ),
    'tree nuts': (
      en: 'Tree Nuts (Almond, Cashew, Walnut)',
      id: 'Kacang Pohon (Mete, Almond, Walnut)',
    ),
    'celery': (
      en: 'Celery',
      id: 'Seledri',
    ),
    'mustard': (
      en: 'Mustard',
      id: 'Mustar / Biji Sesawi',
    ),
    'sesame': (
      en: 'Sesame seeds',
      id: 'Biji Wijen & Minyak Wijen',
    ),
    'sulphites': (
      en: 'Sulphur dioxide / Sulphites',
      id: 'Belerang Dioksida & Sulfit',
    ),
    'lupin': (
      en: 'Lupin',
      id: 'Lupin / Tepung Lupin',
    ),
    'molluscs': (
      en: 'Molluscs (Squid, Clams, Oysters)',
      id: 'Moluska (Cumi, Kerang, Tiram, Gurita)',
    ),
  };

  /// Complete allergen taxonomy covering all 14 BPOM/Global allergens with bilingual synonyms.
  static const Map<String, List<String>> _allergenMap = {
    // 1. Gluten / Cereals containing gluten
    'gluten': [
      'gluten',
      'wheat',
      'gandum',
      'barley',
      'rye',
      'oat',
      'oats',
      'spelt',
      'kamut',
      'tepung terigu',
      'tepung gandum',
      'terigu',
      'roti',
      'mie',
      'pasta',
      'semolina',
    ],
    'gandum': [
      'gluten',
      'wheat',
      'gandum',
      'barley',
      'rye',
      'oat',
      'oats',
      'tepung terigu',
      'terigu',
      'roti',
      'mie',
      'pasta',
    ],

    // 2. Crustaceans
    'crustaceans': [
      'crustaceans',
      'crustacean',
      'krustasea',
      'shrimp',
      'prawn',
      'crab',
      'lobster',
      'crayfish',
      'udang',
      'kepiting',
      'rajungan',
      'ebi',
      'terasi',
    ],
    'krustasea': [
      'crustaceans',
      'krustasea',
      'shrimp',
      'prawn',
      'crab',
      'lobster',
      'udang',
      'kepiting',
      'rajungan',
      'ebi',
      'terasi',
    ],
    'shrimp': ['shrimp', 'prawn', 'udang', 'ebi', 'terasi'],
    'udang': ['shrimp', 'prawn', 'udang', 'ebi', 'terasi'],

    // 3. Eggs
    'egg': [
      'egg',
      'eggs',
      'telur',
      'mayonnaise',
      'mayo',
      'meringue',
      'albumin',
      'kuning telur',
      'putih telur',
    ],
    'eggs': [
      'egg',
      'eggs',
      'telur',
      'mayonnaise',
      'mayo',
      'meringue',
      'albumin',
      'kuning telur',
      'putih telur',
    ],
    'telur': [
      'egg',
      'eggs',
      'telur',
      'mayonnaise',
      'mayo',
      'meringue',
      'kuning telur',
      'putih telur',
    ],

    // 4. Fish
    'fish': [
      'fish',
      'ikan',
      'salmon',
      'tuna',
      'cod',
      'mackerel',
      'anchovy',
      'teri',
      'tenggiri',
      'lele',
      'gurame',
      'kakap',
      'sarden',
      'tongkol',
      'tilapia',
      'patin',
      'bandeng',
      'dori',
      'ikan asin',
    ],
    'ikan': [
      'fish',
      'ikan',
      'salmon',
      'tuna',
      'cod',
      'mackerel',
      'anchovy',
      'teri',
      'tenggiri',
      'lele',
      'gurame',
      'kakap',
      'sarden',
      'tongkol',
      'tilapia',
      'patin',
      'bandeng',
      'dori',
      'ikan asin',
    ],

    // 5. Peanuts
    'peanuts': [
      'peanut',
      'peanuts',
      'kacang tanah',
      'selai kacang',
      'peanut butter',
      'bumbu kacang',
    ],
    'peanut': [
      'peanut',
      'peanuts',
      'kacang tanah',
      'selai kacang',
      'peanut butter',
      'bumbu kacang',
    ],
    'kacang tanah': [
      'peanut',
      'peanuts',
      'kacang tanah',
      'selai kacang',
      'peanut butter',
      'bumbu kacang',
    ],

    // 6. Soybeans
    'soy': [
      'soy',
      'soybeans',
      'soybean',
      'soya',
      'kedelai',
      'kacang kedelai',
      'tofu',
      'tempeh',
      'edamame',
      'kecap',
      'tahu',
      'tempe',
      'miso',
      'tauco',
      'natto',
    ],
    'soybeans': [
      'soy',
      'soybeans',
      'kedelai',
      'tofu',
      'tempeh',
      'edamame',
      'kecap',
      'tahu',
      'tempe',
      'miso',
    ],
    'kedelai': [
      'soy',
      'soybeans',
      'kedelai',
      'tofu',
      'tempeh',
      'edamame',
      'kecap',
      'tahu',
      'tempe',
    ],

    // 7. Milk / Dairy
    'milk': [
      'milk',
      'dairy',
      'susu',
      'butter',
      'cheese',
      'yogurt',
      'yoghurt',
      'cream',
      'whey',
      'casein',
      'lactose',
      'ghee',
      'mentega',
      'keju',
      'krim',
    ],
    'dairy': [
      'milk',
      'dairy',
      'susu',
      'butter',
      'cheese',
      'yogurt',
      'yoghurt',
      'cream',
      'whey',
      'casein',
      'lactose',
      'ghee',
      'mentega',
      'keju',
      'krim',
    ],
    'susu': [
      'milk',
      'dairy',
      'susu',
      'butter',
      'cheese',
      'yogurt',
      'yoghurt',
      'cream',
      'whey',
      'mentega',
      'keju',
      'krim',
    ],

    // 8. Tree Nuts
    'tree nuts': [
      'almond',
      'walnut',
      'cashew',
      'pecan',
      'hazelnut',
      'macadamia',
      'pistachio',
      'chestnut',
      'brazil nut',
      'kacang mete',
      'kacang almond',
      'kacang mede',
      'kastanye',
    ],
    'tree nut': [
      'almond',
      'walnut',
      'cashew',
      'pecan',
      'hazelnut',
      'macadamia',
      'pistachio',
      'chestnut',
      'kacang mete',
      'kacang almond',
      'kacang mede',
    ],
    'kacang pohon': [
      'almond',
      'walnut',
      'cashew',
      'pecan',
      'hazelnut',
      'macadamia',
      'pistachio',
      'chestnut',
      'kacang mete',
      'kacang almond',
      'kacang mede',
    ],

    // 9. Celery
    'celery': ['celery', 'seledri', 'daun seledri', 'batang seledri', 'celeriac'],
    'seledri': ['celery', 'seledri', 'daun seledri', 'batang seledri'],

    // 10. Mustard
    'mustard': ['mustard', 'mustar', 'biji sesawi', 'sesawi', 'dijon'],
    'mustar': ['mustard', 'mustar', 'biji sesawi', 'sesawi'],

    // 11. Sesame
    'sesame': ['sesame', 'tahini', 'wijen', 'biji wijen', 'minyak wijen'],
    'wijen': ['sesame', 'tahini', 'wijen', 'biji wijen', 'minyak wijen'],

    // 12. Sulphites
    'sulphites': [
      'sulphite',
      'sulfite',
      'sulphites',
      'sulfites',
      'sulfur dioxide',
      'sulphur dioxide',
      'belerang dioksida',
      'sulfit',
      'metabisulfite',
      'metabisulfit',
    ],
    'sulfites': [
      'sulphite',
      'sulfite',
      'sulphites',
      'sulfites',
      'sulfur dioxide',
      'sulphur dioxide',
      'belerang dioksida',
      'sulfit',
    ],
    'sulfit': [
      'sulphite',
      'sulfite',
      'sulfit',
      'sulfur dioxide',
      'sulphur dioxide',
      'belerang dioksida',
    ],

    // 13. Lupin
    'lupin': ['lupin', 'lupine', 'kacang lupin', 'tepung lupin'],

    // 14. Molluscs
    'molluscs': [
      'molluscs',
      'mollusks',
      'moluska',
      'squid',
      'cumi',
      'cumi cumi',
      'cumi-cumi',
      'octopus',
      'gurita',
      'cuttlefish',
      'sotong',
      'clams',
      'clam',
      'kerang',
      'mussels',
      'mussel',
      'oysters',
      'oyster',
      'tiram',
      'scallops',
      'scallop',
      'bekicot',
      'escargot',
    ],
    'mollusks': [
      'molluscs',
      'mollusks',
      'moluska',
      'squid',
      'cumi',
      'cumi cumi',
      'octopus',
      'gurita',
      'clams',
      'kerang',
      'oysters',
      'tiram',
      'scallops',
    ],
    'moluska': [
      'molluscs',
      'moluska',
      'squid',
      'cumi',
      'cumi cumi',
      'octopus',
      'gurita',
      'clams',
      'kerang',
      'oysters',
      'tiram',
    ],

    // Composite Seafood (Crustaceans + Molluscs + Fish)
    'seafood': [
      'seafood',
      'shrimp',
      'lobster',
      'crab',
      'fish',
      'squid',
      'clam',
      'oyster',
      'prawn',
      'salmon',
      'tuna',
      'cod',
      'mackerel',
      'udang',
      'kepiting',
      'cumi',
      'tiram',
      'kerang',
      'gurita',
      'octopus',
      'anchovy',
      'ikan',
      'ebi',
      'sotong',
    ],
    'shellfish': [
      'shellfish',
      'shrimp',
      'lobster',
      'crab',
      'prawn',
      'oyster',
      'clam',
      'mussel',
      'scallop',
      'squid',
      'udang',
      'kepiting',
      'tiram',
      'kerang',
      'cumi',
    ],
  };

  static const Map<String, List<String>> _prohibitionMap = {
    'pork': [
      'pork',
      'babi',
      'bacon',
      'ham',
      'lard',
      'pepperoni',
      'prosciutto',
      'pancetta',
      'pork gelatin',
      'porcine gelatin',
      'pork gelatine',
      'porcine gelatine',
    ],
    'alcohol': [
      'alcohol',
      'wine',
      'beer',
      'rum',
      'vodka',
      'whiskey',
      'bourbon',
      'sake',
      'mirin',
      'cider',
      'liqueur',
      'brandy',
      'alkohol',
      'arak',
      'bir',
    ],
    'beef': ['beef', 'daging sapi', 'sapi', 'steak sapi'],
    'shellfish': [
      'shellfish',
      'shrimp',
      'lobster',
      'crab',
      'prawn',
      'oyster',
      'clam',
      'mussel',
      'scallop',
      'udang',
      'kepiting',
      'tiram',
      'kerang',
    ],
    'dairy': [
      'milk',
      'butter',
      'cheese',
      'yogurt',
      'cream',
      'whey',
      'ghee',
      'susu',
      'mentega',
      'keju',
      'krim',
      'yoghurt',
    ],
    'gluten': [
      'wheat',
      'barley',
      'rye',
      'flour',
      'bread',
      'pasta',
      'semolina',
      'gandum',
      'tepung gandum',
      'tepung terigu',
      'roti',
      'mie',
    ],
    'meat': [
      'meat',
      'beef',
      'pork',
      'lamb',
      'mutton',
      'venison',
      'veal',
      'bacon',
      'ham',
      'daging',
      'sapi',
      'babi',
      'kambing',
    ],
    'poultry': ['chicken', 'turkey', 'duck', 'goose', 'quail', 'ayam', 'bebek'],
    'added sugar': [
      'sugar',
      'syrup',
      'honey',
      'molasses',
      'gula',
      'sirup',
      'madu',
    ],
  };

  /// Returns true if the [haystack] (e.g. recipe text or ingredient name) matches the given [allergy].
  static bool matchesAllergy(String allergy, String haystack) {
    final lowerAllergy = allergy.toLowerCase().trim();

    // Check direct match
    if (_containsKeyword(haystack, lowerAllergy)) return true;

    // Check dictionary keywords
    final keywords = _allergenMap[lowerAllergy];
    if (keywords != null) {
      for (final keyword in keywords) {
        if (_containsKeyword(haystack, keyword)) return true;
      }
    }
    return false;
  }

  /// Returns true if the [haystack] matches the given [prohibition].
  static bool matchesProhibition(String prohibition, String haystack) {
    final lowerProhibition = prohibition.toLowerCase().trim();

    // Check direct match
    if (_containsKeyword(haystack, lowerProhibition)) return true;

    // Check dictionary keywords
    final keywords = _prohibitionMap[lowerProhibition];
    if (keywords != null) {
      for (final keyword in keywords) {
        if (_containsKeyword(haystack, keyword)) return true;
      }
    }
    return false;
  }

  static bool _containsKeyword(String haystack, String keyword) {
    final normalizedHaystack = _normalizeForMatch(haystack);
    final normalizedKeyword = _normalizeForMatch(keyword);
    if (normalizedHaystack.isEmpty || normalizedKeyword.isEmpty) return false;

    final escaped = RegExp.escape(normalizedKeyword);
    final negatedPattern = RegExp(
      r'(^| )(?:no|without|free from) ' +
          escaped +
          r'( |$)|(^| )' +
          escaped +
          r' free( |$)',
    );
    if (negatedPattern.hasMatch(normalizedHaystack)) return false;

    return RegExp(r'(^| )' + escaped + r'( |$)').hasMatch(normalizedHaystack);
  }

  static String _normalizeForMatch(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
