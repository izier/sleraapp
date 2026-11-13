import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../../../core/feature_flags/app_features.dart';
import '../../../core/monetization/ai_credit_policy.dart';
import '../../../core/monetization/feature_entitlement_policy.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/feature_flags/feature_flag_service.dart';
import '../feedback/slera_toast.dart';
import '../modals/app_paywall_sheet.dart';

/// Declarative widget that guards UI elements by both global Remote Config
/// kill-switches and User Subscription Tiers.
///
/// Behavior:
/// - **Available**: Renders [child].
/// - **Tier Locked**: If [showPaywallOnTierLock] is true, wraps [child] in a tap
///   interceptor that launches [AppPaywallSheet]. If false, renders [fallback] or empty.
/// - **Globally Disabled**: Completely hides the element ([fallback] or empty),
///   safeguarding against accidental cloud costs.
class FeatureGate extends ConsumerWidget {
  const FeatureGate({
    super.key,
    required this.feature,
    required this.child,
    this.fallback,
    this.lockedBuilder,
    this.showPaywallOnTierLock = true,
  });

  /// The feature being guarded.
  final AppFeature feature;

  /// The widget rendered when the user has active access to the feature.
  final Widget child;

  /// The widget rendered when the feature is globally disabled or locked (and paywall is off).
  /// Defaults to [SizedBox.shrink].
  final Widget? fallback;

  /// Optional custom builder when feature is locked to a higher subscription tier.
  final Widget Function(BuildContext context, VoidCallback onUnlock)?
      lockedBuilder;

  /// When true, tapping a tier-locked feature opens the Paywall Sheet.
  final bool showPaywallOnTierLock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(featureAccessStatusProvider(feature));

    switch (status) {
      case FeatureAccessStatus.available:
        return child;

      case FeatureAccessStatus.globallyDisabled:
        // Remote budget kill-switch active: completely hide element
        return fallback ?? const SizedBox.shrink();

      case FeatureAccessStatus.tierLocked:
        if (lockedBuilder != null) {
          return lockedBuilder!(
            context,
            () => _openPaywall(context),
          );
        }

        if (!showPaywallOnTierLock) {
          return fallback ?? const SizedBox.shrink();
        }

        // Wrap in a subtle lock affordance that triggers paywall on interaction
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _openPaywall(context),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Opacity(
                opacity: 0.45,
                child: IgnorePointer(child: child),
              ),
              Positioned(
                right: 4,
                top: 4,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: const Icon(
                    CupertinoIcons.lock_fill,
                    size: 11,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }

  void _openPaywall(BuildContext context) {
    openPaywallForFeature(context, feature);
  }

  /// Opens the paywall sheet pre-configured for the minimum tier required by [feature].
  static void openPaywallForFeature(BuildContext context, AppFeature feature) {
    final minTier = FeatureEntitlementPolicy.minimumTierFor(feature);
    final reason = minTier == SubscriptionTier.pro
        ? 'Unlock ${feature.displayName} with Slera Pro'
        : 'Unlock ${feature.displayName} with Slera Plus';

    AppPaywallSheet.show(
      context,
      reason: reason,
      initialTier: minTier,
    );
  }

  /// Imperative helper for action callbacks (e.g., button presses, menu items, sheet actions).
  ///
  /// - Returns `true` if [feature] is available for the current user.
  /// - If tier-locked, opens [AppPaywallSheet] and returns `false`.
  /// - If globally disabled via Remote Config, shows a SnackBar notice and returns `false`.
  static bool checkOrPrompt(
    BuildContext context,
    WidgetRef ref,
    AppFeature feature,
  ) {
    final status = ref.read(featureAccessStatusProvider(feature));
    return _handleAccessStatus(context, feature, status);
  }

  /// Imperative helper that reads [featureAccessStatusProvider] from [context]'s
  /// [ProviderScope] (useful inside `static show(BuildContext context)` methods).
  static bool checkContextOrPrompt(
    BuildContext context,
    AppFeature feature,
  ) {
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final status = container.read(featureAccessStatusProvider(feature));
      return _handleAccessStatus(context, feature, status);
    } catch (_) {
      return true;
    }
  }

  static bool _handleAccessStatus(
    BuildContext context,
    AppFeature feature,
    FeatureAccessStatus status,
  ) {
    switch (status) {
      case FeatureAccessStatus.available:
        return true;
      case FeatureAccessStatus.tierLocked:
        openPaywallForFeature(context, feature);
        return false;
      case FeatureAccessStatus.globallyDisabled:
        final t = AppLocalizations.of(context);
        SleraToast.warning(
          context,
          t?.featureTemporarilyUnavailable(feature.displayName) ??
              '${feature.displayName} is temporarily unavailable.',
        );
        return false;
    }
  }
}

/// Fallback banner view to render on a full screen if a user routes directly to
/// a feature that has been globally turned off remotely for budget or maintenance.
class FeatureDisabledView extends StatelessWidget {
  const FeatureDisabledView({
    super.key,
    required this.feature,
    this.customMessage,
  });

  final AppFeature feature;
  final String? customMessage;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                CupertinoIcons.wrench_fill,
                size: 36,
                color: AppColors.warning,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              '${feature.displayName} Unavailable',
              style: AppTypography.title3,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              customMessage ??
                  'This feature is temporarily unavailable due to scheduled service updates. Please check back shortly.',
              style: AppTypography.subheadline.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
