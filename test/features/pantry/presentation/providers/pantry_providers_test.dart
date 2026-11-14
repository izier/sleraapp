// ignore_for_file: subtype_of_sealed_class

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_providers.dart';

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

  void setDoc(String path, Map<String, dynamic> data) {
    documents[path] = data;
  }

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
    clearPantryHouseholdIdCache();
  });

  group('verifyAccessibleHouseholdId', () {
    test('returns private fallback when candidate is null, empty, or blank', () async {
      expect(
        await verifyAccessibleHouseholdId(
          firestore,
          userId: 'user-1',
          candidateHouseholdId: null,
        ),
        'private_user-1',
      );
      expect(
        await verifyAccessibleHouseholdId(
          firestore,
          userId: 'user-1',
          candidateHouseholdId: '   ',
        ),
        'private_user-1',
      );
      expect(firestore.getCount, 0);
    });

    test('enforces own private prefix when candidate is another private household', () async {
      expect(
        await verifyAccessibleHouseholdId(
          firestore,
          userId: 'user-1',
          candidateHouseholdId: 'private_user-1',
        ),
        'private_user-1',
      );
      expect(
        await verifyAccessibleHouseholdId(
          firestore,
          userId: 'user-1',
          candidateHouseholdId: 'private_other-user',
        ),
        'private_user-1',
      );
      expect(firestore.getCount, 0);
    });

    test('accepts shared household when document exists and user is in memberIds', () async {
      firestore.setDoc('households/hh-shared', {
        'memberIds': ['user-2', 'user-1'],
      });

      final resolved = await verifyAccessibleHouseholdId(
        firestore,
        userId: 'user-1',
        candidateHouseholdId: 'hh-shared',
      );

      expect(resolved, 'hh-shared');
      expect(firestore.getCount, 1);
    });

    test('falls back to private household when shared household is missing or user is not a member', () async {
      expect(
        await verifyAccessibleHouseholdId(
          firestore,
          userId: 'user-1',
          candidateHouseholdId: 'hh-missing',
        ),
        'private_user-1',
      );

      firestore.setDoc('households/hh-other', {
        'memberIds': ['user-2'],
      });
      expect(
        await verifyAccessibleHouseholdId(
          firestore,
          userId: 'user-1',
          candidateHouseholdId: 'hh-other',
        ),
        'private_user-1',
      );
    });

    test('falls back to private household when household lookup throws FirebaseException', () async {
      firestore.setError(
        'households/hh-denied',
        FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'Missing or insufficient permissions.',
        ),
      );

      final resolved = await verifyAccessibleHouseholdId(
        firestore,
        userId: 'user-1',
        candidateHouseholdId: 'hh-denied',
      );

      expect(resolved, 'private_user-1');
    });
  });

  group('resolvePantryHouseholdId & clearPantryHouseholdIdCache', () {
    test('caches verified household ID and clears it on clearPantryHouseholdIdCache', () async {
      firestore.setDoc('households/hh-1', {
        'memberIds': ['user-1'],
      });
      firestore.setDoc('users/user-1', {'currentHouseholdId': 'hh-2'});
      firestore.setDoc('households/hh-2', {
        'memberIds': ['user-1'],
      });

      const withCandidate = AppUser(
        id: 'user-1',
        email: 'u1@example.com',
        currentHouseholdId: 'hh-1',
      );
      const withoutCandidate = AppUser(
        id: 'user-1',
        email: 'u1@example.com',
      );

      expect(
        await resolvePantryHouseholdId(withCandidate, firestore: firestore),
        'hh-1',
      );
      expect(firestore.getCount, 1);

      // Uses cached hh-1 when user.currentHouseholdId is omitted.
      expect(
        await resolvePantryHouseholdId(withoutCandidate, firestore: firestore),
        'hh-1',
      );
      expect(firestore.getCount, 1);

      // Clearing cache forces fresh read from users/{id} and household verification.
      clearPantryHouseholdIdCache('user-1');
      expect(
        await resolvePantryHouseholdId(withoutCandidate, firestore: firestore),
        'hh-2',
      );
      expect(firestore.getCount, 3);
    });

    test('falls back to private household if reading user profile fails', () async {
      firestore.setError(
        'users/user-1',
        FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'Missing or insufficient permissions.',
        ),
      );

      const user = AppUser(id: 'user-1', email: 'u1@example.com');
      expect(
        await resolvePantryHouseholdId(user, firestore: firestore),
        'private_user-1',
      );
    });
  });
}

