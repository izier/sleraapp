import '../entities/confidence_level.dart';
import '../entities/pantry_item.dart';
import '../entities/pantry_line.dart';

extension PantryLineUiMapper on PantryLine {
  /// Maps continuous scores to legacy [PantryItem] for existing tiles.
  PantryItem toPantryItem() {
    final avg = (quantityConfidence + identityConfidence) / 2;
    final tier = avg >= 0.85
        ? ConfidenceLevel.high
        : avg >= 0.55
            ? ConfidenceLevel.medium
            : ConfidenceLevel.low;

    return PantryItem(
      id: id,
      name: displayName,
      amount: quantityValue,
      unit: quantityUnit,
      confidence: tier,
      updatedAt: lastUpdatedAt,
    );
  }
}
