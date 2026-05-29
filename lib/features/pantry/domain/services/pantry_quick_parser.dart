import '../../../../shared/utils/unit_converter.dart';
import '../entities/confidence_level.dart';

/// Heuristic parse for natural pantry lines (local; replace with AI later).
/// Examples: `500g Greek yogurt`, `2 cups flour`, `garlic`.
typedef PantryQuickDraft = ({
  String name,
  double amount,
  String unit,
  ConfidenceLevel confidence,
});

class PantryQuickParser {
  PantryQuickParser._();

  static PantryQuickDraft? parse(String raw) {
    final parsed = UnitConverter.parseSmart(raw);
    if (parsed.name.isEmpty) return null;

    return (
      name: parsed.name,
      amount: parsed.quantity,
      unit: parsed.unit,
      confidence: parsed.unit.isNotEmpty
          ? ConfidenceLevel.high
          : ConfidenceLevel.medium,
    );
  }
}
