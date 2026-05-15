import 'package:flutter_riverpod/legacy.dart';
import '../../../recipe/domain/entities/recipe.dart';

class CookingState {
  const CookingState({
    this.recipe,
    this.currentStepIndex = 0,
    this.isTimerRunning = false,
    this.remainingSeconds = 0,
    this.checkedIngredients = const {},
  });

  final Recipe? recipe;
  final int currentStepIndex;
  final bool isTimerRunning;
  final int remainingSeconds;
  final Set<String> checkedIngredients;

  CookingState copyWith({
    Recipe? recipe,
    int? currentStepIndex,
    bool? isTimerRunning,
    int? remainingSeconds,
    Set<String>? checkedIngredients,
  }) {
    return CookingState(
      recipe: recipe ?? this.recipe,
      currentStepIndex: currentStepIndex ?? this.currentStepIndex,
      isTimerRunning: isTimerRunning ?? this.isTimerRunning,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      checkedIngredients: checkedIngredients ?? this.checkedIngredients,
    );
  }
}

class CookingNotifier extends StateNotifier<CookingState> {
  CookingNotifier() : super(const CookingState());

  void startCooking(Recipe recipe) {
    state = CookingState(
      recipe: recipe,
      currentStepIndex: 0,
      remainingSeconds: recipe.steps.isNotEmpty && recipe.steps[0].timers.isNotEmpty
          ? recipe.steps[0].timers[0]
          : 0,
      checkedIngredients: {},
    );
  }

  void toggleIngredient(String ingredientId) {
    final next = Set<String>.from(state.checkedIngredients);
    if (next.contains(ingredientId)) {
      next.remove(ingredientId);
    } else {
      next.add(ingredientId);
    }
    state = state.copyWith(checkedIngredients: next);
  }

  void nextStep() {
    if (state.recipe == null) return;
    if (state.currentStepIndex < state.recipe!.steps.length - 1) {
      final nextIndex = state.currentStepIndex + 1;
      state = state.copyWith(
        currentStepIndex: nextIndex,
        remainingSeconds: state.recipe!.steps[nextIndex].timers.isNotEmpty
            ? state.recipe!.steps[nextIndex].timers[0]
            : 0,
        isTimerRunning: false,
      );
    }
  }

  void previousStep() {
    if (state.recipe == null) return;
    if (state.currentStepIndex > 0) {
      final prevIndex = state.currentStepIndex - 1;
      state = state.copyWith(
        currentStepIndex: prevIndex,
        remainingSeconds: state.recipe!.steps[prevIndex].timers.isNotEmpty
            ? state.recipe!.steps[prevIndex].timers[0]
            : 0,
        isTimerRunning: false,
      );
    }
  }

  void toggleTimer() {
    state = state.copyWith(isTimerRunning: !state.isTimerRunning);
  }

  void setTimer(int seconds) {
    state = state.copyWith(remainingSeconds: seconds);
  }

  void tick() {
    if (state.isTimerRunning && state.remainingSeconds > 0) {
      state = state.copyWith(remainingSeconds: state.remainingSeconds - 1);
    } else if (state.remainingSeconds == 0) {
      state = state.copyWith(isTimerRunning: false);
    }
  }
}

final cookingProvider = StateNotifierProvider<CookingNotifier, CookingState>((ref) {
  return CookingNotifier();
});
