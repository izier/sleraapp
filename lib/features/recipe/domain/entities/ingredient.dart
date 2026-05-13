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
}
