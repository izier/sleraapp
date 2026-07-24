import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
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
  });

  final String id;
  final String sender; // 'user' | 'chef'
  final String text;
  final DateTime timestamp;
  final Recipe? recipeCandidate;
}

class PantryChefState {
  const PantryChefState({
    this.isStrict = true,
    this.selectedPantryItemIds = const {},
    this.messages = const [],
    this.isGenerating = false,
  });

  final bool isStrict;
  final Set<String> selectedPantryItemIds;
  final List<PantryChefMessage> messages;
  final bool isGenerating;

  PantryChefState copyWith({
    bool? isStrict,
    Set<String>? selectedPantryItemIds,
    List<PantryChefMessage>? messages,
    bool? isGenerating,
  }) {
    return PantryChefState(
      isStrict: isStrict ?? this.isStrict,
      selectedPantryItemIds:
          selectedPantryItemIds ?? this.selectedPantryItemIds,
      messages: messages ?? this.messages,
      isGenerating: isGenerating ?? this.isGenerating,
    );
  }
}

final pantryChefNotifierProvider =
    StateNotifierProvider<PantryChefNotifier, PantryChefState>((ref) {
  return PantryChefNotifier(ref);
});

class PantryChefNotifier extends StateNotifier<PantryChefState> {
  PantryChefNotifier(this._ref) : super(const PantryChefState()) {
    _initInitialGreeting();
  }

  final Ref _ref;

  void _initInitialGreeting() {
    state = state.copyWith(
      messages: [
        PantryChefMessage(
          id: 'welcome_1',
          sender: 'chef',
          text:
              'Hello! I\'m Chef Slera. Tell me what kind of dish you\'re in the mood for, or ask me for recipe ideas using your selected pantry ingredients!',
          timestamp: DateTime.now(),
        ),
      ],
    );
  }

  void toggleMode(bool isStrict) {
    state = state.copyWith(isStrict: isStrict);
  }

  void togglePantryItem(String lineId) {
    final next = Set<String>.from(state.selectedPantryItemIds);
    if (next.contains(lineId)) {
      next.remove(lineId);
    } else {
      next.add(lineId);
    }
    state = state.copyWith(selectedPantryItemIds: next);
  }

  void selectAllPantryItems(List<PantryLine> allLines) {
    final ids = allLines
        .where((line) => line.effectiveConfidence >= 0.5)
        .map((line) => line.id)
        .toSet();
    state = state.copyWith(selectedPantryItemIds: ids);
  }

  Future<void> sendMessage(String userPrompt) async {
    final prompt = userPrompt.trim();
    if (prompt.isEmpty || state.isGenerating) return;

    final userMsg = PantryChefMessage(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}_user',
      sender: 'user',
      text: prompt,
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isGenerating: true,
    );

    try {
      final pantryLinesAsync = _ref.read(pantryLinesProvider);
      final allLines = pantryLinesAsync.value ?? [];

      final activePantryItems = allLines.where((line) {
        if (state.selectedPantryItemIds.isNotEmpty) {
          return state.selectedPantryItemIds.contains(line.id);
        }
        return line.effectiveConfidence >= 0.5;
      }).toList();

      final history = state.messages
          .map((m) => (role: m.sender, text: m.text))
          .toList();

      final chefService = _ref.read(pantryChefServiceProvider);
      final response = await chefService.chatWithChef(
        pantryItems: activePantryItems,
        isStrict: state.isStrict,
        history: history,
        userPrompt: prompt,
      );

      final chefMsg = PantryChefMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}_chef',
        sender: 'chef',
        text: response.message,
        timestamp: DateTime.now(),
        recipeCandidate: response.recipeCandidate,
      );

      state = state.copyWith(
        messages: [...state.messages, chefMsg],
        isGenerating: false,
      );
    } catch (e) {
      final errorMsg = PantryChefMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}_err',
        sender: 'chef',
        text:
            'I had a little trouble checking the recipe pantry instructions. Could you try asking me again?',
        timestamp: DateTime.now(),
      );

      state = state.copyWith(
        messages: [...state.messages, errorMsg],
        isGenerating: false,
      );
    }
  }

  Future<bool> saveRecipeToLibrary(Recipe recipeCandidate) async {
    try {
      final currentUser = _ref.read(authStateProvider).value;
      if (currentUser == null) return false;

      final recipeToSave = recipeCandidate.copyWith(
        authorId: currentUser.id,
        createdAt: DateTime.now(),
      );

      final createRecipe = _ref.read(createRecipeProvider);
      await createRecipe(recipeToSave);
      return true;
    } catch (e) {
      return false;
    }
  }
}
