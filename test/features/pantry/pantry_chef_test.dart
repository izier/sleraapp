import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/app/theme/app_theme.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/core/monetization/ai_credit_service.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_chef_provider.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_providers.dart';
import 'package:slera/features/pantry/presentation/widgets/pantry_chef_sheet.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart' as recipe_step;
import 'package:slera/features/recipe/domain/repositories/recipe_repository.dart';
import 'package:slera/features/recipe/domain/usecases/create_recipe.dart';
import 'package:slera/features/recipe/presentation/providers/recipe_provider.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/services/ai/ai_providers.dart';
import 'package:slera/services/ai/pantry_chef_service.dart';
import 'package:slera/shared/utils/culinary_quantity_formatter.dart';

class _FakeAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  _FakeAuthNotifier(AppUser? user) : super(AsyncValue.data(user));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePersonalizationNotifier extends PersonalizationNotifier {
  _FakePersonalizationNotifier(this._value);

  final UserPersonalization _value;

  @override
  Future<UserPersonalization> build() async => _value;
}

class _FakeCreateRecipe implements CreateRecipe {
  _FakeCreateRecipe(this.onCall);

  final Future<String> Function(Recipe recipe) onCall;

  @override
  RecipeRepository get repository => throw UnimplementedError();

  @override
  Future<String> call(Recipe recipe) => onCall(recipe);
}

class _FakeAiCreditService implements AiCreditService {
  _FakeAiCreditService({this.allow = true, this.denialReason});

  final bool allow;
  final AiCreditDenialReason? denialReason;
  final List<AiCreditAction> spentActions = [];
  final List<AiCreditSpend?> refundedSpends = [];

  @override
  Future<AiCreditSpendResult> spend({
    required AppUser user,
    required AiCreditAction action,
    String? sourceId,
  }) async {
    spentActions.add(action);
    if (!allow) {
      return AiCreditSpendResult.denied(
        action: action,
        reason: denialReason ?? AiCreditDenialReason.insufficientCredits,
      );
    }
    return AiCreditSpendResult.allowed(
      action: action,
      cost: 1,
      spend: AiCreditSpend(
        accountId: 'user_${user.id}',
        periodId: '2026-11',
        ledgerId: 'led_${spentActions.length}',
        action: action,
        cost: 1,
      ),
    );
  }

  @override
  Future<void> refund(AiCreditSpend? spend) async {
    refundedSpends.add(spend);
  }
}

class _FakePantryChefService implements PantryChefService {
  _FakePantryChefService({this.shouldThrow = false});

  final bool shouldThrow;
  int calls = 0;

  @override
  Future<PantryChefResponse> chatWithChef({
    required List<PantryLine> pantryItems,
    required bool isStrict,
    required List<({String role, String text})> history,
    required String userPrompt,
    UserPersonalization? personalization,
    Recipe? activeDraftRecipe,
    String locale = 'en',
  }) async {
    calls++;
    if (shouldThrow) {
      throw StateError('gemini_failed');
    }
    return const PantryChefResponse(message: 'Cooked up a tasty idea!');
  }
}

PantryLine _makeLine({
  required String id,
  required String name,
  double qty = 2,
  String unit = 'pcs',
  DateTime? expirationExpected,
}) {
  final now = DateTime(2026, 11, 13);
  return PantryLine(
    id: id,
    householdId: 'hh_1',
    ingredientId: 'ing_$id',
    displayName: name,
    quantityValue: qty,
    quantityUnit: unit,
    unitFamily: UnitFamily.count,
    quantityConfidence: 1.0,
    identityConfidence: 1.0,
    expirationExpected: expirationExpected,
    lastEventAt: now,
    lastUpdatedAt: now,
  );
}

UserPersonalization _samplePersonalization() {
  return const UserPersonalization(
    userId: 'user_1',
    region: 'Indonesia',
    unitSystem: 'Metric',
    quantityDisplayStyle: QuantityDisplayStyle.decimal,
    currency: 'IDR',
    householdSize: 3,
    householdAudience: ['Family'],
    appliances: ['Air Fryer', 'Skillet'],
    shoppingHabits: [],
    preferredStores: [],
    dietaryPreferences: ['Halal', 'High Protein'],
    foodProhibitions: ['Pork'],
    allergies: ['Peanuts'],
    cuisinePreferences: ['Indonesian'],
    primaryGoals: ['Save Time'],
    mealFocus: ['Dinner'],
    customTags: ['Low Sugar'],
    isComplete: true,
    wasSkipped: false,
    wasSeen: true,
  );
}

void main() {
  group('PantryChefState & Selection Tests', () {
    test('defaults to strict mode, personalization on, and all-selected', () {
      const state = PantryChefState();
      final lines = [
        _makeLine(id: 'l1', name: 'Chicken Breast'),
        _makeLine(id: 'l2', name: 'Garlic'),
      ];

      expect(state.isStrict, isTrue);
      expect(state.usePersonalization, isTrue);
      expect(state.hasExplicitSelection, isFalse);
      expect(state.resolveActiveIngredients(lines).length, 2);
      expect(state.isLineSelected('l1'), isTrue);
      expect(state.isLineSelected('l2'), isTrue);
    });

    test('toggling one item out of all-selected deselects only that item', () {
      final lines = [
        _makeLine(id: 'l1', name: 'Chicken Breast'),
        _makeLine(id: 'l2', name: 'Garlic'),
        _makeLine(id: 'l3', name: 'Eggs'),
      ];
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(pantryChefNotifierProvider.notifier);
      notifier.togglePantryItem('l2', lines);

      final state = container.read(pantryChefNotifierProvider);
      expect(state.hasExplicitSelection, isTrue);
      expect(state.isLineSelected('l1'), isTrue);
      expect(state.isLineSelected('l2'), isFalse);
      expect(state.isLineSelected('l3'), isTrue);
      expect(
        state.resolveActiveIngredients(lines).map((e) => e.id).toList(),
        ['l1', 'l3'],
      );

      notifier.clearPantrySelection();
      expect(
        container
            .read(pantryChefNotifierProvider)
            .resolveActiveIngredients(lines),
        isEmpty,
      );

      notifier.selectAllPantryItems();
      expect(
        container
            .read(pantryChefNotifierProvider)
            .resolveActiveIngredients(lines)
            .length,
        3,
      );
    });
  });

  group('PantryChefService Prompt & Response Parsing', () {
    test('buildPrompt injects personalization, expiring items, locale, and active draft', () {
      final now = DateTime(2026, 11, 13);
      final draft = Recipe(
        id: 'draft_1',
        title: 'Garlic Chicken Skillet',
        description: 'Quick skillet chicken.',
        ingredients: const [
          Ingredient(
            id: 'i1',
            name: 'chicken breast',
            displayName: '300 g chicken breast',
            quantity: 300,
            unit: 'g',
          ),
        ],
        steps: const [
          recipe_step.Step(
            index: 0,
            instruction: 'Sear chicken in skillet.',
            timers: [300],
          ),
        ],
        authorId: 'chef_slera_ai',
        createdAt: now,
        servings: 3,
        sourceType: 'manual',
        originalLanguage: 'id',
        hardware: const ['Skillet'],
      );

      final prompt = PantryChefService.buildPrompt(
        pantryItems: [
          _makeLine(
            id: 'l1',
            name: 'Chicken Breast',
            qty: 300,
            unit: 'g',
            expirationExpected: DateTime(2026, 11, 14),
          ),
        ],
        isStrict: true,
        history: const [
          (role: 'user', text: 'Make dinner'),
          (role: 'chef', text: 'Here is Garlic Chicken Skillet'),
        ],
        userPrompt: 'Make it crispier using the air fryer',
        personalization: _samplePersonalization(),
        activeDraftRecipe: draft,
        locale: 'id',
        now: now,
      );

      expect(prompt, contains('STRICT PANTRY-ONLY MODE'));
      expect(prompt, contains('Chicken Breast (300 g) [EXPIRING SOON]'));
      expect(prompt, contains('Peanuts'));
      expect(prompt, contains('Pork'));
      expect(prompt, contains('Halal, High Protein'));
      expect(prompt, contains('Air Fryer, Skillet'));
      expect(prompt, contains('Household Servings Target: 3 servings'));
      expect(prompt, contains('Active Recipe Draft (for iterative tweaking):'));
      expect(prompt, contains('Garlic Chicken Skillet'));
      expect(prompt, contains('Indonesian (Bahasa Indonesia)'));
    });

    test('parseResponse parses standard Slera recipe draft with timers and private defaults', () {
      const rawJson = '''
```json
{
  "message": "Adjusted crispiness for Air Fryer at 3 servings.",
  "hasRecipe": true,
  "recipe": {
    "title": "Crispy Air Fryer Garlic Chicken",
    "description": "Juicy chicken glazed with garlic.",
    "servings": 3,
    "portionSize": "1 bowl (~280g)",
    "hardware": ["Air Fryer"],
    "notes": "Rest 2 minutes before slicing.",
    "ingredients": [
      {
        "name": "chicken breast",
        "displayName": "350 g chicken breast, cubed",
        "quantity": 350,
        "unit": "g",
        "note": "cubed"
      }
    ],
    "steps": [
      {
        "instruction": "Air fry at 190C until golden.",
        "timerSeconds": 720
      }
    ],
    "tags": ["Quick", "High Protein"]
  }
}
```
''';

      final response = PantryChefService.parseResponse(rawJson, locale: 'id');
      expect(response.message, 'Adjusted crispiness for Air Fryer at 3 servings.');
      expect(response.recipeCandidate, isNotNull);

      final recipe = response.recipeCandidate!;
      expect(recipe.title, 'Crispy Air Fryer Garlic Chicken');
      expect(recipe.servings, 3);
      expect(recipe.sourceType, 'manual');
      expect(recipe.visibility, 'private');
      expect(recipe.originalLanguage, 'id');
      expect(recipe.hardware, ['Air Fryer']);
      expect(recipe.portionSize, '1 bowl (~280g)');
      expect(recipe.notes, 'Rest 2 minutes before slicing.');
      expect(recipe.tags.first, 'Chef Slera');
      expect(recipe.steps.single.timers, [720]);
    });
  });

  group('PantryChefNotifier Confirmation & Persistence', () {
    test('confirmAndSaveRecipe saves a private manual recipe with persisted Firestore ID', () async {
      Recipe? capturedRecipe;
      var createCalls = 0;
      const user = AppUser(
        id: 'uid_42',
        email: 'cook@slera.app',
        displayName: 'Chef Budi',
      );

      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith((ref) => _FakeAuthNotifier(user)),
          createRecipeProvider.overrideWithValue(
            _FakeCreateRecipe((recipe) async {
              createCalls += 1;
              capturedRecipe = recipe;
              return 'firestore_recipe_99';
            }),
          ),
        ],
      );
      addTearDown(container.dispose);

      final draft = Recipe(
        id: 'pantry_chef_draft_1',
        title: 'Honey Garlic Tofu',
        description: 'Crispy tofu glazed in honey garlic sauce.',
        ingredients: const [
          Ingredient(
            id: 'i1',
            name: 'tofu',
            displayName: '250 g firm tofu',
            quantity: 250,
            unit: 'g',
          ),
        ],
        steps: const [
          recipe_step.Step(index: 0, instruction: 'Sear tofu.', timers: [240]),
        ],
        authorId: 'chef_slera_ai',
        createdAt: DateTime(2026, 11, 13),
        servings: 2,
        sourceType: 'manual',
        originalLanguage: 'en',
        visibility: 'private',
      );

      final notifier = container.read(pantryChefNotifierProvider.notifier);
      final saved = await notifier.confirmAndSaveRecipe(draft, locale: 'id');

      expect(saved, isNotNull);
      expect(saved!.id, 'firestore_recipe_99');
      expect(saved.authorId, 'uid_42');
      expect(saved.authorName, 'Chef Budi');
      expect(saved.sourceType, 'manual');
      expect(saved.visibility, 'private');
      expect(saved.originalLanguage, 'id');
      expect(capturedRecipe, isNotNull);
      expect(
        container
            .read(pantryChefNotifierProvider)
            .savedRecipesByCandidateId['pantry_chef_draft_1']
            ?.id,
        'firestore_recipe_99',
      );

      // Re-confirming the same candidate reuses the saved instance without recreating.
      final savedAgain = await notifier.confirmAndSaveRecipe(draft, locale: 'id');
      expect(savedAgain?.id, 'firestore_recipe_99');
      expect(createCalls, 1);
    });

    test('sendMessage meters AI credits and refunds on service failure', () async {
      const user = AppUser(id: 'uid_42', email: 'cook@slera.app');

      // 1. Denied credits blocks AI call
      final deniedCredits = _FakeAiCreditService(
        allow: false,
        denialReason: AiCreditDenialReason.insufficientCredits,
      );
      final chefSuccess = _FakePantryChefService();
      final deniedContainer = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith((ref) => _FakeAuthNotifier(user)),
          pantryLinesProvider.overrideWith((ref) => Stream.value(const [])),
          personalizationProvider.overrideWith(
            () => _FakePersonalizationNotifier(_samplePersonalization()),
          ),
          aiCreditServiceProvider.overrideWithValue(deniedCredits),
          pantryChefServiceProvider.overrideWithValue(chefSuccess),
        ],
      );
      addTearDown(deniedContainer.dispose);

      await deniedContainer
          .read(pantryChefNotifierProvider.notifier)
          .sendMessage('What can I cook?', insufficientCreditsText: 'Out of credits');
      expect(deniedCredits.spentActions, [AiCreditAction.pantryMealSuggestion]);
      expect(chefSuccess.calls, 0);
      final deniedMsg = deniedContainer.read(pantryChefNotifierProvider).messages.last;
      expect(deniedMsg.isError, isTrue);
      expect(deniedMsg.creditDenialReason, AiCreditDenialReason.insufficientCredits);

      // 2. Allowed spend + service failure triggers automatic refund
      final failingCredits = _FakeAiCreditService(allow: true);
      final chefFailing = _FakePantryChefService(shouldThrow: true);
      final failContainer = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith((ref) => _FakeAuthNotifier(user)),
          pantryLinesProvider.overrideWith((ref) => Stream.value(const [])),
          personalizationProvider.overrideWith(
            () => _FakePersonalizationNotifier(_samplePersonalization()),
          ),
          aiCreditServiceProvider.overrideWithValue(failingCredits),
          pantryChefServiceProvider.overrideWithValue(chefFailing),
        ],
      );
      addTearDown(failContainer.dispose);

      await failContainer
          .read(pantryChefNotifierProvider.notifier)
          .sendMessage('Make dinner');
      expect(chefFailing.calls, 1);
      expect(failingCredits.refundedSpends.length, 1);
      expect(failingCredits.refundedSpends.single?.action, AiCreditAction.pantryMealSuggestion);
    });
  });

  group('PantryChefSheet Widget Tests', () {
    testWidgets('renders Chef Slera UI with personalization pill, mode switch, and localized quick chips', (tester) async {
      final sampleLines = [
        _makeLine(id: 'l1', name: 'Eggs', qty: 4, unit: 'pcs'),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            pantryLinesProvider.overrideWith((ref) => Stream.value(sampleLines)),
            personalizationProvider.overrideWith(
              () => _FakePersonalizationNotifier(_samplePersonalization()),
            ),
          ],
          child: MaterialApp(
            theme: appLightTheme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: const Scaffold(
              body: PantryChefSheet(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Strict (Pantry Only)'), findsOneWidget);
      expect(find.text('Flexible (+Extras)'), findsOneWidget);
      expect(find.text('Profile active'), findsOneWidget);
      expect(find.text('Quick < 15m'), findsOneWidget);
      expect(find.text('Comfort Food'), findsOneWidget);
      expect(find.text('High Protein'), findsOneWidget);
      expect(find.text('Breakfast'), findsOneWidget);

      await tester.tap(find.text('Profile active'));
      await tester.pumpAndSettle();
      expect(find.text('Guest mode'), findsOneWidget);
    });
  });
}
