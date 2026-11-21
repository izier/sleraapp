import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/firestore/resilient_firestore_stream.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../data/repositories/auto_replenish_repository.dart';
import '../../domain/entities/auto_replenish_rule.dart';
import '../../domain/entities/pantry_line.dart';
import '../../domain/services/auto_replenish_evaluator.dart';
import 'pantry_providers.dart';

final autoReplenishRepositoryProvider = Provider<AutoReplenishRepository>((ref) {
  return AutoReplenishRepositoryImpl(FirebaseFirestore.instance);
});

final autoReplenishRulesProvider =
    StreamProvider<List<AutoReplenishRule>>((ref) {
  final isLoading = ref.watch(authIsLoadingProvider);
  if (isLoading) {
    return const Stream.empty();
  }
  final uid = verifiedAuthenticatedUid(ref);
  final householdKey = ref.watch(currentUserHouseholdKeyProvider);
  if (uid == null || householdKey == null) {
    return Stream.value(const <AutoReplenishRule>[]);
  }
  return resilientFirestoreStream(
    ref
        .watch(pantryHouseholdIdProvider(householdKey).future)
        .asStream()
        .asyncExpand(
          (householdId) => ref
              .watch(autoReplenishRepositoryProvider)
              .streamRules(householdId),
        ),
    fallback: const <AutoReplenishRule>[],
    contextLabel: 'auto_replenish_rules($uid)',
  );
});

final autoReplenishControllerProvider =
    AsyncNotifierProvider<AutoReplenishController, void>(() {
  return AutoReplenishController();
});

class AutoReplenishController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> saveRule(AutoReplenishRule rule) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      var activeRule = rule;
      if (activeRule.householdId.isEmpty) {
        final user = ref.read(authStateProvider).value;
        if (user != null) {
          final householdId = await resolvePantryHouseholdId(user);
          activeRule = activeRule.copyWith(householdId: householdId);
        }
      }
      await ref.read(autoReplenishRepositoryProvider).saveRule(activeRule);
    });
  }

  Future<void> deleteRule(String ruleId) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    final householdId = await resolvePantryHouseholdId(user);

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(autoReplenishRepositoryProvider).deleteRule(householdId, ruleId);
    });
  }

  Future<void> toggleRule(AutoReplenishRule rule, bool isEnabled) async {
    final updated = rule.copyWith(
      isEnabled: isEnabled,
      updatedAt: DateTime.now(),
    );
    await saveRule(updated);
  }

  Future<int> evaluateAndReplenish({
    required List<PantryLine> pantryLines,
  }) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return 0;

    final rules = ref.read(autoReplenishRulesProvider).value ?? [];
    if (rules.isEmpty) return 0;

    final currentShoppingItems = ref.read(shoppingListProvider).value ?? [];

    final now = DateTime.now();
    final candidates = AutoReplenishEvaluator.evaluate(
      rules: rules,
      pantryLines: pantryLines,
      currentShoppingItems: currentShoppingItems,
      now: now,
    );

    if (candidates.isEmpty) return 0;

    final householdId = await resolvePantryHouseholdId(user);
    final shoppingController = ref.read(shoppingListControllerProvider);
    final repo = ref.read(autoReplenishRepositoryProvider);

    var addedCount = 0;
    for (final candidate in candidates) {
      final quantityString = candidate.restockUnit.isNotEmpty
          ? '${candidate.restockQuantity == candidate.restockQuantity.toInt() ? candidate.restockQuantity.toInt() : candidate.restockQuantity} ${candidate.restockUnit}'
          : '${candidate.restockQuantity == candidate.restockQuantity.toInt() ? candidate.restockQuantity.toInt() : candidate.restockQuantity}';

      await shoppingController.addItem(
        name: candidate.restockName.toLowerCase(),
        quantity: quantityString,
        category: candidate.category,
        storageType: candidate.storageType,
        ingredientId: candidate.rule.ingredientId,
      );

      await repo.updateLastTriggered(householdId, candidate.rule.id, now);
      addedCount++;
    }

    return addedCount;
  }
}
