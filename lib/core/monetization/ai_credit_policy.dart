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

enum SubscriptionStatus {
  none,
  active,
  trialing,
  canceled,
  gracePeriod,
  billingRetry,
  expired,
  revoked;

  String get id {
    return switch (this) {
      SubscriptionStatus.none => 'none',
      SubscriptionStatus.active => 'active',
      SubscriptionStatus.trialing => 'trialing',
      SubscriptionStatus.canceled => 'canceled',
      SubscriptionStatus.gracePeriod => 'grace_period',
      SubscriptionStatus.billingRetry => 'billing_retry',
      SubscriptionStatus.expired => 'expired',
      SubscriptionStatus.revoked => 'revoked',
    };
  }

  bool get isTrialing => this == SubscriptionStatus.trialing;

  bool get isInGrace =>
      this == SubscriptionStatus.gracePeriod ||
      this == SubscriptionStatus.billingRetry;

  static SubscriptionStatus fromId(String? value) {
    final normalized = value?.trim().toLowerCase();
    return switch (normalized) {
      'active' => SubscriptionStatus.active,
      'trialing' => SubscriptionStatus.trialing,
      'canceled' || 'cancelled' => SubscriptionStatus.canceled,
      'grace_period' => SubscriptionStatus.gracePeriod,
      'billing_retry' => SubscriptionStatus.billingRetry,
      'expired' => SubscriptionStatus.expired,
      'revoked' => SubscriptionStatus.revoked,
      _ => SubscriptionStatus.none,
    };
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
  pantryMealSuggestion,
  cookingVoiceHelp,
  tasteRescueAi;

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
      AiCreditAction.cookingVoiceHelp => 'cooking_voice_help',
      AiCreditAction.tasteRescueAi => 'taste_rescue_ai',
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

class AiCreditPack {
  const AiCreditPack({
    required this.id,
    required this.credits,
  });

  final String id;
  final int credits;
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

  static const Duration gracePeriodWindow = Duration(days: 3);

  /// Bonus Slera Sparks granted server-side after each verified Rewarded Ad.
  static const int rewardedAdCreditGrant = 1;

  /// Maximum verified Rewarded Ad grants allowed per UTC day.
  static const int rewardedAdDailyCap = 2;

  /// Maximum verified Rewarded Ad grants allowed per UTC month.
  static const int rewardedAdMonthlyCap = 15;

  static const entitlements = {
    SubscriptionTier.free: AiTierEntitlement(
      tier: SubscriptionTier.free,
      monthlyCredits: 15,
      dailyGuardrail: 5,
      maxAccounts: 1,
      maxKitchens: 1,
      isPooled: false,
    ),
    SubscriptionTier.plus: AiTierEntitlement(
      tier: SubscriptionTier.plus,
      monthlyCredits: 120,
      dailyGuardrail: 25,
      maxAccounts: 2,
      maxKitchens: 1,
      isPooled: true,
    ),
    SubscriptionTier.pro: AiTierEntitlement(
      tier: SubscriptionTier.pro,
      monthlyCredits: 300,
      dailyGuardrail: 50,
      maxAccounts: 6,
      maxKitchens: 2,
      isPooled: true,
    ),
  };

  static const actionCosts = {
    AiCreditAction.recipeTextImport: 1,
    AiCreditAction.recipeWebImport: 1,
    AiCreditAction.recipeVideoImport: 2,
    AiCreditAction.receiptOcr: 1,
    AiCreditAction.recipeAdaptation: 1,
    AiCreditAction.recipeTranslation: 0,
    AiCreditAction.recipePriceEstimate: 1,
    AiCreditAction.pantryMealSuggestion: 1,
    AiCreditAction.cookingVoiceHelp: 1,
    AiCreditAction.tasteRescueAi: 1,
  };

  static const creditPacks = [
    AiCreditPack(id: 'slera_credits_25', credits: 25),
    AiCreditPack(id: 'slera_credits_75', credits: 75),
  ];

  static AiTierEntitlement entitlementFor(SubscriptionTier tier) {
    return entitlements[tier] ?? entitlements[SubscriptionTier.free]!;
  }

  static int costFor(AiCreditAction action) {
    return actionCosts[action] ?? 1;
  }

  static int creditsForPackId(String productId) {
    final normalized = productId.trim();
    for (final pack in creditPacks) {
      if (pack.id == normalized) return pack.credits;
    }
    return 0;
  }

  /// Resolves the effective subscription tier after applying expiration and
  /// revocation rules matching backend `effectiveSubscriptionTier`.
  static SubscriptionTier resolveEffectiveTier({
    required SubscriptionTier rawTier,
    SubscriptionStatus status = SubscriptionStatus.none,
    int? expiresAtMillis,
    DateTime? now,
  }) {
    if (rawTier == SubscriptionTier.free) {
      return SubscriptionTier.free;
    }
    if (status == SubscriptionStatus.expired ||
        status == SubscriptionStatus.revoked) {
      return SubscriptionTier.free;
    }
    if (expiresAtMillis != null && expiresAtMillis > 0) {
      final nowMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
      final graceMs = status.isInGrace ? gracePeriodWindow.inMilliseconds : 0;
      if (expiresAtMillis + graceMs <= nowMs) {
        return SubscriptionTier.free;
      }
    }
    return rawTier;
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
