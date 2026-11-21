// ignore_for_file: subtype_of_sealed_class

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/shopping/presentation/providers/shopping_price_estimate_provider.dart';

class _FakeQueryDocumentSnapshot extends Fake
    implements QueryDocumentSnapshot<Map<String, dynamic>> {
  _FakeQueryDocumentSnapshot(this.id, this._data);

  @override
  final String id;
  final Map<String, dynamic> _data;

  @override
  bool get exists => true;

  @override
  Map<String, dynamic> data() => _data;
}

class _FakeQuerySnapshot extends Fake
    implements QuerySnapshot<Map<String, dynamic>> {
  _FakeQuerySnapshot(this.docs);

  @override
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs;
}

class _FakeQuery extends Fake implements Query<Map<String, dynamic>> {
  _FakeQuery(this._onGet);

  final Future<QuerySnapshot<Map<String, dynamic>>> Function() _onGet;

  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get([GetOptions? options]) =>
      _onGet();
}

class _FakeCollectionReference extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _FakeCollectionReference(this._path, this._firestore);

  final String _path;
  final _FakeFirestore _firestore;

  @override
  Query<Map<String, dynamic>> where(
    Object field, {
    Object? isEqualTo,
    Object? isNotEqualTo,
    Object? isLessThan,
    Object? isLessThanOrEqualTo,
    Object? isGreaterThan,
    Object? isGreaterThanOrEqualTo,
    Object? arrayContains,
    Iterable<Object?>? arrayContainsAny,
    Iterable<Object?>? whereIn,
    Iterable<Object?>? whereNotIn,
    bool? isNull,
  }) {
    final ids = (whereIn ?? const <Object?>[])
        .whereType<String>()
        .toList(growable: false);
    return _FakeQuery(() async {
      _firestore.whereInQueryCount++;
      _firestore.queriedIds.addAll(ids);
      final docs = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
      for (final id in ids) {
        final data = _firestore.docs['$_path/$id'];
        if (data != null) {
          docs.add(_FakeQueryDocumentSnapshot(id, data));
        }
      }
      return _FakeQuerySnapshot(docs);
    });
  }
}

class _FakeFirestore extends Fake implements FirebaseFirestore {
  final Map<String, Map<String, dynamic>> docs = {};
  final List<String> queriedIds = [];
  int whereInQueryCount = 0;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) =>
      _FakeCollectionReference(collectionPath, this);
}

void main() {
  group('Shopping regional index TTL cache', () {
    late _FakeFirestore firestore;
    late DateTime now;

    setUp(() {
      clearRegionalIndexCache();
      now = DateTime(2026, 6, 1, 12);
      setRegionalIndexCacheClockForTesting(() => now);
      firestore = _FakeFirestore()
        ..docs['ingredient_price_index/garlic__id'] = {
          'ingredientId': 'garlic',
          'region': 'ID',
          'averagePrice': 45000,
          'minPrice': 40000,
          'maxPrice': 50000,
          'unit': 'kg',
          'currency': 'IDR',
        };
    });

    tearDown(() {
      clearRegionalIndexCache();
      setRegionalIndexCacheClockForTesting(null);
    });

    test('caches both hits and misses within the 3-minute TTL', () async {
      final first = await fetchRegionalIndexesForTesting(
        ['garlic__id', 'missing__id', 'garlic__id'],
        firestore: firestore,
      );
      expect(first.keys, ['garlic__id']);
      expect(first['garlic__id']?.averagePrice, 45000);
      expect(firestore.whereInQueryCount, 1);

      final second = await fetchRegionalIndexesForTesting(
        ['garlic__id', 'missing__id'],
        firestore: firestore,
      );
      expect(second.keys, ['garlic__id']);
      expect(firestore.whereInQueryCount, 1);
    });

    test('expires cached entries after 3 minutes and honors clear cache', () async {
      await fetchRegionalIndexesForTesting(['garlic__id'], firestore: firestore);
      expect(firestore.whereInQueryCount, 1);

      now = now.add(const Duration(minutes: 2, seconds: 59));
      await fetchRegionalIndexesForTesting(['garlic__id'], firestore: firestore);
      expect(firestore.whereInQueryCount, 1);

      now = now.add(const Duration(seconds: 1));
      await fetchRegionalIndexesForTesting(['garlic__id'], firestore: firestore);
      expect(firestore.whereInQueryCount, 2);

      clearRegionalIndexCache();
      await fetchRegionalIndexesForTesting(['garlic__id'], firestore: firestore);
      expect(firestore.whereInQueryCount, 3);
    });
  });
}
