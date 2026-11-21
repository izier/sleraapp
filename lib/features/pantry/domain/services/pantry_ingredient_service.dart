import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'pantry_ingredient.dart';

class PantryIngredientService {
  PantryIngredientService(this._firestore);
  final FirebaseFirestore _firestore;

  final Map<String, String?> _brandResolutionCache = {};
  final Map<String, bool> _ingredientDocExistsCache = {};
  final Map<String, bool> _ingredientAliasExistsCache = {};

  /// Checks whether a canonical ingredient document exists by slug, using a
  /// bounded in-memory cache to avoid repeat Firestore reads on common items.
  Future<bool> ingredientDocExists(String cleanSlug) async {
    if (cleanSlug.isEmpty || cleanSlug == 'unknown_ingredient') return false;
    final cached = _ingredientDocExistsCache[cleanSlug];
    if (cached != null) return cached;

    final doc = await _firestore.collection('ingredients').doc(cleanSlug).get();
    if (_ingredientDocExistsCache.length >= 512) {
      _ingredientDocExistsCache.clear();
    }
    return _ingredientDocExistsCache[cleanSlug] = doc.exists;
  }

  /// Checks whether any canonical ingredient lists [normalizedName] in `aliases`.
  Future<bool> ingredientAliasExists(String normalizedName) async {
    final normalized = normalizedName.toLowerCase().trim();
    if (normalized.isEmpty) return false;
    final cached = _ingredientAliasExistsCache[normalized];
    if (cached != null) return cached;

    final snapshot = await _firestore
        .collection('ingredients')
        .where('aliases', arrayContains: normalized)
        .limit(1)
        .get();
    if (_ingredientAliasExistsCache.length >= 512) {
      _ingredientAliasExistsCache.clear();
    }
    return _ingredientAliasExistsCache[normalized] = snapshot.docs.isNotEmpty;
  }

  /// Resolves a branded product name to its generic ingredient ID.
  ///
  /// Example: "Mi Sedaap Goreng" -> "instant_noodles"
  Future<String?> resolveBrandToIngredient(String brandName) async {
    final normalized = brandName.toLowerCase().trim();
    if (normalized.isEmpty) return null;
    if (_brandResolutionCache.containsKey(normalized)) {
      return _brandResolutionCache[normalized];
    }

    // Check products collection (replaces products_canonical)
    final snapshot = await _firestore
        .collection('products')
        .where('name', isEqualTo: normalized)
        .limit(1)
        .get();

    String? resolved;
    if (snapshot.docs.isNotEmpty) {
      final data = snapshot.docs.first.data();
      final moderationStatus = data['moderationStatus']?.toString();
      if ((moderationStatus == null || moderationStatus == 'accepted') &&
          data['generated'] != true) {
        resolved = data['ingredientId'] as String?;
      }
    }

    if (_brandResolutionCache.length >= 512) {
      _brandResolutionCache.clear();
    }
    return _brandResolutionCache[normalized] = resolved;
  }

  /// Resolves any raw ingredient string to a generic ingredient ID.
  /// Uses local slug resolving first, then checks dynamic DB aliases.
  Future<String> resolveIngredientId(String name) async {
    final cleanSlug = PantryIngredientIds.localFromDisplayName(name);

    // 1. Check if direct slug document exists in ingredients collection
    if (await ingredientDocExists(cleanSlug)) return cleanSlug;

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
    _brandResolutionCache[normalized] = ingredientId;

    await _firestore.collection('product_mapping_contributions').add({
      'productId': docId,
      'name': normalized,
      'ingredientId': ingredientId,
      'userId': userId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Canonical ingredient seeding is backend/admin-owned.
  Future<void> seedDefaultIngredients() async {
    return;
  }
}

final pantryIngredientServiceProvider = Provider((ref) {
  return PantryIngredientService(FirebaseFirestore.instance);
});
