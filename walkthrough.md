# Walkthrough - Production Ad Units & App Store / Play Store Billing Integration

We have connected production Google Mobile Ads (AdMob) unit IDs with test fallbacks and integrated App Store & Google Play Store in-app billing / subscription management using `in_app_purchase`.

## Changes Made

### Configuration & Infrastructure
- **`pubspec.yaml`**: Added `in_app_purchase: ^3.2.3` dependency.
- **`.env.example`**: Created sample configuration file documenting production environment keys for:
  - AdMob Android & iOS App IDs (`ADMOB_ANDROID_APP_ID`, `ADMOB_IOS_APP_ID`)
  - Banner Unit IDs (`ADMOB_ANDROID_BANNER_ID`, `ADMOB_IOS_BANNER_ID`)
  - Interstitial Unit IDs (`ADMOB_ANDROID_INTERSTITIAL_ID`, `ADMOB_IOS_INTERSTITIAL_ID`)
  - Rewarded Unit IDs (`ADMOB_ANDROID_REWARDED_ID`, `ADMOB_IOS_REWARDED_ID`)
  - App Store / Play Store SKUs (`IAP_SLERA_PLUS_MONTHLY`, `IAP_SLERA_PLUS_ANNUAL`, `IAP_SLERA_PRO_MONTHLY`, `IAP_SLERA_PRO_ANNUAL`)

### AdMob Ad Service
- **[`ad_service.dart`](file:///c:/Users/ASUS/StudioProjects/slera/lib/services/ads/ad_service.dart)**: Created centralized `AdService` Riverpod provider.
  - Dynamically resolves production unit IDs from `dotenv` environment configuration, falling back gracefully to official Google AdMob test IDs during dev/testing.
  - Implemented `shouldShowAds(user)` to provide a 100% ad-free experience for Slera Plus and Slera Pro subscribers.
  - Added `showRewardedAd` and `showInterstitialAd` methods with graceful fallback for non-mobile platforms.
- **[`banner_ad_widget.dart`](file:///c:/Users/ASUS/StudioProjects/slera/lib/shared/widgets/ads/banner_ad_widget.dart)**: Updated `BannerAdWidget` to resolve unit IDs via `AdService` and respect user ad-free subscription status.

### Store Billing Service (IAP) & Paywall Integration
- **[`in_app_billing_service.dart`](file:///c:/Users/ASUS/StudioProjects/slera/lib/services/billing/in_app_billing_service.dart)**: Created production-ready `InAppBillingService` wrapper around Flutter's `in_app_purchase`.
  - Queries product details for Slera Plus and Slera Pro.
  - Listens to `InAppPurchase.instance.purchaseStream` to process store purchases and update user subscription tier in `AuthStateProvider`.
  - Supports `restorePurchases()` for Apple App Store and Google Play Store compliance.
- **[`app_paywall_sheet.dart`](file:///c:/Users/ASUS/StudioProjects/slera/lib/shared/widgets/modals/app_paywall_sheet.dart)**: Integrated `InAppBillingService` into paywall UI.
  - Launches real store checkout when available, while preserving local mock upgrade for development environments.
  - Added "Restore Purchases" button and wrapped in `SingleChildScrollView` to prevent screen overflow.
- **[`settings_detail_pages.dart`](file:///c:/Users/ASUS/StudioProjects/slera/lib/features/profile/presentation/pages/settings_detail_pages.dart)**: Added "Restore Purchases" button to Account & Subscription settings page.

---

## Verification Results

### Automated Verification
1. **Static Analysis (`flutter analyze`)**:
   - **Result**: `No issues found!` (0 errors, 0 warnings).
2. **Full Test Suite (`flutter test`)**:
   - **Result**: `319 / 319 tests passed!` (100% pass rate).
