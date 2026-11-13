import 'package:cupertino_ui/cupertino_ui.dart';

import '../entities/search_history_entry.dart';
import 'search_history_service.dart';

/// Provides autofill and recommendation suggestions for selected search features
/// in Slera.
class SearchRecommendationService {
  const SearchRecommendationService(this._historyService);

  final SearchHistoryService _historyService;

  static const List<String> _popularExploreQueries = [
    'Nasi Goreng',
    'Rendang Sapi',
    'Soto Ayam',
    'Sambal Matah',
    'Ayam Bakar',
    'Sate Ayam',
    'Gado-Gado',
    'Bakso Sapi',
    'Sup Buntut',
    'Sayur Asem',
    'Tempe Orek',
    'Opor Ayam',
    'Ayam Geprek',
    '#quick',
    '#halal',
    '#budget',
    '#healthy',
  ];

  static const List<String> _popularMarketRadarQueries = [
    'Beras Medium',
    'Beras Premium',
    'Minyak Goreng Kemasan',
    'Minyak Goreng Curah',
    'Cabai Rawit Merah',
    'Cabai Merah Keriting',
    'Bawang Merah',
    'Bawang Putih Honan',
    'Telur Ayam Ras',
    'Daging Ayam Ras',
    'Daging Sapi Murni',
    'Gula Pasir',
    'Tepung Terigu',
  ];

  static const List<String> _popularOpenFoodFactsQueries = [
    'Indomie Goreng',
    'Susu UHT Full Cream',
    'Kecap Manis',
    'Minyak Goreng Sania',
    'Saus Sambal Extra Pedas',
    'Biskuit Roma Kelapa',
    'Kopi Kapal Api',
    'Sarden ABC',
    'Teh Botol Sosro',
    'Tepung Bumbu',
  ];

  static const List<String> _popularStapleQueries = [
    'Beras',
    'Minyak Goreng',
    'Bawang Merah',
    'Bawang Putih',
    'Garam',
    'Gula',
    'Telur',
    'Kecap Manis',
    'Cabai Rawit',
    'Tempe',
    'Tahu',
    'Daging Ayam',
  ];

  static const Map<String, List<String>> _popularByCuisine = {
    'Japanese': [
      'Ramen Shoyu',
      'Chicken Katsu Curry',
      'Salmon Nigiri Sushi',
      'Beef Teriyaki',
      'Gyudon Beef Bowl',
      'Gyoza',
      'Takoyaki',
      'Miso Soup',
    ],
    'Korean': [
      'Tteokbokki Spicy',
      'Kimchi Jjigae',
      'Beef Bulgogi',
      'Bibimbap Bowl',
      'Korean Fried Chicken',
      'Kimbap',
      'Sundubu Jjigae',
      'Japchae Glass Noodles',
    ],
    'Italian': [
      'Spaghetti Carbonara',
      'Pizza Margherita',
      'Lasagna Bolognese',
      'Fettuccine Alfredo',
      'Mushroom Risotto',
      'Pasta Aglio e Olio',
      'Tiramisu',
    ],
    'Chinese': [
      'Dim Sum',
      'Kung Pao Chicken',
      'Mie Goreng Spesial',
      'Capcay Kuah',
      'Ayam Koloke',
      'Bakpao Daging',
      'Hainanese Chicken Rice',
    ],
    'Thai': [
      'Tom Yum Goong',
      'Pad Thai',
      'Green Curry',
      'Mango Sticky Rice',
      'Som Tum Papaya Salad',
      'Thai Basil Chicken',
    ],
    'Indian': [
      'Butter Chicken',
      'Chicken Dum Biryani',
      'Paneer Tikka Masala',
      'Dal Makhani',
      'Garlic Naan',
      'Samosa Chaat',
    ],
    'Mexican': [
      'Tacos al Pastor',
      'Chicken Quesadilla',
      'Beef Burrito',
      'Nachos Supreme',
      'Fresh Guacamole',
      'Enchiladas Verdes',
    ],
    'Middle Eastern': [
      'Chicken Shawarma',
      'Beef Kebab',
      'Falafel Wrap',
      'Hummus Dip',
      'Nasi Kebuli',
      'Shakshuka',
    ],
    'Vietnamese': [
      'Pho Bo',
      'Banh Mi Sandwich',
      'Goi Cuon Spring Rolls',
      'Bun Cha',
      'Vietnamese Iced Coffee',
    ],
    'French': [
      'Beef Bourguignon',
      'French Onion Soup',
      'Butter Croissant',
      'Quiche Lorraine',
      'Crepes Suzette',
      'Ratatouille',
    ],
    'American': [
      'Classic Cheeseburger',
      'Mac and Cheese',
      'Crispy Buffalo Wings',
      'BBQ Pulled Pork',
      'Clam Chowder',
      'Apple Pie',
    ],
    'Spanish': [
      'Paella Valenciana',
      'Churros con Chocolate',
      'Patatas Bravas',
      'Gambas al Ajillo',
      'Tortilla Espanola',
    ],
    'Mediterranean': [
      'Greek Salad',
      'Grilled Salmon',
      'Hummus with Pita',
      'Chicken Souvlaki',
      'Falafel Bowl',
    ],
    'Greek': [
      'Moussaka',
      'Pork Souvlaki',
      'Greek Gyro',
      'Tzatziki Dip',
      'Spanakopita',
    ],
    'Turkish': [
      'Doner Kebab',
      'Turkish Pide',
      'Baklava',
      'Kofte',
      'Menemen',
    ],
    'Brazilian': [
      'Feijoada',
      'Pao de Queijo',
      'Coxinha',
      'Brigadeiro',
      'Moqueca',
    ],
  };

  static final List<String> _allInternationalDishes = _popularByCuisine.values
      .expand((dishes) => dishes)
      .toSet()
      .toList();

  /// Get recommendations for the given [scope].
  ///
  /// If [query] is empty: returns recent search history followed by popular suggestions.
  /// If [query] is non-empty: matches history queries first, then catalog suggestions.
  List<SearchSuggestion> getSuggestions({
    required SearchScope scope,
    String query = '',
    String? region,
    List<String>? cuisinePreferences,
    int limit = 8,
  }) {
    final trimmed = query.trim().toLowerCase();
    final history = _historyService.getHistory(scope);
    final catalog = _getCatalogForScope(
      scope,
      region: region,
      cuisinePreferences: cuisinePreferences,
    );

    final results = <SearchSuggestion>[];
    final seen = <String>{};

    if (trimmed.isEmpty) {
      // 1. Up to 5 recent searches
      for (final item in history) {
        final key = item.toLowerCase();
        if (seen.add(key)) {
          results.add(
            SearchSuggestion(
              query: item,
              isHistory: true,
              icon: CupertinoIcons.clock,
            ),
          );
        }
        if (results.length >= 5) break;
      }

      // 2. Complement with popular recommendations for this scope
      for (final item in catalog) {
        final key = item.toLowerCase();
        if (seen.add(key)) {
          results.add(
            SearchSuggestion(
              query: item,
              isHistory: false,
              category: _getCategoryLabel(scope, item),
              icon: item.startsWith('#')
                  ? CupertinoIcons.number
                  : CupertinoIcons.sparkles,
            ),
          );
        }
        if (results.length >= limit) break;
      }

      return results;
    }

    // Matching flow:
    // 1. History items matching query (prefix matches first, then contains)
    final historyMatches = history.where(
      (h) => h.toLowerCase().contains(trimmed),
    ).toList()
      ..sort((a, b) {
        final aStarts = a.toLowerCase().startsWith(trimmed);
        final bStarts = b.toLowerCase().startsWith(trimmed);
        if (aStarts && !bStarts) return -1;
        if (!aStarts && bStarts) return 1;
        return 0;
      });

    for (final item in historyMatches) {
      final key = item.toLowerCase();
      if (seen.add(key)) {
        results.add(
          SearchSuggestion(
            query: item,
            isHistory: true,
            icon: CupertinoIcons.clock,
          ),
        );
      }
      if (results.length >= limit) return results;
    }

    // 2. Catalog items matching query
    final searchCatalog = (scope == SearchScope.explore ||
            scope == SearchScope.recipePicker)
        ? {
            ...catalog,
            ..._allInternationalDishes,
          }.toList()
        : catalog;

    final catalogMatches = searchCatalog.where(
      (c) => c.toLowerCase().contains(trimmed),
    ).toList()
      ..sort((a, b) {
        final aStarts = a.toLowerCase().startsWith(trimmed);
        final bStarts = b.toLowerCase().startsWith(trimmed);
        if (aStarts && !bStarts) return -1;
        if (!aStarts && bStarts) return 1;
        return 0;
      });

    for (final item in catalogMatches) {
      final key = item.toLowerCase();
      if (seen.add(key)) {
        results.add(
          SearchSuggestion(
            query: item,
            isHistory: false,
            category: _getCategoryLabel(scope, item),
            icon: item.startsWith('#')
                ? CupertinoIcons.number
                : CupertinoIcons.search,
          ),
        );
      }
      if (results.length >= limit) break;
    }

    return results;
  }

  List<String> _getCatalogForScope(
    SearchScope scope, {
    String? region,
    List<String>? cuisinePreferences,
  }) {
    switch (scope) {
      case SearchScope.explore:
      case SearchScope.recipePicker:
        return _getRegionalExploreQueries(
          region,
          cuisinePreferences: cuisinePreferences,
        );
      case SearchScope.marketRadar:
        return _getRegionalMarketRadarQueries(region);
      case SearchScope.openFoodFacts:
        return _popularOpenFoodFactsQueries;
      case SearchScope.pantry:
      case SearchScope.shopping:
        return _getRegionalStapleQueries(region);
    }
  }

  List<String> _getRegionalExploreQueries(
    String? region, {
    List<String>? cuisinePreferences,
  }) {
    final r = (region ?? '').trim().toLowerCase();
    final baseList = <String>[];

    // Regional subdivisions of Indonesia
    if (r.contains('yogyakarta') ||
        r.contains('jogja') ||
        r.contains('di_yogyakarta') ||
        r.contains('jawa_tengah') ||
        r.contains('solo')) {
      baseList.addAll(const [
        'Gudeg Jogja',
        'Soto Kudus',
        'Bakmi Jawa',
        'Garang Asem',
        'Mangut Lele',
        'Tahu Tempe Bacem',
        'Rawon',
        'Nasi Liwet Solo',
        '#quick',
        '#halal',
        '#budget',
      ]);
    } else if (r.contains('jawa_barat') ||
        r.contains('bandung') ||
        r.contains('sunda') ||
        r.contains('bogor')) {
      baseList.addAll(const [
        'Batagor Bandung',
        'Siomay Bandung',
        'Karedok',
        'Soto Bandung',
        'Ayam Bakar Bekakak',
        'Seblak Pedas',
        'Nasi Timbel',
        'Sayur Asem Sunda',
        '#quick',
        '#halal',
        '#healthy',
      ]);
    } else if (r.contains('jawa_timur') ||
        r.contains('surabaya') ||
        r.contains('malang')) {
      baseList.addAll(const [
        'Rawon Daging Sapi',
        'Soto Lamongan',
        'Rujak Cingur',
        'Tahu Telur',
        'Lontong Balap',
        'Bebek Sinjay',
        'Pecel Madiun',
        'Bakso Malang',
        '#quick',
        '#halal',
        '#budget',
      ]);
    } else if (r.contains('bali') || r.contains('denpasar')) {
      baseList.addAll(const [
        'Ayam Betutu',
        'Sate Lilit',
        'Sambal Matah',
        'Lawar Bali',
        'Nasi Jinggo',
        'Bebek Goreng Crispy',
        'Tipat Cantok',
        '#quick',
        '#healthy',
      ]);
    } else if (r.contains('sumatera_barat') ||
        r.contains('padang') ||
        r.contains('minang')) {
      baseList.addAll(const [
        'Rendang Daging Sapi',
        'Ayam Pop',
        'Dendeng Balado',
        'Sate Padang',
        'Gulai Tambusu',
        'Soto Padang',
        'Gulai Tunjang',
        '#halal',
        '#budget',
      ]);
    } else if (r.contains('sulawesi') || r.contains('makassar')) {
      baseList.addAll(const [
        'Coto Makassar',
        'Konro Bakar',
        'Pallubasa',
        'Sup Saudara',
        'Mie Titi',
        'Es Pisang Ijo',
        '#halal',
        '#quick',
      ]);
    } else if (r.contains('usa') || r.contains('america')) {
      baseList.addAll(const [
        'Mac and Cheese',
        'BBQ Pulled Pork',
        'Clam Chowder',
        'Classic Cheeseburger',
        'Buffalo Chicken Wings',
        'Chili Con Carne',
        'Apple Pie',
        'Buttermilk Pancakes',
        '#quick',
        '#budget',
        '#healthy',
      ]);
    } else if (r.contains('japan')) {
      baseList.addAll(const [
        'Ramen Shoyu',
        'Chicken Katsu Curry',
        'Salmon Nigiri Sushi',
        'Gyudon Beef Bowl',
        'Miso Soup',
        'Okonomiyaki',
        'Udon Tempura',
        'Teriyaki Glazed Salmon',
        '#quick',
        '#healthy',
      ]);
    } else if (r.contains('korea')) {
      baseList.addAll(const [
        'Kimchi Jjigae',
        'Beef Bulgogi',
        'Bibimbap Bowl',
        'Tteokbokki Spicy',
        'Samgyeopsal',
        'Sundubu Jjigae',
        'Japchae Glass Noodles',
        '#quick',
        '#healthy',
      ]);
    } else if (r.contains('europe') || r.contains('uk') || r.contains('italy')) {
      baseList.addAll(const [
        'Spaghetti Carbonara',
        'Classic Bolognese',
        'Fish and Chips',
        'Shepherd\'s Pie',
        'Mushroom Risotto',
        'Ratatouille',
        'Vegetable Minestrone',
        '#quick',
        '#healthy',
      ]);
    } else if (r.contains('india')) {
      baseList.addAll(const [
        'Butter Chicken',
        'Chicken Dum Biryani',
        'Dal Makhani',
        'Paneer Tikka Masala',
        'Chole Bhature',
        'Palak Paneer',
        'Samosa Chaat',
        '#halal',
        '#quick',
      ]);
    } else if (r.contains('mexico')) {
      baseList.addAll(const [
        'Tacos al Pastor',
        'Enchiladas Verdes',
        'Fresh Guacamole',
        'Cheese Quesadilla',
        'Chiles Rellenos',
        'Beef Fajitas',
        '#quick',
        '#budget',
      ]);
    } else {
      baseList.addAll(_popularExploreQueries);
    }

    // Blend user's preferred international cuisine dishes into recommendations
    final cuisineDishes = <String>[];
    if (cuisinePreferences != null && cuisinePreferences.isNotEmpty) {
      for (final cuisine in cuisinePreferences) {
        final matches = _popularByCuisine[cuisine];
        if (matches != null && matches.isNotEmpty) {
          cuisineDishes.addAll(matches.take(3));
        }
      }
    } else if (r.isEmpty || r.contains('indonesia')) {
      // Default trending real-world international favorites for Indonesian users
      cuisineDishes.addAll(const [
        'Ramen Shoyu',
        'Chicken Katsu Curry',
        'Dim Sum',
        'Spaghetti Carbonara',
        'Tteokbokki Spicy',
        'Tom Yum Goong',
      ]);
    }

    if (cuisineDishes.isEmpty) {
      return baseList;
    }

    // Interleave regional favorites with authentic cuisine dishes
    final combined = <String>[];
    final seen = <String>{};
    int i = 0, j = 0;
    while (i < baseList.length || j < cuisineDishes.length) {
      if (i < baseList.length) {
        final item = baseList[i++];
        if (!item.startsWith('#') && seen.add(item.toLowerCase())) {
          combined.add(item);
        }
      }
      if (j < cuisineDishes.length) {
        final item = cuisineDishes[j++];
        if (seen.add(item.toLowerCase())) {
          combined.add(item);
        }
      }
    }
    // Re-attach tags at the end
    for (final item in baseList) {
      if (item.startsWith('#') && seen.add(item.toLowerCase())) {
        combined.add(item);
      }
    }

    return combined;
  }

  List<String> _getRegionalMarketRadarQueries(String? region) {
    final r = (region ?? '').trim().toLowerCase();
    if (r.contains('usa')) {
      return const [
        'Grade A Eggs',
        'Whole Milk',
        'Chicken Breast',
        'Ground Beef 80/20',
        'Cheddar Cheese',
        'Sourdough Bread',
        'Russet Potatoes',
        'Unsalted Butter',
      ];
    }
    if (r.contains('europe') || r.contains('uk')) {
      return const [
        'Extra Virgin Olive Oil',
        'Free Range Eggs',
        'Whole Milk',
        'Pasta Penne',
        'Grass-Fed Butter',
        'Vine Tomatoes',
        'Parmesan Cheese',
      ];
    }
    return _popularMarketRadarQueries;
  }

  List<String> _getRegionalStapleQueries(String? region) {
    final r = (region ?? '').trim().toLowerCase();
    if (r.contains('usa')) {
      return const [
        'Bread',
        'Milk',
        'Eggs',
        'Butter',
        'Potatoes',
        'Flour',
        'Chicken Breast',
        'Cheese',
      ];
    }
    if (r.contains('europe') || r.contains('uk')) {
      return const [
        'Pasta',
        'Olive Oil',
        'Garlic',
        'Onions',
        'Cheese',
        'Eggs',
        'Butter',
        'Tomatoes',
      ];
    }
    if (r.contains('japan')) {
      return const [
        'Rice',
        'Soy Sauce',
        'Miso',
        'Mirin',
        'Ginger',
        'Tofu',
        'Dashi',
        'Eggs',
      ];
    }
    if (r.contains('korea')) {
      return const [
        'Rice',
        'Gochujang',
        'Sesame Oil',
        'Garlic',
        'Green Onion',
        'Kimchi',
        'Tofu',
      ];
    }
    return _popularStapleQueries;
  }

  String? _getCategoryLabel(SearchScope scope, String item) {
    if (item.startsWith('#')) return 'Tag';
    switch (scope) {
      case SearchScope.marketRadar:
        return 'Bahan Pokok';
      case SearchScope.openFoodFacts:
        return 'Produk';
      case SearchScope.explore:
      case SearchScope.recipePicker:
        return 'Resep';
      case SearchScope.pantry:
      case SearchScope.shopping:
        return 'Bahan';
    }
  }
}
