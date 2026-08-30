enum TasteRescueProblem {
  tooSalty,
  tooSpicy,
  tooSweet,
  tooSour,
  tooBitter,
  sauceTooRunny,
  sauceTooThick,
  burntBottom,
  dryMeat,
  tooOily;

  String get id => name;

  static TasteRescueProblem? fromString(String? val) {
    if (val == null) return null;
    final normalized = val.trim().toLowerCase();
    for (final p in TasteRescueProblem.values) {
      if (p.name.toLowerCase() == normalized) return p;
    }
    return null;
  }
}

class TasteRescueSolution {
  const TasteRescueSolution({
    required this.id,
    required this.title,
    required this.mechanism,
    required this.actionInstruction,
    this.requiredPantrySlugs = const [],
    this.iconName,
    this.badgeText,
  });

  final String id;
  final String title;
  final String mechanism;
  final String actionInstruction;
  final List<String> requiredPantrySlugs;
  final String? iconName;
  final String? badgeText;

  TasteRescueSolution copyWith({
    String? id,
    String? title,
    String? mechanism,
    String? actionInstruction,
    List<String>? requiredPantrySlugs,
    String? iconName,
    String? badgeText,
  }) {
    return TasteRescueSolution(
      id: id ?? this.id,
      title: title ?? this.title,
      mechanism: mechanism ?? this.mechanism,
      actionInstruction: actionInstruction ?? this.actionInstruction,
      requiredPantrySlugs: requiredPantrySlugs ?? this.requiredPantrySlugs,
      iconName: iconName ?? this.iconName,
      badgeText: badgeText ?? this.badgeText,
    );
  }
}

class TasteRescueCategory {
  const TasteRescueCategory({
    required this.problem,
    required this.label,
    required this.subtitle,
    required this.emoji,
    required this.solutions,
  });

  final TasteRescueProblem problem;
  final String label;
  final String subtitle;
  final String emoji;
  final List<TasteRescueSolution> solutions;
}
