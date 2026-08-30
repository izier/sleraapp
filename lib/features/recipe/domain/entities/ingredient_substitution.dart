class IngredientSubstitution {
  const IngredientSubstitution({
    required this.targetIngredient,
    required this.substitutedName,
    required this.ratio,
    required this.culinaryNote,
    this.isAvailableInPantry = false,
  });

  final String targetIngredient;
  final String substitutedName;
  final String ratio;
  final String culinaryNote;
  final bool isAvailableInPantry;

  IngredientSubstitution copyWith({
    bool? isAvailableInPantry,
  }) {
    return IngredientSubstitution(
      targetIngredient: targetIngredient,
      substitutedName: substitutedName,
      ratio: ratio,
      culinaryNote: culinaryNote,
      isAvailableInPantry: isAvailableInPantry ?? this.isAvailableInPantry,
    );
  }
}
