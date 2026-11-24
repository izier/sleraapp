import 'dart:math' as math;

import '../../../../shared/utils/allergen_dictionary.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../plates/domain/entities/plate_post.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/domain/services/recipe_pantry_matcher.dart';
import '../entities/home_feed_item.dart';
import 'user_feed_affinity_service.dart';

/// Ranks and interleaves Home's unified Recipes + Posts feed on device using
/// user personalization, dietary safety, pantry overlap, interaction affinity,
/// engagement decay, and creator/type diversity.
class HomeFeedRanker {
  const HomeFeedRanker({RecipePantryMatcher? pantryMatcher})
    : _pantryMatcher = pantryMatcher ?? const RecipePantryMatcher();

  final RecipePantryMatcher _pantryMatcher;

  List<HomeFeedItem> rankForYou({
    required List<Recipe> recipes,
    required List<PlatePost> posts,
    required UserPersonalization personalization,
    required UserFeedAffinitySnapshot affinity,
    required PantryMatchIndex pantryIndex,
    Set<String> expiringIngredientNames = const <String>{},
    Set<String> followingIds = const <String>{},
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now();
    final scoredRecipes = <_ScoredItem>[];
    final scoredPosts = <_ScoredItem>[];

    final recipeById = <String, Recipe>{
      for (final r in recipes) r.id: r,
    };

    for (final recipe in recipes) {
      final score = _scoreRecipe(
        recipe: recipe,
        personalization: personalization,
        affinity: affinity,
        pantryIndex: pantryIndex,
        expiringIngredientNames: expiringIngredientNames,
        followingIds: followingIds,
        now: clock,
      );
      if (score != null) {
        scoredRecipes.add(_ScoredItem(HomeFeedRecipe(recipe), score));
      }
    }

    for (final post in posts) {
      final attachedRecipe = post.hasAttachedRecipe
          ? recipeById[post.recipeId]
          : null;
      final score = _scorePost(
        post: post,
        attachedRecipe: attachedRecipe,
        personalization: personalization,
        affinity: affinity,
        followingIds: followingIds,
        now: clock,
      );
      if (score != null) {
        scoredPosts.add(_ScoredItem(HomeFeedPost(post), score));
      }
    }

    final combined = <_ScoredItem>[...scoredRecipes, ...scoredPosts]
      ..sort((a, b) => b.score.compareTo(a.score));

    return _applyDiversityAndInterleave(combined);
  }

  List<HomeFeedItem> buildFollowing({
    required List<Recipe> recipes,
    required List<PlatePost> posts,
  }) {
    final items = <HomeFeedItem>[
      for (final r in recipes) HomeFeedRecipe(r),
      for (final p in posts) HomeFeedPost(p),
    ];
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  double? _scoreRecipe({
    required Recipe recipe,
    required UserPersonalization personalization,
    required UserFeedAffinitySnapshot affinity,
    required PantryMatchIndex pantryIndex,
    required Set<String> expiringIngredientNames,
    required Set<String> followingIds,
    required DateTime now,
  }) {
    final haystack =
        '${recipe.title} ${recipe.description} ${recipe.tags.join(' ')} ${recipe.ingredients.map((i) => i.name).join(' ')}'
            .toLowerCase();

    var score = 0.0;

    // 1. Personalization & Dietary Safety
    if (personalization.allergies.isNotEmpty ||
        personalization.foodProhibitions.isNotEmpty) {
      final risks = AllergenDictionary.matchDietaryRisks(
        haystack: haystack,
        allergies: personalization.allergies,
        prohibitions: personalization.foodProhibitions,
      );
      if (risks.allergies.isNotEmpty || risks.prohibitions.isNotEmpty) {
        // Hard-demote conflicting recipes far below safe candidates.
        score -= 100.0;
      }
    }

    if (_missingRequiredAppliance(recipe, personalization.appliances)) {
      score -= 30.0;
    }

    score += _personalizationMatchBoost(
      haystack: haystack,
      region: recipe.originRegion,
      personalization: personalization,
    );

    // 2. User Interaction Affinity (authors + learned tags/ingredients + format)
    final authorWeight = affinity.authorScores[recipe.authorId] ?? 0.0;
    score += math.min(20.0, authorWeight * 1.5);

    var tagBoost = 0.0;
    for (final tag in recipe.tags) {
      tagBoost += (affinity.tagScores[tag.toLowerCase()] ?? 0.0) * 1.1;
    }
    for (final ing in recipe.ingredients.take(6)) {
      tagBoost += (affinity.tagScores[ing.name.toLowerCase()] ?? 0.0) * 0.8;
    }
    score += math.min(18.0, tagBoost);
    score += affinity.formatBias * 4.0;

    // 3. Pantry & Rescue Boost
    final missing = _pantryMatcher.countMissingWithIndex(recipe, pantryIndex);
    if (recipe.ingredients.isNotEmpty) {
      if (missing == 0) {
        score += 25.0;
      } else if (missing <= 2) {
        score += 10.0;
      }
    }
    if (expiringIngredientNames.isNotEmpty &&
        recipe.ingredients.any(
          (ing) => expiringIngredientNames.contains(ing.name.toLowerCase()),
        )) {
      score += 12.0;
    }

    // 4. Social Connection Lift
    if (followingIds.contains(recipe.authorId)) {
      score += 8.0;
    }

    // 5. Engagement + Time Decay
    final ageHours = math.max(0.0, now.difference(recipe.createdAt).inMinutes / 60.0);
    final ratingBonus =
        recipe.ratingCount > 0 ? recipe.ratingAverage * 2.0 : 0.0;
    final rawEngagement = 1.0 +
        (recipe.likesCount * 2.0) +
        (recipe.commentsCount * 3.0) +
        (recipe.repostsCount * 4.0) +
        (recipe.savesCount * 2.5) +
        ratingBonus;
    score += (math.log(rawEngagement) * 14.0) / math.pow(ageHours + 2.0, 0.35);

    return score;
  }

  double? _scorePost({
    required PlatePost post,
    required Recipe? attachedRecipe,
    required UserPersonalization personalization,
    required UserFeedAffinitySnapshot affinity,
    required Set<String> followingIds,
    required DateTime now,
  }) {
    final text =
        '${post.caption} ${post.tweakNote ?? ''} ${post.recipeTitle ?? ''} ${attachedRecipe?.tags.join(' ') ?? ''}'
            .toLowerCase();

    var score = 0.0;

    if (personalization.allergies.isNotEmpty ||
        personalization.foodProhibitions.isNotEmpty) {
      final risks = AllergenDictionary.matchDietaryRisks(
        haystack: text,
        allergies: personalization.allergies,
        prohibitions: personalization.foodProhibitions,
      );
      if (risks.allergies.isNotEmpty || risks.prohibitions.isNotEmpty) {
        score -= 80.0;
      }
    }

    score += _personalizationMatchBoost(
      haystack: text,
      region: attachedRecipe?.originRegion,
      personalization: personalization,
    );

    final authorWeight = affinity.authorScores[post.userId] ?? 0.0;
    score += math.min(20.0, authorWeight * 1.5);

    var tagBoost = 0.0;
    affinity.tagScores.forEach((token, weight) {
      if (token.length >= 3 && text.contains(token)) {
        tagBoost += weight * 0.9;
      }
    });
    score += math.min(16.0, tagBoost);
    score += (-affinity.formatBias) * 4.0;

    if (followingIds.contains(post.userId)) {
      score += 8.0;
    }

    // Visual & Q&A boost keeps community posts engaging in the mixed stream.
    if (post.effectivePhotoUrls.isNotEmpty) score += 3.0;
    if (post.hasAttachedRecipe) score += 3.0;

    final ageHours = math.max(0.0, now.difference(post.createdAt).inMinutes / 60.0);
    final rawEngagement = 1.0 +
        (post.likeCount * 2.0) +
        (post.commentsCount * 3.5) +
        (post.repostsCount * 4.0);
    score += (math.log(rawEngagement) * 14.0) / math.pow(ageHours + 2.0, 0.35);

    return score;
  }

  double _personalizationMatchBoost({
    required String haystack,
    required String? region,
    required UserPersonalization personalization,
  }) {
    var boost = 0.0;
    for (final cuisine in personalization.cuisinePreferences) {
      if (cuisine.isNotEmpty && haystack.contains(cuisine.toLowerCase())) {
        boost += 8.0;
      }
    }
    for (final diet in personalization.dietaryPreferences) {
      if (diet.isNotEmpty && haystack.contains(diet.toLowerCase())) {
        boost += 7.0;
      }
    }
    for (final meal in personalization.mealFocus) {
      if (meal.isNotEmpty && haystack.contains(meal.toLowerCase())) {
        boost += 5.0;
      }
    }
    for (final custom in personalization.customTags) {
      if (custom.isNotEmpty && haystack.contains(custom.toLowerCase())) {
        boost += 6.0;
      }
    }
    if (region != null &&
        region.isNotEmpty &&
        personalization.region.isNotEmpty &&
        region.toLowerCase().contains(personalization.region.toLowerCase())) {
      boost += 5.0;
    }
    return math.min(24.0, boost);
  }

  bool _missingRequiredAppliance(Recipe recipe, List<String> userAppliances) {
    if (userAppliances.isEmpty) return false;
    final owned = userAppliances.map((a) => a.toLowerCase()).toSet();
    final usesOven = recipe.steps.any(
      (s) => s.instruction.toLowerCase().contains('oven'),
    );
    final usesAirFryer = recipe.steps.any(
      (s) => s.instruction.toLowerCase().contains('air fryer'),
    );
    final hasOven = owned.any((a) => a.contains('oven'));
    final hasAirFryer = owned.any((a) => a.contains('air fryer'));
    return (usesOven && !hasOven) || (usesAirFryer && !hasAirFryer);
  }

  /// Ensures no author appears >2 times in a row and prevents >3 consecutive
  /// items of the same type (`Recipe` or `Post`) when alternatives exist.
  List<HomeFeedItem> _applyDiversityAndInterleave(List<_ScoredItem> ranked) {
    if (ranked.length <= 2) {
      return ranked.map((e) => e.item).toList(growable: false);
    }

    final remaining = List<_ScoredItem>.from(ranked);
    final result = <HomeFeedItem>[];

    while (remaining.isNotEmpty) {
      var pickIndex = 0;
      if (result.length >= 2) {
        final prev1 = result[result.length - 1];
        final prev2 = result[result.length - 2];

        final sameAuthorStreak =
            prev1.authorId.isNotEmpty && prev1.authorId == prev2.authorId;
        final sameTypeStreak = result.length >= 3 &&
            ((prev1 is HomeFeedRecipe &&
                    prev2 is HomeFeedRecipe &&
                    result[result.length - 3] is HomeFeedRecipe) ||
                (prev1 is HomeFeedPost &&
                    prev2 is HomeFeedPost &&
                    result[result.length - 3] is HomeFeedPost));

        if (sameAuthorStreak || sameTypeStreak) {
          final streakAuthor = sameAuthorStreak ? prev1.authorId : null;
          final streakIsRecipe = prev1 is HomeFeedRecipe;
          final candidate = remaining.indexWhere((entry) {
            if (streakAuthor != null && entry.item.authorId == streakAuthor) {
              return false;
            }
            if (sameTypeStreak &&
                ((streakIsRecipe && entry.item is HomeFeedRecipe) ||
                    (!streakIsRecipe && entry.item is HomeFeedPost))) {
              return false;
            }
            return true;
          });
          if (candidate != -1) {
            pickIndex = candidate;
          }
        }
      }
      result.add(remaining.removeAt(pickIndex).item);
    }

    return result;
  }
}

class _ScoredItem {
  const _ScoredItem(this.item, this.score);

  final HomeFeedItem item;
  final double score;
}
