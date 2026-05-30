import 'dart:async';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../../features/activity/domain/entities/user_notification.dart';
import '../../../../services/firebase/notification_service.dart';
import '../../../../shared/utils/unit_converter.dart';
import '../../../pantry/domain/services/pantry_ingredient.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/data/models/recipe_model.dart';

const Object _unset = Object();

class StepTimer {
  const StepTimer({
    required this.id,
    required this.duration,
    required this.remaining,
    this.isRunning = false,
    this.startTime,
    this.remainingAtStart,
  });

  factory StepTimer.fromMap(Map<String, dynamic> map) {
    return StepTimer(
      id: map['id'] ?? '',
      duration: map['duration'] ?? 0,
      remaining: map['remaining'] ?? 0,
      isRunning: map['isRunning'] ?? false,
      startTime: map['startTime'] != null
          ? (map['startTime'] as Timestamp).toDate()
          : null,
      remainingAtStart: map['remainingAtStart'],
    );
  }

  final String id;
  final int duration;
  final int remaining;
  final bool isRunning;
  final DateTime? startTime;
  final int? remainingAtStart;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'duration': duration,
      'remaining': remaining,
      'isRunning': isRunning,
      'startTime': startTime != null ? Timestamp.fromDate(startTime!) : null,
      'remainingAtStart': remainingAtStart,
    };
  }

  StepTimer copyWith({
    int? remaining,
    bool? isRunning,
    Object? startTime = _unset,
    Object? remainingAtStart = _unset,
  }) {
    return StepTimer(
      id: id,
      duration: duration,
      remaining: remaining ?? this.remaining,
      isRunning: isRunning ?? this.isRunning,
      startTime: identical(startTime, _unset)
          ? this.startTime
          : startTime as DateTime?,
      remainingAtStart: identical(remainingAtStart, _unset)
          ? this.remainingAtStart
          : remainingAtStart as int?,
    );
  }

  int get currentRemaining {
    if (!isRunning || startTime == null || remainingAtStart == null) {
      return remaining;
    }
    final elapsed = DateTime.now().difference(startTime!).inSeconds;
    return (remainingAtStart! - elapsed).clamp(0, duration);
  }
}

class RecipeCookingState {
  const RecipeCookingState({
    required this.recipe,
    this.currentStepIndex = 0,
    this.timers = const [],
    this.checkedIngredients = const {},
    this.adjustedQuantities = const {},
    required this.updatedAt,
    this.alarmActive = false,
  });

  final Recipe recipe;
  final int currentStepIndex;
  final List<StepTimer> timers;
  final Set<String> checkedIngredients;
  final Map<String, double> adjustedQuantities;
  final DateTime updatedAt;
  final bool alarmActive;

  RecipeCookingState copyWith({
    Recipe? recipe,
    int? currentStepIndex,
    List<StepTimer>? timers,
    Set<String>? checkedIngredients,
    Map<String, double>? adjustedQuantities,
    DateTime? updatedAt,
    bool? alarmActive,
  }) {
    return RecipeCookingState(
      recipe: recipe ?? this.recipe,
      currentStepIndex: currentStepIndex ?? this.currentStepIndex,
      timers: timers ?? this.timers,
      checkedIngredients: checkedIngredients ?? this.checkedIngredients,
      adjustedQuantities: adjustedQuantities ?? this.adjustedQuantities,
      updatedAt: updatedAt ?? this.updatedAt,
      alarmActive: alarmActive ?? this.alarmActive,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'recipeId': recipe.id,
      'currentStepIndex': currentStepIndex,
      'timers': timers.map((t) => t.toMap()).toList(),
      'checkedIngredients': checkedIngredients.toList(),
      'adjustedQuantities': adjustedQuantities,
      'updatedAt': Timestamp.fromDate(updatedAt),
      'alarmActive': alarmActive,
    };
  }
}

class CookingState {
  const CookingState({this.sessions = const {}, this.activeRecipeId});

  final Map<String, RecipeCookingState> sessions;
  final String? activeRecipeId;

  RecipeCookingState? get activeSession =>
      activeRecipeId != null ? sessions[activeRecipeId] : null;

  CookingState copyWith({
    Map<String, RecipeCookingState>? sessions,
    Object? activeRecipeId = _unset,
  }) {
    return CookingState(
      sessions: sessions ?? this.sessions,
      activeRecipeId: identical(activeRecipeId, _unset)
          ? this.activeRecipeId
          : activeRecipeId as String?,
    );
  }
}

class CookingCompletionResult {
  const CookingCompletionResult({
    required this.historyId,
    required this.pantryChanged,
  });

  final String historyId;
  final bool pantryChanged;
}

class _CookingPantryDeductionInput {
  const _CookingPantryDeductionInput({
    required this.lineId,
    required this.ingredientId,
    required this.displayName,
    required this.quantity,
    required this.unit,
  });

  final String lineId;
  final String ingredientId;
  final String displayName;
  final double quantity;
  final String unit;
}

class CookingNotifier extends StateNotifier<CookingState> {
  CookingNotifier(this.ref) : super(const CookingState()) {
    _init();
  }
  final Ref ref;
  StreamSubscription? _sessionsSubscription;
  Timer? _ticker;

  void _init() {
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => tick());

    ref.listen(authStateProvider, (previous, next) {
      final user = next.value;
      if (user != null) {
        _subscribeToSessions(user.id);
      } else {
        _sessionsSubscription?.cancel();
        state = const CookingState();
      }
    });
  }

  void _subscribeToSessions(String userId) {
    _sessionsSubscription?.cancel();
    _sessionsSubscription = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('active_cooking_sessions')
        .snapshots()
        .listen((snapshot) async {
          final nextSessions = Map<String, RecipeCookingState>.from(
            state.sessions,
          );
          bool changed = false;

          // 1. Handle removals
          final existingIds = snapshot.docs.map((d) => d.id).toSet();
          nextSessions.removeWhere((id, _) {
            if (!existingIds.contains(id)) {
              changed = true;
              return true;
            }
            return false;
          });

          // 2. Handle updates/additions
          for (final doc in snapshot.docs) {
            final data = doc.data();
            final recipeId = doc.id;
            final updatedAt =
                (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now();

            final current = nextSessions[recipeId];

            // If we don't have it or it's newer from remote
            if (current == null || updatedAt.isAfter(current.updatedAt)) {
              final parentRecipeId = recipeId.contains('_var_')
                  ? recipeId.split('_var_').first
                  : recipeId;
              final recipeDoc = await FirebaseFirestore.instance
                  .collection('recipes')
                  .doc(parentRecipeId)
                  .get();

              if (recipeDoc.exists) {
                Recipe recipe = RecipeModel.fromMap(
                  recipeDoc.id,
                  recipeDoc.data(),
                );

                // If it's a variation, extract it
                if (recipeId.contains('_var_')) {
                  final varKey = recipeId.split('_var_').last;
                  if (recipe.variations.containsKey(varKey)) {
                    recipe = recipe.variations[varKey]!;
                  }
                }

                nextSessions[recipeId] = RecipeCookingState(
                  recipe: recipe,
                  currentStepIndex: data['currentStepIndex'] ?? 0,
                  timers: (data['timers'] as List? ?? [])
                      .map((t) => StepTimer.fromMap(t))
                      .toList(),
                  checkedIngredients: Set<String>.from(
                    data['checkedIngredients'] ?? [],
                  ),
                  adjustedQuantities: Map<String, double>.from(
                    data['adjustedQuantities'] ?? {},
                  ),
                  updatedAt: updatedAt,
                  alarmActive: data['alarmActive'] ?? false,
                );
                changed = true;
              }
            }
          }

          if (changed) {
            state = state.copyWith(
              sessions: nextSessions,
              activeRecipeId:
                  state.activeRecipeId ??
                  (nextSessions.isNotEmpty ? nextSessions.keys.first : null),
            );
          }
        });
  }

  Future<void> _persist(String recipeId) async {
    final user = ref.read(authStateProvider).value;
    final session = state.sessions[recipeId];
    if (user == null || session == null) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.id)
        .collection('active_cooking_sessions')
        .doc(recipeId)
        .set(session.toMap());
  }

  void startCooking(Recipe recipe) {
    final existing = state.sessions[recipe.id];
    if (existing != null) {
      state = state.copyWith(activeRecipeId: recipe.id);
      return;
    }

    final newSession = RecipeCookingState(
      recipe: recipe,
      currentStepIndex: 0,
      timers: _createTimersForStep(recipe, 0),
      checkedIngredients: {},
      updatedAt: DateTime.now(),
    );

    state = state.copyWith(
      sessions: {...state.sessions, recipe.id: newSession},
      activeRecipeId: recipe.id,
    );
    _persist(recipe.id);
  }

  Future<CookingCompletionResult?> finishCooking(
    String recipeId, {
    Map<String, double>? adjustments,
  }) async {
    final session = state.sessions[recipeId];
    final user = ref.read(authStateProvider).value;
    if (session == null || user == null) return null;

    final recipe = session.recipe;
    final firestore = FirebaseFirestore.instance;
    final parentRecipeId = recipeId.contains('_var_')
        ? recipeId.split('_var_').first
        : recipeId;

    final activeSessionRef = firestore
        .collection('users')
        .doc(user.id)
        .collection('active_cooking_sessions')
        .doc(recipeId);
    final planDoc = firestore
        .collection('users')
        .doc(user.id)
        .collection('cooking_plans')
        .doc(recipeId);
    final recipeRef = firestore.collection('recipes').doc(parentRecipeId);
    final historyRef = firestore.collection('cooking_history').doc();
    final householdId = user.currentHouseholdId;
    final effectiveAdjustments = adjustments ?? session.adjustedQuantities;
    final useReviewSelection = adjustments != null;
    final deductionInputs = <_CookingPantryDeductionInput>[];

    for (final ingredient in recipe.ingredients) {
      final wasUsed = useReviewSelection
          ? effectiveAdjustments.containsKey(ingredient.id)
          : session.checkedIngredients.contains(ingredient.id) ||
                effectiveAdjustments.containsKey(ingredient.id);
      if (!wasUsed) continue;

      final lineId = PantryIngredientIds.localFromDisplayName(ingredient.name);
      if (lineId.isEmpty || lineId == 'unknown_ingredient') continue;

      deductionInputs.add(
        _CookingPantryDeductionInput(
          lineId: lineId,
          ingredientId: ingredient.id,
          displayName: ingredient.name,
          quantity: effectiveAdjustments[ingredient.id] ?? ingredient.quantity,
          unit: ingredient.unit,
        ),
      );
    }

    final result = await firestore.runTransaction<CookingCompletionResult>((
      transaction,
    ) async {
      final lineRefs = <String, DocumentReference<Map<String, dynamic>>>{};
      if (householdId != null && householdId.isNotEmpty) {
        for (final input in deductionInputs) {
          lineRefs.putIfAbsent(
            input.lineId,
            () => firestore
                .collection('households')
                .doc(householdId)
                .collection('pantry_lines')
                .doc(input.lineId),
          );
        }
      }

      final lineSnapshots = <String, DocumentSnapshot<Map<String, dynamic>>>{};
      for (final entry in lineRefs.entries) {
        lineSnapshots[entry.key] = await transaction.get(entry.value);
      }

      final pantryRestorations = <Map<String, dynamic>>[];
      final pantryDeductions = <Map<String, dynamic>>[];
      final workingLines = <String, Map<String, dynamic>>{};

      for (final entry in lineSnapshots.entries) {
        final snapshot = entry.value;
        if (!snapshot.exists) continue;
        final data = snapshot.data();
        if (data == null) continue;
        workingLines[entry.key] = _deepCopyLineData(data);
        pantryRestorations.add({
          'lineId': entry.key,
          'data': _deepCopyLineData(data),
        });
      }

      for (final input in deductionInputs) {
        final lineData = workingLines[input.lineId];
        if (lineData == null) continue;
        final deduction = _applyCookingDeduction(lineData, input);
        if (deduction != null) {
          pantryDeductions.add(deduction);
        }
      }

      for (final entry in workingLines.entries) {
        final lineRef = lineRefs[entry.key];
        if (lineRef == null) continue;
        transaction.set(lineRef, entry.value, SetOptions(merge: false));
      }

      transaction.delete(activeSessionRef);
      transaction.delete(planDoc);
      transaction.update(recipeRef, {'plans.${user.id}': FieldValue.delete()});
      transaction.set(historyRef, {
        'userId': user.id,
        'householdId': householdId,
        'recipeId': recipeId,
        'recipeTitle': recipe.title,
        'completedAt': FieldValue.serverTimestamp(),
        'pantryDeductions': pantryDeductions,
        'pantryRestorations': pantryRestorations,
        'pantryDeductionUndone': false,
      });

      return CookingCompletionResult(
        historyId: historyRef.id,
        pantryChanged: pantryRestorations.isNotEmpty,
      );
    });

    final nextSessions = Map<String, RecipeCookingState>.from(state.sessions);
    nextSessions.remove(recipeId);

    state = state.copyWith(
      sessions: nextSessions,
      activeRecipeId: state.activeRecipeId == recipeId
          ? (nextSessions.isNotEmpty ? nextSessions.keys.first : null)
          : state.activeRecipeId,
    );

    if (nextSessions.isEmpty) {
      ref.read(cookingPipVisibleProvider.notifier).state = false;
    }

    return result;
  }

  Future<bool> undoPantryDeductions(String historyId) async {
    final user = ref.read(authStateProvider).value;
    if (user == null || historyId.isEmpty) return false;

    final firestore = FirebaseFirestore.instance;
    final historyRef = firestore.collection('cooking_history').doc(historyId);

    return firestore.runTransaction<bool>((transaction) async {
      final historySnapshot = await transaction.get(historyRef);
      if (!historySnapshot.exists) return false;

      final history = historySnapshot.data() ?? const <String, dynamic>{};
      if (history['userId'] != user.id ||
          history['pantryDeductionUndone'] == true) {
        return false;
      }

      final householdId = history['householdId']?.toString() ?? '';
      final restorations = history['pantryRestorations'];
      if (householdId.isEmpty || restorations is! List) return false;

      var restoredAny = false;
      for (final raw in restorations) {
        if (raw is! Map) continue;
        final lineId = raw['lineId']?.toString() ?? '';
        final data = raw['data'];
        if (lineId.isEmpty || data is! Map) continue;

        final lineRef = firestore
            .collection('households')
            .doc(householdId)
            .collection('pantry_lines')
            .doc(lineId);
        transaction.set(
          lineRef,
          Map<String, dynamic>.from(data),
          SetOptions(merge: false),
        );
        restoredAny = true;
      }

      if (!restoredAny) return false;

      transaction.update(historyRef, {
        'pantryDeductionUndone': true,
        'pantryDeductionUndoneAt': FieldValue.serverTimestamp(),
      });
      return true;
    });
  }

  Map<String, dynamic> _deepCopyLineData(Map<String, dynamic> data) {
    return {
      for (final entry in data.entries)
        entry.key: entry.value is Map
            ? Map<String, dynamic>.from(entry.value as Map)
            : entry.value,
    };
  }

  Map<String, dynamic>? _applyCookingDeduction(
    Map<String, dynamic> lineData,
    _CookingPantryDeductionInput input,
  ) {
    final quantity = Map<String, dynamic>.from(
      lineData['quantity'] as Map? ?? const <String, dynamic>{},
    );
    final recipeUnit = input.unit.toLowerCase().trim();
    final pantryUnit = quantity['unit']?.toString().toLowerCase().trim() ?? '';
    final oldQty = _doubleFromAny(quantity['value']);
    final quantityConfidence = _doubleFromAny(lineData['quantityConfidence']);
    final identityConfidence = _doubleFromAny(lineData['identityConfidence']);

    double? consumedInPantryUnit;
    if (recipeUnit == pantryUnit) {
      consumedInPantryUnit = input.quantity;
    } else {
      consumedInPantryUnit = UnitConverter.convert(
        input.quantity,
        recipeUnit,
        pantryUnit,
      );
    }

    lineData['lastUpdatedAt'] = FieldValue.serverTimestamp();

    if (consumedInPantryUnit != null) {
      final newQty = (oldQty - consumedInPantryUnit).clamp(
        0.0,
        double.infinity,
      );
      final proportionRemaining = oldQty > 0 ? (newQty / oldQty) : 0.0;
      final newConfidence = (quantityConfidence * proportionRemaining).clamp(
        0.0,
        1.0,
      );

      quantity['value'] = newQty;
      lineData['quantity'] = quantity;
      lineData['quantityConfidence'] = newConfidence;

      if (newQty <= 0 || newConfidence <= 0.2) {
        lineData['status'] = 'empty';
      } else if (newConfidence >= 0.8) {
        lineData['status'] = 'in_stock';
      } else {
        lineData['status'] = 'unsure';
      }

      return {
        'ingredientId': input.ingredientId,
        'lineId': input.lineId,
        'displayName': input.displayName,
        'amount': consumedInPantryUnit,
        'unit': pantryUnit,
      };
    }

    final newQtyConf = (quantityConfidence - 0.3).clamp(0.2, 1.0);
    final newIdConf = (identityConfidence - 0.15).clamp(0.2, 1.0);
    lineData['identityConfidence'] = newIdConf;
    lineData['quantityConfidence'] = newQtyConf;

    if (newQtyConf <= 0.2) {
      lineData['status'] = 'unsure';
    }

    return {
      'ingredientId': input.ingredientId,
      'lineId': input.lineId,
      'displayName': input.displayName,
      'amount': input.quantity,
      'unit': input.unit,
      'confidencePenalty': 0.3,
    };
  }

  double _doubleFromAny(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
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

  void toggleIngredient(String recipeId, String ingredientId) {
    final session = state.sessions[recipeId];
    if (session == null) return;

    final nextChecked = Set<String>.from(session.checkedIngredients);
    final nextAdjusted = Map<String, double>.from(session.adjustedQuantities);

    if (nextChecked.contains(ingredientId)) {
      nextChecked.remove(ingredientId);
    } else {
      nextChecked.add(ingredientId);
      // Auto-set default quantity if not already adjusted
      if (!nextAdjusted.containsKey(ingredientId)) {
        final ingredient = session.recipe.ingredients.firstWhere(
          (i) => i.id == ingredientId,
        );
        nextAdjusted[ingredientId] = ingredient.quantity;
      }
    }

    final nextSession = session.copyWith(
      checkedIngredients: nextChecked,
      adjustedQuantities: nextAdjusted,
      updatedAt: DateTime.now(),
    );

    state = state.copyWith(
      sessions: {...state.sessions, recipeId: nextSession},
    );
    _persist(recipeId);
  }

  void adjustQuantity(String recipeId, String ingredientId, double amount) {
    final session = state.sessions[recipeId];
    if (session == null) return;

    final nextAdjusted = Map<String, double>.from(session.adjustedQuantities);
    nextAdjusted[ingredientId] = amount;

    final nextSession = session.copyWith(
      adjustedQuantities: nextAdjusted,
      updatedAt: DateTime.now(),
    );

    state = state.copyWith(
      sessions: {...state.sessions, recipeId: nextSession},
    );
    _persist(recipeId);
  }

  void nextStep(String recipeId) {
    final session = state.sessions[recipeId];
    if (session == null) return;

    if (session.currentStepIndex < session.recipe.steps.length - 1) {
      final nextIndex = session.currentStepIndex + 1;
      final nextSession = session.copyWith(
        currentStepIndex: nextIndex,
        timers: _createTimersForStep(session.recipe, nextIndex),
        updatedAt: DateTime.now(),
      );
      state = state.copyWith(
        sessions: {...state.sessions, recipeId: nextSession},
      );
      _persist(recipeId);
    }
  }

  void previousStep(String recipeId) {
    final session = state.sessions[recipeId];
    if (session == null) return;

    if (session.currentStepIndex > 0) {
      final prevIndex = session.currentStepIndex - 1;
      final nextSession = session.copyWith(
        currentStepIndex: prevIndex,
        timers: _createTimersForStep(session.recipe, prevIndex),
        updatedAt: DateTime.now(),
      );
      state = state.copyWith(
        sessions: {...state.sessions, recipeId: nextSession},
      );
      _persist(recipeId);
    }
  }

  void toggleTimer(String recipeId, String timerId) {
    final session = state.sessions[recipeId];
    if (session == null) return;

    final nextTimers = session.timers.map((t) {
      if (t.id != timerId) return t;
      final isStarting = !t.isRunning;
      return t.copyWith(
        isRunning: isStarting,
        startTime: isStarting ? DateTime.now() : null,
        remainingAtStart: isStarting ? t.remaining : null,
      );
    }).toList();

    final nextSession = session.copyWith(
      timers: nextTimers,
      updatedAt: DateTime.now(),
    );

    state = state.copyWith(
      sessions: {...state.sessions, recipeId: nextSession},
    );
    _persist(recipeId);
  }

  void setTimer(String recipeId, String timerId, int seconds) {
    final session = state.sessions[recipeId];
    if (session == null) return;

    final nextTimers = session.timers.map((t) {
      if (t.id != timerId) return t;
      return t.copyWith(
        remaining: seconds,
        remainingAtStart: t.isRunning ? seconds : t.remainingAtStart,
        startTime: t.isRunning ? DateTime.now() : t.startTime,
      );
    }).toList();

    final nextSession = session.copyWith(
      timers: nextTimers,
      updatedAt: DateTime.now(),
    );

    state = state.copyWith(
      sessions: {...state.sessions, recipeId: nextSession},
    );
    _persist(recipeId);
  }

  void resetTimer(String recipeId, String timerId) {
    final session = state.sessions[recipeId];
    if (session == null) return;

    final nextTimers = session.timers.map((t) {
      if (t.id != timerId) return t;
      return t.copyWith(
        remaining: t.duration,
        isRunning: false,
        startTime: null,
        remainingAtStart: null,
      );
    }).toList();

    final nextSession = session.copyWith(
      timers: nextTimers,
      updatedAt: DateTime.now(),
    );

    state = state.copyWith(
      sessions: {...state.sessions, recipeId: nextSession},
    );
    _persist(recipeId);
  }

  Future<void> cancelCooking(String recipeId) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final batch = FirebaseFirestore.instance.batch();
    batch.delete(
      FirebaseFirestore.instance
          .collection('users')
          .doc(user.id)
          .collection('active_cooking_sessions')
          .doc(recipeId),
    );

    final planDoc = FirebaseFirestore.instance
        .collection('users')
        .doc(user.id)
        .collection('cooking_plans')
        .doc(recipeId);
    batch.delete(planDoc);
    batch.update(
      FirebaseFirestore.instance.collection('recipes').doc(recipeId),
      {'plans.${user.id}': FieldValue.delete()},
    );

    await batch.commit();

    final nextSessions = Map<String, RecipeCookingState>.from(state.sessions);
    nextSessions.remove(recipeId);

    state = state.copyWith(
      sessions: nextSessions,
      activeRecipeId: state.activeRecipeId == recipeId
          ? (nextSessions.isNotEmpty ? nextSessions.keys.first : null)
          : state.activeRecipeId,
    );

    // Ensure providers are reset and PiP is hidden
    ref.read(isCookingPageActiveProvider.notifier).state = false;
    if (nextSessions.isEmpty) {
      ref.read(cookingPipVisibleProvider.notifier).state = false;
    }
  }

  void tick() {
    if (state.sessions.isEmpty) return;

    final nextSessions = Map<String, RecipeCookingState>.from(state.sessions);
    bool changed = false;

    for (final entry in state.sessions.entries) {
      final recipeId = entry.key;
      final session = entry.value;

      if (session.timers.isEmpty || session.timers.every((t) => !t.isRunning)) {
        continue;
      }

      bool sessionAlarmTriggered = false;
      final nextTimers = session.timers.map((t) {
        if (t.isRunning) {
          final nextRemaining = t.currentRemaining;
          if (nextRemaining == 0 && t.remaining > 0) {
            sessionAlarmTriggered = true;
            return t.copyWith(remaining: 0, isRunning: false);
          }
          return t.copyWith(remaining: nextRemaining);
        }
        return t;
      }).toList();

      nextSessions[recipeId] = session.copyWith(
        timers: nextTimers,
        alarmActive: session.alarmActive || sessionAlarmTriggered,
      );

      if (sessionAlarmTriggered) {
        ref
            .read(notificationServiceProvider)
            .showLocalNotification(
              title: 'Timer Finished!',
              body: '${session.recipe.title}: A step is ready.',
              channelId: 'cooking_alarms',
              channelName: 'Cooking Alarms',
              saveToHistory: true,
              type: NotificationType.cooking,
            );
      }
      changed = true;
    }

    if (changed) {
      state = state.copyWith(sessions: nextSessions);
    }
  }

  void dismissAlarm(String recipeId) {
    final session = state.sessions[recipeId];
    if (session == null) return;

    final nextSession = session.copyWith(
      alarmActive: false,
      updatedAt: DateTime.now(),
    );

    state = state.copyWith(
      sessions: {...state.sessions, recipeId: nextSession},
    );
    _persist(recipeId);
  }

  void setActiveSession(String recipeId) {
    if (state.sessions.containsKey(recipeId)) {
      state = state.copyWith(activeRecipeId: recipeId);
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _sessionsSubscription?.cancel();
    super.dispose();
  }
}

final cookingProvider = StateNotifierProvider<CookingNotifier, CookingState>((
  ref,
) {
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
