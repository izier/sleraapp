// ignore_for_file: subtype_of_sealed_class

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/cooking/presentation/providers/cooking_provider.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart';
import 'package:slera/services/firebase/notification_service.dart';

class _FakeAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    with Fake
    implements AuthNotifier {
  _FakeAuthNotifier() : super(const AsyncData(null));
}

class _FakeNotificationService extends Fake implements NotificationService {
  @override
  Future<void> scheduleCookingTimerAlarm({
    required int id,
    required String recipeId,
    required String recipeTitle,
    required String timerId,
    required int seconds,
  }) async {}

  @override
  Future<void> cancelCookingTimerAlarm(int id) async {}

  @override
  Future<void> showOngoingCookingNotification({
    required String recipeId,
    required String recipeTitle,
    required int stepIndex,
    required int totalSteps,
    required String stepInstruction,
    String? timerText,
  }) async {}

  @override
  Future<void> cancelOngoingCookingNotification() async {}
}

void main() {
  test('StepTimer.copyWith can clear nullable timer fields', () {
    final startedAt = DateTime(2026, 1, 1, 12);
    final timer = StepTimer(
      id: 'timer',
      duration: 60,
      remaining: 30,
      isRunning: true,
      startTime: startedAt,
      remainingAtStart: 30,
    );

    final reset = timer.copyWith(
      isRunning: false,
      startTime: null,
      remainingAtStart: null,
    );

    expect(reset.startTime, isNull);
    expect(reset.remainingAtStart, isNull);
    expect(reset.isRunning, isFalse);
  });

  test('CookingState.copyWith can clear activeRecipeId', () {
    const state = CookingState(activeRecipeId: 'recipe-1');

    final cleared = state.copyWith(activeRecipeId: null);

    expect(cleared.activeRecipeId, isNull);
  });

  test(
    'parseCookingAdjustedQuantities accepts Firestore int and double values',
    () {
      final parsed = parseCookingAdjustedQuantities({
        'flour': 2,
        'milk': 1.5,
        'salt': '0.25',
        'bad': 'not-a-number',
      });

      expect(parsed, {'flour': 2.0, 'milk': 1.5, 'salt': 0.25});
    },
  );

  test('RecipeCookingState persists restore snapshot and focus modes', () {
    final state = RecipeCookingState(
      recipe: _recipe(),
      currentStepIndex: 1,
      timers: const [StepTimer(id: 'timer', duration: 60, remaining: 45)],
      checkedIngredients: const {'rice'},
      adjustedQuantities: const {'rice': 150},
      updatedAt: DateTime(2026, 1, 1, 12),
      handsFreeMode: true,
      largeTypeMode: true,
    );

    final map = state.toMap();

    expect(map['handsFreeMode'], isTrue);
    expect(map['largeTypeMode'], isTrue);
    expect(map['recipeSnapshotVersion'], 1);
    expect(map['recipeSnapshot'], isA<Map<String, dynamic>>());
  });

  test('RecipeCookingState creates primitive local cache payloads', () {
    final startedAt = DateTime(2026, 1, 1, 12, 30);
    final state = RecipeCookingState(
      recipe: _recipe(),
      currentStepIndex: 1,
      timers: [
        StepTimer(
          id: 'timer',
          duration: 120,
          remaining: 90,
          isRunning: true,
          startTime: startedAt,
          remainingAtStart: 90,
        ),
      ],
      checkedIngredients: const {'rice'},
      adjustedQuantities: const {'rice': 150},
      updatedAt: DateTime(2026, 1, 1, 12),
      alarmActive: true,
      handsFreeMode: true,
      largeTypeMode: true,
    );

    final map = state.toCacheMap();

    expect(
      map['updatedAtMillis'],
      DateTime(2026, 1, 1, 12).millisecondsSinceEpoch,
    );
    expect(
      (map['timers'] as List).single['startTimeMillis'],
      startedAt.millisecondsSinceEpoch,
    );
    expect((map['recipeSnapshot'] as Map)['createdAt'], isA<String>());
  });

  test('recipeFromSessionSnapshot restores private cooking recipe data', () {
    final recipe = _recipe(id: 'private_adapted_recipe');
    final restored = recipeFromSessionSnapshot(recipe.id, {
      'recipeSnapshot': recipeSnapshotMap(recipe),
    });

    expect(restored, isNotNull);
    expect(restored!.id, recipe.id);
    expect(restored.title, recipe.title);
    expect(restored.ingredients.single.name, 'rice');
    expect(restored.ingredients.single.ingredientId, 'rice');
    expect(restored.steps.single.timers, [60]);
  });

  test('recipe snapshot preserves ingredient row and canonical identity', () {
    final recipe = _recipe();
    final snapshot = recipeSnapshotMap(recipe);
    final ingredients = snapshot['ingredients'] as List;
    final ingredient = ingredients.single as Map<String, dynamic>;

    expect(ingredient['id'], 'rice-row-1');
    expect(ingredient['ingredientId'], 'rice');

    final restored = recipeFromSessionSnapshot(recipe.id, {
      'recipeSnapshot': snapshot,
    });

    expect(restored!.ingredients.single.id, 'rice-row-1');
    expect(restored.ingredients.single.ingredientId, 'rice');
  });

  test('recipe snapshot omits empty optional fields and still restores', () {
    final recipe = _recipe();
    final snapshot = recipeSnapshotMap(recipe);
    final ingredient = (snapshot['ingredients'] as List).single as Map;
    final step = (snapshot['steps'] as List).single as Map;

    expect(snapshot, isNot(contains('sourceUrl')));
    expect(snapshot, isNot(contains('sourceAuthor')));
    expect(snapshot, isNot(contains('tags')));
    expect(snapshot, isNot(contains('imageUrls')));
    expect(ingredient, isNot(contains('note')));
    expect(step, isNot(contains('imageUrls')));
    expect(step, isNot(contains('videoUrls')));

    final restored = recipeFromSessionSnapshot(recipe.id, {
      'recipeSnapshot': snapshot,
    });

    expect(restored, isNotNull);
    expect(restored!.title, recipe.title);
    expect(restored.steps.single.instruction, 'Cook rice');
  });

  test('cookingSessionFromCacheMap restores cached session state', () {
    final recipe = _recipe(id: 'cached_recipe');
    final updatedAt = DateTime(2026, 1, 2, 8);
    final startedAt = DateTime(2026, 1, 2, 8, 5);
    final restored = cookingSessionFromCacheMap(recipe.id, {
      'currentStepIndex': 1,
      'timers': [
        {
          'id': 'timer',
          'duration': 120,
          'remaining': 80,
          'isRunning': true,
          'startTimeMillis': startedAt.millisecondsSinceEpoch,
          'remainingAtStart': 80,
        },
      ],
      'checkedIngredients': ['rice'],
      'adjustedQuantities': {'rice': '125'},
      'updatedAtMillis': updatedAt.millisecondsSinceEpoch,
      'alarmActive': true,
      'handsFreeMode': true,
      'largeTypeMode': true,
      'recipeSnapshot': recipeSnapshotMap(recipe),
    });

    expect(restored, isNotNull);
    expect(restored!.currentStepIndex, 1);
    expect(restored.timers.single.startTime, startedAt);
    expect(restored.checkedIngredients, {'rice'});
    expect(restored.adjustedQuantities, {'rice': 125.0});
    expect(restored.updatedAt, updatedAt);
    expect(restored.alarmActive, isTrue);
    expect(restored.handsFreeMode, isTrue);
    expect(restored.largeTypeMode, isTrue);
  });

  test(
    'recipeFromSessionSnapshot and cookingSessionFromCacheMap normalize dynamic nested maps safely',
    () {
      final rawNestedIngredients = <dynamic>[
        <dynamic, dynamic>{
          'id': 'ing-1',
          'name': 'egg',
          'displayName': 'Egg',
          'quantity': 2,
          'unit': 'pcs',
        },
        null,
      ];
      final rawNestedSteps = <dynamic>[
        <dynamic, dynamic>{
          'index': 0,
          'instruction': 'Scramble eggs',
          'timers': <dynamic>[30],
        },
      ];

      final snapshot = recipeFromSessionSnapshot('recipe-dyn', {
        'recipeSnapshot': <dynamic, dynamic>{
          'title': 'Egg Fried Rice',
          'description': 'Classic fried rice',
          'sourceType': 'manual',
          'ingredients': rawNestedIngredients,
          'steps': rawNestedSteps,
          'translations': <dynamic, dynamic>{
            'id': <dynamic, dynamic>{'title': 'Nasi Goreng Telur'},
          },
          'nutrition': <dynamic, dynamic>{'calories': 450},
        },
      });

      expect(snapshot, isNotNull);
      expect(snapshot!.title, 'Egg Fried Rice');
      expect(snapshot.ingredients, hasLength(1));
      expect(snapshot.ingredients.single.name, 'egg');
      expect(snapshot.steps, hasLength(1));
      expect(snapshot.steps.single.instruction, 'Scramble eggs');
      expect(snapshot.nutrition?.calories, 450);

      final restored = cookingSessionFromCacheMap('recipe-dyn', {
        'recipeSnapshot': <dynamic, dynamic>{
          'title': 'Egg Fried Rice',
          'sourceType': 'manual',
          'ingredients': rawNestedIngredients,
          'steps': rawNestedSteps,
        },
        'timers': <dynamic>[
          <dynamic, dynamic>{'id': 42, 'duration': 60, 'remaining': 30},
          'malformed-timer',
        ],
      });

      expect(restored, isNotNull);
      expect(restored!.timers, hasLength(1));
      expect(restored.timers.single.id, '42');
      expect(restored.timers.single.remaining, 30);
    },
  );

  test(
    'CookingNotifier activates its 1-second ticker only while a timer is running',
    () {
      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith((ref) => _FakeAuthNotifier()),
          notificationServiceProvider.overrideWithValue(
            _FakeNotificationService(),
          ),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(cookingProvider.notifier);
      expect(notifier.hasActiveTicker, isFalse);

      final recipe = _recipe();
      notifier.startCooking(recipe);
      expect(notifier.hasActiveTicker, isFalse);

      final timerId = container
          .read(cookingProvider)
          .sessions[recipe.id]!
          .timers
          .single
          .id;

      notifier.toggleTimer(recipe.id, timerId);
      expect(notifier.hasActiveTicker, isTrue);

      notifier.toggleTimer(recipe.id, timerId);
      expect(notifier.hasActiveTicker, isFalse);

      notifier.toggleTimer(recipe.id, timerId);
      expect(notifier.hasActiveTicker, isTrue);

      notifier.resetTimer(recipe.id, timerId);
      expect(notifier.hasActiveTicker, isFalse);
    },
  );

  test(
    'guest finishCooking and cancelCooking clear local session cleanly',
    () async {
      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith((ref) => _FakeAuthNotifier()),
          notificationServiceProvider.overrideWithValue(
            _FakeNotificationService(),
          ),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(cookingProvider.notifier);
      final recipe = _recipe();
      notifier.startCooking(recipe);
      final timerId = container
          .read(cookingProvider)
          .sessions[recipe.id]!
          .timers
          .single
          .id;
      notifier.toggleTimer(recipe.id, timerId);
      expect(notifier.hasActiveTicker, isTrue);

      final finishResult = await notifier.finishCooking(recipe.id);
      expect(finishResult, isNotNull);
      expect(finishResult!.historyId, isEmpty);
      expect(finishResult.pantryChanged, isFalse);
      expect(container.read(cookingProvider).sessions, isEmpty);
      expect(notifier.hasActiveTicker, isFalse);

      notifier.startCooking(recipe);
      expect(container.read(cookingProvider).sessions, contains(recipe.id));
      await notifier.cancelCooking(recipe.id);
      expect(container.read(cookingProvider).sessions, isEmpty);
    },
  );

  test('setTimer grows duration so extended running timers do not clamp down', () {
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith((ref) => _FakeAuthNotifier()),
        notificationServiceProvider.overrideWithValue(
          _FakeNotificationService(),
        ),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(cookingProvider.notifier);
    final recipe = _recipe();
    notifier.startCooking(recipe);
    final timerId = container
        .read(cookingProvider)
        .sessions[recipe.id]!
        .timers
        .single
        .id;

    notifier.toggleTimer(recipe.id, timerId);
    notifier.setTimer(recipe.id, timerId, 180);

    final updated = container
        .read(cookingProvider)
        .sessions[recipe.id]!
        .timers
        .single;
    expect(updated.duration, 180);
    expect(updated.remaining, 180);
    expect(updated.isRunning, isTrue);
    expect(updated.currentRemaining, greaterThan(60));
  });

  test('step navigation preserves running timers and clears stopped ones', () {
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith((ref) => _FakeAuthNotifier()),
        notificationServiceProvider.overrideWithValue(
          _FakeNotificationService(),
        ),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(cookingProvider.notifier);
    final recipe = _multiStepRecipe();
    notifier.startCooking(recipe);
    final step0TimerId = container
        .read(cookingProvider)
        .sessions[recipe.id]!
        .timers
        .single
        .id;

    notifier.toggleTimer(recipe.id, step0TimerId);
    notifier.nextStep(recipe.id);

    final afterNext = container
        .read(cookingProvider)
        .sessions[recipe.id]!;
    expect(afterNext.currentStepIndex, 1);
    expect(afterNext.timers.any((t) => t.id == step0TimerId && t.isRunning), isTrue);
    expect(afterNext.timers.length, 2);

    // Pause step 0 timer and jump back to step 0 — stopped step 1 timer should drop
    notifier.toggleTimer(recipe.id, step0TimerId);
    notifier.previousStep(recipe.id);
    final afterPrev = container
        .read(cookingProvider)
        .sessions[recipe.id]!;
    expect(afterPrev.currentStepIndex, 0);
    expect(afterPrev.timers.length, 1);
  });

  test('toggleIngredient removes adjustedQuantities when unchecking', () {
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith((ref) => _FakeAuthNotifier()),
        notificationServiceProvider.overrideWithValue(
          _FakeNotificationService(),
        ),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(cookingProvider.notifier);
    final recipe = _recipe();
    notifier.startCooking(recipe);

    notifier.toggleIngredient(recipe.id, 'rice-row-1');
    var session = container.read(cookingProvider).sessions[recipe.id]!;
    expect(session.checkedIngredients, contains('rice-row-1'));
    expect(session.adjustedQuantities, contains('rice-row-1'));

    notifier.toggleIngredient(recipe.id, 'rice-row-1');
    session = container.read(cookingProvider).sessions[recipe.id]!;
    expect(session.checkedIngredients, isNot(contains('rice-row-1')));
    expect(session.adjustedQuantities, isNot(contains('rice-row-1')));
  });
}

Recipe _multiStepRecipe() {
  return _recipe().copyWith(
    steps: const [
      Step(index: 0, instruction: 'Simmer broth', timers: [120]),
      Step(index: 1, instruction: 'Toast garlic', timers: [45]),
    ],
  );
}

Recipe _recipe({String id = 'recipe-1'}) {
  return Recipe(
    id: id,
    title: 'Test rice',
    description: 'A test recipe',
    ingredients: const [
      Ingredient(
        id: 'rice-row-1',
        name: 'rice',
        displayName: 'Rice',
        quantity: 100,
        unit: 'g',
        ingredientId: 'rice',
      ),
    ],
    steps: const [
      Step(index: 0, instruction: 'Cook rice', timers: [60]),
    ],
    authorId: 'user-1',
    createdAt: DateTime(2026, 1, 1),
    servings: 1,
    sourceType: 'manual',
    originalLanguage: 'en',
    visibility: 'private',
  );
}
