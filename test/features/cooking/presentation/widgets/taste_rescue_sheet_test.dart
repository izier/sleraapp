import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Step;
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/core/monetization/ai_credit_service.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/cooking/domain/entities/taste_rescue_item.dart';
import 'package:slera/features/cooking/presentation/widgets/taste_rescue_sheet.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_providers.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/services/ai/ai_providers.dart';
import 'package:slera/services/ai/taste_rescue_ai_service.dart';

class _FakeAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  _FakeAuthNotifier(AppUser? user) : super(AsyncValue.data(user));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeTasteCreditService implements AiCreditService {
  _FakeTasteCreditService({required this.allow});

  final bool allow;
  final List<AiCreditAction> spent = [];
  final List<AiCreditSpend?> refunded = [];

  @override
  Future<AiCreditSpendResult> spend({
    required AppUser user,
    required AiCreditAction action,
    String? sourceId,
  }) async {
    spent.add(action);
    if (!allow) {
      return AiCreditSpendResult.denied(
        action: action,
        reason: AiCreditDenialReason.insufficientCredits,
      );
    }
    return AiCreditSpendResult.allowed(
      action: action,
      cost: 1,
      spend: AiCreditSpend(
        accountId: 'user_${user.id}',
        periodId: '2026-11',
        ledgerId: 'led_taste_1',
        action: action,
        cost: 1,
      ),
    );
  }

  @override
  Future<void> refund(AiCreditSpend? spend) async {
    refunded.add(spend);
  }
}

class _FakeTasteRescueAiService implements TasteRescueAiService {
  _FakeTasteRescueAiService({this.returnFallback = false});

  final bool returnFallback;
  int calls = 0;

  @override
  Future<TasteRescueAiResponse> diagnoseAndRescue(
    TasteRescueAiRequest request,
  ) async {
    calls++;
    if (returnFallback) {
      return TasteRescueAiResponse.fallback(isIndonesian: false);
    }
    return const TasteRescueAiResponse(
      summary: 'Stir in a teaspoon of lime juice.',
      actionSteps: ['Turn down heat', 'Add lime juice'],
      pantryRemedyUsed: 'Fresh Lemon',
      culinaryReasoning: 'Acid balances salt.',
    );
  }
}

void main() {
  final now = DateTime(2026, 8, 15);
  final testRecipe = Recipe(
    id: 'test_recipe_1',
    title: 'Beef Rendang',
    description: 'Slow-cooked rich beef rendang',
    authorId: 'user_1',
    servings: 4,
    createdAt: now,
    originalLanguage: 'id',
    sourceType: 'manual',
    ingredients: const [
      Ingredient(
        id: 'i1',
        name: 'beef',
        displayName: '500g Beef',
        quantity: 500,
        unit: 'g',
      ),
      Ingredient(
        id: 'i2',
        name: 'coconut milk',
        displayName: '400ml Coconut Milk',
        quantity: 400,
        unit: 'ml',
      ),
    ],
    steps: const [
      Step(
        index: 0,
        instruction: 'Sear the beef and aromatics until fragrant',
      ),
      Step(
        index: 1,
        instruction: 'Pour in coconut milk and simmer for 2 hours',
      ),
    ],
  );

  final testPantryLines = [
    PantryLine(
      id: 'line_lemon',
      householdId: 'h1',
      displayName: 'Fresh Lemon',
      quantityValue: 2,
      quantityUnit: 'pcs',
      unitFamily: UnitFamily.count,
      quantityConfidence: 0.9,
      identityConfidence: 0.9,
      ingredientId: 'lemon',
      lastEventAt: DateTime.now(),
      lastUpdatedAt: DateTime.now(),
    ),
    PantryLine(
      id: 'line_butter',
      householdId: 'h1',
      displayName: 'Unsalted Butter',
      quantityValue: 200,
      quantityUnit: 'g',
      unitFamily: UnitFamily.mass,
      quantityConfidence: 0.85,
      identityConfidence: 0.85,
      ingredientId: 'butter',
      lastEventAt: DateTime.now(),
      lastUpdatedAt: DateTime.now(),
    ),
  ];

  testWidgets('TasteRescueSheet renders category chips and instant solutions', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pantryLinesProvider.overrideWith((ref) => Stream.value(testPantryLines)),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: TasteRescueSheet(
              recipe: testRecipe,
              currentStepIndex: 0,
              initialProblem: TasteRescueProblem.tooSalty,
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Instant Fixes'), findsOneWidget);
    expect(find.text('Ask AI Chef'), findsOneWidget);
    expect(find.text('Too Salty'), findsOneWidget);
    expect(find.text('Too Spicy / Hot'), findsOneWidget);
    expect(find.text('Add Fresh Acid (Lemon or Vinegar)'), findsOneWidget);
    expect(find.text('Quickest Fix'), findsOneWidget);
    expect(find.text('In Your Pantry: Fresh Lemon'), findsOneWidget);
  });

  testWidgets('TasteRescueSheet switches category when chip is tapped', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pantryLinesProvider.overrideWith((ref) => Stream.value(testPantryLines)),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: TasteRescueSheet(
              recipe: testRecipe,
              currentStepIndex: 0,
              initialProblem: TasteRescueProblem.tooSalty,
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.text('Too Spicy / Hot'));
    await tester.pumpAndSettle();

    expect(find.text('Add Dairy or Casein Proteins'), findsOneWidget);
    expect(find.text('Balance with Sugar or Honey'), findsOneWidget);
  });

  testWidgets('TasteRescueSheet switches to AI Chef tab and renders input form', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pantryLinesProvider.overrideWith((ref) => Stream.value(testPantryLines)),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: TasteRescueSheet(
              recipe: testRecipe,
              currentStepIndex: 0,
              initialProblem: TasteRescueProblem.tooSalty,
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.text('Ask AI Chef'));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Get AI Rescue Solution'), findsOneWidget);
  });

  testWidgets('TasteRescueSheet meters AI diagnosis and blocks when credits are denied', (tester) async {
    const user = AppUser(id: 'u_1', email: 'u1@slera.app');
    final creditService = _FakeTasteCreditService(allow: false);
    final aiService = _FakeTasteRescueAiService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => _FakeAuthNotifier(user)),
          pantryLinesProvider.overrideWith((ref) => Stream.value(testPantryLines)),
          aiCreditServiceProvider.overrideWithValue(creditService),
          tasteRescueAiServiceProvider.overrideWithValue(aiService),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: TasteRescueSheet(
              recipe: testRecipe,
              currentStepIndex: 0,
              initialProblem: TasteRescueProblem.tooSalty,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ask AI Chef'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Soup is too salty');
    await tester.tap(find.text('Get AI Rescue Solution'));
    await tester.pumpAndSettle();

    expect(creditService.spent, [AiCreditAction.tasteRescueAi]);
    expect(aiService.calls, 0);
    expect(find.text('Not enough Slera Sparks for this action.'), findsOneWidget);
    expect(find.text('View plan options'), findsOneWidget);
  });

  testWidgets('TasteRescueSheet refunds credit automatically when AI returns fallback', (tester) async {
    const user = AppUser(id: 'u_1', email: 'u1@slera.app');
    final creditService = _FakeTasteCreditService(allow: true);
    final aiService = _FakeTasteRescueAiService(returnFallback: true);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => _FakeAuthNotifier(user)),
          pantryLinesProvider.overrideWith((ref) => Stream.value(testPantryLines)),
          aiCreditServiceProvider.overrideWithValue(creditService),
          tasteRescueAiServiceProvider.overrideWithValue(aiService),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: TasteRescueSheet(
              recipe: testRecipe,
              currentStepIndex: 0,
              initialProblem: TasteRescueProblem.tooSalty,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ask AI Chef'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Sauce is burnt');
    await tester.tap(find.text('Get AI Rescue Solution'));
    await tester.pumpAndSettle();

    expect(creditService.spent, [AiCreditAction.tasteRescueAi]);
    expect(aiService.calls, 1);
    expect(creditService.refunded.length, 1);
    expect(creditService.refunded.single?.action, AiCreditAction.tasteRescueAi);
  });
}
