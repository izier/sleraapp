import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_animations.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../services/billing/in_app_billing_service.dart';
import '../../../../services/monetization/regional_pricing_service.dart';
import '../../../../l10n/app_localizations.dart';
import '../badges/slera_badge.dart';
import '../buttons/slera_button.dart';
import '../feedback/slera_toast.dart';
import '../layout/slera_card.dart';
import '../tabs/slera_tabs.dart';
import 'app_bottom_sheet.dart';

class AppPaywallSheet extends ConsumerStatefulWidget {
  const AppPaywallSheet({super.key, this.reason, this.initialTier});

  final String? reason;
  final SubscriptionTier? initialTier;

  static Future<bool?> show(
    BuildContext context, {
    String? reason,
    SubscriptionTier? initialTier,
  }) {
    final t = AppLocalizations.of(context)!;
    return AppBottomSheet.show<bool>(
      context: context,
      title: t.sleraPremiumTitle,
      child: AppPaywallSheet(reason: reason, initialTier: initialTier),
    );
  }

  @override
  ConsumerState<AppPaywallSheet> createState() => _AppPaywallSheetState();
}

class _AppPaywallSheetState extends ConsumerState<AppPaywallSheet> {
  bool _isAnnual = true;
  late SubscriptionTier _selectedTier =
      widget.initialTier == SubscriptionTier.pro
      ? SubscriptionTier.pro
      : SubscriptionTier.plus;
  bool _isSubscribing = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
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
          if (pricingConfig.pppDiscountPercentage > 0) ...[
            SleraCard.tonal(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  AppIcon(
                    AppIcons.globe,
                    size: AppIconSize.control,
                    color: ext.primaryText,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      t.regionalPriceAdjustment(
                        pricingConfig.regionName,
                        pricingConfig.pppDiscountPercentage,
                      ),
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: ext.primaryText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // Billing Cycle Toggle (Monthly vs Annual)
          SleraTabBar<bool>(
            selectedValue: _isAnnual,
            onChanged: (val) => setState(() => _isAnnual = val),
            items: [
              SleraTabItem(value: false, label: t.monthlyBilling),
              SleraTabItem(
                value: true,
                label: t.annualBilling,
                badge: t.savePercent('33'),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),

          // Plan Selection Cards
          Row(
            children: [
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
                  onTap: () =>
                      setState(() => _selectedTier = SubscriptionTier.plus),
                  highlights: [
                    t.planHighlightPlusCredits,
                    t.planHighlightPlusAccounts,
                    t.planHighlightAdFree,
                    t.planHighlightRecipeAdapt,
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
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
                  onTap: () =>
                      setState(() => _selectedTier = SubscriptionTier.pro),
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
          SleraCard.filled(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.everythingIncludedInTier(
                    _selectedTier == SubscriptionTier.plus ? 'Plus' : 'Pro',
                  ),
                  style: AppTypography.footnoteEmphasized.copyWith(
                    color: ext.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _FeatureRow(text: t.paywallFeatureAiCredits),
                _FeatureRow(text: t.paywallFeatureAdFree),
                _FeatureRow(text: t.paywallFeatureHousehold),
                _FeatureRow(text: t.planHighlightRecipeAdapt),
                _FeatureRow(text: t.paywallFeatureVoicePantry),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.xl),

          // Primary Action CTA
          SleraButton.filled(
            label: currentTier == _selectedTier
                ? 'Currently Subscribed'
                : 'Start 7-Day Free Trial',
            size: SleraButtonSize.large,
            width: double.infinity,
            isLoading: _isSubscribing,
            onPressed: _isSubscribing ? null : _handleSubscribe,
          ),

          const SizedBox(height: AppSpacing.xs),
          Text(
            t.riskFreeCancelAnytime,
            textAlign: TextAlign.center,
            style: AppTypography.caption2.copyWith(color: ext.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Center(
            child: SleraButton.ghost(
              label: t.restorePurchasesAction,
              size: SleraButtonSize.small,
              foregroundColor: ext.primaryText,
              onPressed: _handleRestorePurchases,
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
        SleraToast.warning(context, t.storeBillingNotAvailable);
      }
      return;
    }

    try {
      await billing.restorePurchases();
      if (mounted) {
        SleraToast.info(context, t.restoringPurchasesWait);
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

      if (kDebugMode) {
        // Local debug-only mock upgrade when store billing is unavailable.
        final user = ref.read(authStateProvider).value;
        if (user != null) {
          final updatedUser = user.copyWith(subscriptionTier: _selectedTier);
          final notifier = ref.read(authStateProvider.notifier);
          try {
            (notifier as dynamic).state = AsyncValue.data(updatedUser);
          } catch (_) {}
        }

        if (mounted) {
          final t = AppLocalizations.of(context)!;
          final tierName = _selectedTier == SubscriptionTier.plus
              ? 'Slera Plus'
              : 'Slera Pro';
          SleraToast.success(context, t.subscriptionUpgradeSuccess(tierName));
          Navigator.of(context).pop(true);
        }
        return;
      }

      if (mounted) {
        final t = AppLocalizations.of(context)!;
        setState(() => _isSubscribing = false);
        SleraToast.error(context, t.billingUnavailableError);
      }
    } catch (_) {
      if (mounted) {
        final t = AppLocalizations.of(context)!;
        setState(() => _isSubscribing = false);
        SleraToast.error(context, t.subscriptionVerifyFailed);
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
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppAnimations.base,
        curve: AppAnimations.standard,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: ShapeDecoration(
          color: isSelected ? ext.tonalBg : ext.surfaceAltColor,
          shape: SleraShapes.card(
            side: BorderSide(
              color: isSelected ? AppColors.primary : ext.borderHairline,
              width: isSelected ? 1.5 : 0.6,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isPopular)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: SleraBadge(
                  label: t.mostPopularBadge,
                  tone: SleraBadgeTone.primary,
                  solid: true,
                  compact: true,
                ),
              ),
            Text(
              title,
              style: AppTypography.headline.copyWith(color: ext.textPrimary),
            ),
            Text(
              subtitle,
              style: AppTypography.caption1.copyWith(color: ext.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              price,
              style: AppTypography.title3Emphasized.copyWith(
                color: ext.primaryText,
              ),
            ),
            Text(
              billingPeriod,
              style: AppTypography.caption2.copyWith(color: ext.textSecondary),
            ),
            Divider(height: AppSpacing.lg, color: ext.dividerColor),
            ...highlights.map(
              (h) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(
                  children: [
                    AppIcon(
                      AppIcons.checkCircle,
                      selected: true,
                      size: AppIconSize.inline,
                      color: ext.primaryText,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        h,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption1.copyWith(
                          color: ext.textPrimary,
                        ),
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
    final ext = AppThemeExtension.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(
        text,
        style: AppTypography.caption1.copyWith(color: ext.textSecondary),
      ),
    );
  }
}
