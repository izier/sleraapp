import '../../../../shared/utils/number_utils.dart';
import '../../domain/entities/ingredient.dart';

class IngredientModel extends Ingredient {
  const IngredientModel({
    required super.id,
    required super.name,
    required super.displayName,
    required super.quantity,
    required super.unit,
    super.note,
    super.ingredientId,
  });

  factory IngredientModel.fromMap(Map<String, dynamic> map) {
    return IngredientModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      displayName: map['displayName'] ?? '',
      quantity: NumberUtils.safeParseDouble(map['quantity']),
      unit: map['unit'] ?? '',
      note: map['note'] as String?,
      ingredientId:
          map['ingredientId'] as String? ?? map['canonicalId'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'displayName': displayName,
      'quantity': quantity,
      'unit': unit,
      'note': note,
      'ingredientId': ingredientId,
    };
  }
}
