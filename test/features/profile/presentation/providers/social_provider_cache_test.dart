// ignore_for_file: subtype_of_sealed_class

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/core/firestore/users_public_sync.dart';
import 'package:slera/features/profile/presentation/providers/social_provider.dart';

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
  group('SocialService profile TTL cache', () {
    late _FakeFirestore firestore;
    late DateTime now;
    late SocialService service;

    setUp(() {
      SocialService.clearProfileCache();
      now = DateTime(2026, 6, 1, 12);
      SocialService.setClockForTesting(() => now);
      firestore = _FakeFirestore()
        ..docs['${UsersPublicSync.collection}/u1'] = {
          'username': 'chef_one',
          'displayName': 'Chef One',
        }
        ..docs['${UsersPublicSync.collection}/u2'] = {
          'username': 'chef_two',
          'displayName': 'Chef Two',
        }
        ..docs['${UsersPublicSync.collection}/u3'] = {
          'username': 'chef_three',
          'displayName': 'Chef Three',
        };
      service = const SocialService();
    });

    tearDown(() {
      SocialService.clearProfileCache();
      SocialService.setClockForTesting(null);
    });

    test('serves repeated lookups from TTL cache and only queries misses', () async {
      final first = await service.fetchUserProfilesByIds(
        ['u1', 'u2', 'u1'],
        firestore: firestore,
      );
      expect(first.keys, unorderedEquals(['u1', 'u2']));
      expect(first['u1']?.displayName, 'Chef One');
      expect(firestore.whereInQueryCount, 1);

      final second = await service.fetchUserProfilesByIds(
        ['u2', 'u1'],
        firestore: firestore,
      );
      expect(second.keys, unorderedEquals(['u1', 'u2']));
      expect(firestore.whereInQueryCount, 1);

      final partial = await service.fetchUserProfilesByIds(
        ['u1', 'u3'],
        firestore: firestore,
      );
      expect(partial['u3']?.username, 'chef_three');
      expect(firestore.whereInQueryCount, 2);
      expect(firestore.queriedIds, ['u1', 'u2', 'u3']);
    });

    test('expires entries after 2 minutes and honors clearProfileCache', () async {
      await service.fetchUserProfilesByIds(['u1', 'u2'], firestore: firestore);
      expect(firestore.whereInQueryCount, 1);

      now = now.add(const Duration(minutes: 1, seconds: 59));
      await service.fetchUserProfilesByIds(['u1', 'u2'], firestore: firestore);
      expect(firestore.whereInQueryCount, 1);

      SocialService.clearProfileCache('u1');
      await service.fetchUserProfilesByIds(['u1', 'u2'], firestore: firestore);
      expect(firestore.whereInQueryCount, 2);
      expect(firestore.queriedIds.last, 'u1');

      now = now.add(const Duration(minutes: 2));
      await service.fetchUserProfilesByIds(['u1', 'u2'], firestore: firestore);
      expect(firestore.whereInQueryCount, 3);
    });

    test('bypassCache forces a fresh Firestore query', () async {
      await service.fetchUserProfilesByIds(['u1'], firestore: firestore);
      expect(firestore.whereInQueryCount, 1);

      firestore.docs['${UsersPublicSync.collection}/u1'] = {
        'username': 'chef_one',
        'displayName': 'Chef Updated',
      };
      final refreshed = await service.fetchUserProfilesByIds(
        ['u1'],
        firestore: firestore,
        bypassCache: true,
      );
      expect(refreshed['u1']?.displayName, 'Chef Updated');
      expect(firestore.whereInQueryCount, 2);
    });
  });
}
