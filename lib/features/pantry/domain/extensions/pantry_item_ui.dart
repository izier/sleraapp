import '../entities/confidence_level.dart';
import '../entities/pantry_item.dart';
import '../../../../shared/utils/culinary_quantity_formatter.dart';

extension PantryItemUi on PantryItem {
  /// Tile confidence in 0–1 (matches [ProbabilisticPantryTile] conventions).
  double get confidence01 => switch (confidence) {
    ConfidenceLevel.high => 1.0,
    ConfidenceLevel.medium => 0.65,
    ConfidenceLevel.low => 0.4,
    ConfidenceLevel.empty => 0.0,
  };

  String get displayAmountLabel {
    if (confidence == ConfidenceLevel.empty) return 'Out of stock';
    if (unit.isEmpty) {
      if (amount == 1) return 'On hand';
      return _formatAmount(amount);
    }
    return CulinaryQuantityFormatter.displayAmount(
      quantity: amount,
      unit: unit,
      isMetric: true,
      region: '',
    );
  }

  bool get isProbabilisticUi => confidence != ConfidenceLevel.high;
}

String _formatAmount(double amount) {
  return CulinaryQuantityFormatter.formatNumber(amount);
}
