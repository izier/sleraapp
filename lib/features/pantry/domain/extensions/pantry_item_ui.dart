import '../entities/confidence_level.dart';
import '../entities/pantry_item.dart';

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
    final n = _formatAmount(amount);
    // Compact suffix for metric/imperial abbreviations (500g, 2ml).
    if (unit.length <= 2) return '$n$unit';
    return '$n $unit';
  }

  bool get isProbabilisticUi => confidence != ConfidenceLevel.high;
}

String _formatAmount(double amount) {
  if (amount == amount.roundToDouble()) {
    return amount.round().toString();
  }
  return amount.toString();
}
