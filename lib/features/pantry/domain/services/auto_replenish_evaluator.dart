import '../../../shopping/domain/entities/shopping_item.dart';
import '../entities/auto_replenish_rule.dart';
import '../entities/pantry_line.dart';
import 'pantry_ingredient.dart';

enum AutoReplenishTriggerReason {
  lowStockThreshold,
  scheduledRestockDay,
  both,
}

class AutoReplenishCandidate {
  const AutoReplenishCandidate({
    required this.rule,
    required this.reason,
    required this.currentPantryStock,
    required this.restockName,
    required this.restockQuantity,
    required this.restockUnit,
    required this.category,
    required this.storageType,
  });

  final AutoReplenishRule rule;
  final AutoReplenishTriggerReason reason;
  final double currentPantryStock;
  final String restockName;
  final double restockQuantity;
  final String restockUnit;
  final String category;
  final String storageType;
}

class AutoReplenishEvaluator {
  const AutoReplenishEvaluator._();

  static List<AutoReplenishCandidate> evaluate({
    required List<AutoReplenishRule> rules,
    required List<PantryLine> pantryLines,
    required List<ShoppingListItem> currentShoppingItems,
    required DateTime now,
  }) {
    final List<AutoReplenishCandidate> candidates = [];

    // Map existing unbought shopping list items for fast identity check
    final openShoppingSlugs = <String>{};
    for (final item in currentShoppingItems) {
      if (!item.isChecked) {
        if (item.ingredientId != null && item.ingredientId!.trim().isNotEmpty) {
          final idLower = item.ingredientId!.trim().toLowerCase();
          openShoppingSlugs.add(idLower);
          openShoppingSlugs.add(PantryIngredientIds.localFromDisplayName(idLower));
        }
        final nameLower = item.name.trim().toLowerCase();
        openShoppingSlugs.add(nameLower);
        openShoppingSlugs.add(PantryIngredientIds.localFromDisplayName(nameLower));
      }
    }

    // Map pantry items by ingredientId, canonical ontology ID, and normalized name
    final pantryMap = <String, PantryLine>{};
    for (final line in pantryLines) {
      if (line.effectiveConfidence >= 0.4) {
        final lineIdLower = line.ingredientId.toLowerCase();
        final lineNameLower = line.displayName.trim().toLowerCase();
        pantryMap[lineIdLower] = line;
        pantryMap[lineNameLower] = line;
        pantryMap[PantryIngredientIds.localFromDisplayName(lineNameLower)] = line;
        pantryMap[PantryIngredientIds.localFromDisplayName(lineIdLower)] = line;
      }
    }

    for (final rule in rules) {
      if (!rule.isEnabled) continue;

      final ruleSlug = rule.ingredientId.toLowerCase();
      final ruleName = rule.displayName.trim().toLowerCase();
      final canonicalRuleId = PantryIngredientIds.localFromDisplayName(rule.displayName);
      final canonicalRuleSlugId = PantryIngredientIds.localFromDisplayName(rule.ingredientId);

      // 1. Deduplication guard: if already in shopping list, skip
      if (openShoppingSlugs.contains(ruleSlug) ||
          openShoppingSlugs.contains(ruleName) ||
          openShoppingSlugs.contains(canonicalRuleId) ||
          openShoppingSlugs.contains(canonicalRuleSlugId)) {
        continue;
      }

      // 2. Find current stock in pantry
      final matchingPantryLine = pantryMap[ruleSlug] ??
          pantryMap[ruleName] ??
          pantryMap[canonicalRuleId] ??
          pantryMap[canonicalRuleSlugId];
      final currentStock = matchingPantryLine?.quantityValue ?? 0.0;

      // 3. Evaluate threshold trigger
      final isThresholdType = rule.triggerType == AutoReplenishTriggerType.threshold ||
          rule.triggerType == AutoReplenishTriggerType.both;
      final thresholdTriggered = isThresholdType && currentStock <= rule.minThresholdQuantity;

      // 4. Evaluate schedule trigger (e.g. every Sunday)
      final isScheduleType = rule.triggerType == AutoReplenishTriggerType.weeklySchedule ||
          rule.triggerType == AutoReplenishTriggerType.both;
      final isScheduledDay = now.weekday == rule.scheduledWeekday;
      final alreadyTriggeredToday = rule.lastTriggeredAt != null &&
          _isSameDay(rule.lastTriggeredAt!, now);
      final scheduleTriggered = isScheduleType && isScheduledDay && !alreadyTriggeredToday;

      if (thresholdTriggered || scheduleTriggered) {
        final reason = (thresholdTriggered && scheduleTriggered)
            ? AutoReplenishTriggerReason.both
            : (thresholdTriggered
                ? AutoReplenishTriggerReason.lowStockThreshold
                : AutoReplenishTriggerReason.scheduledRestockDay);

        candidates.add(
          AutoReplenishCandidate(
            rule: rule,
            reason: reason,
            currentPantryStock: currentStock,
            restockName: rule.displayName,
            restockQuantity: rule.restockQuantity,
            restockUnit: rule.quantityUnit,
            category: rule.category,
            storageType: rule.storageType,
          ),
        );
      }
    }

    return candidates;
  }

  static bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
