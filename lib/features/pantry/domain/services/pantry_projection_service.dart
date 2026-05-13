import 'package:bumbu/shared/utils/ingredient_analyzer.dart';
import '../entities/confidence_level.dart';
import '../entities/pantry_line.dart';
import '../entities/unit_family.dart';
import 'pantry_canonical.dart';
import 'pantry_quick_parser.dart';

/// Pure projection: fold events into [PantryLine] updates (client-side P0; move to Cloud Functions later).
class PantryProjectionService {
  const PantryProjectionService();

  static UnitFamily inferUnitFamily(String unit) {
    final u = unit.toLowerCase();
    if (u.isEmpty) return UnitFamily.count;
    const mass = {'g', 'kg', 'lb', 'oz', 'mg'};
    const volume = {'ml', 'l', 'liter', 'cup', 'cups', 'tbsp', 'tsp', 'gal', 'pt'};
    const countish = {'clove', 'cloves', 'pcs', 'pc', 'piece', 'pieces', 'whole', 'bunch'};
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
      ConfidenceLevel.high => (identity: 0.88, quantity: 0.82),
      ConfidenceLevel.medium => (identity: 0.62, quantity: 0.55),
      ConfidenceLevel.low => (identity: 0.45, quantity: 0.4),
    };
  }

  PantryLine mergeSmartParseAdd({
    required String userId,
    required PantryQuickDraft draft,
    PantryLine? existing,
    required DateTime now,
  }) {
    final nameLower = draft.name.toLowerCase().trim();
    final canonical = PantryCanonicalIds.localFromDisplayName(nameLower);
    final scores = scoresFromParserTier(draft.confidence);
    final unitFamily = inferUnitFamily(draft.unit);
    final analysis = IngredientAnalyzer.analyze(draft.name);

    if (existing == null) {
      return PantryLine(
        id: canonical,
        householdId: userId,
        canonicalIngredientId: canonical,
        displayName: nameLower,
        quantityValue: draft.amount,
        quantityUnit: draft.unit,
        unitFamily: unitFamily,
        quantityConfidence: scores.quantity,
        identityConfidence: scores.identity,
        category: analysis.category,
        storageType: analysis.storageType,
        shelfLifeDays: analysis.shelfLifeDays,
        lastEventAt: now,
        lastUpdatedAt: now,
      );
    }

    final sameUnit = existing.quantityUnit == draft.unit ||
        (existing.quantityUnit.isEmpty && draft.unit.isEmpty);

    double newQty;
    String newUnit = existing.quantityUnit;
    UnitFamily newFamily = existing.unitFamily;

    if (sameUnit) {
      newQty = existing.quantityValue + draft.amount;
    } else if (unitFamily == existing.unitFamily && unitFamily != UnitFamily.count) {
      // Basic conversion within same family
      final converted = _convert(draft.amount, draft.unit, existing.quantityUnit);
      if (converted != null) {
        newQty = existing.quantityValue + converted;
      } else {
        // Fallback: use the new unit if conversion fails
        newQty = draft.amount;
        newUnit = draft.unit;
        newFamily = unitFamily;
      }
    } else {
      // Different family or count: overwrite with new
      newQty = draft.amount;
      newUnit = draft.unit;
      newFamily = unitFamily;
    }

    final qConf = _mergeConfidence(existing.quantityConfidence, scores.quantity);
    final iConf = _mergeConfidence(existing.identityConfidence, scores.identity);

    return existing.copyWith(
      displayName: draft.name,
      quantityValue: newQty,
      quantityUnit: newUnit,
      unitFamily: newFamily,
      quantityConfidence: qConf,
      identityConfidence: iConf,
      category: analysis.category,
      storageType: analysis.storageType,
      shelfLifeDays: analysis.shelfLifeDays,
      lastEventAt: now,
      lastUpdatedAt: now,
    );
  }

  double? _convert(double value, String from, String to) {
    final f = from.toLowerCase();
    final t = to.toLowerCase();
    if (f == t) return value;

    // Mass
    final massMap = {'g': 1.0, 'kg': 1000.0, 'mg': 0.001, 'lb': 453.592, 'oz': 28.3495};
    if (massMap.containsKey(f) && massMap.containsKey(t)) {
      return value * (massMap[f]! / massMap[t]!);
    }

    // Volume
    final volMap = {
      'ml': 1.0,
      'l': 1000.0,
      'liter': 1000.0,
      'cup': 236.588,
      'cups': 236.588,
      'tbsp': 14.7868,
      'tsp': 4.92892,
    };
    if (volMap.containsKey(f) && volMap.containsKey(t)) {
      return value * (volMap[f]! / volMap[t]!);
    }

    return null;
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

  double _mergeConfidence(double prior, double signal) {
    final p = prior.clamp(0.0, 1.0);
    final s = signal.clamp(0.0, 1.0);
    return (1 - (1 - p) * (1 - s)).clamp(0.0, 1.0);
  }

  double _capRaise(double prior, double floor) {
    if (prior >= floor) return prior;
    return floor.clamp(0.0, 1.0);
  }
}
