import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/domain/entities/app_user.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../firestore/firestore_permission_logger.dart';
import 'ai_credit_policy.dart';

final effectiveSubscriptionTierProvider = StreamProvider.autoDispose<SubscriptionTier>((
  ref,
) async* {
  final authKey = ref.watch(
    authStateProvider.select((s) {
      final u = s.asData?.value;
      if (u == null) return null;
      return (
        id: u.id,
        tier: u.effectiveSubscriptionTier(),
        householdId: u.currentHouseholdId,
      );
    }),
  );
  if (authKey == null) {
    yield SubscriptionTier.free;
    return;
  }

  final personalTier = authKey.tier;
  yield personalTier;

  final householdId = authKey.householdId;
  if (personalTier == SubscriptionTier.pro ||
      householdId == null ||
      householdId.isEmpty) {
    return;
  }

  try {
    await for (final hhSnap
        in FirebaseFirestore.instance
            .collection('households')
            .doc(householdId)
            .snapshots()) {
      final hhData = hhSnap.data();
      if (hhData == null) {
        yield personalTier;
        continue;
      }
      final memberIds = List<String>.from(hhData['memberIds'] ?? const []);
      final ownerId = hhData['ownerId']?.toString() ?? '';
      if (!memberIds.contains(authKey.id) ||
          ownerId.isEmpty ||
          ownerId == authKey.id) {
        yield personalTier;
        continue;
      }

      try {
        final ownerSnap = await FirebaseFirestore.instance
            .collection('users')
            .doc(ownerId)
            .get();
        final ownerData = ownerSnap.data();
        if (ownerData == null) {
          yield personalTier;
          continue;
        }
        final ownerTier = AiCreditPolicy.resolveEffectiveTier(
          rawTier: SubscriptionTier.fromId(
            ownerData['subscriptionTier']?.toString(),
          ),
          status: SubscriptionStatus.fromId(
            ownerData['subscriptionStatus']?.toString(),
          ),
          expiresAtMillis:
              (ownerData['subscriptionExpiresAtMillis'] as num?)?.toInt(),
        );
        yield _tierRank(ownerTier) > _tierRank(personalTier)
            ? ownerTier
            : personalTier;
      } catch (_) {
        yield personalTier;
      }
    }
  } catch (_) {
    yield personalTier;
  }
});

int _tierRank(SubscriptionTier tier) => switch (tier) {
  SubscriptionTier.free => 0,
  SubscriptionTier.plus => 1,
  SubscriptionTier.pro => 2,
};

final aiCreditSnapshotProvider = StreamProvider.autoDispose<AiCreditSnapshot>((
  ref,
) async* {
  if (!ref.mounted) return;
  final key = ref.watch(
    authStateProvider.select((s) {
      final u = s.asData?.value;
      if (u == null) return null;
      return (
        id: u.id,
        tier: u.effectiveSubscriptionTier(),
        status: u.subscriptionStatus,
        expiresAtMillis: u.subscriptionExpiresAtMillis,
        householdId: u.currentHouseholdId,
        dailyAiUsage: u.dailyAiUsage,
      );
    }),
  );
  if (key == null) {
    yield AiCreditSnapshot.guest(DateTime.now());
    return;
  }

  final householdEffectiveTier =
      ref.watch(effectiveSubscriptionTierProvider).asData?.value ?? key.tier;
  final effectiveTier =
      _tierRank(householdEffectiveTier) > _tierRank(key.tier)
      ? householdEffectiveTier
      : key.tier;
  final inheritedFromHousehold = _tierRank(effectiveTier) > _tierRank(key.tier);

  final user = AppUser(
    id: key.id,
    email: '',
    subscriptionTier: effectiveTier,
    subscriptionStatus: inheritedFromHousehold
        ? SubscriptionStatus.active
        : key.status,
    subscriptionExpiresAtMillis: inheritedFromHousehold
        ? null
        : key.expiresAtMillis,
    currentHouseholdId: key.householdId,
    dailyAiUsage: key.dailyAiUsage,
  );

  final fallback = AiCreditSnapshot.fromLocalUser(user, DateTime.now());
  yield fallback;

  try {
    final accountRef = FirebaseFirestore.instance
        .collection('ai_credit_accounts')
        .doc(fallback.accountId);
    final periodRef = accountRef.collection('periods').doc(fallback.periodId);

    var latestAccountData = const <String, dynamic>{};
    Map<String, dynamic>? latestPeriodData;
    var hasSeenPeriod = false;

    final controller = StreamController<AiCreditSnapshot>();

    void emitSnapshot() {
      if (controller.isClosed) return;
      final now = DateTime.now();
      if (!hasSeenPeriod || latestPeriodData == null) {
        controller.add(
          fallback.copyWith(
            bonusCredits: AiCreditSnapshot._intFromAny(
              latestAccountData['bonusCredits'],
            ),
            rewardedAdsUsedToday: AiCreditSnapshot._rewardedAdsFromAccount(
              latestAccountData,
              now,
            ),
            rewardedAdsUsedThisMonth:
                AiCreditSnapshot._rewardedAdsMonthFromAccount(
              latestAccountData,
              now,
            ),
            isEstimated: true,
          ),
        );
      } else {
        controller.add(
          AiCreditSnapshot.fromPeriodDoc(
            user: user,
            now: now,
            periodData: latestPeriodData,
            accountData: latestAccountData,
          ),
        );
      }
    }

    final accountSub = accountRef.snapshots().listen(
      (snapshot) {
        latestAccountData = snapshot.data() ?? const <String, dynamic>{};
        emitSnapshot();
      },
      onError: (Object error, StackTrace stackTrace) {
        FirestorePermissionLogger.logIfPermissionDenied(
          feature: 'ai_credits',
          error: error,
          operation: 'ai_credit_snapshot_provider.account',
          path: accountRef.path,
          stackTrace: stackTrace,
        );
      },
    );

    final periodSub = periodRef.snapshots().listen(
      (snapshot) {
        hasSeenPeriod = true;
        latestPeriodData = snapshot.exists ? snapshot.data() : null;
        emitSnapshot();
      },
      onError: (Object error, StackTrace stackTrace) {
        FirestorePermissionLogger.logIfPermissionDenied(
          feature: 'ai_credits',
          error: error,
          operation: 'ai_credit_snapshot_provider.snapshots',
          path: periodRef.path,
          stackTrace: stackTrace,
        );
      },
    );

    ref.onDispose(() {
      unawaited(accountSub.cancel());
      unawaited(periodSub.cancel());
      unawaited(controller.close());
    });

    await for (final snap in controller.stream) {
      yield snap;
    }
  } catch (_) {
    yield fallback.copyWith(isEstimated: true);
  }
});

class AiCreditSnapshot {
  const AiCreditSnapshot({
    required this.accountId,
    required this.periodId,
    required this.tier,
    required this.entitlement,
    required this.monthlyGranted,
    required this.monthlyUsed,
    required this.dailyGuardrail,
    required this.dailyUsed,
    this.bonusCredits = 0,
    this.rewardedAdsUsedToday = 0,
    this.rewardedAdsDailyCap = AiCreditPolicy.rewardedAdDailyCap,
    this.rewardedAdsUsedThisMonth = 0,
    this.rewardedAdsMonthlyCap = AiCreditPolicy.rewardedAdMonthlyCap,
    required this.monthlyResetAt,
    required this.dailyResetAt,
    required this.isEstimated,
    required this.isSignedIn,
  });

  factory AiCreditSnapshot.guest(DateTime now) {
    final entitlement = AiCreditPolicy.entitlementFor(SubscriptionTier.free);
    return AiCreditSnapshot(
      accountId: '',
      periodId: AiCreditPolicy.periodId(now),
      tier: SubscriptionTier.free,
      entitlement: entitlement,
      monthlyGranted: entitlement.monthlyCredits,
      monthlyUsed: 0,
      dailyGuardrail: entitlement.dailyGuardrail,
      dailyUsed: 0,
      bonusCredits: 0,
      rewardedAdsUsedToday: 0,
      rewardedAdsDailyCap: AiCreditPolicy.rewardedAdDailyCap,
      rewardedAdsUsedThisMonth: 0,
      rewardedAdsMonthlyCap: AiCreditPolicy.rewardedAdMonthlyCap,
      monthlyResetAt: _nextMonth(now),
      dailyResetAt: _nextDay(now),
      isEstimated: true,
      isSignedIn: false,
    );
  }

  factory AiCreditSnapshot.fromLocalUser(AppUser user, DateTime now) {
    final effectiveTier = user.effectiveSubscriptionTier(now: now);
    final entitlement = AiCreditPolicy.entitlementFor(effectiveTier);
    return AiCreditSnapshot(
      accountId: accountIdForUser(user, now: now),
      periodId: AiCreditPolicy.periodId(now),
      tier: effectiveTier,
      entitlement: entitlement,
      monthlyGranted: entitlement.monthlyCredits,
      monthlyUsed: 0,
      dailyGuardrail: entitlement.dailyGuardrail,
      dailyUsed: user.dailyAiUsage.clamp(0, entitlement.dailyGuardrail).toInt(),
      bonusCredits: 0,
      rewardedAdsUsedToday: 0,
      rewardedAdsDailyCap: AiCreditPolicy.rewardedAdDailyCap,
      rewardedAdsUsedThisMonth: 0,
      rewardedAdsMonthlyCap: AiCreditPolicy.rewardedAdMonthlyCap,
      monthlyResetAt: _nextMonth(now),
      dailyResetAt: _nextDay(now),
      isEstimated: true,
      isSignedIn: true,
    );
  }

  factory AiCreditSnapshot.fromPeriodDoc({
    required AppUser user,
    required DateTime now,
    required Map<String, dynamic>? periodData,
    Map<String, dynamic>? accountData,
  }) {
    final effectiveTier = user.effectiveSubscriptionTier(now: now);
    final entitlement = AiCreditPolicy.entitlementFor(effectiveTier);
    final data = periodData ?? const <String, dynamic>{};
    final docTier = data['tier']?.toString().trim().toLowerCase();
    final sameTierGrant = docTier == null || docTier == effectiveTier.id;
    final dailyDate = data['dailyDate']?.toString();
    final today = AiCreditPolicy.dayId(now);
    final dailyUsed = dailyDate == today ? _intFromAny(data['dailyUsed']) : 0;
    final bonusCredits = _intFromAny(accountData?['bonusCredits'])
        .clamp(0, 1 << 30)
        .toInt();
    final rewardedAdsUsedToday = _rewardedAdsFromAccount(accountData, now);
    final rewardedAdsUsedThisMonth =
        _rewardedAdsMonthFromAccount(accountData, now);
    final rawMonthlyGranted =
        sameTierGrant ? _intFromAny(data['monthlyGranted']) : 0;
    final rawDailyGuardrail =
        sameTierGrant ? _intFromAny(data['dailyGuardrail']) : 0;

    return AiCreditSnapshot(
      accountId: accountIdForUser(user, now: now),
      periodId: AiCreditPolicy.periodId(now),
      tier: effectiveTier,
      entitlement: entitlement,
      monthlyGranted: rawMonthlyGranted == 0
          ? entitlement.monthlyCredits
          : rawMonthlyGranted,
      monthlyUsed: _intFromAny(data['monthlyUsed']),
      dailyGuardrail: rawDailyGuardrail == 0
          ? entitlement.dailyGuardrail
          : rawDailyGuardrail,
      dailyUsed: dailyUsed,
      bonusCredits: bonusCredits,
      rewardedAdsUsedToday: rewardedAdsUsedToday,
      rewardedAdsDailyCap: AiCreditPolicy.rewardedAdDailyCap,
      rewardedAdsUsedThisMonth: rewardedAdsUsedThisMonth,
      rewardedAdsMonthlyCap: AiCreditPolicy.rewardedAdMonthlyCap,
      monthlyResetAt: _nextMonth(now),
      dailyResetAt: _nextDay(now),
      isEstimated: periodData == null,
      isSignedIn: true,
    );
  }

  final String accountId;
  final String periodId;
  final SubscriptionTier tier;
  final AiTierEntitlement entitlement;
  final int monthlyGranted;
  final int monthlyUsed;
  final int dailyGuardrail;
  final int dailyUsed;
  final int bonusCredits;
  final int rewardedAdsUsedToday;
  final int rewardedAdsDailyCap;
  final int rewardedAdsUsedThisMonth;
  final int rewardedAdsMonthlyCap;
  final DateTime monthlyResetAt;
  final DateTime dailyResetAt;
  final bool isEstimated;
  final bool isSignedIn;

  int get monthlyRemaining =>
      (monthlyGranted - monthlyUsed).clamp(0, 1 << 31).toInt();
  int get totalAvailableCredits => monthlyRemaining + bonusCredits;
  int get dailyRemaining =>
      (dailyGuardrail - dailyUsed).clamp(0, 1 << 31).toInt();
  int get rewardedAdsRemainingToday =>
      (rewardedAdsDailyCap - rewardedAdsUsedToday)
          .clamp(0, rewardedAdsDailyCap)
          .toInt();
  int get rewardedAdsRemainingThisMonth =>
      (rewardedAdsMonthlyCap - rewardedAdsUsedThisMonth)
          .clamp(0, rewardedAdsMonthlyCap)
          .toInt();
  bool get isMonthlyRewardedCapReached =>
      rewardedAdsRemainingThisMonth <= 0;
  bool get canEarnRewardedAdCredit =>
      isSignedIn &&
      tier == SubscriptionTier.free &&
      rewardedAdsRemainingToday > 0 &&
      rewardedAdsRemainingThisMonth > 0;
  bool get isPooled => entitlement.isPooled;

  AiCreditSnapshot copyWith({
    int? bonusCredits,
    int? rewardedAdsUsedToday,
    int? rewardedAdsUsedThisMonth,
    bool? isEstimated,
  }) {
    return AiCreditSnapshot(
      accountId: accountId,
      periodId: periodId,
      tier: tier,
      entitlement: entitlement,
      monthlyGranted: monthlyGranted,
      monthlyUsed: monthlyUsed,
      dailyGuardrail: dailyGuardrail,
      dailyUsed: dailyUsed,
      bonusCredits: bonusCredits ?? this.bonusCredits,
      rewardedAdsUsedToday: rewardedAdsUsedToday ?? this.rewardedAdsUsedToday,
      rewardedAdsDailyCap: rewardedAdsDailyCap,
      rewardedAdsUsedThisMonth:
          rewardedAdsUsedThisMonth ?? this.rewardedAdsUsedThisMonth,
      rewardedAdsMonthlyCap: rewardedAdsMonthlyCap,
      monthlyResetAt: monthlyResetAt,
      dailyResetAt: dailyResetAt,
      isEstimated: isEstimated ?? this.isEstimated,
      isSignedIn: isSignedIn,
    );
  }

  static int _rewardedAdsFromAccount(
    Map<String, dynamic>? accountData,
    DateTime now,
  ) {
    if (accountData == null) return 0;
    final dayDate = accountData['rewardedAdDayDate']?.toString();
    if (dayDate != AiCreditPolicy.dayId(now)) {
      return 0;
    }
    return _intFromAny(accountData['rewardedAdsToday'])
        .clamp(0, AiCreditPolicy.rewardedAdDailyCap)
        .toInt();
  }

  static int _rewardedAdsMonthFromAccount(
    Map<String, dynamic>? accountData,
    DateTime now,
  ) {
    if (accountData == null) return 0;
    final monthId = accountData['rewardedAdMonthId']?.toString();
    if (monthId != AiCreditPolicy.periodId(now)) {
      return 0;
    }
    return _intFromAny(accountData['rewardedAdsThisMonth'])
        .clamp(0, AiCreditPolicy.rewardedAdMonthlyCap)
        .toInt();
  }

  static String accountIdForUser(AppUser user, {DateTime? now}) {
    final effectiveTier = user.effectiveSubscriptionTier(now: now);
    final entitlement = AiCreditPolicy.entitlementFor(effectiveTier);
    final householdId = user.currentHouseholdId?.trim();
    if (entitlement.isPooled &&
        householdId != null &&
        householdId.isNotEmpty &&
        !householdId.startsWith('private_')) {
      return 'household_$householdId';
    }
    return 'user_${user.id}';
  }

  static DateTime _nextMonth(DateTime value) {
    final utc = value.toUtc();
    return DateTime.utc(utc.year, utc.month + 1);
  }

  static DateTime _nextDay(DateTime value) {
    final utc = value.toUtc();
    return DateTime.utc(utc.year, utc.month, utc.day + 1);
  }

  static int _intFromAny(dynamic value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}
