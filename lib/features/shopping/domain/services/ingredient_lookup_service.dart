import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../shared/utils/ingredient_analyzer.dart';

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
    final names = data['names'];
    String? name;
    if (names is Map) {
      name =
          (names['en'] ??
                  names['id'] ??
                  (names.values.isNotEmpty ? names.values.first : null))
              ?.toString()
              .trim();
    } else {
      final rawName = data['primaryDisplayName'] ?? data['name'];
      if (rawName is String) {
        name = rawName.trim();
      } else if (rawName is Map) {
        name =
            (rawName['en'] ??
                    rawName['id'] ??
                    (rawName.values.isNotEmpty ? rawName.values.first : null))
                ?.toString()
                .trim();
      } else if (rawName != null) {
        name = rawName.toString().trim();
      }
    }
    final rawCategory = (data['department'] ?? data['category'])
        ?.toString()
        .trim();
    final category = rawCategory != null && rawCategory.isNotEmpty
        ? IngredientAnalyzer.toDepartment(
            rawCategory,
            subCategory: data['subCategory']?.toString().trim(),
            ingredientId: doc.id,
          )
        : 'Pantry';
    return IngredientLookupResult(
      id: doc.id,
      displayName: name != null && name.isNotEmpty ? name : doc.id,
      category: category,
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
          .orderBy('names.en')
          .limit(limit)
          .get();
      for (final doc in snapshot.docs) {
        merged[doc.id] = IngredientLookupResult.fromDoc(doc);
      }
      return merged.values.toList();
    }

    final prefixes = ingredientLookupPrefixes(query);
    final snapshots = await Future.wait([
      _db
          .collection('ingredients')
          .where('aliases', arrayContains: normalized)
          .limit(limit)
          .get(),
      for (final prefix in prefixes)
        _db
            .collection('ingredients')
            .orderBy('names.en')
            .startAt([prefix])
            .endAt(['$prefix\uf8ff'])
            .limit(limit)
            .get(),
    ]);

    for (final snapshot in snapshots) {
      for (final doc in snapshot.docs) {
        merged[doc.id] = IngredientLookupResult.fromDoc(doc);
        if (merged.length >= limit) break;
      }
      if (merged.length >= limit) break;
    }

    return merged.values.take(limit).toList();
  }
}

final RegExp _whitespaceRegex = RegExp(r'\s+');

String normalizeIngredientLookupQuery(String value) {
  return value.trim().toLowerCase().replaceAll(_whitespaceRegex, ' ');
}

List<String> ingredientLookupPrefixes(String query) {
  final trimmed = query.trim().replaceAll(_whitespaceRegex, ' ');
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
