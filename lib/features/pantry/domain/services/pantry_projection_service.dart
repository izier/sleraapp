import 'package:slera/shared/utils/ingredient_analyzer.dart';
import 'package:slera/shared/utils/unit_converter.dart';
import '../entities/confidence_level.dart';
import '../entities/pantry_line.dart';
import '../entities/unit_family.dart';
import 'pantry_ingredient.dart';
import 'pantry_quick_parser.dart';

/// Pure projection: fold events into [PantryLine] updates (client-side P0; move to Cloud Functions later).
class PantryProjectionService {
  const PantryProjectionService();

  static UnitFamily inferUnitFamily(String unit) {
    final u = unit.toLowerCase();
    if (u.isEmpty) return UnitFamily.count;
    const mass = {'g', 'kg', 'lb', 'oz', 'mg'};
    const volume = {
      'ml',
      'l',
      'liter',
      'cup',
      'cups',
      'tbsp',
      'tsp',
      'gal',
      'pt',
    };
    const countish = {
      'clove',
      'cloves',
      'pcs',
      'pc',
      'piece',
      'pieces',
      'whole',
      'bunch',
    };
    if (mass.contains(u)) return UnitFamily.mass;
    if (volume.contains(u)) return UnitFamily.volume;
    if (countish.contains(u)) return UnitFamily.count;
    if (u.length == 1) return UnitFamily.mass;
    return UnitFamily.count;
  }

  /// Scores from parser confidence tier.
  static ({double identity, double quantity}) scoresFromParserTier(
    ConfidenceLevel level,
  ) {
    return switch (level) {
      ConfidenceLevel.high => (
        identity: 0.95,
        quantity: 0.95,
      ), // Always "Ready"
      ConfidenceLevel.medium => (identity: 0.75, quantity: 0.75),
      ConfidenceLevel.low => (identity: 0.45, quantity: 0.4),
      ConfidenceLevel.empty => (identity: 0.0, quantity: 0.0),
    };
  }

  PantryLine mergeSmartParseAdd({
    required String householdId,
    required PantryQuickDraft draft,
    PantryLine? existing,
    required DateTime now,
  }) {
    final nameLower = draft.name.toLowerCase().trim();
    final ingredientId = PantryIngredientIds.localFromDisplayName(nameLower);
    final unitFamily = inferUnitFamily(draft.unit);
    final analysis = IngredientAnalyzer.analyze(
      draft.name,
      storageType: existing?.storageType,
    );

    if (existing == null) {
      final norm = UnitConverter.normalize(draft.amount, draft.unit);
      return PantryLine(
        id: ingredientId,
        householdId: householdId,
        ingredientId: ingredientId,
        displayName: nameLower,
        quantityValue: norm.quantity,
        quantityUnit: norm.unit,
        unitFamily: unitFamily,
        quantityConfidence: 0.95, // Always "Ready" for new items
        identityConfidence: 0.95, // Always "Ready" for new items
        category: analysis.category,
        storageType: analysis.storageType,
        shelfLifeDays: analysis.shelfLifeDays,
        lastEventAt: now,
        lastUpdatedAt: now,
      );
    }

    final merged = UnitConverter.add(
      existing.quantityValue,
      existing.quantityUnit,
      draft.amount,
      draft.unit,
    );

    return existing.copyWith(
      householdId: householdId,
      displayName: draft.name,
      quantityValue: merged.quantity,
      quantityUnit: merged.unit,
      unitFamily: inferUnitFamily(merged.unit),
      quantityConfidence:
          0.95, // Always "Ready" for updated items via this path
      identityConfidence:
          0.95, // Always "Ready" for updated items via this path
      category: existing.category.isNotEmpty
          ? existing.category
          : analysis.category,
      storageType: existing.storageType.isNotEmpty
          ? existing.storageType
          : analysis.storageType,
      shelfLifeDays: existing.shelfLifeDays > 0
          ? existing.shelfLifeDays
          : analysis.shelfLifeDays,
      lastEventAt: now,
      lastUpdatedAt: now,
    );
  }

  PantryLine applyConfirmInStock({
    required PantryLine existing,
    required DateTime now,
  }) {
    return existing.copyWith(
      identityConfidence: _capRaise(existing.identityConfidence, 0.94),
      quantityConfidence: _capRaise(existing.quantityConfidence, 0.92),
      lastEventAt: now,
      lastUpdatedAt: now,
    );
  }

  double _capRaise(double prior, double floor) {
    if (prior >= floor) return prior;
    return floor.clamp(0.0, 1.0);
  }

  /// Selects the single highest-priority pantry item requiring inventory checkup.
  /// Prioritizes:
  /// 1. Items with decayed effective confidence (< 0.70)
  /// 2. Highly perishable categories (Protein, Produce, Dairy)
  /// 3. Items with high age-to-shelf-life ratio
  /// Excludes:
  /// - Leftovers (handled separately in Leftovers Shelf)
  /// - Items dismissed in the current session
  /// - Depleted / out of stock items
  /// Selects top ranked pantry items requiring inventory calibration.
  List<PantryLine> findPulseCandidates(
    List<PantryLine> lines, {
    int limit = 3,
    Set<String> dismissedLineIds = const {},
  }) {
    final candidates = <({PantryLine line, double confidence, int weight})>[];

    for (final line in lines) {
      if (dismissedLineIds.contains(line.id)) continue;
      if (line.category == 'Leftovers' ||
          line.ingredientId.startsWith('leftover_')) {
        continue;
      }
      if (line.status == 'depleted' || line.quantityValue <= 0) continue;

      final effectiveConfidence =
          IngredientAnalyzer.calculateEffectiveConfidence(
        initialConfidence: line.quantityConfidence,
        lastUpdatedAt: line.lastUpdatedAt,
        shelfLifeDays: line.shelfLifeDays,
      );

      final ageDays =
          DateTime.now().difference(line.lastUpdatedAt).inHours / 24.0;
      final ageRatio =
          line.shelfLifeDays > 0 ? (ageDays / line.shelfLifeDays) : 0.0;
      final isDecayed = effectiveConfidence < 0.70 || ageRatio > 0.6;

      if (!isDecayed) continue;

      final categoryWeight = switch (line.category) {
        'Protein' || 'proteins' || 'tofu_tempeh' => 3,
        'Produce' || 'vegetables' || 'fruits' || 'aromatics' || 'chilies' => 2,
        'Dairy' || 'dairy_eggs' => 2,
        _ => 1,
      };

      candidates.add((line: line, confidence: effectiveConfidence, weight: categoryWeight));
    }

    candidates.sort((a, b) {
      final weightComp = b.weight.compareTo(a.weight);
      if (weightComp != 0) return weightComp;
      return a.confidence.compareTo(b.confidence);
    });

    return candidates.take(limit).map((c) => c.line).toList();
  }

  /// Selects the single highest-priority pantry item requiring inventory checkup.
  PantryLine? findHighestPriorityPulseCandidate(
    List<PantryLine> lines, {
    Set<String> dismissedLineIds = const {},
  }) {
    final list = findPulseCandidates(
      lines,
      limit: 1,
      dismissedLineIds: dismissedLineIds,
    );
    return list.isNotEmpty ? list.first : null;
  }
}

