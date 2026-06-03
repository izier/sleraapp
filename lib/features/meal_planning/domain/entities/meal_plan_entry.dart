class MealPlanEntry {
  const MealPlanEntry({
    required this.recipeId,
    required this.type,
    required this.plannedAt,
    this.plannedFor,
    this.servings = 1,
    this.leftoversPlanned = false,
    this.leftoverServings = 0,
    this.householdId,
    this.assigneeIds = const [],
    this.budgetTarget,
    this.currency = 'IDR',
    this.generatedShoppingGroupId,
    this.shoppingGroupStatus = 'not_generated',
    this.createdBy,
    this.updatedAt,
    this.source = 'manual',
    this.trustSummary = const {},
  });

  final String recipeId;
  final String type;
  final DateTime plannedAt;
  final DateTime? plannedFor;
  final int servings;
  final bool leftoversPlanned;
  final int leftoverServings;
  final String? householdId;
  final List<String> assigneeIds;
  final double? budgetTarget;
  final String currency;
  final String? generatedShoppingGroupId;
  final String shoppingGroupStatus;
  final String? createdBy;
  final DateTime? updatedAt;
  final String source;
  final Map<String, dynamic> trustSummary;

  bool get hasShoppingGroup =>
      generatedShoppingGroupId != null && generatedShoppingGroupId!.isNotEmpty;

  MealPlanEntry copyWith({
    String? recipeId,
    String? type,
    DateTime? plannedAt,
    DateTime? plannedFor,
    int? servings,
    bool? leftoversPlanned,
    int? leftoverServings,
    String? householdId,
    List<String>? assigneeIds,
    double? budgetTarget,
    String? currency,
    String? generatedShoppingGroupId,
    String? shoppingGroupStatus,
    String? createdBy,
    DateTime? updatedAt,
    String? source,
    Map<String, dynamic>? trustSummary,
  }) {
    return MealPlanEntry(
      recipeId: recipeId ?? this.recipeId,
      type: type ?? this.type,
      plannedAt: plannedAt ?? this.plannedAt,
      plannedFor: plannedFor ?? this.plannedFor,
      servings: servings ?? this.servings,
      leftoversPlanned: leftoversPlanned ?? this.leftoversPlanned,
      leftoverServings: leftoverServings ?? this.leftoverServings,
      householdId: householdId ?? this.householdId,
      assigneeIds: assigneeIds ?? this.assigneeIds,
      budgetTarget: budgetTarget ?? this.budgetTarget,
      currency: currency ?? this.currency,
      generatedShoppingGroupId:
          generatedShoppingGroupId ?? this.generatedShoppingGroupId,
      shoppingGroupStatus: shoppingGroupStatus ?? this.shoppingGroupStatus,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      source: source ?? this.source,
      trustSummary: trustSummary ?? this.trustSummary,
    );
  }
}
