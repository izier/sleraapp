class Ingredient {
  const Ingredient({
    required this.id,
    required this.name,
    required this.displayName,
    required this.quantity,
    required this.unit,
    this.note,
  });
  final String id;
  final String name;
  final String displayName;
  final double quantity;
  final String unit;
  final String? note;

  bool get isAsNeeded => quantity == 0.0 && unit.toLowerCase() == 'secukupnya';

  Ingredient copyWith({
    String? id,
    String? name,
    String? displayName,
    double? quantity,
    String? unit,
    String? note,
  }) {
    return Ingredient(
      id: id ?? this.id,
      name: name ?? this.name,
      displayName: displayName ?? this.displayName,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      note: note ?? this.note,
    );
  }
}
