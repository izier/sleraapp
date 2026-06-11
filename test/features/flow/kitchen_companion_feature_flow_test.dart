import 'package:bumbu/app/router/route_names.dart';
import 'package:bumbu/features/activity/domain/entities/user_notification.dart';
import 'package:bumbu/features/activity/domain/services/notification_navigation_target.dart';
import 'package:bumbu/features/meal_planning/domain/services/pantry_recipe_recommender.dart';
import 'package:bumbu/features/pantry/domain/entities/pantry_line.dart';
import 'package:bumbu/features/pantry/domain/entities/unit_family.dart';
import 'package:bumbu/features/recipe/domain/entities/ingredient.dart';
import 'package:bumbu/features/recipe/domain/entities/recipe.dart';
import 'package:bumbu/features/recipe/domain/entities/step.dart';
import 'package:bumbu/features/recipe/domain/services/recipe_editor_preservation.dart';
import 'package:bumbu/features/shopping/domain/services/purchase_unit_resolver.dart';
import 'package:bumbu/shared/models/integrated_ingredient.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('kitchen companion feature flow contracts', () {
    test(
      'capture and edit preserve source, identity, media, and variation context',
      () {
        final imported = _recipe(
          id: 'imported-soto',
          title: 'Soto Ayam',
          sourceType: 'imported',
          sourceUrl: 'https://source.example.com/soto',
          sourceAuthor: 'Source Cook',
          mainImageUrl: 'https://cdn.example.com/soto-main.jpg',
          imageUrls: const ['https://cdn.example.com/soto-step.jpg'],
          parentRecipeId: 'parent-recipe',
          goalKey: 'budget',
        );

        final edited = buildRecipeEditorSnapshot(
          existing: imported,
          id: imported.id,
          authorId: 'ignored-editor',
          title: ' Soto Ayam Hemat ',
          description: ' Lighter pantry-friendly version. ',
          notes: '',
          portionSize: '',
          videoUrl: ' https://video.example.com/soto ',
          ingredients: imported.ingredients,
          steps: imported.steps,
          servings: 3,
          editorImageUrls: recipeEditorImageUrlsFor(imported),
          tags: const ['dinner', 'soup'],
          languageCode: 'id',
        );

        expect(edited.authorId, imported.authorId);
        expect(edited.sourceType, 'imported');
        expect(edited.sourceUrl, imported.sourceUrl);
        expect(edited.sourceAuthor, imported.sourceAuthor);
        expect(edited.ingredients.single.id, 'ing-chicken');
        expect(edited.ingredients.single.ingredientId, 'chicken_canonical');
        expect(
          edited.steps.single.imageUrls,
          contains('https://cdn.example.com/step.jpg'),
        );
        expect(
          edited.steps.single.videoUrls,
          contains('https://video.example.com/step'),
        );
        expect(edited.parentRecipeId, 'parent-recipe');
        expect(edited.goalKey, 'budget');
        expect(edited.title, 'Soto Ayam Hemat');
        expect(edited.videoUrl, 'https://video.example.com/soto');
      },
    );

    test(
      'pantry and recipe data recommend what to cook before ingredients expire',
      () {
        final now = DateTime(2026, 6, 6, 10);
        const recommender = PantryRecipeRecommender();

        final result = recommender.recommend(
          recipes: [
            _recipe(
              id: 'rice-bowl',
              title: 'Rice Bowl',
              ingredients: [_ingredient('rice', 250, 'g')],
            ),
            _recipe(
              id: 'soto-ayam',
              title: 'Soto Ayam',
              ingredients: [
                _ingredient('chicken', 500, 'g'),
                _ingredient('rice', 200, 'g'),
              ],
            ),
          ],
          pantryLines: [
            _pantryLine(
              id: 'rice',
              name: 'rice',
              now: now,
              expirationExpected: now.add(const Duration(days: 90)),
            ),
            _pantryLine(
              id: 'chicken',
              name: 'chicken',
              now: now,
              expirationExpected: now.add(const Duration(days: 1)),
              storageType: 'Fridge',
            ),
          ],
          now: now,
        );

        expect(result.hidden, isEmpty);
        expect(result.suggestions.first.recipe.id, 'soto-ayam');
        expect(
          result.suggestions.first.expiringIngredients,
          contains('chicken'),
        );
        expect(
          result.suggestions.first.primaryExplanation,
          contains('should be cooked soon'),
        );
      },
    );

    test(
      'shopping flow converts missing recipe amounts into practical purchase units',
      () {
        final missingIngredients = [
          _shoppingIngredient('soy sauce', 1, 'tbsp'),
          _shoppingIngredient('garlic', 2, 'clove'),
          _shoppingIngredient('rice', 100, 'g'),
          _shoppingIngredient('milk', 250, 'ml'),
        ];

        final recommendations = {
          for (final ingredient in missingIngredients)
            ingredient.name: PurchaseUnitResolver.resolve(
              ingredient: ingredient,
              region: 'Indonesia',
            ),
        };

        expect(recommendations['soy sauce']?.quantityLabel, '1 bottle');
        expect(recommendations['garlic']?.quantityLabel, '1 bulb');
        expect(recommendations['rice']?.quantityLabel, '1 bag');
        expect(recommendations['milk']?.quantityLabel, '1 carton');
      },
    );

    test(
      'activity and notification targets cover kitchen, cooking, social, and recipe surfaces',
      () {
        final targets = <String, NotificationNavigationTarget?>{
          'pantry': notificationNavigationTarget(
            type: NotificationType.pantry,
            metadata: const {'pantryLineId': 'line-1'},
          ),
          'shopping': notificationNavigationTarget(
            type: NotificationType.system,
            metadata: const {'shoppingItemId': 'shop-1'},
          ),
          'history': notificationNavigationTarget(
            type: NotificationType.system,
            metadata: const {'cookingHistoryId': 'history-1'},
          ),
          'plan': notificationNavigationTarget(
            type: NotificationType.system,
            metadata: const {'mealPlanId': 'plan-1'},
          ),
          'recipe': notificationNavigationTarget(
            type: NotificationType.alert,
            metadata: const {'recipeId': 'recipe-1', 'commentId': 'comment-1'},
          ),
          'chat': notificationNavigationTarget(
            type: NotificationType.chat,
            metadata: const {'roomId': 'room-1', 'senderName': 'Ayu'},
          ),
          'cooking': notificationNavigationTarget(
            type: NotificationType.cooking,
            metadata: const {'recipeId': 'recipe-1', 'timerId': 'timer-1'},
          ),
        };

        expect(targets['pantry']?.location, RouteNames.pantry);
        expect(targets['shopping']?.location, RouteNames.shopping);
        expect(
          targets['history']?.location,
          '${RouteNames.activity}?tab=history',
        );
        expect(targets['plan']?.location, '${RouteNames.activity}?tab=plan');
        expect(
          targets['recipe']?.location,
          RouteNames.recipeDetailPath('recipe-1'),
        );
        expect(targets['chat']?.location, RouteNames.chatRoom);
        expect(targets['cooking']?.location, RouteNames.cooking);
        expect(targets['recipe']?.extra['targetCommentId'], 'comment-1');
        expect(targets['chat']?.extra['otherParticipantName'], 'Ayu');
        expect(targets['cooking']?.extra['targetTimerId'], 'timer-1');
      },
    );
  });
}

Recipe _recipe({
  required String id,
  required String title,
  List<Ingredient>? ingredients,
  String sourceType = 'manual',
  String? sourceUrl,
  String? sourceAuthor,
  String? mainImageUrl,
  List<String> imageUrls = const [],
  String? parentRecipeId,
  String? goalKey,
}) {
  return Recipe(
    id: id,
    title: title,
    description: 'A kitchen companion recipe.',
    ingredients:
        ingredients ??
        const [
          Ingredient(
            id: 'ing-chicken',
            name: 'chicken',
            displayName: '500 g chicken',
            quantity: 500,
            unit: 'g',
            ingredientId: 'chicken_canonical',
          ),
        ],
    steps: const [
      Step(
        index: 0,
        instruction: 'Cook until done.',
        timers: [600],
        imageUrls: ['https://cdn.example.com/step.jpg'],
        videoUrls: ['https://video.example.com/step'],
        videoTimestamp: 42,
      ),
    ],
    authorId: 'author-1',
    createdAt: DateTime(2026, 6, 1),
    servings: 4,
    sourceType: sourceType,
    sourceUrl: sourceUrl,
    sourceAuthor: sourceAuthor,
    originalLanguage: 'id',
    mainImageUrl: mainImageUrl,
    imageUrls: imageUrls,
    thumbnailUrl: 'https://cdn.example.com/thumb.jpg',
    visibility: 'public',
    parentRecipeId: parentRecipeId,
    variationKind: goalKey == null ? null : 'template',
    goalKey: goalKey,
    generatedGoalSummary: goalKey == null ? null : 'Make it cheaper.',
    relationshipGrade: goalKey == null ? null : 'template_variation',
    relationshipReason: goalKey == null ? null : 'Preserves the source dish.',
  );
}

Ingredient _ingredient(String name, double quantity, String unit) {
  return Ingredient(
    id: 'ing-$name',
    name: name,
    displayName: '$quantity $unit $name',
    quantity: quantity,
    unit: unit,
    ingredientId: '${IntegratedIngredient.normalizeName(name)}_canonical',
  );
}

IntegratedIngredient _shoppingIngredient(
  String name,
  double quantity,
  String unit,
) {
  return IntegratedIngredient(
    name: name,
    normalizedName: IntegratedIngredient.normalizeName(name),
    quantity: quantity,
    unit: unit,
    source: IngredientSource.recipe,
  );
}

PantryLine _pantryLine({
  required String id,
  required String name,
  required DateTime now,
  DateTime? expirationExpected,
  String storageType = 'Pantry',
}) {
  return PantryLine(
    id: id,
    householdId: 'household-1',
    ingredientId: '${IntegratedIngredient.normalizeName(name)}_canonical',
    displayName: name,
    quantityValue: 1,
    quantityUnit: 'pcs',
    unitFamily: UnitFamily.count,
    quantityConfidence: 0.95,
    identityConfidence: 0.95,
    expirationExpected: expirationExpected,
    expirationConfidence: expirationExpected == null ? 0 : 0.9,
    expirationSource: expirationExpected == null ? '' : 'receipt',
    storageType: storageType,
    lastEventAt: now,
    lastUpdatedAt: now,
  );
}
