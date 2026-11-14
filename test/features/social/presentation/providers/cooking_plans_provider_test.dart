// ignore_for_file: subtype_of_sealed_class

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/social/presentation/providers/cooking_plans_provider.dart';

class _FakeDocumentSnapshot extends Fake
    implements DocumentSnapshot<Map<String, dynamic>> {
  _FakeDocumentSnapshot({required this.id, required Map<String, dynamic>? data})
    : _data = data;

  @override
  final String id;

  final Map<String, dynamic>? _data;

  @override
  bool get exists => _data != null;

  @override
  Map<String, dynamic>? data() => _data;
}

class _FakeDocumentReference extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _FakeDocumentReference(this._onGet, {this.onCollection, this.onSnapshots});

  final Future<DocumentSnapshot<Map<String, dynamic>>> Function() _onGet;
  final CollectionReference<Map<String, dynamic>> Function(String)?
  onCollection;
  final Stream<DocumentSnapshot<Map<String, dynamic>>> Function()? onSnapshots;

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([GetOptions? options]) =>
      _onGet();

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) =>
      onCollection!(collectionPath);

  @override
  Stream<DocumentSnapshot<Map<String, dynamic>>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) => onSnapshots!();
}

class _FakeCollectionReference extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _FakeCollectionReference(this._collectionPath, this._firestore);

  final String _collectionPath;
  final _FakeFirestore _firestore;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) {
    final docId = path ?? '';
    final fullPath = '$_collectionPath/$docId';
    return _FakeDocumentReference(
      () => _firestore._getDocument(_collectionPath, docId),
      onCollection: (subCollection) =>
          _FakeCollectionReference('$fullPath/$subCollection', _firestore),
      onSnapshots: () => _firestore._snapshotStream(fullPath, docId),
    );
  }
}

class _FakeFirestore extends Fake implements FirebaseFirestore {
  final Map<String, Map<String, dynamic>> documents = {};
  final Map<String, FirebaseException> errors = {};
  final Set<String> snapshotPathsRequested = {};
  int getCount = 0;

  void setError(String path, FirebaseException error) {
    errors[path] = error;
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> _snapshotStream(
    String path,
    String docId,
  ) {
    snapshotPathsRequested.add(path);
    return Stream.value(
      _FakeDocumentSnapshot(id: docId, data: documents[path]),
    );
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> _getDocument(
    String collection,
    String docId,
  ) async {
    getCount++;
    final path = '$collection/$docId';
    final error = errors[path];
    if (error != null) {
      throw error;
    }
    return _FakeDocumentSnapshot(id: docId, data: documents[path]);
  }

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    return _FakeCollectionReference(collectionPath, this);
  }
}

void main() {
  late _FakeFirestore firestore;

  setUp(() {
    firestore = _FakeFirestore();
  });

  group('safeFetchHydratedRecipe', () {
    test('returns null immediately when recipeId is empty', () async {
      final result = await safeFetchHydratedRecipe(
        firestore,
        recipeId: '',
        userId: 'user-1',
      );

      expect(result, isNull);
      expect(firestore.getCount, 0);
    });

    test('returns null without throwing on permission-denied', () async {
      firestore.setError(
        'recipes/restricted-1',
        FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'Missing or insufficient permissions.',
        ),
      );

      final result = await safeFetchHydratedRecipe(
        firestore,
        recipeId: 'restricted-1',
        userId: 'user-1',
      );

      expect(result, isNull);
      expect(firestore.getCount, 1);
    });

    test('returns null without throwing on not-found', () async {
      firestore.setError(
        'recipes/deleted-1',
        FirebaseException(
          plugin: 'cloud_firestore',
          code: 'not-found',
          message: 'Requested entity was not found.',
        ),
      );

      final result = await safeFetchHydratedRecipe(
        firestore,
        recipeId: 'deleted-1',
        userId: 'user-1',
      );

      expect(result, isNull);
      expect(firestore.getCount, 1);
    });

    test('returns null when recipe document does not exist', () async {
      final result = await safeFetchHydratedRecipe(
        firestore,
        recipeId: 'missing-doc',
        userId: 'user-1',
      );

      expect(result, isNull);
      expect(firestore.getCount, 1);
    });

    test(
      'suppresses repeated Firestore reads when inaccessible recipe is cached',
      () async {
        var now = DateTime(2026, 11, 14, 20, 0);
        final cache = InaccessibleRecipeCache(
          ttl: const Duration(minutes: 10),
          now: () => now,
        );
        firestore.setError(
          'recipes/restricted-1',
          FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
            message: 'Missing or insufficient permissions.',
          ),
        );

        final first = await safeFetchHydratedRecipe(
          firestore,
          recipeId: 'restricted-1',
          userId: 'user-1',
          inaccessibleCache: cache,
        );
        final second = await safeFetchHydratedRecipe(
          firestore,
          recipeId: 'restricted-1',
          userId: 'user-1',
          inaccessibleCache: cache,
        );

        expect(first, isNull);
        expect(second, isNull);
        expect(firestore.getCount, 1);

        // Cache is scoped per userId.
        await safeFetchHydratedRecipe(
          firestore,
          recipeId: 'restricted-1',
          userId: 'user-2',
          inaccessibleCache: cache,
        );
        expect(firestore.getCount, 2);

        // TTL expiry allows a fresh retry later.
        now = now.add(const Duration(minutes: 11));
        await safeFetchHydratedRecipe(
          firestore,
          recipeId: 'restricted-1',
          userId: 'user-1',
          inaccessibleCache: cache,
        );
        expect(firestore.getCount, 3);
      },
    );

    test(
      'caches missing documents and supports clearing cached entries',
      () async {
        final cache = InaccessibleRecipeCache();

        await safeFetchHydratedRecipe(
          firestore,
          recipeId: 'missing-1',
          userId: 'user-1',
          inaccessibleCache: cache,
        );
        await safeFetchHydratedRecipe(
          firestore,
          recipeId: 'missing-1',
          userId: 'user-1',
          inaccessibleCache: cache,
        );
        expect(firestore.getCount, 1);

        cache.clear('user-1', 'missing-1');
        await safeFetchHydratedRecipe(
          firestore,
          recipeId: 'missing-1',
          userId: 'user-1',
          inaccessibleCache: cache,
        );
        expect(firestore.getCount, 2);
      },
    );
  });

  group('watchRecipeSavedStatus', () {
    test(
      'returns false immediately when userId or recipeId is empty',
      () async {
        expect(
          await watchRecipeSavedStatus(
            firestore,
            userId: '',
            recipeId: 'recipe-1',
          ).first,
          isFalse,
        );
        expect(
          await watchRecipeSavedStatus(
            firestore,
            userId: 'user-1',
            recipeId: '',
          ).first,
          isFalse,
        );
        expect(firestore.snapshotPathsRequested, isEmpty);
      },
    );

    test(
      'normalizes variation IDs to parent and streams saved existence without fetching recipes',
      () async {
        firestore.documents['users/user-1/saved_recipes/parent-1'] = {
          'recipeId': 'parent-1',
        };

        final savedVariation = await watchRecipeSavedStatus(
          firestore,
          userId: 'user-1',
          recipeId: 'parent-1_var_halal',
        ).first;
        final unsavedRecipe = await watchRecipeSavedStatus(
          firestore,
          userId: 'user-1',
          recipeId: 'other-recipe',
        ).first;

        expect(savedVariation, isTrue);
        expect(unsavedRecipe, isFalse);
        expect(firestore.getCount, 0);
        expect(
          firestore.snapshotPathsRequested,
          containsAll(<String>[
            'users/user-1/saved_recipes/parent-1',
            'users/user-1/saved_recipes/other-recipe',
          ]),
        );
      },
    );
  });
}
