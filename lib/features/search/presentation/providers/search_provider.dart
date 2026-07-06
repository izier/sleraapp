import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../recipe/data/services/public_recipe_discovery_helpers.dart';
import '../../../recipe/data/services/recipe_social_state_hydrator.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../../shared/utils/allergen_dictionary.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';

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
  final blockedUsers = ref.watch(blockedUsersProvider).value ?? const {};

  return profilesAsync.whenData((profiles) {
    if (query.isEmpty) return [];
    return profiles.where((profile) {
      if (blockedUsers.contains(profile.id)) return false;
      final haystack = '${profile.username} ${profile.displayName}'
          .toLowerCase();
      return haystack.contains(query);
    }).toList();
  });
});

/// Recipe search results provider
final recipeSearchProvider = FutureProvider<List<Recipe>>((ref) async {
  final query = ref.watch(debouncedQueryProvider).toLowerCase().trim();
  final personalizationAsync = ref.watch(personalizationProvider);

  if (query.isEmpty) return [];

  final plan = publicRecipeQueryPlan(query: query);
  var recipeQuery = FirebaseFirestore.instance
      .collection('recipes')
      .where('visibility', isEqualTo: 'public')
      .orderBy('createdAt', descending: true)
      .limit(plan.pageSize);
  if (plan.usesTokenQuery) {
    recipeQuery = FirebaseFirestore.instance
        .collection('recipes')
        .where('visibility', isEqualTo: 'public')
        .where('searchTokens', arrayContainsAny: plan.tokens)
        .orderBy('createdAt', descending: true)
        .limit(plan.pageSize);
  }

  QuerySnapshot<Map<String, dynamic>> snapshot;
  try {
    snapshot = await recipeQuery.get();
  } on FirebaseException catch (error) {
    if (!shouldFallbackPublicRecipeQueryCode(error.code)) rethrow;
    snapshot = await FirebaseFirestore.instance
        .collection('recipes')
        .where('visibility', isEqualTo: 'public')
        .orderBy('createdAt', descending: true)
        .limit(plan.fallbackLimit)
        .get();
  }

  final user = ref.watch(authStateProvider).value;
  final blockedUsers = ref.watch(blockedUsersProvider).value ?? const {};
  final parsedRecipes = snapshot.docs
      .map((doc) => RecipeModel.fromMap(doc.id, doc.data()))
      .toList();
  final allRecipes = await RecipeSocialStateHydrator.hydrateAll(
    recipes: parsedRecipes,
    userId: user?.id,
  );

  final personalization =
      personalizationAsync.asData?.value ?? UserPersonalization.empty();

  // Filter and score recipes based on personalization
  final scoredRecipes = allRecipes
      .map((recipe) {
        var score = 0.0;
        var isFiltered = false;

        final title = recipe.title.toLowerCase();
        final description = recipe.description.toLowerCase();
        final ingredients = recipe.ingredients
            .map((e) => e.name.toLowerCase())
            .join(' ');
        final tags = recipe.tags.join(' ').toLowerCase();
        final haystack = '$title $description $ingredients $tags';
        final matchesQuery =
            title.contains(query) ||
            description.contains(query) ||
            ingredients.contains(query) ||
            tags.contains(query);

        if (query.isNotEmpty && !matchesQuery) {
          return (recipe: recipe, score: -1.0);
        }

        if (blockedUsers.contains(recipe.authorId)) {
          isFiltered = true;
        }

        // Check for allergens and prohibitions (Filtering)
        if (!isFiltered) {
          for (final allergy in personalization.allergies) {
            if (AllergenDictionary.matchesAllergy(allergy, haystack)) {
              isFiltered = true;
              break;
            }
          }
        }

        if (!isFiltered) {
          for (final prohibition in personalization.foodProhibitions) {
            if (AllergenDictionary.matchesProhibition(prohibition, haystack)) {
              isFiltered = true;
              break;
            }
          }
        }

        if (isFiltered) return (recipe: recipe, score: -1.0);

        // Scoring based on cuisine preferences
        for (final cuisine in personalization.cuisinePreferences) {
          if (haystack.contains(cuisine.toLowerCase())) {
            score += 10.0;
          }
        }

        // Keyword match score (basic relevance)
        if (query.isNotEmpty) {
          if (title.contains(query)) score += 5.0;
          if (tags.contains(query)) score += 3.0;
          if (description.contains(query)) score += 2.0;
          if (ingredients.contains(query)) score += 1.0;
        }

        return (recipe: recipe, score: score);
      })
      .where((r) => r.score >= 0)
      .toList();

  // Sort by score descending
  scoredRecipes.sort((a, b) => b.score.compareTo(a.score));

  return scoredRecipes.map((r) => r.recipe).toList();
});
