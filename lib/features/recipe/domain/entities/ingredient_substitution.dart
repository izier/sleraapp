class IngredientSubstitution {
  const IngredientSubstitution({
    required this.targetIngredient,
    required this.substitutedName,
    required this.ratio,
    required this.culinaryNote,
    this.isAvailableInPantry = false,
    this.estimatedSavingsPercent,
    this.communityUpvotes = 0,
    this.userAcceptanceRate = 0.0,
    this.isFromCommunity = false,
  });

  factory IngredientSubstitution.fromMap(
    Map<String, dynamic> map, {
    String? fallbackTarget,
  }) {
    return IngredientSubstitution(
      targetIngredient:
          (map['targetIngredient'] as String?) ?? fallbackTarget ?? '',
      substitutedName: (map['substitutedName'] as String?) ?? '',
      ratio: (map['ratio'] as String?) ?? '1:1 ratio',
      culinaryNote: (map['culinaryNote'] as String?) ?? '',
      estimatedSavingsPercent:
          (map['estimatedSavingsPercent'] as num?)?.toDouble(),
      communityUpvotes: (map['communityUpvotes'] as num?)?.toInt() ?? 0,
      userAcceptanceRate:
          (map['userAcceptanceRate'] as num?)?.toDouble() ?? 0.0,
      isFromCommunity: (map['isFromCommunity'] as bool?) ?? true,
    );
  }

  final String targetIngredient;
  final String substitutedName;
  final String ratio;
  final String culinaryNote;
  final bool isAvailableInPantry;
  final double? estimatedSavingsPercent;
  final int communityUpvotes;
  final double userAcceptanceRate;
  final bool isFromCommunity;

  IngredientSubstitution copyWith({
    String? targetIngredient,
    String? substitutedName,
    String? ratio,
    String? culinaryNote,
    bool? isAvailableInPantry,
    double? estimatedSavingsPercent,
    int? communityUpvotes,
    double? userAcceptanceRate,
    bool? isFromCommunity,
  }) {
    return IngredientSubstitution(
      targetIngredient: targetIngredient ?? this.targetIngredient,
      substitutedName: substitutedName ?? this.substitutedName,
      ratio: ratio ?? this.ratio,
      culinaryNote: culinaryNote ?? this.culinaryNote,
      isAvailableInPantry: isAvailableInPantry ?? this.isAvailableInPantry,
      estimatedSavingsPercent:
          estimatedSavingsPercent ?? this.estimatedSavingsPercent,
      communityUpvotes: communityUpvotes ?? this.communityUpvotes,
      userAcceptanceRate: userAcceptanceRate ?? this.userAcceptanceRate,
      isFromCommunity: isFromCommunity ?? this.isFromCommunity,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'targetIngredient': targetIngredient,
      'substitutedName': substitutedName,
      'ratio': ratio,
      'culinaryNote': culinaryNote,
      'estimatedSavingsPercent': estimatedSavingsPercent,
      'communityUpvotes': communityUpvotes,
      'userAcceptanceRate': userAcceptanceRate,
      'isFromCommunity': isFromCommunity,
    };
  }
}
