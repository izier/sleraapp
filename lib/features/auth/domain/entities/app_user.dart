import 'package:flutter/foundation.dart' show mapEquals;
import 'package:slera/core/base/entity.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';

class AppUser extends Entity {
  const AppUser({
    required this.id,
    required this.email,
    this.username = '',
    this.displayName = '',
    this.avatarUrl,
    this.bio,
    this.location,
    this.website,
    this.socialLinks = const {},
    this.dailyAiUsage = 0,
    this.lastQuotaReset,
    this.emailVerified = false,
    this.currentHouseholdId,
    this.points = 0,
    this.subscriptionTier = SubscriptionTier.free,
    this.subscriptionStatus = SubscriptionStatus.none,
    this.subscriptionExpiresAtMillis,
    this.subscriptionProductId,
    this.subscriptionProvider,
    this.subscriptionVerifiedAt,
    this.isGuest = false,
  });
  final String id;
  final String email;
  final String username;
  final String displayName;
  final String? avatarUrl;
  final String? bio;
  final String? location;
  final String? website;
  final Map<String, String> socialLinks;
  final int dailyAiUsage;
  final DateTime? lastQuotaReset;
  final bool emailVerified;
  final String? currentHouseholdId;
  final int points;
  final SubscriptionTier subscriptionTier;
  final SubscriptionStatus subscriptionStatus;
  final int? subscriptionExpiresAtMillis;
  final String? subscriptionProductId;
  final String? subscriptionProvider;
  final DateTime? subscriptionVerifiedAt;
  final bool isGuest;

  SubscriptionTier effectiveSubscriptionTier({DateTime? now}) {
    return AiCreditPolicy.resolveEffectiveTier(
      rawTier: subscriptionTier,
      status: subscriptionStatus,
      expiresAtMillis: subscriptionExpiresAtMillis,
      now: now,
    );
  }

  DateTime? get subscriptionExpiresAt => subscriptionExpiresAtMillis != null &&
          subscriptionExpiresAtMillis! > 0
      ? DateTime.fromMillisecondsSinceEpoch(subscriptionExpiresAtMillis!)
      : null;

  bool get isReverseTrial =>
      subscriptionStatus == SubscriptionStatus.trialing &&
      effectiveSubscriptionTier() != SubscriptionTier.free;

  int? trialDaysRemaining({DateTime? now}) {
    if (subscriptionStatus != SubscriptionStatus.trialing ||
        subscriptionExpiresAtMillis == null ||
        subscriptionExpiresAtMillis! <= 0) {
      return null;
    }
    final currentMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final remainingMs = subscriptionExpiresAtMillis! - currentMs;
    if (remainingMs <= 0) return 0;
    return (remainingMs / Duration.millisecondsPerDay).ceil();
  }

  AppUser copyWith({
    String? email,
    String? username,
    String? displayName,
    String? avatarUrl,
    String? bio,
    String? location,
    String? website,
    Map<String, String>? socialLinks,
    int? dailyAiUsage,
    DateTime? lastQuotaReset,
    bool? emailVerified,
    String? currentHouseholdId,
    int? points,
    SubscriptionTier? subscriptionTier,
    SubscriptionStatus? subscriptionStatus,
    int? subscriptionExpiresAtMillis,
    String? subscriptionProductId,
    String? subscriptionProvider,
    DateTime? subscriptionVerifiedAt,
    bool? isGuest,
  }) {
    return AppUser(
      id: id,
      email: email ?? this.email,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      location: location ?? this.location,
      website: website ?? this.website,
      socialLinks: socialLinks ?? this.socialLinks,
      dailyAiUsage: dailyAiUsage ?? this.dailyAiUsage,
      lastQuotaReset: lastQuotaReset ?? this.lastQuotaReset,
      emailVerified: emailVerified ?? this.emailVerified,
      currentHouseholdId: currentHouseholdId ?? this.currentHouseholdId,
      points: points ?? this.points,
      subscriptionTier: subscriptionTier ?? this.subscriptionTier,
      subscriptionStatus: subscriptionStatus ?? this.subscriptionStatus,
      subscriptionExpiresAtMillis:
          subscriptionExpiresAtMillis ?? this.subscriptionExpiresAtMillis,
      subscriptionProductId:
          subscriptionProductId ?? this.subscriptionProductId,
      subscriptionProvider: subscriptionProvider ?? this.subscriptionProvider,
      subscriptionVerifiedAt:
          subscriptionVerifiedAt ?? this.subscriptionVerifiedAt,
      isGuest: isGuest ?? this.isGuest,
    );
  }

  AppUser copyWithPoints(int points) => copyWith(points: points);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppUser &&
        other.id == id &&
        other.email == email &&
        other.username == username &&
        other.displayName == displayName &&
        other.avatarUrl == avatarUrl &&
        other.bio == bio &&
        other.location == location &&
        other.website == website &&
        mapEquals(other.socialLinks, socialLinks) &&
        other.dailyAiUsage == dailyAiUsage &&
        other.lastQuotaReset == lastQuotaReset &&
        other.emailVerified == emailVerified &&
        other.currentHouseholdId == currentHouseholdId &&
        other.points == points &&
        other.subscriptionTier == subscriptionTier &&
        other.subscriptionStatus == subscriptionStatus &&
        other.subscriptionExpiresAtMillis == subscriptionExpiresAtMillis &&
        other.subscriptionProductId == subscriptionProductId &&
        other.subscriptionProvider == subscriptionProvider &&
        other.subscriptionVerifiedAt == subscriptionVerifiedAt &&
        other.isGuest == isGuest;
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    email,
    username,
    displayName,
    avatarUrl,
    bio,
    location,
    website,
    Object.hashAllUnordered(
      socialLinks.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    dailyAiUsage,
    lastQuotaReset,
    emailVerified,
    currentHouseholdId,
    points,
    subscriptionTier,
    subscriptionStatus,
    subscriptionExpiresAtMillis,
    subscriptionProductId,
    subscriptionProvider,
    subscriptionVerifiedAt,
    isGuest,
  ]);
}
