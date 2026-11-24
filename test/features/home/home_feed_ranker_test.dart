import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/home/domain/entities/home_feed_item.dart';
import 'package:slera/features/home/domain/services/home_feed_ranker.dart';
import 'package:slera/features/home/domain/services/user_feed_affinity_service.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/plates/domain/entities/plate_post.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart' as recipe_step;
import 'package:slera/features/recipe/domain/services/recipe_pantry_matcher.dart';

Recipe _makeRecipe({
  required String id,
  required String title,
  String authorId = 'author_1',
  List<String> tags = const [],
  List<String> ingredientNames = const ['chicken', 'garlic'],
  List<String> stepTexts = const ['Cook in skillet'],
  int likesCount = 0,
  DateTime? createdAt,
}) {
  return Recipe(
    id: id,
    title: title,
    description: 'Tasty $title',
    ingredients: [
      for (var i = 0; i < ingredientNames.length; i++)
        Ingredient(
          id: '${id}_$i',
          name: ingredientNames[i],
          displayName: ingredientNames[i],
          quantity: 1,
          unit: 'pcs',
        ),
    ],
    steps: [
      for (var i = 0; i < stepTexts.length; i++)
        recipe_step.Step(index: i, instruction: stepTexts[i]),
    ],
    authorId: authorId,
    createdAt: createdAt ?? DateTime(2026, 11, 24, 12),
    servings: 2,
    sourceType: 'manual',
    originalLanguage: 'en',
    tags: tags,
    likesCount: likesCount,
  );
}

void main() {
  group('HomeFeedRanker & UserFeedAffinityService', () {
    test('demotes allergen/missing-appliance recipes and boosts cuisine + pantry readiness', () {
      const ranker = HomeFeedRanker();
      final now = DateTime(2026, 11, 24, 15);
      final personalization = UserPersonalization(
        region: 'Indonesia',
        unitSystem: 'Metric',
        quantityDisplayStyle: UserPersonalization.empty().quantityDisplayStyle,
        currency: 'IDR',
        householdSize: 2,
        householdAudience: const [],
        appliances: const ['Stove'],
        shoppingHabits: const [],
        preferredStores: const [],
        dietaryPreferences: const ['Halal'],
        foodProhibitions: const ['Pork'],
        allergies: const ['Peanut'],
        cuisinePreferences: const ['Indonesian'],
        primaryGoals: const [],
        mealFocus: const [],
        customTags: const [],
        isComplete: true,
        wasSkipped: false,
        wasSeen: true,
      );

      final pantryIndex = PantryMatchIndex.fromPantry([
        PantryLine(
          id: 'p1',
          householdId: 'hh_1',
          ingredientId: 'chicken',
          displayName: 'Chicken',
          quantityValue: 500,
          quantityUnit: 'g',
          unitFamily: UnitFamily.mass,
          quantityConfidence: 1.0,
          identityConfidence: 1.0,
          lastEventAt: now,
          lastUpdatedAt: now,
        ),
        PantryLine(
          id: 'p2',
          householdId: 'hh_1',
          ingredientId: 'garlic',
          displayName: 'Garlic',
          quantityValue: 4,
          quantityUnit: 'pcs',
          unitFamily: UnitFamily.count,
          quantityConfidence: 1.0,
          identityConfidence: 1.0,
          lastEventAt: now,
          lastUpdatedAt: now,
        ),
      ]);

      final peanutRecipe = _makeRecipe(
        id: 'rec_allergy',
        title: 'Peanut Satay',
        ingredientNames: ['chicken', 'peanut'],
        likesCount: 50,
        createdAt: now,
      );
      final ovenMissingRecipe = _makeRecipe(
        id: 'rec_oven',
        title: 'Baked Pasta',
        stepTexts: ['Bake in oven at 200C'],
        ingredientNames: ['pasta', 'cheese'],
        createdAt: now,
      );
      final readyIndonesian = _makeRecipe(
        id: 'rec_ready',
        title: 'Ayam Bawang Goreng',
        tags: ['Indonesian', 'Halal'],
        ingredientNames: ['chicken', 'garlic'],
        createdAt: now,
      );

      final ranked = ranker.rankForYou(
        recipes: [peanutRecipe, ovenMissingRecipe, readyIndonesian],
        posts: const [],
        personalization: personalization,
        affinity: const UserFeedAffinitySnapshot(),
        pantryIndex: pantryIndex,
        now: now,
      );

      expect(ranked.first.itemKey, 'recipe_rec_ready');
      expect(ranked.last.itemKey, 'recipe_rec_allergy');
    });

    test('interaction affinity lifts frequently engaged author and tags', () async {
      final affinityService = UserFeedAffinityService();
      final preferredRecipe = _makeRecipe(
        id: 'rec_pref',
        title: 'Smash Burger',
        authorId: 'chef_burger',
        tags: ['burger', 'quick'],
      );
      await affinityService.recordRecipeInteraction(preferredRecipe, weight: 5.0);

      final otherChef = _makeRecipe(
        id: 'rec_other',
        title: 'Steamed Broccoli',
        authorId: 'chef_other',
        tags: ['steamed'],
        ingredientNames: ['broccoli'],
      );
      final newFromPrefChef = _makeRecipe(
        id: 'rec_pref_new',
        title: 'Double Burger',
        authorId: 'chef_burger',
        tags: ['burger'],
      );

      final ranked = const HomeFeedRanker().rankForYou(
        recipes: [otherChef, newFromPrefChef],
        posts: const [],
        personalization: UserPersonalization.empty(),
        affinity: affinityService.snapshot(),
        pantryIndex: PantryMatchIndex.fromPantry(const []),
      );

      expect(ranked.first.itemKey, 'recipe_rec_pref_new');
    });

    test('caps consecutive items by same author and interleaves Recipes + Posts', () {
      final now = DateTime(2026, 11, 24, 15);
      final recipes = [
        for (var i = 0; i < 4; i++)
          _makeRecipe(
            id: 'r_$i',
            title: 'Dish $i',
            authorId: 'same_chef',
            likesCount: 20 - i,
            createdAt: now,
          ),
      ];
      final post = PlatePost(
        id: 'post_1',
        userId: 'community_user',
        caption: 'Looking for crispy smash burger tips!',
        photoUrls: const ['https://example.com/burger.jpg'],
        likeCount: 3,
        createdAt: now,
        authorName: 'Alex',
      );

      final ranked = const HomeFeedRanker().rankForYou(
        recipes: recipes,
        posts: [post],
        personalization: UserPersonalization.empty(),
        affinity: const UserFeedAffinitySnapshot(),
        pantryIndex: PantryMatchIndex.fromPantry(const []),
        now: now,
      );

      // Should break up the 4 consecutive same_chef recipes with community_user post.
      expect(ranked.length, 5);
      final firstPostIndex = ranked.indexWhere((e) => e is HomeFeedPost);
      expect(firstPostIndex, inInclusiveRange(1, 3));
    });

    test('buildFollowing merges and sorts recipes and posts newest-first', () {
      final t1 = DateTime(2026, 11, 24, 10);
      final t2 = DateTime(2026, 11, 24, 12);
      final t3 = DateTime(2026, 11, 24, 14);

      final rOld = _makeRecipe(id: 'r_old', title: 'Old', createdAt: t1);
      final pMid = PlatePost(
        id: 'p_mid',
        userId: 'u1',
        caption: 'Mid',
        createdAt: t2,
        authorName: 'U1',
      );
      final rNew = _makeRecipe(id: 'r_new', title: 'New', createdAt: t3);

      final merged = const HomeFeedRanker().buildFollowing(
        recipes: [rOld, rNew],
        posts: [pMid],
      );

      expect(merged.map((e) => e.itemKey).toList(), [
        'recipe_r_new',
        'post_p_mid',
        'recipe_r_old',
      ]);
    });
  });
}
