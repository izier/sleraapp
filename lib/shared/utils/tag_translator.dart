class TagTranslator {
  static const _enToId = {
    'Budget': 'Hemat',
    'Quick': 'Cepat',
    'Easy': 'Mudah',
    'Healthy': 'Sehat',
    'Vegan': 'Vegan',
    'Vegetarian': 'Vegetarian',
    'Halal': 'Halal',
    'Spicy': 'Pedas',
    'Sweet': 'Manis',
    'Salty': 'Asin',
    'Sour': 'Asam',
    'Breakfast': 'Sarapan',
    'Lunch': 'Makan Siang',
    'Dinner': 'Makan Malam',
    'Snack': 'Cemilan',
    'Dessert': 'Pencuci Mulut',
    'Drink': 'Minuman',
    'Indonesian': 'Indonesia',
    'Japanese': 'Jepang',
    'Korean': 'Korea',
    'Italian': 'Italia',
    'Chinese': 'Tionghoa',
    'Thai': 'Thailand',
    'Western': 'Barat',
    'Middle Eastern': 'Timur Tengah',
    'Seafood': 'Makanan Laut',
    'Meat': 'Daging',
    'Chicken': 'Ayam',
    'Beef': 'Sapi',
    'Fish': 'Ikan',
    'Vegetable': 'Sayuran',
  };

  static const _idToEn = {
    'Hemat': 'Budget',
    'Cepat': 'Quick',
    'Mudah': 'Easy',
    'Sehat': 'Healthy',
    'Vegan': 'Vegan',
    'Vegetarian': 'Vegetarian',
    'Halal': 'Halal',
    'Pedas': 'Spicy',
    'Manis': 'Sweet',
    'Asin': 'Salty',
    'Asam': 'Sour',
    'Sarapan': 'Breakfast',
    'Makan Siang': 'Lunch',
    'Makan Malam': 'Dinner',
    'Cemilan': 'Snack',
    'Pencuci Mulut': 'Dessert',
    'Minuman': 'Drink',
    'Indonesia': 'Indonesian',
    'Jepang': 'Japanese',
    'Korea': 'Korean',
    'Italia': 'Italian',
    'Tionghoa': 'Chinese',
    'Thailand': 'Thai',
    'Barat': 'Western',
    'Timur Tengah': 'Middle Eastern',
    'Makanan Laut': 'Seafood',
    'Daging': 'Meat',
    'Ayam': 'Chicken',
    'Sapi': 'Beef',
    'Ikan': 'Fish',
    'Sayuran': 'Vegetable',
  };

  static String translate(String tag, String locale) {
    if (locale == 'id') {
      return _enToId[tag] ?? tag;
    } else {
      return _idToEn[tag] ?? tag;
    }
  }
}
