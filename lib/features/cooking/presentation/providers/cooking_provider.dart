import 'dart:async';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/domain/services/pantry_canonical.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../recipe/data/models/recipe_model.dart';

class StepTimer {

  factory StepTimer.fromMap(Map<String, dynamic> map) {
    return StepTimer(
      id: map['id'] ?? '',
      duration: map['duration'] ?? 0,
      remaining: map['remaining'] ?? 0,
      isRunning: map['isRunning'] ?? false,
    );
  }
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

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'duration': duration,
      'remaining': remaining,
      'isRunning': isRunning,
    };
  }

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
  CookingNotifier(this.ref) : super(const CookingState()) {
    _init();
  }
  final Ref ref;
  StreamSubscription? _sessionSubscription;
  Timer? _ticker;

  void _init() {
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => tick());
    
    ref.listen(authStateProvider, (previous, next) {
      final user = next.value;
      if (user != null) {
        _subscribeToSession(user.id);
      } else {
        _sessionSubscription?.cancel();
        state = const CookingState();
      }
    });
  }

  void _subscribeToSession(String userId) {
    _sessionSubscription?.cancel();
    _sessionSubscription = FirebaseFirestore.instance
        .collection('active_cooking_sessions')
        .doc(userId)
        .snapshots()
        .listen((doc) async {
      if (!doc.exists) {
        if (state.recipe != null) {
          state = const CookingState();
        }
        return;
      }

      final data = doc.data()!;
      final recipeId = data['recipeId'] as String;
      
      // Only reload if recipe changed or local state is empty
      if (state.recipe?.id != recipeId) {
        final recipeDoc = await FirebaseFirestore.instance.collection('recipes').doc(recipeId).get();
        if (recipeDoc.exists) {
          final recipe = RecipeModel.fromMap(recipeDoc.id, recipeDoc.data()!);
          state = CookingState(
            recipe: recipe,
            currentStepIndex: data['currentStepIndex'] ?? 0,
            timers: (data['timers'] as List? ?? []).map((t) => StepTimer.fromMap(t)).toList(),
            checkedIngredients: Set<String>.from(data['checkedIngredients'] ?? []),
          );
        }
      } else {
        // Sync progress fields
        state = state.copyWith(
          currentStepIndex: data['currentStepIndex'] ?? 0,
          timers: (data['timers'] as List? ?? []).map((t) => StepTimer.fromMap(t)).toList(),
          checkedIngredients: Set<String>.from(data['checkedIngredients'] ?? []),
        );
      }
    });
  }

  Future<void> _persist() async {
    final user = ref.read(authStateProvider).value;
    final recipe = state.recipe;
    if (user == null || recipe == null) return;

    await FirebaseFirestore.instance.collection('active_cooking_sessions').doc(user.id).set({
      'recipeId': recipe.id,
      'currentStepIndex': state.currentStepIndex,
      'timers': state.timers.map((t) => t.toMap()).toList(),
      'checkedIngredients': state.checkedIngredients.toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  void startCooking(Recipe recipe) {
    if (state.recipe?.id == recipe.id) return;

    state = CookingState(
      recipe: recipe,
      currentStepIndex: 0,
      timers: _createTimersForStep(recipe, 0),
      checkedIngredients: {},
    );
    _persist();
  }

  Future<void> finishCooking() async {
    final recipe = state.recipe;
    final user = ref.read(authStateProvider).value;
    if (recipe == null || user == null) return;

    final batch = FirebaseFirestore.instance.batch();

    // 1. Remove from active sessions
    batch.delete(FirebaseFirestore.instance.collection('active_cooking_sessions').doc(user.id));

    // 2. Remove from plans
    final planDoc = FirebaseFirestore.instance
        .collection('users')
        .doc(user.id)
        .collection('cooking_plans')
        .doc(recipe.id);
    batch.delete(planDoc);
    batch.update(FirebaseFirestore.instance.collection('recipes').doc(recipe.id), {
      'plans.${user.id}': FieldValue.delete(),
    });

    // 3. Add to cooking history
    final historyRef = FirebaseFirestore.instance.collection('cooking_history').doc();
    batch.set(historyRef, {
      'userId': user.id,
      'recipeId': recipe.id,
      'recipeTitle': recipe.title,
      'completedAt': FieldValue.serverTimestamp(),
    });

    // 4. Pantry Reduction Logic
    try {
      final pantryLines = await ref.read(pantryLinesProvider.future);
      for (final ingredient in recipe.ingredients) {
        final canonicalId = PantryCanonicalIds.localFromDisplayName(ingredient.name);
        final pantryLine = pantryLines.cast<PantryLine?>().firstWhere((l) => l?.id == canonicalId, orElse: () => null);

        if (pantryLine != null) {
          final lineRef = FirebaseFirestore.instance
              .collection('users')
              .doc(user.id)
              .collection('pantry_lines')
              .doc(canonicalId);

          if (ingredient.unit.toLowerCase() == pantryLine.quantityUnit.toLowerCase()) {
            // Units match: Subtract quantity
            final newQty = (pantryLine.quantityValue - ingredient.quantity).clamp(0.0, double.infinity);
            batch.update(lineRef, {
              'quantity.value': newQty,
              'lastUpdatedAt': FieldValue.serverTimestamp(),
            });
          } else {
            // Units mismatch: Reduce confidence by 20%
            batch.update(lineRef, {
              'identityConfidence': (pantryLine.identityConfidence * 0.8).clamp(0.0, 1.0),
              'quantityConfidence': (pantryLine.quantityConfidence * 0.8).clamp(0.0, 1.0),
              'lastUpdatedAt': FieldValue.serverTimestamp(),
            });
          }
        }
      }
    } catch (e) {
      if (kDebugMode) print('[CookingNotifier] Pantry reduction error: $e');
    }

    await batch.commit();

    state = const CookingState();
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
    _persist();
  }

  void nextStep() {
    if (state.recipe == null) return;
    if (state.currentStepIndex < state.recipe!.steps.length - 1) {
      final nextIndex = state.currentStepIndex + 1;
      state = state.copyWith(
        currentStepIndex: nextIndex,
        timers: _createTimersForStep(state.recipe!, nextIndex),
      );
      _persist();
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
      _persist();
    }
  }

  void toggleTimer(String timerId) {
    state = state.copyWith(
      timers: state.timers.map((t) {
        if (t.id != timerId) return t;
        return t.copyWith(isRunning: !t.isRunning);
      }).toList(),
    );
    _persist();
  }

  void setTimer(String timerId, int seconds) {
    state = state.copyWith(
      timers: state.timers.map((t) {
        if (t.id != timerId) return t;
        return t.copyWith(remaining: seconds);
      }).toList(),
    );
    _persist();
  }

  void resetTimer(String timerId) {
    state = state.copyWith(
      timers: state.timers.map((t) {
        if (t.id != timerId) return t;
        return t.copyWith(remaining: t.duration, isRunning: false);
      }).toList(),
    );
    _persist();
  }

  Future<void> cancelCooking() async {
    final user = ref.read(authStateProvider).value;
    final recipe = state.recipe;
    if (user == null) return;

    final batch = FirebaseFirestore.instance.batch();
    batch.delete(FirebaseFirestore.instance.collection('active_cooking_sessions').doc(user.id));

    if (recipe != null) {
      final planDoc = FirebaseFirestore.instance
          .collection('users')
          .doc(user.id)
          .collection('cooking_plans')
          .doc(recipe.id);
      batch.delete(planDoc);
      batch.update(FirebaseFirestore.instance.collection('recipes').doc(recipe.id), {
        'plans.${user.id}': FieldValue.delete(),
      });
    }

    await batch.commit();
    state = const CookingState();
  }

  void tick() {
    if (state.timers.isEmpty || state.timers.every((t) => !t.isRunning)) return;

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
    // Note: We don't persist on every tick to avoid Firestore spam
    // If we want high reliability, we could throttle persistence
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _sessionSubscription?.cancel();
    super.dispose();
  }
}

final cookingProvider = StateNotifierProvider<CookingNotifier, CookingState>((ref) {
  return CookingNotifier(ref);
});

final cookingPipOffsetProvider = StateProvider<Offset?>((ref) => null);

final cookingPipVisibleProvider = StateProvider<bool>((ref) => true);

final isCookingPageActiveProvider = StateProvider<bool>((ref) => false);

final cookCountProvider = StreamProvider.family<int, String>((ref, recipeId) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(0);

  return FirebaseFirestore.instance
      .collection('cooking_history')
      .where('userId', isEqualTo: user.id)
      .where('recipeId', isEqualTo: recipeId)
      .snapshots()
      .map((s) => s.docs.length);
});
