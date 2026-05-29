import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'pantry_ingredient.dart';

class PantryIngredientService {
  PantryIngredientService(this._firestore);
  final FirebaseFirestore _firestore;

  /// Resolves a branded product name to its generic ingredient ID.
  ///
  /// Example: "Mi Sedaap Goreng" -> "instant_noodles"
  Future<String?> resolveBrandToIngredient(String brandName) async {
    final normalized = brandName.toLowerCase().trim();

    // Check products collection (replaces products_canonical)
    final snapshot = await _firestore
        .collection('products')
        .where('name', isEqualTo: normalized)
        .limit(1)
        .get();

    if (snapshot.docs.isNotEmpty) {
      return snapshot.docs.first.data()['ingredientId'] as String?;
    }

    return null;
  }

  /// Resolves any raw ingredient string to a generic ingredient ID.
  /// Uses local slug resolving first, then checks dynamic DB aliases.
  Future<String> resolveIngredientId(String name) async {
    final cleanSlug = PantryIngredientIds.localFromDisplayName(name);

    // 1. Check if direct slug document exists in ingredients collection
    final doc = await _firestore.collection('ingredients').doc(cleanSlug).get();
    if (doc.exists) return cleanSlug;

    // 2. Query ingredients collection for alias matching
    final normalized = name.toLowerCase().trim();
    final snapshot = await _firestore
        .collection('ingredients')
        .where('aliases', arrayContains: normalized)
        .limit(1)
        .get();

    if (snapshot.docs.isNotEmpty) {
      return snapshot.docs.first.id;
    }

    // 3. Fallback to products resolving
    final brandMapped = await resolveBrandToIngredient(name);
    if (brandMapped != null) return brandMapped;

    // 4. Ultimate fallback to clean slug
    return cleanSlug;
  }

  /// Registers a new product mapping to the community database.
  Future<void> registerProductMapping({
    required String brandName,
    required String ingredientId,
    required String userId,
  }) async {
    final normalized = brandName.toLowerCase().trim();
    final docId = normalized.replaceAll(' ', '_');

    await _firestore.collection('product_mapping_contributions').add({
      'productId': docId,
      'name': normalized,
      'ingredientId': ingredientId,
      'userId': userId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Seeds standard default ingredients into the clean Firestore `/ingredients` collection.
  Future<void> seedDefaultIngredients() async {
    final ingredientsRef = _firestore.collection('ingredients');

    // Check if seeding is already complete
    final snapshot = await ingredientsRef.limit(1).get();
    if (snapshot.docs.isNotEmpty) return; // Seeding already done

    final defaultStaples = [
      {
        'id': 'chicken_egg',
        'name': 'Chicken Egg',
        'localizedNames': {'en': 'Chicken Egg', 'id': 'Telur Ayam'},
        'aliases': [
          'egg',
          'eggs',
          'chicken egg',
          'chicken eggs',
          'telur',
          'telur ayam',
        ],
        'category': 'Protein',
        'storageType': 'Fridge',
        'shelfLifeDays': 21,
        'defaultUnit': 'pcs',
        'allergenTags': ['egg'],
        'dietaryTags': [],
      },
      {
        'id': 'instant_noodles',
        'name': 'Instant Noodles',
        'localizedNames': {'en': 'Instant Noodles', 'id': 'Mie Instan'},
        'aliases': [
          'mie',
          'mi',
          'noodle',
          'noodles',
          'mie instan',
          'instant noodles',
          'indomie',
          'mie sedaap',
        ],
        'category': 'Pantry',
        'storageType': 'Dry',
        'shelfLifeDays': 365,
        'defaultUnit': 'pcs',
        'allergenTags': [],
        'dietaryTags': ['Halal', 'Vegetarian'],
      },
      {
        'id': 'garlic',
        'name': 'Garlic',
        'localizedNames': {'en': 'Garlic', 'id': 'Bawang Putih'},
        'aliases': [
          'garlic',
          'garlic clove',
          'bawang putih',
          'siung bawang putih',
        ],
        'category': 'Pantry',
        'storageType': 'Dry',
        'shelfLifeDays': 90,
        'defaultUnit': 'pcs',
        'allergenTags': [],
        'dietaryTags': [],
      },
      {
        'id': 'shallot',
        'name': 'Shallot',
        'localizedNames': {'en': 'Shallot', 'id': 'Bawang Merah'},
        'aliases': [
          'shallot',
          'shallots',
          'bawang merah',
          'siung bawang merah',
        ],
        'category': 'Produce',
        'storageType': 'Fridge',
        'shelfLifeDays': 30,
        'defaultUnit': 'g',
        'allergenTags': [],
        'dietaryTags': [],
      },
      {
        'id': 'chili',
        'name': 'Chili',
        'localizedNames': {'en': 'Chili', 'id': 'Cabe'},
        'aliases': [
          'chili',
          'chili pepper',
          'chili peppers',
          'cabe',
          'cabai',
          'lombok',
        ],
        'category': 'Produce',
        'storageType': 'Fridge',
        'shelfLifeDays': 14,
        'defaultUnit': 'g',
        'allergenTags': [],
        'dietaryTags': [],
      },
      {
        'id': 'milk',
        'name': 'Milk',
        'localizedNames': {'en': 'Milk', 'id': 'Susu'},
        'aliases': ['milk', 'susu', 'susu sapi', 'fresh milk'],
        'category': 'Dairy',
        'storageType': 'Fridge',
        'shelfLifeDays': 10,
        'defaultUnit': 'l',
        'allergenTags': ['milk'],
        'dietaryTags': [],
      },
      {
        'id': 'rice',
        'name': 'Rice',
        'localizedNames': {'en': 'Rice', 'id': 'Beras'},
        'aliases': ['rice', 'beras', 'nasi', 'white rice'],
        'category': 'Pantry',
        'storageType': 'Dry',
        'shelfLifeDays': 365,
        'defaultUnit': 'kg',
        'allergenTags': [],
        'dietaryTags': [],
      },
      {
        'id': 'flour',
        'name': 'Flour',
        'localizedNames': {'en': 'Flour', 'id': 'Tepung'},
        'aliases': ['flour', 'tepung', 'tepung terigu', 'wheat flour'],
        'category': 'Pantry',
        'storageType': 'Dry',
        'shelfLifeDays': 365,
        'defaultUnit': 'kg',
        'allergenTags': [],
        'dietaryTags': [],
      },
    ];

    final batch = _firestore.batch();
    for (final staple in defaultStaples) {
      final docRef = ingredientsRef.doc(staple['id'] as String);
      batch.set(docRef, Map<String, dynamic>.from(staple)..remove('id'));
    }

    await batch.commit();
  }
}

final pantryIngredientServiceProvider = Provider((ref) {
  return PantryIngredientService(FirebaseFirestore.instance);
});
