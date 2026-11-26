import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../home/domain/services/user_feed_affinity_service.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../recipe/data/services/recipe_social_state_hydrator.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import '../../../../services/audio/sound_service.dart';
import '../../data/repositories/plate_repository.dart';
import '../../domain/entities/plate_post.dart';

const _followingRecipeChunkSize = 30;

class PlateSocialOverride {
  const PlateSocialOverride({
    this.isLiked,
    this.likesDelta = 0,
    this.commentsDelta = 0,
    this.isSaved,
    this.isReposted,
    this.repostsDelta = 0,
  });

  final bool? isLiked;
  final int likesDelta;
  final int commentsDelta;
  final bool? isSaved;
  final bool? isReposted;
  final int repostsDelta;

  PlateSocialOverride copyWith({
    bool? isLiked,
    int? likesDelta,
    int? commentsDelta,
    bool? isSaved,
    bool? isReposted,
    int? repostsDelta,
  }) {
    return PlateSocialOverride(
      isLiked: isLiked ?? this.isLiked,
      likesDelta: likesDelta ?? this.likesDelta,
      commentsDelta: commentsDelta ?? this.commentsDelta,
      isSaved: isSaved ?? this.isSaved,
      isReposted: isReposted ?? this.isReposted,
      repostsDelta: repostsDelta ?? this.repostsDelta,
    );
  }
}

class PlateSocialOverridesNotifier
    extends Notifier<Map<String, PlateSocialOverride>> {
  @override
  Map<String, PlateSocialOverride> build() => const {};

  void update(
    String plateId,
    PlateSocialOverride Function(PlateSocialOverride current) transform,
  ) {
    final current = state[plateId] ?? const PlateSocialOverride();
    state = {...state, plateId: transform(current)};
  }
}

final plateSocialOverridesProvider =
    NotifierProvider<
      PlateSocialOverridesNotifier,
      Map<String, PlateSocialOverride>
    >(PlateSocialOverridesNotifier.new);

final plateRepositoryProvider = Provider<PlateRepository>((ref) {
  return PlateRepository();
});

final recipePlatesProvider = StreamProvider.autoDispose
    .family<List<PlatePost>, String>((ref, recipeId) {
      final blockedUsers =
          ref.watch(blockedUsersProvider).asData?.value ?? const <String>{};
      return ref
          .watch(plateRepositoryProvider)
          .watchRecipePlates(recipeId)
          .map(
            (plates) => plates
                .where((plate) => !blockedUsers.contains(plate.userId))
                .toList(growable: false),
          );
    });

final plateLikedByMeProvider = StreamProvider.autoDispose.family<bool, String>((
  ref,
  plateId,
) {
  final userId = ref.watch(currentUserIdProvider);
  return ref
      .watch(plateRepositoryProvider)
      .watchPlateLikedByMe(plateId, userId);
});

final userSavedPostIdsProvider = StreamProvider.autoDispose<Set<String>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  return ref.watch(plateRepositoryProvider).watchSavedPostIds(userId);
});

final savedPostsProvider = FutureProvider.autoDispose<List<PlatePost>>((
  ref,
) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const <PlatePost>[];
  final ids = await ref.watch(userSavedPostIdsProvider.future);
  if (ids.isEmpty) return const <PlatePost>[];
  final blockedUsers =
      ref.watch(blockedUsersProvider).asData?.value ?? const <String>{};
  final posts = await ref
      .watch(plateRepositoryProvider)
      .fetchPostsByIds(ids.toList(growable: false), currentUserId: userId);
  return posts
      .where((post) => !blockedUsers.contains(post.userId))
      .toList(growable: false);
});

Future<void> togglePostSaveAction(
  WidgetRef ref,
  PlatePost post,
  bool currentlySaved,
) async {
  final user = ref.read(authStateProvider).value;
  if (user == null || post.id.trim().isEmpty) return;

  final overrides = ref.read(plateSocialOverridesProvider.notifier);
  final nextSaved = !currentlySaved;
  overrides.update(
    post.id,
    (curr) => curr.copyWith(isSaved: nextSaved),
  );

  if (nextSaved) {
    ref.read(soundServiceProvider).play(
      SleraSound.socialLikeBookmark,
      haptic: SleraHaptic.light,
    );
    await ref
        .read(userFeedAffinityServiceProvider)
        .recordPostInteraction(post, weight: 4.0);
  }

  try {
    await ref.read(plateRepositoryProvider).toggleSavePost(
          postId: post.id,
          userId: user.id,
          currentlySaved: currentlySaved,
        );
  } catch (_) {
    overrides.update(
      post.id,
      (curr) => curr.copyWith(isSaved: currentlySaved),
    );
    rethrow;
  }
}

final quotedRecipeProvider = FutureProvider.autoDispose.family<Recipe?, String>(
  (ref, recipeId) async {
    final cleanId = recipeId.contains('_var_')
        ? recipeId.split('_var_').first.trim()
        : recipeId.trim();
    if (cleanId.isEmpty) return null;

    final userId = ref.watch(currentUserIdProvider);
    final doc = await FirebaseFirestore.instance
        .collection('recipes')
        .doc(cleanId)
        .get();
    if (!doc.exists || doc.data() == null) return null;
    final data = doc.data()!;
    if (data['visibility'] == 'private' && data['authorId'] != userId) {
      return null;
    }
    return RecipeModel.fromMap(doc.id, data, currentUserId: userId);
  },
);

Future<void> togglePlateLikeAction(
  WidgetRef ref,
  PlatePost plate,
  bool currentlyLiked,
) async {
  final user = ref.read(authStateProvider).value;
  if (user == null || plate.id.trim().isEmpty) return;

  final overrides = ref.read(plateSocialOverridesProvider.notifier);
  final nextLiked = !currentlyLiked;
  final deltaStep = nextLiked ? 1 : -1;

  overrides.update(
    plate.id,
    (curr) => curr.copyWith(
      isLiked: nextLiked,
      likesDelta: math.max(-plate.likeCount, curr.likesDelta + deltaStep),
    ),
  );

  if (nextLiked) {
    ref.read(soundServiceProvider).play(
      SleraSound.socialLikeBookmark,
      haptic: SleraHaptic.light,
    );
    await ref
        .read(userFeedAffinityServiceProvider)
        .recordPostInteraction(plate, weight: 3.0);
  }

  try {
    await ref.read(plateRepositoryProvider).togglePlateLike(
          plateId: plate.id,
          userId: user.id,
          currentlyLiked: currentlyLiked,
        );
  } catch (_) {
    overrides.update(
      plate.id,
      (curr) => curr.copyWith(
        isLiked: currentlyLiked,
        likesDelta: math.max(-plate.likeCount, curr.likesDelta - deltaStep),
      ),
    );
    rethrow;
  }
}

final userPlatesProvider = StreamProvider.autoDispose
    .family<List<PlatePost>, ({String userId, bool includePrivate})>((
      ref,
      arg,
    ) {
      return ref
          .watch(plateRepositoryProvider)
          .watchUserPlates(arg.userId, includePrivate: arg.includePrivate);
    });

final publicPlatesProvider = FutureProvider.autoDispose<List<PlatePost>>((
  ref,
) async {
  final blockedUsers =
      ref.watch(blockedUsersProvider).asData?.value ?? const <String>{};
  final plates = await ref.watch(plateRepositoryProvider).fetchPublicPlates();
  return plates
      .where((plate) => !blockedUsers.contains(plate.userId))
      .toList(growable: false);
});

final followingUserIdsProvider = StreamProvider<List<String>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return Stream.value(const <String>[]);

  return FirebaseFirestore.instance
      .collection('follows')
      .where('followerId', isEqualTo: userId)
      .limit(100)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((doc) => doc.data()['followingId']?.toString() ?? '')
            .where((id) => id.isNotEmpty)
            .toSet()
            .toList(growable: false),
      );
});

final followingPlatesProvider = FutureProvider.autoDispose<List<PlatePost>>((
  ref,
) async {
  final followingIds = await ref.watch(followingUserIdsProvider.future);
  if (followingIds.isEmpty) return const <PlatePost>[];

  final blockedUsers =
      ref.watch(blockedUsersProvider).asData?.value ?? const <String>{};
  final filteredIds = followingIds
      .where((id) => !blockedUsers.contains(id))
      .toList(growable: false);
  return ref.watch(plateRepositoryProvider).fetchFollowingPlates(filteredIds);
});

final userRecipePlatesProvider = StreamProvider.autoDispose
    .family<List<PlatePost>, String>((ref, recipeId) {
      final userId = ref.watch(currentUserIdProvider);
      if (userId == null || userId.isEmpty) {
        return Stream.value(const <PlatePost>[]);
      }
      return ref
          .watch(plateRepositoryProvider)
          .watchUserRecipePlates(recipeId, userId);
    });

final followingRecipesProvider = FutureProvider.autoDispose<List<Recipe>>((
  ref,
) async {
  final followingIds = await ref.watch(followingUserIdsProvider.future);
  if (followingIds.isEmpty) return const <Recipe>[];

  final userId = ref.watch(currentUserIdProvider);
  final blockedUsers =
      ref.watch(blockedUsersProvider).asData?.value ?? const <String>{};
  final filteredIds = followingIds
      .where((id) => !blockedUsers.contains(id))
      .toList(growable: false);
  if (filteredIds.isEmpty) return const <Recipe>[];

  final db = FirebaseFirestore.instance;
  final chunks = <List<String>>[
    for (var i = 0; i < filteredIds.length; i += _followingRecipeChunkSize)
      filteredIds.skip(i).take(_followingRecipeChunkSize).toList(),
  ];

  final snapshots = await Future.wait(
    chunks.map(
      (chunk) => db
          .collection('recipes')
          .where('authorId', whereIn: chunk)
          .where('visibility', isEqualTo: 'public')
          .limit(20)
          .get(),
    ),
  );

  final merged = <String, Recipe>{};
  for (final snapshot in snapshots) {
    for (final doc in snapshot.docs) {
      merged[doc.id] = RecipeModel.fromMap(
        doc.id,
        doc.data(),
        currentUserId: userId,
      );
    }
  }

  final recipes = merged.values.toList();
  recipes.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return RecipeSocialStateHydrator.hydrateAll(
    recipes: recipes.take(30).toList(growable: false),
    userId: userId,
  );
});
