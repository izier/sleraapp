import 'package:flutter_test/flutter_test.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/core/monetization/ai_credit_service.dart';
import 'package:slera/core/monetization/ai_credit_snapshot_provider.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';

void main() {
  group('AiCreditPolicy Domain Tests', () {
    test('resolves subscription tier entitlements accurately', () {
      final free = AiCreditPolicy.entitlementFor(SubscriptionTier.free);
      expect(free.monthlyCredits, equals(15));
      expect(free.dailyGuardrail, equals(5));
      expect(free.maxAccounts, equals(1));
      expect(free.maxKitchens, equals(1));
      expect(free.isPooled, isFalse);

      final plus = AiCreditPolicy.entitlementFor(SubscriptionTier.plus);
      expect(plus.monthlyCredits, equals(120));
      expect(plus.dailyGuardrail, equals(25));
      expect(plus.maxAccounts, equals(2));
      expect(plus.maxKitchens, equals(1));
      expect(plus.isPooled, isTrue);

      final pro = AiCreditPolicy.entitlementFor(SubscriptionTier.pro);
      expect(pro.monthlyCredits, equals(300));
      expect(pro.dailyGuardrail, equals(50));
      expect(pro.maxAccounts, equals(6));
      expect(pro.maxKitchens, equals(2));
      expect(pro.isPooled, isTrue);
    });

    test('resolves AI action costs with free recipe translation', () {
      expect(AiCreditPolicy.costFor(AiCreditAction.recipeTranslation), equals(0));
      expect(AiCreditPolicy.costFor(AiCreditAction.recipeVideoImport), equals(2));
      expect(AiCreditPolicy.costFor(AiCreditAction.recipeTextImport), equals(1));
      expect(AiCreditPolicy.costFor(AiCreditAction.recipeWebImport), equals(1));
      expect(AiCreditPolicy.costFor(AiCreditAction.receiptOcr), equals(1));
      expect(AiCreditPolicy.costFor(AiCreditAction.recipeAdaptation), equals(1));
      expect(AiCreditPolicy.costFor(AiCreditAction.recipePriceEstimate), equals(1));
      expect(AiCreditPolicy.costFor(AiCreditAction.pantryMealSuggestion), equals(1));
      expect(AiCreditPolicy.costFor(AiCreditAction.cookingVoiceHelp), equals(1));
      expect(AiCreditPolicy.costFor(AiCreditAction.tasteRescueAi), equals(1));
    });

    test('formats periodId and dayId as expected in UTC', () {
      final date = DateTime.utc(2026, 10, 11, 14, 30);
      expect(AiCreditPolicy.periodId(date), equals('2026-10'));
      expect(AiCreditPolicy.dayId(date), equals('2026-10-11'));
    });

    test('SubscriptionTier fromId parses correctly with fallback', () {
      expect(SubscriptionTier.fromId('plus'), equals(SubscriptionTier.plus));
      expect(SubscriptionTier.fromId('PRO'), equals(SubscriptionTier.pro));
      expect(SubscriptionTier.fromId('unknown_tier'), equals(SubscriptionTier.free));
      expect(SubscriptionTier.fromId(null), equals(SubscriptionTier.free));
    });

    test('AiCreditAction fromId parses correctly with fallback', () {
      expect(AiCreditAction.fromId('recipe_video_import'), equals(AiCreditAction.recipeVideoImport));
      expect(AiCreditAction.fromId('RECEIPT_OCR'), equals(AiCreditAction.receiptOcr));
      expect(AiCreditAction.fromId('unknown_action'), isNull);
      expect(AiCreditAction.fromId(null), isNull);
    });
  });

  group('AiCreditService Data Contracts', () {
    test('AiCreditDenialReason encodes and decodes error codes cleanly', () {
      for (final reason in AiCreditDenialReason.values) {
        final code = reason.code;
        final roundTrip = AiCreditDenialReason.fromCode(code);
        expect(roundTrip, equals(reason));
      }
      expect(AiCreditDenialReason.fromCode('invalid_code'), equals(AiCreditDenialReason.unknown));
    });

    test('AiCreditSpend parses response maps and tracks refund eligibility', () {
      final spend = AiCreditSpend.fromMap({
        'accountId': 'acc_123',
        'periodId': '2026-10',
        'ledgerId': 'led_456',
        'action': 'recipe_video_import',
        'cost': 3,
      }, AiCreditAction.recipeVideoImport);

      expect(spend.accountId, equals('acc_123'));
      expect(spend.periodId, equals('2026-10'));
      expect(spend.ledgerId, equals('led_456'));
      expect(spend.action, equals(AiCreditAction.recipeVideoImport));
      expect(spend.cost, equals(3));
      expect(spend.canRefund, isTrue);

      const emptySpend = AiCreditSpend(
        accountId: '',
        periodId: '',
        ledgerId: '',
        action: AiCreditAction.receiptOcr,
        cost: 1,
      );
      expect(emptySpend.canRefund, isFalse);
    });

    test('AiCreditSpendResult constructs allowed and denied states properly', () {
      const spend = AiCreditSpend(
        accountId: 'acc_1',
        periodId: '2026-10',
        ledgerId: 'led_1',
        action: AiCreditAction.receiptOcr,
        cost: 1,
      );

      final allowedResult = AiCreditSpendResult.allowed(
        action: AiCreditAction.receiptOcr,
        cost: 1,
        spend: spend,
        remainingMonthly: 179,
        remainingDaily: 19,
      );
      expect(allowedResult.allowed, isTrue);
      expect(allowedResult.remainingMonthly, equals(179));
      expect(allowedResult.remainingDaily, equals(19));

      final deniedResult = AiCreditSpendResult.denied(
        action: AiCreditAction.recipeVideoImport,
        reason: AiCreditDenialReason.dailyGuardrail,
        cost: 3,
        remainingMonthly: 50,
        remainingDaily: 0,
      );
      expect(deniedResult.allowed, isFalse);
      expect(deniedResult.reason, equals(AiCreditDenialReason.dailyGuardrail));
      expect(deniedResult.remainingDaily, equals(0));
    });
  });

  group('AiCreditSnapshot Model Tests', () {
    test('guest snapshot sets estimated limits and guest flag', () {
      final now = DateTime(2026, 10, 11);
      final guest = AiCreditSnapshot.guest(now);

      expect(guest.isSignedIn, isFalse);
      expect(guest.isEstimated, isTrue);
      expect(guest.tier, equals(SubscriptionTier.free));
      expect(guest.monthlyGranted, equals(15));
      expect(guest.dailyGuardrail, equals(5));
      expect(guest.monthlyUsed, equals(0));
    });

    test('local user snapshot clamps usage and calculates reset dates', () {
      final now = DateTime(2026, 10, 11);
      const user = AppUser(
        id: 'usr_pro_01',
        email: 'pro@slera.app',
        subscriptionTier: SubscriptionTier.pro,
        dailyAiUsage: 5,
      );

      final snapshot = AiCreditSnapshot.fromLocalUser(user, now);

      expect(snapshot.isSignedIn, isTrue);
      expect(snapshot.tier, equals(SubscriptionTier.pro));
      expect(snapshot.monthlyGranted, equals(300));
      expect(snapshot.dailyGuardrail, equals(50));
      expect(snapshot.dailyUsed, equals(5));
      expect(snapshot.accountId, equals('user_usr_pro_01'));
      expect(snapshot.periodId, equals('2026-10'));
    });

    test('parses rollover bonusCredits and computes totalAvailableCredits', () {
      final now = DateTime.utc(2026, 11, 23);
      const soloPlus = AppUser(
        id: 'usr_plus_solo',
        email: 'plus@slera.app',
        subscriptionTier: SubscriptionTier.plus,
      );

      final snapshot = AiCreditSnapshot.fromPeriodDoc(
        user: soloPlus,
        now: now,
        periodData: {'monthlyGranted': 120, 'monthlyUsed': 45, 'dailyUsed': 2, 'dailyDate': '2026-11-23'},
        accountData: {'bonusCredits': 25},
      );

      expect(snapshot.accountId, equals('user_usr_plus_solo'));
      expect(snapshot.monthlyRemaining, equals(75));
      expect(snapshot.bonusCredits, equals(25));
      expect(snapshot.totalAvailableCredits, equals(100));
    });
  });
}
