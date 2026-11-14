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
  _FakeDocumentReference(this._onGet);

  final Future<DocumentSnapshot<Map<String, dynamic>>> Function() _onGet;

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([GetOptions? options]) =>
      _onGet();
}

class _FakeCollectionReference extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _FakeCollectionReference(this._collectionPath, this._firestore);

  final String _collectionPath;
  final _FakeFirestore _firestore;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) {
    final docId = path ?? '';
    return _FakeDocumentReference(
      () => _firestore._getDocument(_collectionPath, docId),
    );
  }
}

class _FakeFirestore extends Fake implements FirebaseFirestore {
  final Map<String, Map<String, dynamic>> documents = {};
  final Map<String, FirebaseException> errors = {};
  int getCount = 0;

  void setError(String path, FirebaseException error) {
    errors[path] = error;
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
  });
}

