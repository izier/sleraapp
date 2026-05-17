import '../entities/confidence_level.dart';
import '../entities/pantry_item.dart';
import '../entities/pantry_line.dart';

extension PantryLineUiMapper on PantryLine {
  /// Maps continuous scores to legacy [PantryItem] for existing tiles.
  PantryItem toPantryItem() {
    final conf = effectiveConfidence;
    
    ConfidenceLevel tier;
    if (status == 'empty' || conf <= 0) {
      tier = ConfidenceLevel.empty;
    } else if (conf >= 0.85) {
      tier = ConfidenceLevel.high;
    } else if (conf >= 0.55) {
      tier = ConfidenceLevel.medium;
    } else {
      tier = ConfidenceLevel.low;
    }

    return PantryItem(
      id: id,
      name: displayName,
      amount: quantityValue,
      unit: quantityUnit,
      confidence: tier,
      status: status ?? (tier == ConfidenceLevel.empty ? 'empty' : (tier == ConfidenceLevel.high ? 'in_stock' : 'unsure')),
      updatedAt: lastUpdatedAt,
    );
  }
}
