import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/data/models/recipe_model.dart';

/// Current search query - using StateProvider (Legacy)
final searchQueryProvider = StateProvider<String>((ref) => '');

/// Debounced search query using the modern Notifier pattern.
/// This avoids the 'ref.state' error and correctly handles the debounce timer.
final debouncedQueryProvider = NotifierProvider<DebouncedQuery, String>(
  DebouncedQuery.new,
);

class DebouncedQuery extends Notifier<String> {
  Timer? _timer;

  @override
  String build() {
    // Listen to changes in the search query and update local state after 500ms
    ref.listen(searchQueryProvider, (previous, next) {
      _timer?.cancel();
      _timer = Timer(const Duration(milliseconds: 500), () {
        state = next; // 'state' is a native property of Notifier
      });
    });

    // Ensure the timer is cancelled if the provider is disposed
    ref.onDispose(() => _timer?.cancel());

    // Initial value
    return ref.read(searchQueryProvider);
  }
}

/// All profiles provider (filtered locally from the cache)
final filteredUsersProvider = Provider<AsyncValue<List<UserProfile>>>((ref) {
  final query = ref.watch(debouncedQueryProvider).toLowerCase().trim();
  final profilesAsync = ref.watch(userProfilesProvider);

  return profilesAsync.whenData((profiles) {
    if (query.isEmpty) return [];
    return profiles.where((profile) {
      final haystack = '${profile.username} ${profile.displayName}'
          .toLowerCase();
      return haystack.contains(query);
    }).toList();
  });
});

/// Recipe search results provider
final recipeSearchProvider = FutureProvider<List<Recipe>>((ref) async {
  final query = ref.watch(debouncedQueryProvider).toLowerCase().trim();
  if (query.isEmpty) return [];

  // In a real production app, you'd use a dedicated search service.
  // For this demonstration, we query Firestore.
  final snapshot = await FirebaseFirestore.instance
      .collection('recipes')
      .orderBy('createdAt', descending: true)
      .limit(100)
      .get();

  final allRecipes = snapshot.docs
      .map((doc) => RecipeModel.fromMap(doc.id, doc.data()))
      .toList();

  return allRecipes.where((recipe) {
    final haystack =
        '${recipe.title} ${recipe.description} '
                '${recipe.ingredients.map((e) => e.displayName).join(' ')}'
            .toLowerCase();
    return haystack.contains(query);
  }).toList();
});
