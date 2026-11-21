// ignore_for_file: subtype_of_sealed_class

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/recipe/data/services/recipe_social_state_hydrator.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';

class _FakeQueryDocumentSnapshot extends Fake
    implements QueryDocumentSnapshot<Map<String, dynamic>> {
  _FakeQueryDocumentSnapshot(this.id);

  @override
  final String id;

  @override
  bool get exists => true;

  @override
  Map<String, dynamic> data() => const {};
}

class _FakeDocumentSnapshot extends Fake
    implements DocumentSnapshot<Map<String, dynamic>> {
  _FakeDocumentSnapshot({required this.id, required this.exists});

  @override
  final String id;

  @override
  final bool exists;

  @override
  Map<String, dynamic>? data() => exists ? const {} : null;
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

class _FakeDocumentReference extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _FakeDocumentReference(this._path, this._firestore);

  final String _path;
  final _FakeFirestore _firestore;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) =>
      _FakeCollectionReference('$_path/$collectionPath', _firestore);

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([GetOptions? options]) {
    _firestore.docGetCount++;
    final exists = _firestore.existingDocs.contains(_path);
    final id = _path.split('/').last;
    return Future.value(_FakeDocumentSnapshot(id: id, exists: exists));
  }
}

class _FakeCollectionReference extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _FakeCollectionReference(this._path, this._firestore);

  final String _path;
  final _FakeFirestore _firestore;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) =>
      _FakeDocumentReference('$_path/${path ?? ''}', _firestore);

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
      final docs = ids
          .where((id) => _firestore.existingDocs.contains('$_path/$id'))
          .map(_FakeQueryDocumentSnapshot.new)
          .toList(growable: false);
      return _FakeQuerySnapshot(docs);
    });
  }
}

class _FakeFirestore extends Fake implements FirebaseFirestore {
  final Set<String> existingDocs = {};
  int docGetCount = 0;
  int whereInQueryCount = 0;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) =>
      _FakeCollectionReference(collectionPath, this);
}

void main() {
  group('RecipeSocialStateHydrator', () {
    setUp(() {
      RecipeSocialStateHydrator.clearCache();
      RecipeSocialStateHydrator.setClockForTesting(null);
    });

    tearDown(() {
      RecipeSocialStateHydrator.clearCache();
      RecipeSocialStateHydrator.setClockForTesting(null);
    });

    test('parentRecipeId strips generated variation suffixes', () {
      expect(RecipeSocialStateHydrator.parentRecipeId('abc_var_halal'), 'abc');
      expect(RecipeSocialStateHydrator.parentRecipeId('abc'), 'abc');
    });

    test('hydrateAll short-circuits without a signed-in user', () async {
      final recipes = [_recipe('a'), _recipe('b_var_budget')];

      final hydrated = await RecipeSocialStateHydrator.hydrateAll(
        recipes: recipes,
        userId: null,
      );

      expect(hydrated, recipes);
      expect(hydrated.every((recipe) => !recipe.isLikedByMe), isTrue);
    });

    test('caches social state within TTL and invalidates cleanly', () async {
      var now = DateTime.utc(2026, 5, 1, 12);
      RecipeSocialStateHydrator.setClockForTesting(() => now);

      final db = _FakeFirestore()
        ..existingDocs.addAll([
          'recipes/r1/likes/u1',
          'users/u1/saved_recipes/r1',
          'users/u1/cooking_plans/r2',
        ]);

      final recipes = [_recipe('r1'), _recipe('r2')];

      final first = await RecipeSocialStateHydrator.hydrateAll(
        recipes: recipes,
        userId: 'u1',
        firestore: db,
      );
      expect(first[0].isLikedByMe, isTrue);
      expect(first[0].isSavedByMe, isTrue);
      expect(first[0].isPlanned, isFalse);
      expect(first[1].isLikedByMe, isFalse);
      expect(first[1].isSavedByMe, isFalse);
      expect(first[1].isPlanned, isTrue);
      expect(db.docGetCount, 2);
      expect(db.whereInQueryCount, 2);

      // Second call within 45s TTL hits memory cache with zero Firestore reads.
      now = now.add(const Duration(seconds: 20));
      final cached = await RecipeSocialStateHydrator.hydrateAll(
        recipes: recipes,
        userId: 'u1',
        firestore: db,
      );
      expect(db.docGetCount, 2);
      expect(db.whereInQueryCount, 2);
      expect(cached[0].isLikedByMe, isTrue);

      // Optimistic invalidation updates cache without Firestore traffic.
      RecipeSocialStateHydrator.invalidateRecipeState(
        userId: 'u1',
        recipeId: 'r1',
        isLiked: false,
      );
      final updated = await RecipeSocialStateHydrator.hydrateAll(
        recipes: recipes,
        userId: 'u1',
        firestore: db,
      );
      expect(updated[0].isLikedByMe, isFalse);
      expect(db.docGetCount, 2);

      // Advancing +30s expires saved/planned (fetched at t=0s) and r2 like (t=0s),
      // while r1's optimistically updated like entry (t=20s) stays cached.
      now = now.add(const Duration(seconds: 30));
      await RecipeSocialStateHydrator.hydrateAll(
        recipes: recipes,
        userId: 'u1',
        firestore: db,
      );
      expect(db.docGetCount, 3);
      expect(db.whereInQueryCount, 4);

      // Advancing past 45s from the invalidation timestamp (t=70s) expires r1 only
      // because r2 was refreshed at t=50s (whereIn saved/planned were also refreshed at t=50s).
      now = now.add(const Duration(seconds: 20));
      await RecipeSocialStateHydrator.hydrateAll(
        recipes: recipes,
        userId: 'u1',
        firestore: db,
      );
      expect(db.docGetCount, 4);
      expect(db.whereInQueryCount, 4);
    });
  });
}

Recipe _recipe(String id) {
  return Recipe(
    id: id,
    title: 'Recipe $id',
    description: '',
    ingredients: const [],
    steps: const [],
    authorId: 'author-1',
    createdAt: DateTime.utc(2026),
    servings: 1,
    sourceType: 'manual',
    originalLanguage: 'en',
  );
}
