import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import '../../../../l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:hive/hive.dart';
import '../../../../core/firestore/firestore_permission_logger.dart';
import '../../../../core/utils/logger.dart';
import '../../../../features/activity/domain/entities/user_notification.dart';
import '../../../../services/firebase/notification_service.dart';
import '../../../../shared/utils/unit_converter.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../pantry/domain/services/pantry_ingredient.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../recipe/data/services/legacy_recipe_variation_id.dart';
import '../../../recipe/presentation/providers/recipe_cost_provider.dart';
import '../../../../services/analytics/kitchen_metrics_tracker.dart';
import '../widgets/deduction_review_sheet.dart';
import '../../../../services/audio/sound_service.dart';

const Object _unset = Object();
const String _cookingSessionCacheBox = 'active_cooking_sessions_cache';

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
      id: map['id']?.toString() ?? '',
      duration: intFromCookingValue(map['duration']) ?? 0,
      remaining: intFromCookingValue(map['remaining']) ?? 0,
      isRunning: map['isRunning'] == true,
      startTime: dateTimeFromCookingValue(
        map['startTime'] ?? map['startTimeMillis'],
      ),
      remainingAtStart: intFromCookingValue(map['remainingAtStart']),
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

  Map<String, dynamic> toCacheMap() {
    return {
      'id': id,
      'duration': duration,
      'remaining': remaining,
      'isRunning': isRunning,
      'startTimeMillis': startTime?.millisecondsSinceEpoch,
      'remainingAtStart': remainingAtStart,
    };
  }

  StepTimer copyWith({
    int? duration,
    int? remaining,
    bool? isRunning,
    Object? startTime = _unset,
    Object? remainingAtStart = _unset,
  }) {
    return StepTimer(
      id: id,
      duration: duration ?? this.duration,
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
    this.startedAt,
    this.alarmActive = false,
    this.handsFreeMode = false,
    this.largeTypeMode = false,
  });

  final Recipe recipe;
  final int currentStepIndex;
  final List<StepTimer> timers;
  final Set<String> checkedIngredients;
  final Map<String, double> adjustedQuantities;
  final DateTime updatedAt;
  final DateTime? startedAt;
  final bool alarmActive;
  final bool handsFreeMode;
  final bool largeTypeMode;

  RecipeCookingState copyWith({
    Recipe? recipe,
    int? currentStepIndex,
    List<StepTimer>? timers,
    Set<String>? checkedIngredients,
    Map<String, double>? adjustedQuantities,
    DateTime? updatedAt,
    DateTime? startedAt,
    bool? alarmActive,
    bool? handsFreeMode,
    bool? largeTypeMode,
  }) {
    return RecipeCookingState(
      recipe: recipe ?? this.recipe,
      currentStepIndex: currentStepIndex ?? this.currentStepIndex,
      timers: timers ?? this.timers,
      checkedIngredients: checkedIngredients ?? this.checkedIngredients,
      adjustedQuantities: adjustedQuantities ?? this.adjustedQuantities,
      updatedAt: updatedAt ?? this.updatedAt,
      startedAt: startedAt ?? this.startedAt,
      alarmActive: alarmActive ?? this.alarmActive,
      handsFreeMode: handsFreeMode ?? this.handsFreeMode,
      largeTypeMode: largeTypeMode ?? this.largeTypeMode,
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
      if (startedAt != null) 'startedAt': Timestamp.fromDate(startedAt!),
      'alarmActive': alarmActive,
      'handsFreeMode': handsFreeMode,
      'largeTypeMode': largeTypeMode,
      'recipeSnapshotVersion': 1,
      'recipeSnapshot': recipeSnapshotMap(recipe),
    };
  }

  Map<String, dynamic> toCacheMap() {
    return {
      'recipeId': recipe.id,
      'currentStepIndex': currentStepIndex,
      'timers': timers.map((t) => t.toCacheMap()).toList(),
      'checkedIngredients': checkedIngredients.toList(),
      'adjustedQuantities': adjustedQuantities,
      'updatedAtMillis': updatedAt.millisecondsSinceEpoch,
      if (startedAt != null) 'startedAtMillis': startedAt!.millisecondsSinceEpoch,
      'alarmActive': alarmActive,
      'handsFreeMode': handsFreeMode,
      'largeTypeMode': largeTypeMode,
      'recipeSnapshotVersion': 1,
      'recipeSnapshot': recipeSnapshotMap(recipe),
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
    this.depletedIngredientNames = const [],
    this.lowStockIngredientNames = const [],
  });

  final String historyId;
  final bool pantryChanged;
  final List<String> depletedIngredientNames;
  final List<String> lowStockIngredientNames;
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
  String? _subscribedUserId;
  String? _lastOngoingNotificationSignature;
  SoundService? _soundService;
  final Set<String> _finishingRecipeIds = {};

  bool get _hasRunningTimer => state.sessions.values.any(
    (s) => s.timers.any((t) => t.isRunning),
  );

  /// Exposes whether the 1-second timer ticker is currently active (for tests).
  @visibleForTesting
  bool get hasActiveTicker => _ticker?.isActive ?? false;

  SoundService _resolveSoundService() {
    final existing = _soundService;
    if (existing != null) return existing;
    final service = ref.read(soundServiceProvider);
    _soundService = service;
    return service;
  }

  void _syncTickerState() {
    if (_hasRunningTimer) {
      _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) => tick());
    } else {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  void _init() {
    ref.listen(authStateProvider, (previous, next) {
      final user = next.value;
      if (user != null) {
        if (user.id != _subscribedUserId) {
          _subscribedUserId = user.id;
          _subscribeToSessions(user.id);
        }
      } else {
        _subscribedUserId = null;
        for (final entry in state.sessions.entries) {
          unawaited(_cancelSessionTimerAlarms(entry.key, entry.value.timers));
        }
        _sessionsSubscription?.cancel();
        state = const CookingState();
        _syncTickerState();
        _syncOngoingNotification();
      }
    });
  }

  void _subscribeToSessions(String userId) {
    _sessionsSubscription?.cancel();
    unawaited(_restoreCachedSessions(userId));
    _sessionsSubscription = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('active_cooking_sessions')
        .snapshots()
        .listen(
          (snapshot) async {
            final nextSessions = Map<String, RecipeCookingState>.from(
              state.sessions,
            );
            final removedSessions = <String, RecipeCookingState>{};
            bool changed = false;

            // 1. Handle removals
            final existingIds = snapshot.docs.map((d) => d.id).toSet();
            nextSessions.removeWhere((id, session) {
              if (!existingIds.contains(id)) {
                removedSessions[id] = session;
                changed = true;
                return true;
              }
              return false;
            });

            // 2. Handle updates/additions
            for (final doc in snapshot.docs) {
              final recipeId = doc.id;
              try {
                final data = _normalizeCookingMap(doc.data());
                final updatedAt =
                    dateTimeFromCookingValue(
                      data['updatedAt'] ?? data['updatedAtMillis'],
                    ) ??
                    DateTime.now();

                final current = nextSessions[recipeId];

                // If we don't have it or it's newer from remote
                if (current == null || updatedAt.isAfter(current.updatedAt)) {
                  var recipe = recipeFromSessionSnapshot(recipeId, data);

                  if (recipe == null) {
                    final legacyVariationId = LegacyRecipeVariationId.parse(
                      recipeId,
                    );
                    final parentRecipeId =
                        legacyVariationId?.parentId ?? recipeId;
                    try {
                      final recipeDoc = await FirebaseFirestore.instance
                          .collection('recipes')
                          .doc(parentRecipeId)
                          .get();

                      if (recipeDoc.exists) {
                        final recipeData = recipeDoc.data();
                        recipe = RecipeModel.fromMap(
                          recipeDoc.id,
                          recipeData == null
                              ? null
                              : _normalizeCookingMap(recipeData),
                        );

                        final legacyVariation = legacyVariationId == null
                            ? null
                            : legacyRecipeVariationFromParent(
                                parent: recipe,
                                variationId: legacyVariationId,
                              );
                        if (legacyVariation != null) {
                          recipe = legacyVariation;
                        }
                      }
                    } on FirebaseException catch (e, st) {
                      if (e.code == 'permission-denied' ||
                          e.code == 'not-found') {
                        Logger.log(
                          'Skipped inaccessible cooking session recipe ($parentRecipeId): ${e.code}',
                        );
                      } else {
                        Logger.warn(
                          'Failed to load cooking session recipe ($parentRecipeId): ${e.code}',
                          e,
                          st,
                        );
                      }
                    }
                  }

                  if (recipe != null) {
                    nextSessions[recipeId] = _cookingStateFromMap(
                      recipe: recipe,
                      data: data,
                      updatedAt: updatedAt,
                    );
                    changed = true;
                  }
                }
              } catch (e, st) {
                Logger.warn(
                  'Failed to parse active cooking session ($recipeId)',
                  e,
                  st,
                );
              }
            }

            if (changed) {
              state = state.copyWith(
                sessions: nextSessions,
                activeRecipeId:
                    state.activeRecipeId ??
                    (nextSessions.isNotEmpty ? nextSessions.keys.first : null),
              );
              _syncTickerState();
              for (final entry in removedSessions.entries) {
                unawaited(
                  _cancelSessionTimerAlarms(entry.key, entry.value.timers),
                );
              }
              for (final entry in nextSessions.entries) {
                _scheduleRunningTimerAlarms(entry.key, entry.value);
              }
            }
          },
          onError: (e, st) {
            FirestorePermissionLogger.logIfPermissionDenied(
              feature: 'CookingSessions',
              operation: 'listenSessions',
              path: 'users/$userId/active_cooking_sessions',
              error: e,
              stackTrace: st,
            );
          },
        );
  }

  Future<void> _persist(String recipeId) async {
    final user = ref.read(authStateProvider).value;
    final session = state.sessions[recipeId];
    if (user == null || session == null) return;

    await _persistCachedSessions(user.id);

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.id)
          .collection('active_cooking_sessions')
          .doc(recipeId)
          .set(session.toMap());
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'CookingSessions',
        operation: 'persistSession',
        path: 'users/${user.id}/active_cooking_sessions/$recipeId',
        error: e,
        stackTrace: st,
      );
      Logger.error('Failed to persist active cooking session $recipeId', e, st);
    }
  }

  Future<void> _restoreCachedSessions(String userId) async {
    final box = await _openCookingCacheBox();
    if (box == null) return;

    final cached = box.get(_cacheKey(userId));
    if (cached is! Map) return;

    final sessionsRaw = cached['sessions'];
    if (sessionsRaw is! Map) return;

    final nextSessions = Map<String, RecipeCookingState>.from(state.sessions);
    var changed = false;

    for (final entry in sessionsRaw.entries) {
      final recipeId = entry.key.toString();
      final raw = entry.value;
      if (recipeId.isEmpty || raw is! Map) continue;

      final session = cookingSessionFromCacheMap(recipeId, raw);
      if (session == null) continue;

      final current = nextSessions[recipeId];
      if (current == null || session.updatedAt.isAfter(current.updatedAt)) {
        nextSessions[recipeId] = session;
        changed = true;
      }
    }

    if (!changed) return;

    final activeRecipeId = cached['activeRecipeId']?.toString();
    state = state.copyWith(
      sessions: nextSessions,
      activeRecipeId:
          activeRecipeId != null && nextSessions.containsKey(activeRecipeId)
          ? activeRecipeId
          : state.activeRecipeId ??
                (nextSessions.isNotEmpty ? nextSessions.keys.first : null),
    );
    _syncTickerState();
    for (final entry in nextSessions.entries) {
      _scheduleRunningTimerAlarms(entry.key, entry.value);
    }
  }

  Future<void> _persistCachedSessions(String userId) async {
    final box = await _openCookingCacheBox();
    if (box == null) return;

    await box.put(_cacheKey(userId), {
      'activeRecipeId': state.activeRecipeId,
      'updatedAtMillis': DateTime.now().millisecondsSinceEpoch,
      'sessions': {
        for (final entry in state.sessions.entries)
          entry.key: entry.value.toCacheMap(),
      },
    });
  }

  Future<void> _deleteCachedSessions(String userId) async {
    final box = await _openCookingCacheBox();
    if (box == null) return;

    if (state.sessions.isEmpty) {
      await box.delete(_cacheKey(userId));
    } else {
      await _persistCachedSessions(userId);
    }
  }

  Future<Box?> _openCookingCacheBox() async {
    try {
      if (Hive.isBoxOpen(_cookingSessionCacheBox)) {
        return Hive.box(_cookingSessionCacheBox);
      }
      return await Hive.openBox(_cookingSessionCacheBox);
    } catch (_) {
      return null;
    }
  }

  String _cacheKey(String userId) => 'user_$userId';

  int _timerAlarmId(String recipeId, String timerId) {
    return cookingTimerNotificationId(recipeId: recipeId, timerId: timerId);
  }

  Future<void> _scheduleTimerAlarm(
    String recipeId,
    RecipeCookingState session,
    StepTimer timer,
  ) async {
    final seconds = timer.currentRemaining;
    final id = _timerAlarmId(recipeId, timer.id);
    if (!timer.isRunning || seconds <= 0) {
      await _cancelTimerAlarm(recipeId, timer.id);
      return;
    }

    await ref
        .read(notificationServiceProvider)
        .scheduleCookingTimerAlarm(
          id: id,
          recipeId: recipeId,
          recipeTitle: session.recipe.title,
          timerId: timer.id,
          seconds: seconds,
        );
  }

  Future<void> _cancelTimerAlarm(String recipeId, String timerId) async {
    await ref
        .read(notificationServiceProvider)
        .cancelCookingTimerAlarm(_timerAlarmId(recipeId, timerId));
  }

  Future<void> _cancelSessionTimerAlarms(
    String recipeId,
    Iterable<StepTimer> timers,
  ) async {
    await Future.wait([
      for (final timer in timers) _cancelTimerAlarm(recipeId, timer.id),
    ]);
  }

  void _scheduleRunningTimerAlarms(
    String recipeId,
    RecipeCookingState session,
  ) {
    for (final timer in session.timers) {
      if (timer.isRunning && timer.currentRemaining > 0) {
        unawaited(_scheduleTimerAlarm(recipeId, session, timer));
      }
    }
  }

  void startCooking(Recipe recipe) {
    final existing = state.sessions[recipe.id];
    if (existing != null) {
      state = state.copyWith(activeRecipeId: recipe.id);
      final user = ref.read(authStateProvider).value;
      if (user != null) {
        unawaited(_persistCachedSessions(user.id));
      }
      return;
    }

    final now = DateTime.now();
    final newSession = RecipeCookingState(
      recipe: recipe,
      currentStepIndex: 0,
      timers: _createTimersForStep(recipe, 0),
      checkedIngredients: {},
      updatedAt: now,
      startedAt: now,
    );

    state = state.copyWith(
      sessions: {...state.sessions, recipe.id: newSession},
      activeRecipeId: recipe.id,
    );
    _syncTickerState();
    unawaited(_persist(recipe.id));
  }

  Future<CookingCompletionResult?> finishCooking(
    String recipeId, {
    Map<String, double>? adjustments,
    Map<String, DepletionState>? depletionStates,
  }) async {
    if (_finishingRecipeIds.contains(recipeId)) return null;
    final session = state.sessions[recipeId];
    if (session == null) return null;
    final user = ref.read(authStateProvider).value;
    if (user == null) {
      await _cancelSessionTimerAlarms(recipeId, session.timers);
      final nextSessions = Map<String, RecipeCookingState>.from(state.sessions);
      nextSessions.remove(recipeId);
      state = state.copyWith(
        sessions: nextSessions,
        activeRecipeId: state.activeRecipeId == recipeId
            ? (nextSessions.isNotEmpty ? nextSessions.keys.first : null)
            : state.activeRecipeId,
      );
      _syncTickerState();
      _syncOngoingNotification();
      if (!nextSessions.values.any((s) => s.alarmActive)) {
        unawaited(ref.read(soundServiceProvider).stopLoop());
      }
      if (nextSessions.isEmpty) {
        ref.read(cookingPipVisibleProvider.notifier).state = false;
      }
      return const CookingCompletionResult(
        historyId: '',
        pantryChanged: false,
      );
    }

    _finishingRecipeIds.add(recipeId);
    try {
      return await _finishCookingInternal(
        recipeId,
        session: session,
        user: user,
        adjustments: adjustments,
        depletionStates: depletionStates,
      );
    } finally {
      _finishingRecipeIds.remove(recipeId);
    }
  }

  Future<CookingCompletionResult?> _finishCookingInternal(
    String recipeId, {
    required RecipeCookingState session,
    required dynamic user,
    Map<String, double>? adjustments,
    Map<String, DepletionState>? depletionStates,
  }) async {
    final recipe = session.recipe;
    final firestore = FirebaseFirestore.instance;
    final activeSessionRef = firestore
        .collection('users')
        .doc(user.id)
        .collection('active_cooking_sessions')
        .doc(recipeId);
    final planDoc = firestore
        .collection('users')
        .doc(user.id)
        .collection('cooking_plans')
        .doc(_parentRecipeId(recipeId));
    final legacyVariationPlanDoc = _parentRecipeId(recipeId) == recipeId
        ? null
        : firestore
              .collection('users')
              .doc(user.id)
              .collection('cooking_plans')
              .doc(recipeId);
    final historyRef = firestore.collection('cooking_history').doc();
    final householdId = await resolvePantryHouseholdId(user);
    final effectiveAdjustments = adjustments ?? session.adjustedQuantities;
    final useReviewSelection = adjustments != null;
    final deductionInputs = <_CookingPantryDeductionInput>[];

    for (final ingredient in recipe.ingredients) {
      final wasUsed = useReviewSelection
          ? effectiveAdjustments.containsKey(ingredient.id)
          : session.checkedIngredients.contains(ingredient.id) ||
                effectiveAdjustments.containsKey(ingredient.id);
      if (!wasUsed) continue;

      final canonicalIngredientId =
          ingredient.ingredientId?.trim().isNotEmpty == true
          ? ingredient.ingredientId!.trim()
          : PantryIngredientIds.localFromDisplayName(ingredient.name);
      final lineId = canonicalIngredientId;
      if (lineId.isEmpty || lineId == 'unknown_ingredient') continue;

      deductionInputs.add(
        _CookingPantryDeductionInput(
          lineId: lineId,
          ingredientId: canonicalIngredientId,
          displayName: ingredient.name,
          quantity: effectiveAdjustments[ingredient.id] ?? ingredient.quantity,
          unit: ingredient.unit,
        ),
      );
    }

    final prepResults = await Future.wait<Object>([
      _candidatePantryLineIdsForDeductions(
        firestore: firestore,
        householdId: householdId,
        inputs: deductionInputs,
      ),
      _cookingHistoryCostSnapshot(recipe),
    ]);
    final candidateLineIdsByIngredient =
        prepResults[0] as Map<String, Set<String>>;
    final costSnapshot = prepResults[1] as Map<String, dynamic>;

    CookingCompletionResult result;
    try {
      result = await firestore.runTransaction<CookingCompletionResult>((
        transaction,
      ) async {
        final lineRefs = <String, DocumentReference<Map<String, dynamic>>>{};
        if (householdId.isNotEmpty) {
          for (final input in deductionInputs) {
            final candidateLineIds =
                candidateLineIdsByIngredient[input.ingredientId] ??
                {input.lineId};
            for (final lineId in candidateLineIds) {
              lineRefs.putIfAbsent(
                lineId,
                () => firestore
                    .collection('households')
                    .doc(householdId)
                    .collection('pantry_lines')
                    .doc(lineId),
              );
            }
          }
        }

        final lineRefEntries = lineRefs.entries.toList(growable: false);
        final fetchedSnapshots = lineRefEntries.isEmpty
            ? const <DocumentSnapshot<Map<String, dynamic>>>[]
            : await Future.wait(
                lineRefEntries.map((entry) => transaction.get(entry.value)),
              );
        final lineSnapshots =
            <String, DocumentSnapshot<Map<String, dynamic>>>{
              for (var i = 0; i < lineRefEntries.length; i++)
                lineRefEntries[i].key: fetchedSnapshots[i],
            };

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
          var remainingQuantity = input.quantity;
          final candidateLineIds = _sortedDeductionCandidateLineIds(
            workingLines: workingLines,
            input: input,
            candidateLineIds:
                candidateLineIdsByIngredient[input.ingredientId] ??
                {input.lineId},
          );

          for (final lineId in candidateLineIds) {
            if (remainingQuantity <= 0) break;
            final lineData = workingLines[lineId];
            if (lineData == null) continue;

            final deduction = _applyCookingDeduction(
              lineData,
              _CookingPantryDeductionInput(
                lineId: lineId,
                ingredientId: input.ingredientId,
                displayName: input.displayName,
                quantity: remainingQuantity,
                unit: input.unit,
              ),
            );
            if (deduction == null) continue;

            pantryDeductions.add(deduction);
            final consumedRecipeAmount = _doubleFromAny(
              deduction['recipeAmount'],
            );
            if (consumedRecipeAmount <= 0 ||
                deduction.containsKey('confidencePenalty')) {
              break;
            }
            remainingQuantity = (remainingQuantity - consumedRecipeAmount)
                .clamp(0.0, double.infinity);
          }
        }

        final depletedIngredientNames = <String>[];
        final lowStockIngredientNames = <String>[];

        if (depletionStates != null) {
          for (final ingredient in recipe.ingredients) {
            final state = depletionStates[ingredient.id];
            if (state == null) continue;

            final canonicalIngredientId =
                ingredient.ingredientId?.trim().isNotEmpty == true
                ? ingredient.ingredientId!.trim()
                : PantryIngredientIds.localFromDisplayName(ingredient.name);
            final candidateLineIds =
                candidateLineIdsByIngredient[canonicalIngredientId] ??
                {canonicalIngredientId};

            for (final lineId in candidateLineIds) {
              final lineData = workingLines[lineId];
              if (lineData == null) continue;

              final quantity = Map<String, dynamic>.from(
                lineData['quantity'] as Map? ?? const <String, dynamic>{},
              );

              switch (state) {
                case DepletionState.empty:
                  quantity['value'] = 0.0;
                  lineData['quantity'] = quantity;
                  lineData['quantityConfidence'] = 0.0;
                  lineData['status'] = 'empty';
                  lineData['lastUpdatedAt'] = FieldValue.serverTimestamp();
                  if (!depletedIngredientNames.contains(ingredient.name)) {
                    depletedIngredientNames.add(ingredient.name);
                  }
                case DepletionState.low:
                  final curVal = _doubleFromAny(quantity['value']);
                  final rawUnit =
                      quantity['unit']?.toString().trim().toLowerCase() ?? '';
                  if (const {
                    'g',
                    'gr',
                    'gram',
                    'grams',
                    'ml',
                    'milliliter',
                    'milliliters',
                  }.contains(rawUnit)) {
                    final lowCap = math.max(curVal * 0.2, 50.0);
                    quantity['value'] = math.min(curVal, lowCap);
                  } else if (const {
                    'kg',
                    'kilogram',
                    'kilograms',
                    'l',
                    'liter',
                    'liters',
                    'litre',
                    'litres',
                    'lb',
                    'lbs',
                  }.contains(rawUnit)) {
                    final lowCap = math.max(curVal * 0.2, 0.1);
                    quantity['value'] = math.min(curVal, lowCap);
                  } else {
                    quantity['value'] = curVal > 1.0 ? 1.0 : curVal;
                  }
                  lineData['quantity'] = quantity;
                  lineData['quantityConfidence'] = 0.35;
                  lineData['status'] = 'unsure';
                  lineData['lastUpdatedAt'] = FieldValue.serverTimestamp();
                  if (!lowStockIngredientNames.contains(ingredient.name)) {
                    lowStockIngredientNames.add(ingredient.name);
                  }
                case DepletionState.plenty:
                  final curVal = _doubleFromAny(quantity['value']);
                  if (curVal > 0) {
                    lineData['quantityConfidence'] = 1.0;
                    lineData['identityConfidence'] = 1.0;
                    lineData['status'] = 'in_stock';
                    lineData['lastUpdatedAt'] = FieldValue.serverTimestamp();
                  }
              }
            }
          }
        }

        final postCookByLineId = <String, ({double quantity, bool wasDeleted})>{};
        for (final entry in workingLines.entries) {
          final lineRef = lineRefs[entry.key];
          if (lineRef == null) continue;
          final lineQty = _doubleFromAny(entry.value['quantity']?['value']);
          if (entry.value['status'] == 'empty' || lineQty <= 0) {
            postCookByLineId[entry.key] = (quantity: 0.0, wasDeleted: true);
            transaction.delete(lineRef);
          } else {
            entry.value['lastModifiedByCookId'] = historyRef.id;
            postCookByLineId[entry.key] = (quantity: lineQty, wasDeleted: false);
            transaction.set(lineRef, entry.value, SetOptions(merge: false));
          }
        }
        for (final restoration in pantryRestorations) {
          final lineId = restoration['lineId']?.toString() ?? '';
          final postState = postCookByLineId[lineId];
          if (postState != null) {
            restoration['postCookQuantity'] = postState.quantity;
            restoration['wasDeleted'] = postState.wasDeleted;
          }
        }

        transaction.delete(activeSessionRef);
        transaction.delete(planDoc);
        if (legacyVariationPlanDoc != null) {
          transaction.delete(legacyVariationPlanDoc);
        }
        final userName = user.displayName.isNotEmpty
            ? user.displayName
            : user.username;
        transaction.set(historyRef, {
          'userId': user.id,
          'cookedByName': userName,
          'householdId': householdId,
          'recipeId': recipeId,
          'recipeTitle': recipe.title,
          'completedAt': FieldValue.serverTimestamp(),
          'pantryDeductions': pantryDeductions,
          'pantryRestorations': pantryRestorations,
          'pantryDeductionUndone': false,
          ...costSnapshot,
        });

        return CookingCompletionResult(
          historyId: historyRef.id,
          pantryChanged: pantryRestorations.isNotEmpty,
          depletedIngredientNames: depletedIngredientNames,
          lowStockIngredientNames: lowStockIngredientNames,
        );
      });
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'CookingSessions',
        operation: 'finishCookingTransaction',
        path: 'cooking_history/${historyRef.id}',
        error: e,
        stackTrace: st,
      );
      Logger.error('finishCooking transaction failed for $recipeId', e, st);
      return null;
    }

    await _cancelSessionTimerAlarms(recipeId, session.timers);
    final nextSessions = Map<String, RecipeCookingState>.from(state.sessions);
    nextSessions.remove(recipeId);

    state = state.copyWith(
      sessions: nextSessions,
      activeRecipeId: state.activeRecipeId == recipeId
          ? (nextSessions.isNotEmpty ? nextSessions.keys.first : null)
          : state.activeRecipeId,
    );
    _syncTickerState();
    _syncOngoingNotification();
    if (!nextSessions.values.any((s) => s.alarmActive)) {
      unawaited(ref.read(soundServiceProvider).stopLoop());
    }
    await _deleteCachedSessions(user.id);

    if (nextSessions.isEmpty) {
      ref.read(cookingPipVisibleProvider.notifier).state = false;
    }

    try {
      final rawElapsed = session.startedAt != null
          ? DateTime.now().difference(session.startedAt!)
          : Duration.zero;
      final elapsedMinutes = rawElapsed.inMinutes.clamp(0, 720);
      ref
          .read(kitchenMetricsTrackerProvider)
          .trackMealCookedCompleted(
            recipeId: recipeId,
            householdId: householdId,
            servings: recipe.servings,
            duration: Duration(minutes: elapsedMinutes),
          );
    } catch (_) {}

    // Clean up active household group cook session in the background
    if (householdId.isNotEmpty) {
      unawaited(() async {
        try {
          final groupSnap = await firestore
              .collection('group_cook_sessions')
              .where('householdId', isEqualTo: householdId)
              .where('recipeId', isEqualTo: recipeId)
              .get();
          if (groupSnap.docs.isEmpty) return;
          final batch = firestore.batch();
          for (final doc in groupSnap.docs) {
            batch.delete(doc.reference);
          }
          await batch.commit();
        } catch (_) {}
      }());
    }

    return result;
  }

  Future<Map<String, dynamic>> _cookingHistoryCostSnapshot(
    Recipe recipe,
  ) async {
    try {
      final personalization =
          ref.read(personalizationProvider).asData?.value ??
          UserPersonalization.empty();
      final costRequest = RecipeCostRequest.forRecipe(
        recipe,
        region: personalization.region,
        currency: personalization.currency,
      );
      var cost = ref.read(recipeCostProvider(costRequest));
      if (cost.isLoading ||
          (cost.priceCount == 0 && cost.missingPriceCount == 0)) {
        await ref.read(recipeCostProvider(costRequest).notifier).calculate();
        cost = ref.read(recipeCostProvider(costRequest));
      }
      final servings = recipe.servings <= 0 ? 1 : recipe.servings;
      final total = cost.totalCost > 0 ? cost.totalCost : 0.0;

      return {
        'costSnapshotVersion': 1,
        'costTotal': total,
        'costCurrency': cost.currency,
        'costPriceCount': cost.priceCount,
        'costMissingPriceCount': cost.missingPriceCount,
        'costPerServing': total / servings,
        'costServings': servings,
        'costGeneratedNational': cost.isAiEstimated,
      };
    } catch (_) {
      return {
        'costSnapshotVersion': 1,
        'costTotal': 0.0,
        'costCurrency': 'IDR',
        'costPriceCount': 0,
        'costMissingPriceCount': recipe.ingredients.length,
        'costPerServing': 0.0,
        'costServings': recipe.servings <= 0 ? 1 : recipe.servings,
        'costGeneratedNational': false,
      };
    }
  }

  Future<bool> recordLeftovers({
    required String historyId,
    required String recipeId,
    required String recipeTitle,
    required double servings,
  }) async {
    final user = ref.read(authStateProvider).value;
    if (user == null || historyId.isEmpty || servings <= 0) return false;

    var householdId = user.currentHouseholdId;
    if (householdId == null || householdId.isEmpty) {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.id)
          .get();
      householdId = userDoc.data()?['currentHouseholdId']?.toString();
    }
    if (householdId == null || householdId.isEmpty) {
      householdId = 'private_${user.id}';
    }

    try {
      await ref
          .read(pantryRepositoryProvider)
          .appendLeftoverDish(
            userId: user.id,
            householdId: householdId,
            actorUserId: user.id,
            recipeId: recipeId,
            recipeTitle: recipeTitle,
            historyId: historyId,
            servings: servings,
          );
      return true;
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'CookingLeftovers',
        operation: 'appendLeftoverDish',
        path: 'households/$householdId/pantry_lines',
        error: e,
        stackTrace: st,
      );
      Logger.error('recordLeftovers failed for $recipeId', e, st);
      rethrow;
    }
  }

  Future<bool> submitCookedReviewPhoto({
    required String recipeId,
    required String photoUrl,
    String? comment,
    double rating = 5.0,
  }) async {
    final user = ref.read(authStateProvider).value;
    if (user == null || recipeId.isEmpty || photoUrl.isEmpty) return false;

    try {
      await FirebaseFirestore.instance
          .collection('recipes')
          .doc(recipeId)
          .collection('reviews')
          .add({
            'userId': user.id,
            'userName': user.displayName.isEmpty
                ? 'Home Cook'
                : user.displayName,
            'userAvatar': user.avatarUrl ?? '',
            'photoUrl': photoUrl,
            'comment': comment ?? 'Cooked this!',
            'rating': rating,
            'createdAt': FieldValue.serverTimestamp(),
          });
      return true;
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'RecipeReviews',
        operation: 'submitCookedReviewPhoto',
        path: 'recipes/$recipeId/reviews',
        error: e,
        stackTrace: st,
      );
      Logger.error('submitCookedReviewPhoto failed for $recipeId', e, st);
      return false;
    }
  }

  Future<bool> undoPantryDeductions(String historyId) async {
    final user = ref.read(authStateProvider).value;
    if (user == null || historyId.isEmpty) return false;

    final firestore = FirebaseFirestore.instance;
    final historyRef = firestore.collection('cooking_history').doc(historyId);

    try {
      return await firestore.runTransaction<bool>((transaction) async {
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

        final pendingRestores =
            <({
              DocumentReference<Map<String, dynamic>> ref,
              Map<String, dynamic> restoration,
              Map<String, dynamic> data,
            })>[];
        for (final raw in restorations) {
          if (raw is! Map) continue;
          final restoration = Map<String, dynamic>.from(raw);
          final lineId = restoration['lineId']?.toString() ?? '';
          final data = restoration['data'];
          if (lineId.isEmpty || data is! Map) continue;

          final lineRef = firestore
              .collection('households')
              .doc(householdId)
              .collection('pantry_lines')
              .doc(lineId);
          pendingRestores.add((
            ref: lineRef,
            restoration: restoration,
            data: Map<String, dynamic>.from(data),
          ));
        }

        if (pendingRestores.isEmpty) return false;

        // Read all current pantry lines before issuing any writes in the transaction.
        final currentSnapshots = await Future.wait(
          pendingRestores.map((item) => transaction.get(item.ref)),
        );

        var restoredAny = false;
        for (var i = 0; i < pendingRestores.length; i++) {
          final item = pendingRestores[i];
          final currentSnap = currentSnapshots[i];
          if (!canSafelyRestorePantryLine(
            restoration: item.restoration,
            historyId: historyId,
            currentlyExists: currentSnap.exists,
            currentData: currentSnap.data(),
          )) {
            continue;
          }
          transaction.set(
            item.ref,
            item.data,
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
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'CookingHistory',
        operation: 'undoPantryDeductions',
        path: 'cooking_history/$historyId',
        error: e,
        stackTrace: st,
      );
      Logger.error('undoPantryDeductions failed for $historyId', e, st);
      return false;
    }
  }

  Map<String, dynamic> _deepCopyLineData(Map<String, dynamic> data) {
    return {
      for (final entry in data.entries)
        entry.key: entry.value is Map
            ? Map<String, dynamic>.from(entry.value as Map)
            : entry.value,
    };
  }

  Future<Map<String, Set<String>>> _candidatePantryLineIdsForDeductions({
    required FirebaseFirestore firestore,
    required String householdId,
    required Iterable<_CookingPantryDeductionInput> inputs,
  }) async {
    final result = <String, Set<String>>{};
    if (householdId.isEmpty) return result;

    final ingredientIds = inputs
        .map((input) => input.ingredientId)
        .where((id) => id.isNotEmpty && id != 'unknown_ingredient')
        .toSet()
        .toList(growable: false);
    if (ingredientIds.isEmpty) return result;

    for (final ingredientId in ingredientIds) {
      result[ingredientId] = <String>{ingredientId};
    }

    try {
      final pantryColl = firestore
          .collection('households')
          .doc(householdId)
          .collection('pantry_lines');
      final chunks = <List<String>>[
        for (var i = 0; i < ingredientIds.length; i += 30)
          ingredientIds.sublist(
            i,
            (i + 30) < ingredientIds.length ? (i + 30) : ingredientIds.length,
          ),
      ];
      final snapshots = await Future.wait(
        chunks.map(
          (chunk) =>
              pantryColl.where('ingredientId', whereIn: chunk).get(),
        ),
      );
      for (final snapshot in snapshots) {
        for (final doc in snapshot.docs) {
          final ingId = doc.data()['ingredientId']?.toString().trim();
          if (ingId != null && result.containsKey(ingId)) {
            result[ingId]!.add(doc.id);
          }
        }
      }
    } catch (_) {
      // Keep the canonical doc-id fallback if the batch lookup fails.
    }

    return result;
  }

  List<String> _sortedDeductionCandidateLineIds({
    required Map<String, Map<String, dynamic>> workingLines,
    required _CookingPantryDeductionInput input,
    required Set<String> candidateLineIds,
  }) {
    final candidates = candidateLineIds.where((lineId) {
      final data = workingLines[lineId];
      return data != null && _lineCanServeDeduction(data, input);
    }).toList();

    candidates.sort((a, b) {
      if (a == input.lineId && b != input.lineId) return -1;
      if (b == input.lineId && a != input.lineId) return 1;
      final aData = workingLines[a]!;
      final bData = workingLines[b]!;
      final aConfidence =
          _doubleFromAny(aData['identityConfidence']) +
          _doubleFromAny(aData['quantityConfidence']);
      final bConfidence =
          _doubleFromAny(bData['identityConfidence']) +
          _doubleFromAny(bData['quantityConfidence']);
      return bConfidence.compareTo(aConfidence);
    });

    return candidates;
  }

  bool _lineCanServeDeduction(
    Map<String, dynamic> lineData,
    _CookingPantryDeductionInput input,
  ) {
    final ingredientId = lineData['ingredientId']?.toString().trim();
    if (ingredientId != null &&
        ingredientId.isNotEmpty &&
        ingredientId != input.ingredientId) {
      return false;
    }

    final status = lineData['status']?.toString().toLowerCase();
    if (status == 'empty' || status == 'deleted') return false;

    final identityConfidence = _doubleFromAny(lineData['identityConfidence']);
    if (identityConfidence > 0 && identityConfidence < 0.35) return false;

    return true;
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
      final recipeAvailable = recipeUnit == pantryUnit
          ? oldQty
          : UnitConverter.convert(oldQty, pantryUnit, recipeUnit);
      if (recipeAvailable == null || recipeAvailable <= 0) return null;
      final consumedInRecipeUnit = input.quantity.clamp(0.0, recipeAvailable);
      consumedInPantryUnit =
          UnitConverter.convert(consumedInRecipeUnit, recipeUnit, pantryUnit) ??
          consumedInPantryUnit.clamp(0.0, oldQty);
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

      if (newQty <= 0) {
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
        'recipeAmount': consumedInRecipeUnit,
        'recipeUnit': input.unit,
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
      'recipeAmount': 0,
      'recipeUnit': input.unit,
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
      nextAdjusted.remove(ingredientId);
    } else {
      nextChecked.add(ingredientId);
      // Auto-set default quantity if not already adjusted
      if (!nextAdjusted.containsKey(ingredientId)) {
        final ingredientIndex = session.recipe.ingredients.indexWhere(
          (i) => i.id == ingredientId,
        );
        if (ingredientIndex == -1) return;
        final ingredient = session.recipe.ingredients[ingredientIndex];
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
    unawaited(_persist(recipeId));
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
    unawaited(_persist(recipeId));
  }

  ({List<StepTimer> timers, List<StepTimer> dropped}) _mergeTimersForStepChange(
    RecipeCookingState session,
    int targetIndex,
  ) {
    final nextStepTimers = _createTimersForStep(session.recipe, targetIndex);
    // Preserve every active, paused-midway, finished-alarm, or custom timer
    // across step changes so multiple timers stay visible on every step.
    final preserved = <String, StepTimer>{
      for (final t in session.timers)
        if (t.isRunning ||
            t.remaining < t.duration ||
            t.id.startsWith('custom_'))
          t.id: t,
    };
    final merged = <StepTimer>[];
    final seenIds = <String>{};
    for (final entry in preserved.entries) {
      merged.add(entry.value);
      seenIds.add(entry.key);
    }
    for (final t in nextStepTimers) {
      if (!seenIds.contains(t.id)) {
        merged.add(t);
        seenIds.add(t.id);
      }
    }
    final dropped = session.timers
        .where((t) => !seenIds.contains(t.id))
        .toList();
    return (timers: merged, dropped: dropped);
  }

  void addCustomTimer(String recipeId, int seconds, {String? label}) {
    final session = state.sessions[recipeId];
    if (session == null || seconds <= 0) return;
    final id = 'custom_${DateTime.now().millisecondsSinceEpoch}';
    final newTimer = StepTimer(
      id: id,
      duration: seconds,
      remaining: seconds,
      isRunning: true,
      startTime: DateTime.now(),
      remainingAtStart: seconds,
    );
    final nextSession = session.copyWith(
      timers: [...session.timers, newTimer],
      updatedAt: DateTime.now(),
    );
    state = state.copyWith(
      sessions: {...state.sessions, recipeId: nextSession},
    );
    _syncTickerState();
    unawaited(_scheduleTimerAlarm(recipeId, nextSession, newTimer));
    unawaited(_persist(recipeId));
  }

  void removeTimer(String recipeId, String timerId) {
    final session = state.sessions[recipeId];
    if (session == null) return;
    final nextTimers =
        session.timers.where((t) => t.id != timerId).toList(growable: false);
    if (nextTimers.length == session.timers.length) return;
    unawaited(_cancelTimerAlarm(recipeId, timerId));
    final nextSession = session.copyWith(
      timers: nextTimers,
      updatedAt: DateTime.now(),
    );
    state = state.copyWith(
      sessions: {...state.sessions, recipeId: nextSession},
    );
    _syncTickerState();
    unawaited(_persist(recipeId));
  }

  void nextStep(String recipeId) {
    final session = state.sessions[recipeId];
    if (session == null) return;

    if (session.currentStepIndex < session.recipe.steps.length - 1) {
      final nextIndex = session.currentStepIndex + 1;
      final merged = _mergeTimersForStepChange(session, nextIndex);
      unawaited(_cancelSessionTimerAlarms(recipeId, merged.dropped));
      final nextSession = session.copyWith(
        currentStepIndex: nextIndex,
        timers: merged.timers,
        updatedAt: DateTime.now(),
      );
      state = state.copyWith(
        sessions: {...state.sessions, recipeId: nextSession},
      );
      _syncTickerState();
      unawaited(_persist(recipeId));
    }
  }

  void previousStep(String recipeId) {
    final session = state.sessions[recipeId];
    if (session == null) return;

    if (session.currentStepIndex > 0) {
      final prevIndex = session.currentStepIndex - 1;
      final merged = _mergeTimersForStepChange(session, prevIndex);
      unawaited(_cancelSessionTimerAlarms(recipeId, merged.dropped));
      final nextSession = session.copyWith(
        currentStepIndex: prevIndex,
        timers: merged.timers,
        updatedAt: DateTime.now(),
      );
      state = state.copyWith(
        sessions: {...state.sessions, recipeId: nextSession},
      );
      _syncTickerState();
      unawaited(_persist(recipeId));
    }
  }

  void goToStep(String recipeId, int stepIndex) {
    final session = state.sessions[recipeId];
    if (session == null) return;
    if (stepIndex < 0 || stepIndex >= session.recipe.steps.length) return;
    if (stepIndex == session.currentStepIndex) return;

    final merged = _mergeTimersForStepChange(session, stepIndex);
    unawaited(_cancelSessionTimerAlarms(recipeId, merged.dropped));
    final nextSession = session.copyWith(
      currentStepIndex: stepIndex,
      timers: merged.timers,
      updatedAt: DateTime.now(),
    );
    state = state.copyWith(
      sessions: {...state.sessions, recipeId: nextSession},
    );
    _syncTickerState();
    unawaited(_persist(recipeId));
  }

  void toggleTimer(String recipeId, String timerId) {
    final session = state.sessions[recipeId];
    if (session == null) return;

    StepTimer? updatedTimer;
    final now = DateTime.now();
    final nextTimers = session.timers.map((t) {
      if (t.id != timerId) return t;
      final isStarting = !t.isRunning;
      final remaining = t.currentRemaining;
      if (isStarting && remaining <= 0) {
        updatedTimer = t;
        return t;
      }
      final nextTimer = t.copyWith(
        remaining: remaining,
        isRunning: isStarting,
        startTime: isStarting ? now : null,
        remainingAtStart: isStarting ? remaining : null,
      );
      updatedTimer = nextTimer;
      return nextTimer;
    }).toList();

    final nextSession = session.copyWith(
      timers: nextTimers,
      updatedAt: DateTime.now(),
    );

    state = state.copyWith(
      sessions: {...state.sessions, recipeId: nextSession},
    );
    _syncTickerState();
    if (updatedTimer != null && updatedTimer!.isRunning) {
      unawaited(_scheduleTimerAlarm(recipeId, nextSession, updatedTimer!));
    } else {
      unawaited(_cancelTimerAlarm(recipeId, timerId));
    }
    unawaited(_persist(recipeId));
  }

  void setTimer(String recipeId, String timerId, int seconds) {
    final session = state.sessions[recipeId];
    if (session == null) return;

    StepTimer? updatedTimer;
    final now = DateTime.now();
    final nextSeconds = seconds < 0 ? 0 : seconds;
    final nextTimers = session.timers.map((t) {
      if (t.id != timerId) return t;
      final shouldKeepRunning = t.isRunning && nextSeconds > 0;
      final nextTimer = t.copyWith(
        duration: math.max(t.duration, nextSeconds),
        remaining: nextSeconds,
        isRunning: shouldKeepRunning,
        remainingAtStart: shouldKeepRunning ? nextSeconds : null,
        startTime: shouldKeepRunning ? now : null,
      );
      updatedTimer = nextTimer;
      return nextTimer;
    }).toList();

    final nextSession = session.copyWith(
      timers: nextTimers,
      updatedAt: DateTime.now(),
    );

    state = state.copyWith(
      sessions: {...state.sessions, recipeId: nextSession},
    );
    _syncTickerState();
    if (updatedTimer != null && updatedTimer!.isRunning) {
      unawaited(_scheduleTimerAlarm(recipeId, nextSession, updatedTimer!));
    } else {
      unawaited(_cancelTimerAlarm(recipeId, timerId));
    }
    unawaited(_persist(recipeId));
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
    _syncTickerState();
    unawaited(_cancelTimerAlarm(recipeId, timerId));
    unawaited(_persist(recipeId));
    _syncOngoingNotification();
  }

  void addTimeToTimer(String recipeId, String timerId, int secondsToAdd) {
    final session = state.sessions[recipeId];
    if (session == null) return;

    final timer = session.timers.firstWhere(
      (t) => t.id == timerId,
      orElse: () => const StepTimer(id: '', duration: 0, remaining: 0),
    );
    if (timer.id.isEmpty) return;

    final currentRemaining = timer.currentRemaining;
    setTimer(recipeId, timerId, currentRemaining + secondsToAdd);
  }

  void pauseAllTimers(String recipeId) {
    final session = state.sessions[recipeId];
    if (session == null) return;

    final nextTimers = session.timers.map((t) {
      if (!t.isRunning) return t;
      return t.copyWith(
        remaining: t.currentRemaining,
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
    _syncTickerState();
    unawaited(_cancelSessionTimerAlarms(recipeId, session.timers));
    unawaited(_persist(recipeId));
  }

  void resumeTimers(String recipeId) {
    final session = state.sessions[recipeId];
    if (session == null) return;

    final now = DateTime.now();
    final nextTimers = session.timers.map((t) {
      final remaining = t.currentRemaining;
      if (t.isRunning || remaining <= 0) return t;
      return t.copyWith(
        remaining: remaining,
        isRunning: true,
        startTime: now,
        remainingAtStart: remaining,
      );
    }).toList();

    final nextSession = session.copyWith(timers: nextTimers, updatedAt: now);

    state = state.copyWith(
      sessions: {...state.sessions, recipeId: nextSession},
    );
    _syncTickerState();
    _scheduleRunningTimerAlarms(recipeId, nextSession);
    unawaited(_persist(recipeId));
  }

  void restartTimers(String recipeId) {
    final session = state.sessions[recipeId];
    if (session == null) return;

    final now = DateTime.now();
    final nextTimers = session.timers.map((t) {
      return t.copyWith(
        remaining: t.duration,
        isRunning: true,
        startTime: now,
        remainingAtStart: t.duration,
      );
    }).toList();

    final nextSession = session.copyWith(timers: nextTimers, updatedAt: now);

    state = state.copyWith(
      sessions: {...state.sessions, recipeId: nextSession},
    );
    _syncTickerState();
    _scheduleRunningTimerAlarms(recipeId, nextSession);
    unawaited(_persist(recipeId));
  }

  void toggleHandsFreeMode(String recipeId) {
    final session = state.sessions[recipeId];
    if (session == null) return;

    final nextSession = session.copyWith(
      handsFreeMode: !session.handsFreeMode,
      updatedAt: DateTime.now(),
    );

    state = state.copyWith(
      sessions: {...state.sessions, recipeId: nextSession},
    );
    unawaited(_persist(recipeId));
  }

  void toggleLargeTypeMode(String recipeId) {
    final session = state.sessions[recipeId];
    if (session == null) return;

    final nextSession = session.copyWith(
      largeTypeMode: !session.largeTypeMode,
      updatedAt: DateTime.now(),
    );

    state = state.copyWith(
      sessions: {...state.sessions, recipeId: nextSession},
    );
    unawaited(_persist(recipeId));
  }

  Future<void> cancelCooking(String recipeId) async {
    final user = ref.read(authStateProvider).value;
    final session = state.sessions[recipeId];

    if (user != null) {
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
          .doc(_parentRecipeId(recipeId));
      batch.delete(planDoc);
      if (_parentRecipeId(recipeId) != recipeId) {
        batch.delete(
          FirebaseFirestore.instance
              .collection('users')
              .doc(user.id)
              .collection('cooking_plans')
              .doc(recipeId),
        );
      }

      try {
        await batch.commit();
      } catch (e, st) {
        FirestorePermissionLogger.logIfPermissionDenied(
          feature: 'CookingSessions',
          operation: 'cancelCookingBatch',
          path: 'users/${user.id}/active_cooking_sessions/$recipeId',
          error: e,
          stackTrace: st,
        );
        Logger.error('cancelCooking batch commit failed for $recipeId', e, st);
      }
    }

    if (session != null) {
      await _cancelSessionTimerAlarms(recipeId, session.timers);
    }
    final nextSessions = Map<String, RecipeCookingState>.from(state.sessions);
    nextSessions.remove(recipeId);

    state = state.copyWith(
      sessions: nextSessions,
      activeRecipeId: state.activeRecipeId == recipeId
          ? (nextSessions.isNotEmpty ? nextSessions.keys.first : null)
          : state.activeRecipeId,
    );
    _syncTickerState();
    _syncOngoingNotification();
    if (!nextSessions.values.any((s) => s.alarmActive)) {
      unawaited(ref.read(soundServiceProvider).stopLoop());
    }
    if (user != null) {
      await _deleteCachedSessions(user.id);
    }

    // Ensure providers are reset and PiP is hidden
    ref.read(isCookingPageActiveProvider.notifier).state = false;
    if (nextSessions.isEmpty) {
      ref.read(cookingPipVisibleProvider.notifier).state = false;
    }
  }

  void tick() {
    if (state.sessions.isEmpty) return;
    if (!_hasRunningTimer) {
      _syncTickerState();
      return;
    }

    final nextSessions = Map<String, RecipeCookingState>.from(state.sessions);
    final triggeredRecipeIds = <String>[];
    final triggeredTimerIdsByRecipe = <String, List<String>>{};
    final triggeredDedupePartsByRecipe = <String, List<String>>{};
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
            triggeredTimerIdsByRecipe
                .putIfAbsent(recipeId, () => <String>[])
                .add(t.id);
            triggeredDedupePartsByRecipe
                .putIfAbsent(recipeId, () => <String>[])
                .add(
                  '${t.id}:${t.startTime?.millisecondsSinceEpoch ?? t.duration}',
                );
            return t.copyWith(
              remaining: 0,
              isRunning: false,
              startTime: null,
              remainingAtStart: null,
            );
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
        triggeredRecipeIds.add(recipeId);
        _resolveSoundService().startLoop(SleraSound.timerAlarm);
        for (final timerId in triggeredTimerIdsByRecipe[recipeId] ?? const []) {
          unawaited(_cancelTimerAlarm(recipeId, timerId));
        }
        final t = lookupAppLocalizations(PlatformDispatcher.instance.locale);
        ref
            .read(notificationServiceProvider)
            .showLocalNotification(
              title: t.timerFinishedTitle,
              body: t.timerFinishedBody(session.recipe.title),
              channelId: 'cooking_alarms',
              channelName: 'Cooking Alarms',
              saveToHistory: true,
              type: NotificationType.cooking,
              metadata: {
                'recipeId': recipeId,
                'timerIds': triggeredTimerIdsByRecipe[recipeId] ?? const [],
              },
              dedupeKey:
                  'cooking_timer:$recipeId:${(triggeredDedupePartsByRecipe[recipeId] ?? const []).join('|')}',
            );
      }
      changed = true;
    }

    if (changed) {
      state = state.copyWith(sessions: nextSessions);
      _syncTickerState();
      for (final recipeId in triggeredRecipeIds) {
        unawaited(_persist(recipeId));
      }
      _syncOngoingNotification();
    }
  }

  void _syncOngoingNotification() {
    if (state.sessions.isEmpty) {
      if (_lastOngoingNotificationSignature == null) return;
      _lastOngoingNotificationSignature = null;
      unawaited(
        ref
            .read(notificationServiceProvider)
            .cancelOngoingCookingNotification(),
      );
      return;
    }

    final session = state.activeSession ?? state.sessions.values.first;
    final recipe = session.recipe;
    final stepIndex = session.currentStepIndex;
    final totalSteps = recipe.steps.length;
    final currentInstruction = stepIndex < totalSteps
        ? recipe.steps[stepIndex].instruction
        : 'Cooking in progress';

    final activeTimer = session.timers.cast<StepTimer?>().firstWhere(
      (t) => t?.isRunning == true,
      orElse: () => null,
    );
    final displayTimer =
        activeTimer ??
        (session.timers.isNotEmpty ? session.timers.first : null);

    String? timerText;
    if (displayTimer != null) {
      final remaining = displayTimer.currentRemaining;
      final m = (remaining ~/ 60).toString().padLeft(2, '0');
      final s = (remaining % 60).toString().padLeft(2, '0');
      timerText = '$m:$s';
    }

    final signature =
        '${recipe.id}|$stepIndex|$totalSteps|$currentInstruction|${timerText ?? ''}';
    if (signature == _lastOngoingNotificationSignature) return;
    _lastOngoingNotificationSignature = signature;

    unawaited(
      ref
          .read(notificationServiceProvider)
          .showOngoingCookingNotification(
            recipeId: recipe.id,
            recipeTitle: recipe.title,
            stepIndex: stepIndex,
            totalSteps: totalSteps,
            stepInstruction: currentInstruction,
            timerText: timerText,
          ),
    );
  }

  void dismissAlarm(String recipeId) {
    _resolveSoundService().stopLoop();
    final session = state.sessions[recipeId];
    if (session == null) return;

    final nextSession = session.copyWith(
      alarmActive: false,
      updatedAt: DateTime.now(),
    );

    state = state.copyWith(
      sessions: {...state.sessions, recipeId: nextSession},
    );
    unawaited(_persist(recipeId));
    _syncOngoingNotification();
  }

  void setActiveSession(String recipeId) {
    if (state.sessions.containsKey(recipeId)) {
      state = state.copyWith(activeRecipeId: recipeId);
      _syncOngoingNotification();
    }
  }

  @override
  void dispose() {
    _soundService?.stopLoop();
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

final cookingPipExpandedProvider = StateProvider<bool>((ref) => false);

final isCookingPageActiveProvider = StateProvider<bool>((ref) => false);

final cookingPipRectProvider = StateProvider<Rect?>((ref) => null);

Map<String, dynamic> recipeSnapshotMap(Recipe recipe) {
  return _compactCookingSnapshotMap({
    'id': recipe.id,
    'title': recipe.title,
    'description': recipe.description,
    'ingredients': recipe.ingredients.map((ingredient) {
      return {
        'id': ingredient.id,
        'name': ingredient.name,
        'displayName': ingredient.displayName,
        'quantity': ingredient.quantity,
        'unit': ingredient.unit,
        'note': ingredient.note,
        'ingredientId': ingredient.ingredientId,
      };
    }).toList(),
    'steps': recipe.steps.map((step) {
      return {
        'index': step.index,
        'instruction': step.instruction,
        'timers': step.timers,
        'imageUrls': step.imageUrls,
        'videoUrls': step.videoUrls,
        'videoTimestamp': step.videoTimestamp,
      };
    }).toList(),
    'authorId': recipe.authorId,
    'createdAt': recipe.createdAt.toIso8601String(),
    'servings': recipe.servings,
    'sourceType': recipe.sourceType,
    'sourceUrl': recipe.sourceUrl,
    'sourceAuthor': recipe.sourceAuthor,
    'originalLanguage': recipe.originalLanguage,
    'tags': recipe.tags,
    'imageUrls': recipe.imageUrls,
    'videoUrl': recipe.videoUrl,
    'mainImageUrl': recipe.mainImageUrl,
    'thumbnailUrl': recipe.thumbnailUrl,
    'notes': recipe.notes,
    'portionSize': recipe.portionSize,
    'hardware': recipe.hardware,
    'originRegion': recipe.originRegion,
    'visibility': recipe.visibility,
  });
}

Map<String, dynamic> _compactCookingSnapshotMap(Map<String, dynamic> map) {
  final compacted = <String, dynamic>{};
  for (final entry in map.entries) {
    final value = _compactCookingSnapshotValue(entry.value);
    if (value != null) {
      compacted[entry.key] = value;
    }
  }
  return compacted;
}

Object? _compactCookingSnapshotValue(Object? value) {
  if (value == null) return null;
  if (value is String && value.trim().isEmpty) return null;
  if (value is Map) {
    final compacted = _compactCookingSnapshotMap({
      for (final entry in value.entries) entry.key.toString(): entry.value,
    });
    return compacted.isEmpty ? null : compacted;
  }
  if (value is Iterable) {
    final compacted = value
        .map(_compactCookingSnapshotValue)
        .whereType<Object>()
        .toList();
    return compacted.isEmpty ? null : compacted;
  }
  return value;
}

Recipe? recipeFromSessionSnapshot(String recipeId, Map<String, dynamic> data) {
  final rawSnapshot = data['recipeSnapshot'];
  if (rawSnapshot is! Map) return null;

  final snapshot = _normalizeCookingMap(rawSnapshot);
  if (snapshot.isEmpty) return null;

  return RecipeModel.fromMap(recipeId, snapshot);
}

RecipeCookingState? cookingSessionFromCacheMap(String recipeId, Map raw) {
  final data = _normalizeCookingMap(raw);
  final recipe = recipeFromSessionSnapshot(recipeId, data);
  if (recipe == null) return null;

  return _cookingStateFromMap(
    recipe: recipe,
    data: data,
    updatedAt:
        dateTimeFromCookingValue(
          data['updatedAt'] ?? data['updatedAtMillis'],
        ) ??
        DateTime.now(),
  );
}

RecipeCookingState _cookingStateFromMap({
  required Recipe recipe,
  required Map<String, dynamic> data,
  required DateTime updatedAt,
}) {
  final timersRaw = data['timers'];
  final timers = timersRaw is List
      ? timersRaw
            .whereType<Map>()
            .map((timer) => StepTimer.fromMap(_normalizeCookingMap(timer)))
            .toList()
      : const <StepTimer>[];

  final checkedRaw = data['checkedIngredients'];
  final checkedIngredients = checkedRaw is List
      ? checkedRaw.map((value) => value.toString()).toSet()
      : <String>{};

  return RecipeCookingState(
    recipe: recipe,
    currentStepIndex: intFromCookingValue(data['currentStepIndex']) ?? 0,
    timers: timers,
    checkedIngredients: checkedIngredients,
    adjustedQuantities: parseCookingAdjustedQuantities(
      data['adjustedQuantities'],
    ),
    updatedAt: updatedAt,
    startedAt: dateTimeFromCookingValue(
      data['startedAt'] ?? data['startedAtMillis'],
    ),
    alarmActive: data['alarmActive'] == true,
    handsFreeMode: data['handsFreeMode'] == true,
    largeTypeMode: data['largeTypeMode'] == true,
  );
}

@visibleForTesting
bool canSafelyRestorePantryLine({
  required Map<String, dynamic> restoration,
  required String historyId,
  required bool currentlyExists,
  Map<String, dynamic>? currentData,
}) {
  final wasDeleted = restoration['wasDeleted'] == true;
  if (wasDeleted) {
    // If the line was deleted during the cook but now exists again,
    // another member restocked or re-added it.
    return !currentlyExists;
  }

  if (!currentlyExists || currentData == null) {
    // Line was depleted/deleted after the cook.
    return false;
  }

  final lastCookId = currentData['lastModifiedByCookId']?.toString();
  if (lastCookId != historyId) {
    return false;
  }

  if (restoration.containsKey('postCookQuantity')) {
    final expectedQty = (restoration['postCookQuantity'] as num?)?.toDouble();
    final currentQty =
        ((currentData['quantity'] as Map?)?['value'] as num?)?.toDouble();
    if (expectedQty != null &&
        currentQty != null &&
        (currentQty - expectedQty).abs() > 1e-6) {
      return false;
    }
  }

  return true;
}

Map<String, dynamic> _normalizeCookingMap(Map raw) {
  return <String, dynamic>{
    for (final entry in raw.entries)
      entry.key.toString(): _normalizeCookingValue(entry.value),
  };
}

dynamic _normalizeCookingValue(dynamic value) {
  if (value is Map) {
    return _normalizeCookingMap(value);
  }
  if (value is List) {
    return value.map(_normalizeCookingValue).toList();
  }
  return value;
}

Map<String, double> parseCookingAdjustedQuantities(dynamic value) {
  if (value is! Map) return const {};

  final parsed = <String, double>{};
  for (final entry in value.entries) {
    final amount = _doubleOrNull(entry.value);
    if (amount == null) continue;
    parsed[entry.key.toString()] = amount;
  }
  return parsed;
}

double? _doubleOrNull(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

int? intFromCookingValue(dynamic value) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

DateTime? dateTimeFromCookingValue(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is num) {
    return DateTime.fromMillisecondsSinceEpoch(value.toInt());
  }
  if (value is String) {
    final parsedDate = DateTime.tryParse(value);
    if (parsedDate != null) return parsedDate;
    final parsedMillis = int.tryParse(value);
    if (parsedMillis != null) {
      return DateTime.fromMillisecondsSinceEpoch(parsedMillis);
    }
  }
  return null;
}

String _parentRecipeId(String recipeId) {
  return LegacyRecipeVariationId.parse(recipeId)?.parentId ?? recipeId;
}

final cookCountProvider = StreamProvider.autoDispose.family<int, String>((
  ref,
  recipeId,
) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return Stream.value(0);

  return FirebaseFirestore.instance
      .collection('cooking_history')
      .where('userId', isEqualTo: userId)
      .where('recipeId', isEqualTo: recipeId)
      .snapshots()
      .map((s) => s.docs.length);
});
