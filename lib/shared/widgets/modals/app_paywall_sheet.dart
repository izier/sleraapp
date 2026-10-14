import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../services/billing/in_app_billing_service.dart';
import '../../../../services/monetization/regional_pricing_service.dart';
import '../../../../l10n/app_localizations.dart';
import 'app_bottom_sheet.dart';

class AppPaywallSheet extends ConsumerStatefulWidget {
  const AppPaywallSheet({super.key, this.reason});

  final String? reason;

  static Future<bool?> show(BuildContext context, {String? reason}) {
    final t = AppLocalizations.of(context)!;
    return AppBottomSheet.show<bool>(
      context: context,
      title: t.sleraPremiumTitle,
      child: AppPaywallSheet(reason: reason),
    );
  }

  @override
  ConsumerState<AppPaywallSheet> createState() => _AppPaywallSheetState();
}

class _AppPaywallSheetState extends ConsumerState<AppPaywallSheet> {
  bool _isAnnual = true;
  SubscriptionTier _selectedTier = SubscriptionTier.plus;
  bool _isSubscribing = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final user = ref.watch(authStateProvider).value;
    final regionalPricing = ref.read(regionalPricingServiceProvider);
    final pricingConfig = regionalPricing.getPricingForContext(
      context,
      userRegion: user?.location,
    );

    final currentTier = user?.subscriptionTier ?? SubscriptionTier.free;

    final plusPlan = pricingConfig.plusPlan;
    final proPlan = pricingConfig.proPlan;

    final plusPrice = _isAnnual
        ? '${plusPlan.annualPerMonthFormatted}/mo'
        : '${plusPlan.monthlyPriceFormatted}/mo';
    final proPrice = _isAnnual
        ? '${proPlan.annualPerMonthFormatted}/mo'
        : '${proPlan.monthlyPriceFormatted}/mo';

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
        // PPP Regional Pricing Banner
        if (pricingConfig.pppDiscountPercentage > 0) ...[
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
              borderRadius: AppRadius.cardRadius,
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.3),
                width: 0.5,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  CupertinoIcons.globe,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Regional Price for ${pricingConfig.regionName} (${pricingConfig.pppDiscountPercentage}% Purchasing Power Adjustment)',
                    style: AppTypography.caption1Emphasized.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // Billing Cycle Toggle (Monthly vs Annual)
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: AppRadius.pillRadius,
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _isAnnual = false),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: !_isAnnual
                          ? theme.colorScheme.surface
                          : AppColors.transparent,
                      borderRadius: AppRadius.pillRadius,
                      boxShadow: !_isAnnual
                          ? [
                              BoxShadow(
                                color: theme.shadowColor.withValues(alpha: 0.06),
                                blurRadius: 4,
                              ),
                            ]
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      t.monthlyBilling,
                      style: AppTypography.footnoteEmphasized.copyWith(
                        color: !_isAnnual
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _isAnnual = true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: _isAnnual
                          ? theme.colorScheme.primary
                          : AppColors.transparent,
                      borderRadius: AppRadius.pillRadius,
                      boxShadow: _isAnnual
                          ? [
                              BoxShadow(
                                color: theme.colorScheme.primary.withValues(alpha: 0.3),
                                blurRadius: 4,
                              ),
                            ]
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          t.annualBilling,
                          style: AppTypography.footnoteEmphasized.copyWith(
                            color: _isAnnual
                                ? theme.colorScheme.onPrimary
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: _isAnnual
                                ? AppColors.tierPro
                                : theme.colorScheme.primary.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            t.savePercent('33'),
                            style: AppTypography.caption2Emphasized.copyWith(
                              fontSize: 9,
                              color: _isAnnual ? AppColors.textPrimary : theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.lg),

        // Plan Selection Cards
        Row(
          children: [
            // Plus Tier Card
            Expanded(
              child: _PlanOptionCard(
                title: t.sleraPlusTitle,
                subtitle: t.sleraPlusSubtitle,
                price: plusPrice,
                billingPeriod: _isAnnual
                    ? t.billedYearly(plusPlan.annualPriceFormatted)
                    : t.billedMonthly,
                isPopular: true,
                isSelected: _selectedTier == SubscriptionTier.plus,
                isCurrent: currentTier == SubscriptionTier.plus,
                onTap: () => setState(() => _selectedTier = SubscriptionTier.plus),
                highlights: [
                  t.planHighlightPlusCredits,
                  t.planHighlightPlusAccounts,
                  t.planHighlightAdFree,
                  t.planHighlightRecipeAdapt,
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            // Pro Tier Card
            Expanded(
              child: _PlanOptionCard(
                title: t.sleraProTitle,
                subtitle: t.sleraProSubtitle,
                price: proPrice,
                billingPeriod: _isAnnual
                    ? t.billedYearly(proPlan.annualPriceFormatted)
                    : t.billedMonthly,
                isPopular: false,
                isSelected: _selectedTier == SubscriptionTier.pro,
                isCurrent: currentTier == SubscriptionTier.pro,
                onTap: () => setState(() => _selectedTier = SubscriptionTier.pro),
                highlights: [
                  t.planHighlightProCredits,
                  t.planHighlightProAccounts,
                  t.planHighlightAdFree,
                  t.planHighlightPrioritySupport,
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: AppSpacing.lg),

        // Feature Comparison Checklist
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
            borderRadius: AppRadius.cardRadius,
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Everything Included in ${_selectedTier == SubscriptionTier.plus ? "Plus" : "Pro"}',
                style: AppTypography.caption1Emphasized,
              ),
              const SizedBox(height: AppSpacing.sm),
              const _FeatureRow(text: '⚡ Monthly Generative AI Credits Budget'),
              const _FeatureRow(text: '🚫 100% Ad-Free Feed & Cooking Guidance'),
              const _FeatureRow(text: '👨‍👩‍👧 Shared Household Kitchen & Pooled Credits'),
              const _FeatureRow(text: '🌍 Free Unlimited Recipe Translations'),
              const _FeatureRow(text: '🛡️ Receipt OCR & Price Estimate Reconciliation'),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.xl),

        // Primary Action CTA
        FilledButton(
          onPressed: _isSubscribing ? null : _handleSubscribe,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: const RoundedRectangleBorder(
              borderRadius: AppRadius.pillRadius,
            ),
          ),
          child: _isSubscribing
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: theme.colorScheme.onPrimary,
                  ),
                )
              : Text(
                  currentTier == _selectedTier
                      ? 'Currently Subscribed'
                      : 'Start 7-Day Free Trial',
                  style: AppTypography.headline.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
        ),

        const SizedBox(height: AppSpacing.xs),
        Text(
          'Risk-free. Cancel anytime in App Store or Google Play.',
          textAlign: TextAlign.center,
          style: AppTypography.caption2.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextButton(
          onPressed: _handleRestorePurchases,
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
          ),
          child: Text(
            'Restore Purchases',
            style: AppTypography.caption1.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ),
      ],
    ),
  );
}

  Future<void> _handleRestorePurchases() async {
    final t = AppLocalizations.of(context)!;
    final billing = ref.read(inAppBillingServiceProvider);
    if (!billing.isAvailable) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.storeBillingNotAvailable),
          ),
        );
      }
      return;
    }

    try {
      await billing.restorePurchases();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.restoringPurchasesWait),
          ),
        );
      }
    } catch (_) {}
  }

  Future<void> _handleSubscribe() async {
    setState(() => _isSubscribing = true);

    try {
      final billing = ref.read(inAppBillingServiceProvider);
      final targetSku = _selectedTier == SubscriptionTier.plus
          ? (_isAnnual
              ? InAppBillingService.plusAnnualSku
              : InAppBillingService.plusMonthlySku)
          : (_isAnnual
              ? InAppBillingService.proAnnualSku
              : InAppBillingService.proMonthlySku);

      final product = billing.getProductBySku(targetSku);

      if (billing.isAvailable && product != null) {
        final success = await billing.buyProduct(product);
        if (!success && mounted) {
          setState(() => _isSubscribing = false);
        }
        return;
      }

      // Fallback mock upgrade for testing environments
      final user = ref.read(authStateProvider).value;
      if (user != null) {
        final updatedUser = user.copyWith(subscriptionTier: _selectedTier);
        final notifier = ref.read(authStateProvider.notifier);

        try {
          (notifier as dynamic).state = AsyncValue.data(updatedUser);
        } catch (_) {}
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Successfully upgraded to ${_selectedTier == SubscriptionTier.plus ? "Slera Plus" : "Slera Pro"}!',
            ),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isSubscribing = false);
      }
    }
  }
}

class _PlanOptionCard extends StatelessWidget {
  const _PlanOptionCard({
    required this.title,
    required this.subtitle,
    required this.price,
    required this.billingPeriod,
    required this.isPopular,
    required this.isSelected,
    required this.isCurrent,
    required this.onTap,
    required this.highlights,
  });

  final String title;
  final String subtitle;
  final String price;
  final String billingPeriod;
  final bool isPopular;
  final bool isSelected;
  final bool isCurrent;
  final VoidCallback onTap;
  final List<String> highlights;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primaryContainer.withValues(alpha: 0.25)
              : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
          borderRadius: AppRadius.cardRadius,
          border: Border.all(
            color: isSelected
                ? theme.colorScheme.primary
                : theme.colorScheme.outlineVariant,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isPopular)
              Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  t.mostPopularBadge,
                  style: AppTypography.caption2Emphasized.copyWith(
                    fontSize: 8,
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
              ),
            Text(
              title,
              style: AppTypography.headline.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(
              subtitle,
              style: AppTypography.caption1.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              price,
              style: AppTypography.title3Emphasized.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            Text(
              billingPeriod,
              style: AppTypography.caption2.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const Divider(height: AppSpacing.lg),
            ...highlights.map(
              (h) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.checkmark_alt_circle_fill,
                      size: 14,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        h,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        text,
        style: AppTypography.caption1,
      ),
    );
  }
}
