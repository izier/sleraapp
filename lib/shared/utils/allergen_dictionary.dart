class AllergenDictionary {
  static const Map<String, List<String>> _allergenMap = {
    'peanuts': ['peanut', 'kacang tanah', 'selai kacang'],
    'tree nuts': [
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
    ],
    'egg': ['egg', 'telur', 'mayonnaise', 'mayo', 'meringue'],
    'soy': ['soy', 'tofu', 'tempeh', 'edamame', 'kecap', 'tahu', 'tempe'],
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
    ],
    'sesame': ['sesame', 'tahini', 'wijen'],
    'mustard': ['mustard', 'mustar', 'biji sesawi'],
    'celery': ['celery', 'seledri'],
    'lupin': ['lupin', 'lupine'],
    'sulphites': ['sulphite', 'sulfite', 'sulfur dioxide'],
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
    final lowerAllergy = allergy.toLowerCase();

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
    final lowerProhibition = prohibition.toLowerCase();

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
