import '../../../../core/base/entity.dart';
import 'confidence_level.dart';

class PantryItem extends Entity {
  const PantryItem({
    required this.id,
    required this.name,
    required this.amount,
    required this.unit,
    this.confidence = ConfidenceLevel.high,
    this.status = 'in_stock',
    required this.updatedAt,
  });
  final String id;
  final String name;
  final double amount;
  final String unit;
  final ConfidenceLevel confidence;
  final String status;
  final DateTime updatedAt;

  PantryItem copyWith({
    String? name,
    double? amount,
    String? unit,
    ConfidenceLevel? confidence,
    String? status,
    DateTime? updatedAt,
  }) {
    return PantryItem(
      id: id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      unit: unit ?? this.unit,
      confidence: confidence ?? this.confidence,
      status: status ?? this.status,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
