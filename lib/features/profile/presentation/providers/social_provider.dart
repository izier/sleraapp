import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/firestore/users_public_sync.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/user_profile.dart';

const _firestoreWhereInLimit = 30;

/// Searchable public profiles (`users_public`). Private data stays in `users`.
final userProfilesProvider = FutureProvider<List<UserProfile>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];

  final snapshot = await FirebaseFirestore.instance
      .collection(UsersPublicSync.collection)
      .limit(80)
      .get();
  return snapshot.docs
      .map((doc) => UserProfile.fromMap(doc.id, doc.data()))
      .toList();
});

final userProfileProvider = FutureProvider.family<UserProfile?, String>((
  ref,
  userId,
) async {
  final cleanId = userId.trim();
  if (cleanId.isEmpty) return null;
  final profiles = await ref
      .read(socialServiceProvider)
      .fetchUserProfilesByIds([cleanId]);
  return profiles[cleanId];
});

String followDocId({required String followerId, required String followingId}) {
  return '${followerId}_$followingId';
}

typedef _CachedUserProfile = ({UserProfile profile, DateTime fetchedAt});

class SocialService {
  const SocialService();

  static const Duration _profileCacheTtl = Duration(minutes: 2);
  static const int _maxProfileCacheEntries = 200;
  static final Map<String, _CachedUserProfile> _profileCache = {};
  static DateTime Function() _clock = DateTime.now;

  /// Clears cached public user profiles (used on sign-out and in tests).
  @visibleForTesting
  static void clearProfileCache([String? userId]) {
    if (userId != null) {
      _profileCache.remove(userId);
    } else {
      _profileCache.clear();
    }
  }

  /// Overrides the wall clock for profile cache TTL unit tests.
  @visibleForTesting
  static void setClockForTesting(DateTime Function()? clock) {
    _clock = clock ?? DateTime.now;
  }

  static void _putCachedProfile(UserProfile profile, DateTime now) {
    if (_profileCache.length >= _maxProfileCacheEntries &&
        !_profileCache.containsKey(profile.id)) {
      _profileCache.removeWhere(
        (_, entry) => now.difference(entry.fetchedAt) >= _profileCacheTtl,
      );
      if (_profileCache.length >= _maxProfileCacheEntries &&
          _profileCache.isNotEmpty) {
        _profileCache.remove(_profileCache.keys.first);
      }
    }
    _profileCache[profile.id] = (profile: profile, fetchedAt: now);
  }

  Future<Map<String, UserProfile>> fetchUserProfilesByIds(
    Iterable<String> ids, {
    FirebaseFirestore? firestore,
    bool bypassCache = false,
  }) async {
    final uniqueIds = ids
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    if (uniqueIds.isEmpty) return const {};

    final now = _clock();
    final profiles = <String, UserProfile>{};
    final misses = <String>[];

    for (final id in uniqueIds) {
      final cached = bypassCache ? null : _profileCache[id];
      if (cached != null && now.difference(cached.fetchedAt) < _profileCacheTtl) {
        profiles[id] = cached.profile;
      } else {
        misses.add(id);
      }
    }

    if (misses.isEmpty) return profiles;

    final db = firestore ?? FirebaseFirestore.instance;
    final chunks = <List<String>>[
      for (var i = 0; i < misses.length; i += _firestoreWhereInLimit)
        misses.skip(i).take(_firestoreWhereInLimit).toList(),
    ];
    final snapshots = await Future.wait(
      chunks.map(
        (chunk) => db
            .collection(UsersPublicSync.collection)
            .where(FieldPath.documentId, whereIn: chunk)
            .get(),
      ),
    );
    final fetchedAt = _clock();
    for (final snapshot in snapshots) {
      for (final doc in snapshot.docs) {
        final profile = UserProfile.fromMap(doc.id, doc.data());
        profiles[doc.id] = profile;
        _putCachedProfile(profile, fetchedAt);
      }
    }

    return profiles;
  }

  Stream<bool> isFollowing({
    required String followerId,
    required String followingId,
  }) {
    return FirebaseFirestore.instance
        .collection('follows')
        .doc(followDocId(followerId: followerId, followingId: followingId))
        .snapshots()
        .map((doc) => doc.exists);
  }

  Future<void> toggleFollow({
    required String followerId,
    required String followingId,
    required bool currentlyFollowing,
  }) async {
    final doc = FirebaseFirestore.instance
        .collection('follows')
        .doc(followDocId(followerId: followerId, followingId: followingId));

    if (currentlyFollowing) {
      await doc.delete();
      return;
    }

    await doc.set({
      'followerId': followerId,
      'followingId': followingId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<List<UserProfile>> getFollowers(String userId) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('follows')
        .where('followingId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .get();

    if (snapshot.docs.isEmpty) return [];

    final userIds = snapshot.docs
        .map((doc) => doc.get('followerId') as String)
        .toList();

    final profilesById = await fetchUserProfilesByIds(userIds);
    return userIds
        .map((id) => profilesById[id])
        .whereType<UserProfile>()
        .toList();
  }

  Future<List<UserProfile>> getFollowing(String userId) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('follows')
        .where('followerId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .get();

    if (snapshot.docs.isEmpty) return [];

    final userIds = snapshot.docs
        .map((doc) => doc.get('followingId') as String)
        .toList();

    final profilesById = await fetchUserProfilesByIds(userIds);
    return userIds
        .map((id) => profilesById[id])
        .whereType<UserProfile>()
        .toList();
  }
}

final socialServiceProvider = Provider((ref) => const SocialService());

final isFollowingProvider =
    StreamProvider.autoDispose.family<
      bool,
      ({String followerId, String followingId})
    >((ref, arg) {
      return ref
          .watch(socialServiceProvider)
          .isFollowing(
            followerId: arg.followerId,
            followingId: arg.followingId,
          );
    });

final followersCountProvider = StreamProvider.autoDispose.family<int, String>((
  ref,
  userId,
) {
  return FirebaseFirestore.instance
      .collection('follows')
      .where('followingId', isEqualTo: userId)
      .snapshots()
      .map((s) => s.docs.length);
});

final followingCountProvider = StreamProvider.autoDispose.family<int, String>((
  ref,
  userId,
) {
  return FirebaseFirestore.instance
      .collection('follows')
      .where('followerId', isEqualTo: userId)
      .snapshots()
      .map((s) => s.docs.length);
});

final userStatsProvider =
    Provider.autoDispose.family<
      AsyncValue<({int followers, int following})>,
      String
    >((ref, userId) {
      final followers = ref.watch(followersCountProvider(userId));
      final following = ref.watch(followingCountProvider(userId));

      return followers.when(
        data: (f) => following.when(
          data: (i) => AsyncData((followers: f, following: i)),
          loading: () => const AsyncLoading(),
          error: (e, s) => AsyncError(e, s),
        ),
        loading: () => const AsyncLoading(),
        error: (e, s) => AsyncError(e, s),
      );
    });

final followersProvider =
    StreamProvider.autoDispose.family<List<UserProfile>, String>((ref, userId) {
      final socialService = ref.watch(socialServiceProvider);
      return FirebaseFirestore.instance
          .collection('follows')
          .where('followingId', isEqualTo: userId)
          .limit(100)
          .snapshots()
          .asyncMap((snapshot) async {
            if (snapshot.docs.isEmpty) return [];

            final userIds = snapshot.docs
                .map((doc) => doc.get('followerId') as String)
                .toList();

            final profilesById = await socialService.fetchUserProfilesByIds(
              userIds,
            );
            return userIds
                .map((id) => profilesById[id])
                .whereType<UserProfile>()
                .toList();
          });
    });

final followingProvider =
    StreamProvider.autoDispose.family<List<UserProfile>, String>((ref, userId) {
  final socialService = ref.watch(socialServiceProvider);
  return FirebaseFirestore.instance
      .collection('follows')
      .where('followerId', isEqualTo: userId)
      .limit(100)
      .snapshots()
      .asyncMap((snapshot) async {
        if (snapshot.docs.isEmpty) return [];

        final userIds = snapshot.docs
            .map((doc) => doc.get('followingId') as String)
            .toList();

        final profilesById = await socialService.fetchUserProfilesByIds(
          userIds,
        );
        return userIds
            .map((id) => profilesById[id])
            .whereType<UserProfile>()
            .toList();
      });
});
