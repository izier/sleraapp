import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/services/billing/in_app_billing_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('InAppBillingService Verification Tests', () {
    test('returns verified tier when purchase verifier succeeds', () async {
      final container = ProviderContainer(
        overrides: [
          inAppBillingServiceProvider.overrideWith(
            (ref) => InAppBillingService(
              ref,
              purchaseVerifier: ({
                required String platform,
                required String productId,
                required String verificationData,
                String? purchaseId,
              }) async {
                expect(platform, 'android');
                expect(productId, 'slera_pro_monthly');
                expect(verificationData, 'token_valid');
                return SubscriptionTier.pro;
              },
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final billing = container.read(inAppBillingServiceProvider);
      final tier = await billing.verifyAndPersistPurchase(
        platform: 'android',
        productId: 'slera_pro_monthly',
        verificationData: 'token_valid',
      );

      expect(tier, SubscriptionTier.pro);
    });

    test('returns null when server verification rejects purchase', () async {
      final container = ProviderContainer(
        overrides: [
          inAppBillingServiceProvider.overrideWith(
            (ref) => InAppBillingService(
              ref,
              purchaseVerifier: ({
                required String platform,
                required String productId,
                required String verificationData,
                String? purchaseId,
              }) async =>
                  null,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final billing = container.read(inAppBillingServiceProvider);
      final tier = await billing.verifyAndPersistPurchase(
        platform: 'ios',
        productId: 'slera_plus_annual',
        verificationData: 'forged_receipt',
      );

      expect(tier, isNull);
    });
  });
}
