import 'package:flutter_riverpod/legacy.dart';
import '../../../recipe/domain/entities/recipe.dart';

class StepTimer {
  const StepTimer({
    required this.id,
    required this.duration,
    required this.remaining,
    this.isRunning = false,
  });

  final String id;
  final int duration;
  final int remaining;
  final bool isRunning;

  StepTimer copyWith({
    int? remaining,
    bool? isRunning,
  }) {
    return StepTimer(
      id: id,
      duration: duration,
      remaining: remaining ?? this.remaining,
      isRunning: isRunning ?? this.isRunning,
    );
  }
}

class CookingState {
  const CookingState({
    this.recipe,
    this.currentStepIndex = 0,
    this.timers = const [],
    this.checkedIngredients = const {},
  });

  final Recipe? recipe;
  final int currentStepIndex;
  final List<StepTimer> timers;
  final Set<String> checkedIngredients;

  CookingState copyWith({
    Recipe? recipe,
    int? currentStepIndex,
    List<StepTimer>? timers,
    Set<String>? checkedIngredients,
  }) {
    return CookingState(
      recipe: recipe ?? this.recipe,
      currentStepIndex: currentStepIndex ?? this.currentStepIndex,
      timers: timers ?? this.timers,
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
      timers: _createTimersForStep(recipe, 0),
      checkedIngredients: {},
    );
  }

  List<StepTimer> _createTimersForStep(Recipe recipe, int stepIndex) {
    if (recipe.steps.length <= stepIndex) return const [];
    final step = recipe.steps[stepIndex];
    return step.timers.asMap().entries.map((entry) {
      return StepTimer(
        id: 'step_${stepIndex}_timer_${entry.key}',
        duration: entry.value,
        remaining: entry.value,
      );
    }).toList();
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
        timers: _createTimersForStep(state.recipe!, nextIndex),
      );
    }
  }

  void previousStep() {
    if (state.recipe == null) return;
    if (state.currentStepIndex > 0) {
      final prevIndex = state.currentStepIndex - 1;
      state = state.copyWith(
        currentStepIndex: prevIndex,
        timers: _createTimersForStep(state.recipe!, prevIndex),
      );
    }
  }

  void toggleTimer(String timerId) {
    state = state.copyWith(
      timers: state.timers.map((t) {
        if (t.id != timerId) return t;
        return t.copyWith(isRunning: !t.isRunning);
      }).toList(),
    );
  }

  void setTimer(String timerId, int seconds) {
    state = state.copyWith(
      timers: state.timers.map((t) {
        if (t.id != timerId) return t;
        return t.copyWith(remaining: seconds);
      }).toList(),
    );
  }

  void tick() {
    state = state.copyWith(
      timers: state.timers.map((t) {
        if (t.isRunning && t.remaining > 0) {
          return t.copyWith(remaining: t.remaining - 1);
        } else if (t.remaining == 0) {
          return t.copyWith(isRunning: false);
        }
        return t;
      }).toList(),
    );
  }
}

final cookingProvider = StateNotifierProvider<CookingNotifier, CookingState>((ref) {
  return CookingNotifier();
});
