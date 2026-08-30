import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:slera/features/social/presentation/providers/video_post_provider.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/step.dart';
import 'package:slera/features/recipe/presentation/providers/recipe_provider.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_providers.dart';

void main() {
  group('VideoFeedFilter & filteredVideoPostsProvider Unit Tests', () {
    test('default videoFeedFilterProvider is VideoFeedFilter.all', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(videoFeedFilterProvider), VideoFeedFilter.all);
    });

    test('filteredVideoPostsProvider returns all reels when filter is VideoFeedFilter.all', () async {
      final sampleReels = [
        VideoPost(
          id: 'reel_1',
          creatorId: 'user1',
          creatorName: 'Chef A',
          creatorAvatar: '',
          videoUrl: 'https://example.com/1.mp4',
          caption: 'Test 1',
          category: 'cooking_hacks',
          thumbnail: '',
          recipeId: 'rec_1',
        ),
        VideoPost(
          id: 'reel_2',
          creatorId: 'user2',
          creatorName: 'Chef B',
          creatorAvatar: '',
          videoUrl: 'https://example.com/2.mp4',
          caption: 'Test 2',
          category: 'cooking_hacks',
          thumbnail: '',
          recipeId: 'rec_2',
        ),
      ];

      final container = ProviderContainer(
        overrides: [
          videoPostsProvider.overrideWith((ref) => Stream.value(sampleReels)),
          videoFeedFilterProvider.overrideWith((ref) => VideoFeedFilter.all),
        ],
      );
      addTearDown(container.dispose);

      container.listen(filteredVideoPostsProvider, (previous, next) {});
      await container.read(videoPostsProvider.future);
      await Future.delayed(Duration.zero);

      final filtered = container.read(filteredVideoPostsProvider);
      expect(filtered.asData?.value.length, equals(2));
    });


    test('filteredVideoPostsProvider filters out posts missing pantry ingredients when cookableNow selected', () async {
      final sampleReels = [
        VideoPost(
          id: 'reel_cookable',
          creatorId: 'user1',
          creatorName: 'Chef A',
          creatorAvatar: '',
          videoUrl: 'https://example.com/1.mp4',
          caption: 'Cookable Recipe',
          category: 'cooking_hacks',
          thumbnail: '',
          recipeId: 'rec_cookable',
        ),
        VideoPost(
          id: 'reel_missing',
          creatorId: 'user2',
          creatorName: 'Chef B',
          creatorAvatar: '',
          videoUrl: 'https://example.com/2.mp4',
          caption: 'Missing Recipe',
          category: 'cooking_hacks',
          thumbnail: '',
          recipeId: 'rec_missing',
        ),
        VideoPost(
          id: 'ad_1',
          creatorId: 'ad',
          creatorName: 'Ad',
          creatorAvatar: '',
          videoUrl: 'https://example.com/ad.mp4',
          caption: 'Ad Post',
          category: 'ad',
          thumbnail: '',
        ),
      ];

      final cookableRecipe = Recipe(
        id: 'rec_cookable',
        title: 'Fried Egg',
        description: 'Easy fried egg',
        authorId: 'user1',
        createdAt: DateTime.now(),
        servings: 1,
        sourceType: 'manual',
        originalLanguage: 'en',
        ingredients: const [
          Ingredient(
            id: 'ing_1',
            name: 'Egg',
            displayName: 'Egg',
            quantity: 2,
            unit: 'pcs',
            ingredientId: 'chicken_egg',
          ),
        ],
        steps: const [Step(index: 0, instruction: 'Fry egg')],
      );

      final missingRecipe = Recipe(
        id: 'rec_missing',
        title: 'Truffle Pasta',
        description: 'Fancy truffle pasta',
        authorId: 'user2',
        createdAt: DateTime.now(),
        servings: 2,
        sourceType: 'manual',
        originalLanguage: 'en',
        ingredients: const [
          Ingredient(
            id: 'ing_2',
            name: 'Truffle Oil',
            displayName: 'Truffle Oil',
            quantity: 1,
            unit: 'tbsp',
            ingredientId: 'truffle_oil',
          ),
        ],
        steps: const [Step(index: 0, instruction: 'Cook pasta')],
      );

      final pantry = [
        PantryLine(
          id: 'pantry_1',
          householdId: 'h_1',
          ingredientId: 'chicken_egg',
          displayName: 'Egg',
          quantityValue: 5,
          quantityUnit: 'pcs',
          unitFamily: UnitFamily.count,
          quantityConfidence: 1.0,
          identityConfidence: 1.0,
          lastEventAt: DateTime.now(),
          lastUpdatedAt: DateTime.now(),
        ),
      ];

      final container = ProviderContainer(
        overrides: [
          videoPostsProvider.overrideWith((ref) => Stream.value(sampleReels)),
          videoFeedFilterProvider.overrideWith((ref) => VideoFeedFilter.cookableNow),
          allSearchableRecipesProvider.overrideWith((ref) => Stream.value([cookableRecipe, missingRecipe])),
          pantryLinesProvider.overrideWith((ref) => Stream.value(pantry)),
        ],
      );
      addTearDown(container.dispose);

      container.listen(filteredVideoPostsProvider, (previous, next) {});
      await container.read(videoPostsProvider.future);
      await container.read(allSearchableRecipesProvider.future);
      await container.read(pantryLinesProvider.future);
      await Future.delayed(Duration.zero);

      final filtered = container.read(filteredVideoPostsProvider);
      final resultList = filtered.asData?.value ?? [];

      expect(resultList.length, equals(1));
      expect(resultList.any((post) => post.id == 'reel_cookable'), isTrue);
      expect(resultList.any((post) => post.id == 'reel_missing'), isFalse);
    });




  });
}

