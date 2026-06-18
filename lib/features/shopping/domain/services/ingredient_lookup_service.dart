import 'package:cloud_firestore/cloud_firestore.dart';

class IngredientLookupResult {
  const IngredientLookupResult({
    required this.id,
    required this.displayName,
    required this.category,
  });

  final String id;
  final String displayName;
  final String category;

  static IngredientLookupResult fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final name = data['name']?.toString().trim();
    final category = data['category']?.toString().trim();
    return IngredientLookupResult(
      id: doc.id,
      displayName: name != null && name.isNotEmpty ? name : doc.id,
      category: category != null && category.isNotEmpty ? category : 'Pantry',
    );
  }
}

class IngredientLookupService {
  const IngredientLookupService(this._db);

  static const pageSize = 20;

  final FirebaseFirestore _db;

  Future<List<IngredientLookupResult>> search({
    required String query,
    int limit = pageSize,
  }) async {
    final normalized = normalizeIngredientLookupQuery(query);
    final merged = <String, IngredientLookupResult>{};

    if (normalized.isEmpty) {
      final snapshot = await _db
          .collection('ingredients')
          .orderBy('name')
          .limit(limit)
          .get();
      for (final doc in snapshot.docs) {
        merged[doc.id] = IngredientLookupResult.fromDoc(doc);
      }
      return merged.values.toList();
    }

    final aliasSnapshot = await _db
        .collection('ingredients')
        .where('aliases', arrayContains: normalized)
        .limit(limit)
        .get();
    for (final doc in aliasSnapshot.docs) {
      merged[doc.id] = IngredientLookupResult.fromDoc(doc);
    }

    for (final prefix in ingredientLookupPrefixes(query)) {
      if (merged.length >= limit) break;
      final snapshot = await _db
          .collection('ingredients')
          .orderBy('name')
          .startAt([prefix])
          .endAt(['$prefix\uf8ff'])
          .limit(limit)
          .get();
      for (final doc in snapshot.docs) {
        merged[doc.id] = IngredientLookupResult.fromDoc(doc);
        if (merged.length >= limit) break;
      }
    }

    return merged.values.take(limit).toList();
  }
}

String normalizeIngredientLookupQuery(String value) {
  return value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
}

List<String> ingredientLookupPrefixes(String query) {
  final trimmed = query.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (trimmed.isEmpty) return const [];

  final lower = trimmed.toLowerCase();
  final title = lower
      .split(' ')
      .where((part) => part.isNotEmpty)
      .map((part) => part[0].toUpperCase() + part.substring(1))
      .join(' ');

  return {
    trimmed,
    lower,
    title,
  }.where((part) => part.trim().isNotEmpty).toList(growable: false);
}
