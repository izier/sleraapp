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

  static final _numbered = RegExp(r'^(\d+(?:\.\d+)?)\s*([a-zA-Z°µ]*)\s+(.+)$');

  static PantryQuickDraft? parse(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;

    final m = _numbered.firstMatch(s);
    if (m != null) {
      final name = m.group(3)!.trim();
      if (name.isEmpty) return null;
      final amount = double.parse(m.group(1)!);
      final unit = m.group(2) ?? '';
      return (
        name: name,
        amount: amount,
        unit: unit,
        confidence: ConfidenceLevel.high,
      );
    }

    return (
      name: s,
      amount: 1,
      unit: '',
      confidence: ConfidenceLevel.medium,
    );
  }
}
