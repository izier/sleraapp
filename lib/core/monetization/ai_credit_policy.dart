enum SubscriptionTier {
  free,
  plus,
  pro;

  String get id => name;

  static SubscriptionTier fromId(String? value) {
    final normalized = value?.trim().toLowerCase();
    return SubscriptionTier.values.firstWhere(
      (tier) => tier.id == normalized,
      orElse: () => SubscriptionTier.free,
    );
  }

  /// Resolves tier from a Firestore user document, accepting common field casings.
  static SubscriptionTier fromUserMap(Map<String, dynamic>? map) {
    if (map == null) return SubscriptionTier.free;
    final raw =
        map['subscriptionTier'] ?? map['subscriptiontier'] ?? map['tier'];
    return fromId(raw?.toString());
  }
}

enum AiCreditAction {
  recipeTextImport,
  recipeWebImport,
  recipeVideoImport,
  receiptOcr,
  recipeAdaptation,
  recipeTranslation,
  recipePriceEstimate,
  pantryMealSuggestion;

  String get id {
    return switch (this) {
      AiCreditAction.recipeTextImport => 'recipe_text_import',
      AiCreditAction.recipeWebImport => 'recipe_web_import',
      AiCreditAction.recipeVideoImport => 'recipe_video_import',
      AiCreditAction.receiptOcr => 'receipt_ocr',
      AiCreditAction.recipeAdaptation => 'recipe_adaptation',
      AiCreditAction.recipeTranslation => 'recipe_translation',
      AiCreditAction.recipePriceEstimate => 'recipe_price_estimate',
      AiCreditAction.pantryMealSuggestion => 'pantry_meal_suggestion',
    };
  }

  static AiCreditAction? fromId(String? value) {
    final normalized = value?.trim().toLowerCase();
    for (final action in AiCreditAction.values) {
      if (action.id == normalized) return action;
    }
    return null;
  }
}

class AiTierEntitlement {
  const AiTierEntitlement({
    required this.tier,
    required this.monthlyCredits,
    required this.dailyGuardrail,
    required this.maxAccounts,
    required this.maxKitchens,
    required this.isPooled,
  });

  final SubscriptionTier tier;
  final int monthlyCredits;
  final int dailyGuardrail;
  final int maxAccounts;
  final int maxKitchens;
  final bool isPooled;
}

class AiCreditPolicy {
  const AiCreditPolicy._();

  static const entitlements = {
    SubscriptionTier.free: AiTierEntitlement(
      tier: SubscriptionTier.free,
      monthlyCredits: 10,
      dailyGuardrail: 3,
      maxAccounts: 1,
      maxKitchens: 1,
      isPooled: false,
    ),
    SubscriptionTier.plus: AiTierEntitlement(
      tier: SubscriptionTier.plus,
      monthlyCredits: 180,
      dailyGuardrail: 20,
      maxAccounts: 2,
      maxKitchens: 1,
      isPooled: true,
    ),
    SubscriptionTier.pro: AiTierEntitlement(
      tier: SubscriptionTier.pro,
      monthlyCredits: 600,
      dailyGuardrail: 50,
      maxAccounts: 6,
      maxKitchens: 2,
      isPooled: true,
    ),
  };

  static const actionCosts = {
    AiCreditAction.recipeTextImport: 1,
    AiCreditAction.recipeWebImport: 1,
    AiCreditAction.recipeVideoImport: 3,
    AiCreditAction.receiptOcr: 1,
    AiCreditAction.recipeAdaptation: 1,
    AiCreditAction.recipeTranslation: 0,
    AiCreditAction.recipePriceEstimate: 1,
    AiCreditAction.pantryMealSuggestion: 1,
  };

  static AiTierEntitlement entitlementFor(SubscriptionTier tier) {
    return entitlements[tier] ?? entitlements[SubscriptionTier.free]!;
  }

  static int costFor(AiCreditAction action) {
    return actionCosts[action] ?? 1;
  }

  static String periodId(DateTime value) {
    final utc = value.toUtc();
    final month = utc.month.toString().padLeft(2, '0');
    return '${utc.year}-$month';
  }

  static String dayId(DateTime value) {
    final utc = value.toUtc();
    final month = utc.month.toString().padLeft(2, '0');
    final day = utc.day.toString().padLeft(2, '0');
    return '${utc.year}-$month-$day';
  }
}
