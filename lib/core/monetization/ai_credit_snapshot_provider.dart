import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/domain/entities/app_user.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../firestore/firestore_permission_logger.dart';
import 'ai_credit_policy.dart';

final aiCreditSnapshotProvider = StreamProvider.autoDispose<AiCreditSnapshot>((
  ref,
) async* {
  final key = ref.watch(
    authStateProvider.select((s) {
      final u = s.asData?.value;
      if (u == null) return null;
      return (
        id: u.id,
        tier: u.subscriptionTier,
        householdId: u.currentHouseholdId,
        dailyAiUsage: u.dailyAiUsage,
      );
    }),
  );
  if (key == null) {
    yield AiCreditSnapshot.guest(DateTime.now());
    return;
  }

  final user = AppUser(
    id: key.id,
    email: '',
    subscriptionTier: key.tier,
    currentHouseholdId: key.householdId,
    dailyAiUsage: key.dailyAiUsage,
  );

  final fallback = AiCreditSnapshot.fromLocalUser(user, DateTime.now());
  yield fallback;

  try {
    final periodRef = FirebaseFirestore.instance
        .collection('ai_credit_accounts')
        .doc(fallback.accountId)
        .collection('periods')
        .doc(fallback.periodId);
    final stream = periodRef.snapshots().handleError((error, stackTrace) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'ai_credits',
        error: error,
        operation: 'ai_credit_snapshot_provider.snapshots',
        path: periodRef.path,
        stackTrace: stackTrace,
      );
    });
    await for (final snapshot in stream) {
      if (snapshot.exists) {
        yield AiCreditSnapshot.fromPeriodDoc(
          user: user,
          now: DateTime.now(),
          periodData: snapshot.data(),
        );
      } else {
        yield fallback.copyWith(isEstimated: true);
      }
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
      monthlyResetAt: _nextMonth(now),
      dailyResetAt: _nextDay(now),
      isEstimated: true,
      isSignedIn: false,
    );
  }

  factory AiCreditSnapshot.fromLocalUser(AppUser user, DateTime now) {
    final entitlement = AiCreditPolicy.entitlementFor(user.subscriptionTier);
    return AiCreditSnapshot(
      accountId: accountIdForUser(user),
      periodId: AiCreditPolicy.periodId(now),
      tier: user.subscriptionTier,
      entitlement: entitlement,
      monthlyGranted: entitlement.monthlyCredits,
      monthlyUsed: 0,
      dailyGuardrail: entitlement.dailyGuardrail,
      dailyUsed: user.dailyAiUsage.clamp(0, entitlement.dailyGuardrail).toInt(),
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
  }) {
    final entitlement = AiCreditPolicy.entitlementFor(user.subscriptionTier);
    final data = periodData ?? const <String, dynamic>{};
    final dailyDate = data['dailyDate']?.toString();
    final today = AiCreditPolicy.dayId(now);
    final dailyUsed = dailyDate == today ? _intFromAny(data['dailyUsed']) : 0;

    return AiCreditSnapshot(
      accountId: accountIdForUser(user),
      periodId: AiCreditPolicy.periodId(now),
      tier: user.subscriptionTier,
      entitlement: entitlement,
      monthlyGranted: _intFromAny(data['monthlyGranted']) == 0
          ? entitlement.monthlyCredits
          : _intFromAny(data['monthlyGranted']),
      monthlyUsed: _intFromAny(data['monthlyUsed']),
      dailyGuardrail: _intFromAny(data['dailyGuardrail']) == 0
          ? entitlement.dailyGuardrail
          : _intFromAny(data['dailyGuardrail']),
      dailyUsed: dailyUsed,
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
  final DateTime monthlyResetAt;
  final DateTime dailyResetAt;
  final bool isEstimated;
  final bool isSignedIn;

  int get monthlyRemaining =>
      (monthlyGranted - monthlyUsed).clamp(0, 1 << 31).toInt();
  int get dailyRemaining =>
      (dailyGuardrail - dailyUsed).clamp(0, 1 << 31).toInt();
  bool get isPooled => entitlement.isPooled;

  AiCreditSnapshot copyWith({bool? isEstimated}) {
    return AiCreditSnapshot(
      accountId: accountId,
      periodId: periodId,
      tier: tier,
      entitlement: entitlement,
      monthlyGranted: monthlyGranted,
      monthlyUsed: monthlyUsed,
      dailyGuardrail: dailyGuardrail,
      dailyUsed: dailyUsed,
      monthlyResetAt: monthlyResetAt,
      dailyResetAt: dailyResetAt,
      isEstimated: isEstimated ?? this.isEstimated,
      isSignedIn: isSignedIn,
    );
  }

  static String accountIdForUser(AppUser user) {
    final entitlement = AiCreditPolicy.entitlementFor(user.subscriptionTier);
    final householdId = user.currentHouseholdId;
    if (entitlement.isPooled && householdId != null && householdId.isNotEmpty) {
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
