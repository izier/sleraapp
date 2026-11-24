import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_service.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import '../../domain/entities/pantry_line.dart';
import 'pantry_providers.dart';

class PantryChefMessage {
  const PantryChefMessage({
    required this.id,
    required this.sender,
    required this.text,
    required this.timestamp,
    this.recipeCandidate,
    this.isError = false,
    this.retryPrompt,
    this.creditDenialReason,
  });

  final String id;
  final String sender; // 'user' | 'chef'
  final String text;
  final DateTime timestamp;
  final Recipe? recipeCandidate;
  final bool isError;
  final String? retryPrompt;
  final AiCreditDenialReason? creditDenialReason;
}

class PantryChefState {
  const PantryChefState({
    this.isStrict = true,
    this.usePersonalization = true,
    this.selectedPantryItemIds = const {},
    this.hasExplicitSelection = false,
    this.messages = const [],
    this.activeDraftRecipe,
    this.savedRecipesByCandidateId = const {},
    this.savingCandidateIds = const {},
    this.isGenerating = false,
  });

  final bool isStrict;
  final bool usePersonalization;
  final Set<String> selectedPantryItemIds;
  final bool hasExplicitSelection;
  final List<PantryChefMessage> messages;
  final Recipe? activeDraftRecipe;
  final Map<String, Recipe> savedRecipesByCandidateId;
  final Set<String> savingCandidateIds;
  final bool isGenerating;

  List<PantryLine> resolveActiveIngredients(List<PantryLine> inStockLines) {
    if (!hasExplicitSelection) {
      return inStockLines;
    }
    return inStockLines
        .where((line) => selectedPantryItemIds.contains(line.id))
        .toList();
  }

  bool isLineSelected(String lineId) {
    if (!hasExplicitSelection) return true;
    return selectedPantryItemIds.contains(lineId);
  }

  PantryChefState copyWith({
    bool? isStrict,
    bool? usePersonalization,
    Set<String>? selectedPantryItemIds,
    bool? hasExplicitSelection,
    List<PantryChefMessage>? messages,
    Recipe? activeDraftRecipe,
    bool clearActiveDraft = false,
    Map<String, Recipe>? savedRecipesByCandidateId,
    Set<String>? savingCandidateIds,
    bool? isGenerating,
  }) {
    return PantryChefState(
      isStrict: isStrict ?? this.isStrict,
      usePersonalization: usePersonalization ?? this.usePersonalization,
      selectedPantryItemIds:
          selectedPantryItemIds ?? this.selectedPantryItemIds,
      hasExplicitSelection: hasExplicitSelection ?? this.hasExplicitSelection,
      messages: messages ?? this.messages,
      activeDraftRecipe: clearActiveDraft
          ? null
          : (activeDraftRecipe ?? this.activeDraftRecipe),
      savedRecipesByCandidateId:
          savedRecipesByCandidateId ?? this.savedRecipesByCandidateId,
      savingCandidateIds: savingCandidateIds ?? this.savingCandidateIds,
      isGenerating: isGenerating ?? this.isGenerating,
    );
  }
}

final pantryChefNotifierProvider =
    StateNotifierProvider<PantryChefNotifier, PantryChefState>((ref) {
  return PantryChefNotifier(ref);
});

class PantryChefNotifier extends StateNotifier<PantryChefState> {
  PantryChefNotifier(this._ref) : super(const PantryChefState());

  final Ref _ref;
  int _msgSequence = 0;

  String _nextMessageId(String suffix) {
    _msgSequence += 1;
    return 'msg_${DateTime.now().microsecondsSinceEpoch}_${_msgSequence}_$suffix';
  }

  void ensureGreeting(String localizedGreeting) {
    if (state.messages.isNotEmpty) return;
    state = state.copyWith(
      messages: [
        PantryChefMessage(
          id: 'welcome_1',
          sender: 'chef',
          text: localizedGreeting,
          timestamp: DateTime.now(),
        ),
      ],
    );
  }

  void resetChat({String? localizedGreeting}) {
    final greeting = localizedGreeting?.trim();
    state = PantryChefState(
      isStrict: state.isStrict,
      usePersonalization: state.usePersonalization,
      selectedPantryItemIds: state.selectedPantryItemIds,
      hasExplicitSelection: state.hasExplicitSelection,
      messages: greeting != null && greeting.isNotEmpty
          ? [
              PantryChefMessage(
                id: _nextMessageId('welcome'),
                sender: 'chef',
                text: greeting,
                timestamp: DateTime.now(),
              ),
            ]
          : const [],
    );
  }

  void toggleMode(bool isStrict) {
    state = state.copyWith(isStrict: isStrict);
  }

  void togglePersonalization(bool enabled) {
    state = state.copyWith(usePersonalization: enabled);
  }

  void togglePantryItem(String lineId, List<PantryLine> inStockLines) {
    final next = state.hasExplicitSelection
        ? Set<String>.from(state.selectedPantryItemIds)
        : inStockLines.map((e) => e.id).toSet();

    if (next.contains(lineId)) {
      next.remove(lineId);
    } else {
      next.add(lineId);
    }

    final validIds = inStockLines.map((e) => e.id).toSet();
    final allSelected =
        validIds.isNotEmpty && next.length == validIds.length && next.containsAll(validIds);

    state = state.copyWith(
      selectedPantryItemIds: allSelected ? const {} : next,
      hasExplicitSelection: !allSelected,
    );
  }

  void selectAllPantryItems() {
    state = state.copyWith(
      selectedPantryItemIds: const {},
      hasExplicitSelection: false,
    );
  }

  void clearPantrySelection() {
    state = state.copyWith(
      selectedPantryItemIds: const {},
      hasExplicitSelection: true,
    );
  }

  Future<void> sendMessage(
    String userPrompt, {
    String locale = 'en',
    String? errorFallbackText,
    String? unauthenticatedErrorText,
    String? insufficientCreditsText,
    String? dailyGuardrailText,
    String? creditsUnavailableText,
  }) async {
    final prompt = userPrompt.trim();
    if (prompt.isEmpty || state.isGenerating) return;

    final user = _ref.read(authStateProvider).asData?.value;
    if (user == null) {
      final errMsg = PantryChefMessage(
        id: _nextMessageId('err'),
        sender: 'chef',
        text: unauthenticatedErrorText ??
            'Sign in first to ask Chef Slera.',
        timestamp: DateTime.now(),
        isError: true,
        creditDenialReason: AiCreditDenialReason.unauthenticated,
      );
      state = state.copyWith(messages: [...state.messages, errMsg]);
      return;
    }

    final historyBeforeSend = state.messages
        .where((m) => m.id != 'welcome_1' && !m.id.endsWith('_welcome') && !m.isError)
        .map((m) => (role: m.sender, text: m.text))
        .toList();

    final userMsg = PantryChefMessage(
      id: _nextMessageId('user'),
      sender: 'user',
      text: prompt,
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isGenerating: true,
    );

    AiCreditSpend? creditSpend;
    try {
      final creditResult = await _ref.read(aiCreditServiceProvider).spend(
            user: user,
            action: AiCreditAction.pantryMealSuggestion,
            sourceId: state.activeDraftRecipe?.id,
          );
      if (!creditResult.allowed) {
        final denialReason =
            creditResult.reason ?? AiCreditDenialReason.unavailable;
        final deniedText = switch (denialReason) {
          AiCreditDenialReason.insufficientCredits =>
            insufficientCreditsText ?? 'Not enough AI credits for this action.',
          AiCreditDenialReason.dailyGuardrail =>
            dailyGuardrailText ??
                "Today's AI safety limit has been reached. Try again tomorrow.",
          AiCreditDenialReason.unauthenticated =>
            unauthenticatedErrorText ?? 'Sign in first to ask Chef Slera.',
          _ =>
            creditsUnavailableText ??
                'AI credits are temporarily unavailable. Please try again soon.',
        };
        final errMsg = PantryChefMessage(
          id: _nextMessageId('err'),
          sender: 'chef',
          text: deniedText,
          timestamp: DateTime.now(),
          isError: true,
          creditDenialReason: denialReason,
          retryPrompt: denialReason == AiCreditDenialReason.unavailable
              ? prompt
              : null,
        );
        state = state.copyWith(
          messages: [...state.messages, errMsg],
          isGenerating: false,
        );
        return;
      }
      creditSpend = creditResult.spend;

      final allLines = _ref.read(pantryLinesProvider).value ?? const [];
      final inStockLines = allLines
          .where((line) => line.effectiveConfidence >= 0.5)
          .toList();
      final activePantryItems = state.resolveActiveIngredients(inStockLines);

      final personalization = state.usePersonalization
          ? _ref.read(personalizationProvider).asData?.value
          : null;

      final chefService = _ref.read(pantryChefServiceProvider);
      final response = await chefService.chatWithChef(
        pantryItems: activePantryItems,
        isStrict: state.isStrict,
        history: historyBeforeSend,
        userPrompt: prompt,
        personalization: personalization,
        activeDraftRecipe: state.activeDraftRecipe,
        locale: locale,
      );

      final chefMsg = PantryChefMessage(
        id: _nextMessageId('chef'),
        sender: 'chef',
        text: response.message,
        timestamp: DateTime.now(),
        recipeCandidate: response.recipeCandidate,
      );

      state = state.copyWith(
        messages: [...state.messages, chefMsg],
        activeDraftRecipe: response.recipeCandidate ?? state.activeDraftRecipe,
        isGenerating: false,
      );
    } catch (_) {
      await _ref.read(aiCreditServiceProvider).refund(creditSpend);
      final errorMsg = PantryChefMessage(
        id: _nextMessageId('err'),
        sender: 'chef',
        text: errorFallbackText ??
            'I had a little trouble checking the recipe pantry instructions. Could you try asking me again?',
        timestamp: DateTime.now(),
        isError: true,
        retryPrompt: prompt,
      );

      state = state.copyWith(
        messages: [...state.messages, errorMsg],
        isGenerating: false,
      );
    }
  }

  /// Finalizes an AI recipe draft into a standard private personal Slera [Recipe]
  /// stored in Firestore so it can be cooked or opened directly in [RecipeEditorPage].
  Future<Recipe?> confirmAndSaveRecipe(
    Recipe recipeCandidate, {
    required String locale,
  }) async {
    final alreadySaved = state.savedRecipesByCandidateId[recipeCandidate.id];
    if (alreadySaved != null) return alreadySaved;
    if (state.savingCandidateIds.contains(recipeCandidate.id)) return null;

    state = state.copyWith(
      savingCandidateIds: {...state.savingCandidateIds, recipeCandidate.id},
    );

    try {
      final currentUser = _ref.read(authStateProvider).value;
      if (currentUser == null) {
        return null;
      }

      final tags = <String>[
        ...recipeCandidate.tags.where((t) => t.trim().isNotEmpty),
      ];
      if (!tags.any((t) => t.toLowerCase() == 'chef slera')) {
        tags.insert(0, 'Chef Slera');
      }

      final normalizedLang = locale.trim().isEmpty
          ? recipeCandidate.originalLanguage
          : locale.trim();

      final recipeToSave = recipeCandidate.copyWith(
        authorId: currentUser.id,
        authorName: currentUser.displayName,
        createdAt: DateTime.now(),
        sourceType: 'manual',
        visibility: 'private',
        originalLanguage: normalizedLang,
        tags: tags,
      );

      final createRecipe = _ref.read(createRecipeProvider);
      final persistedId = await createRecipe(recipeToSave);
      final finalId = persistedId.trim().isNotEmpty ? persistedId : recipeToSave.id;
      final savedRecipe = recipeToSave.copyWith(id: finalId);

      final nextSaved = Map<String, Recipe>.from(state.savedRecipesByCandidateId)
        ..[recipeCandidate.id] = savedRecipe;

      state = state.copyWith(
        savedRecipesByCandidateId: nextSaved,
      );
      return savedRecipe;
    } catch (_) {
      return null;
    } finally {
      final nextSaving = Set<String>.from(state.savingCandidateIds)
        ..remove(recipeCandidate.id);
      state = state.copyWith(savingCandidateIds: nextSaving);
    }
  }
}
