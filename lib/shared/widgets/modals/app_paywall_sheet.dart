import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../../../core/legal/legal_documents.dart';
import '../../../core/monetization/ai_credit_policy.dart';
import '../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/analytics/kitchen_metrics_tracker.dart';
import '../../../services/billing/in_app_billing_service.dart';
import '../../../services/monetization/regional_pricing_service.dart';
import '../ads/earn_ai_credits_ad_button.dart';
import '../badges/slera_badge.dart';
import '../buttons/slera_button.dart';
import '../feedback/slera_toast.dart';
import '../layout/slera_card.dart';
import '../loading/loading_widgets.dart';
import '../tabs/slera_tabs.dart';
import '../text/markdown_content_view.dart';
import 'app_bottom_sheet.dart';

class AppPaywallSheet extends ConsumerStatefulWidget {
  const AppPaywallSheet({
    super.key,
    this.reason,
    this.initialTier,
    this.focusCreditPacks = false,
  });

  final String? reason;
  final SubscriptionTier? initialTier;
  final bool focusCreditPacks;

  static Future<bool?> show(
    BuildContext context, {
    String? reason,
    SubscriptionTier? initialTier,
    bool focusCreditPacks = false,
  }) {
    final t = AppLocalizations.of(context)!;
    return AppBottomSheet.show<bool>(
      context: context,
      title: t.sleraPremiumTitle,
      scrollable: false,
      child: AppPaywallSheet(
        reason: reason,
        initialTier: initialTier,
        focusCreditPacks: focusCreditPacks,
      ),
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
  bool _isRestoring = false;
  String? _buyingPackId;
  StreamSubscription<BillingPurchaseUpdate>? _purchaseSub;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _creditPacksKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    try {
      final billing = ref.read(inAppBillingServiceProvider);
      _purchaseSub = billing.purchaseStatusStream.listen(_handlePurchaseUpdate);
      if (billing.products.isEmpty && !billing.isQuerying) {
        unawaited(billing.loadProducts());
      }
    } catch (_) {
      // Billing stream may be unavailable in isolated widget tests.
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        final user = ref.read(authStateProvider).value;
        ref
            .read(kitchenMetricsTrackerProvider)
            .trackPaywallViewed(
              source: 'paywall_sheet',
              currentTier: user?.subscriptionTier.name ?? 'free',
              region: Localizations.maybeLocaleOf(context)?.countryCode,
            );
      } catch (_) {}
    });

    if (widget.focusCreditPacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _creditPacksKey.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            duration: AppAnimations.medium,
            curve: AppAnimations.standard,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _purchaseSub?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _handlePurchaseUpdate(BillingPurchaseUpdate update) {
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;
    switch (update.outcome) {
      case BillingPurchaseOutcome.purchased:
        setState(() {
          _isSubscribing = false;
          _isRestoring = false;
          _buyingPackId = null;
        });
        try {
          ref
              .read(kitchenMetricsTrackerProvider)
              .trackPurchaseCompleted(
                productId: update.productId ?? 'unknown',
                isSubscription: update.creditsGranted <= 0,
                creditsGranted: update.creditsGranted,
              );
        } catch (_) {}
        if (update.creditsGranted > 0) {
          SleraToast.success(
            context,
            t.paywallCreditPackPurchased(update.creditsGranted),
          );
        } else {
          final tier = update.tier ?? _selectedTier;
          final tierName =
              tier == SubscriptionTier.pro ? t.sleraProTitle : t.sleraPlusTitle;
          SleraToast.success(context, t.subscriptionUpgradeSuccess(tierName));
        }
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop(true);
        }
      case BillingPurchaseOutcome.restored:
        setState(() {
          _isSubscribing = false;
          _isRestoring = false;
          _buyingPackId = null;
        });
        final restoredTier = update.tier;
        if (restoredTier != null && restoredTier != SubscriptionTier.free) {
          final tierName = restoredTier == SubscriptionTier.pro
              ? t.sleraProTitle
              : t.sleraPlusTitle;
          SleraToast.success(context, t.subscriptionUpgradeSuccess(tierName));
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop(true);
          }
        } else {
          SleraToast.info(context, t.restoringPurchasesWait);
        }
      case BillingPurchaseOutcome.canceled:
        setState(() {
          _isSubscribing = false;
          _isRestoring = false;
          _buyingPackId = null;
        });
      case BillingPurchaseOutcome.error:
        setState(() {
          _isSubscribing = false;
          _isRestoring = false;
          _buyingPackId = null;
        });
        SleraToast.error(context, t.subscriptionVerifyFailed);
      case BillingPurchaseOutcome.pending:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final user = ref.watch(authStateProvider).value;
    final currentTier =
        user?.effectiveSubscriptionTier() ?? SubscriptionTier.free;

    final billing = ref.read(inAppBillingServiceProvider);
    final offerings =
        ref.watch(billingOfferingsProvider).asData?.value ??
        billing.offeringsState;

    final regionalPricing = ref.read(regionalPricingServiceProvider);
    final previewConfig = regionalPricing.getPricingForContext(
      context,
      userRegion: user?.location,
    );

    final plusMonthly = offerings.productForTier(
      SubscriptionTier.plus,
      isAnnual: false,
    );
    final plusAnnual = offerings.productForTier(
      SubscriptionTier.plus,
      isAnnual: true,
    );
    final proMonthly = offerings.productForTier(
      SubscriptionTier.pro,
      isAnnual: false,
    );
    final proAnnual = offerings.productForTier(
      SubscriptionTier.pro,
      isAnnual: true,
    );

    final selectedStoreProduct = offerings.productForTier(
      _selectedTier,
      isAnnual: _isAnnual,
    );
    final plusStoreProduct = _isAnnual ? plusAnnual : plusMonthly;
    final proStoreProduct = _isAnnual ? proAnnual : proMonthly;

    final showPreviewPricing =
        (kDebugMode || kIsWeb) &&
        !offerings.isLoading &&
        plusStoreProduct == null &&
        proStoreProduct == null;

    final annualDiscountPercent = _computeAnnualSavePercent(
      _selectedTier == SubscriptionTier.pro ? proMonthly : plusMonthly,
      _selectedTier == SubscriptionTier.pro ? proAnnual : plusAnnual,
    );

    final plusPrice = _formatDisplayPrice(
      t,
      plusStoreProduct,
      isAnnual: _isAnnual,
      debugFallback: showPreviewPricing ? previewConfig.plusPlan : null,
    );
    final proPrice = _formatDisplayPrice(
      t,
      proStoreProduct,
      isAnnual: _isAnnual,
      debugFallback: showPreviewPricing ? previewConfig.proPlan : null,
    );

    final plusPeriod = _formatBillingPeriod(
      t,
      plusStoreProduct,
      isAnnual: _isAnnual,
      debugFallback: showPreviewPricing ? previewConfig.plusPlan : null,
    );
    final proPeriod = _formatBillingPeriod(
      t,
      proStoreProduct,
      isAnnual: _isAnnual,
      debugFallback: showPreviewPricing ? previewConfig.proPlan : null,
    );

    final isTrialing = user?.isReverseTrial == true;
    final trialDaysLeft = user?.trialDaysRemaining();
    final isAlreadyCurrent = currentTier == _selectedTier && !isTrialing;
    final ctaLabel = isAlreadyCurrent
        ? t.paywallCurrentlySubscribed
        : (isTrialing && _selectedTier == SubscriptionTier.plus
              ? t.paywallKeepPlusCta
              : (selectedStoreProduct?.hasFreeTrial == true
                    ? t.paywallStartFreeTrial(
                        selectedStoreProduct!.freeTrialLabel ?? '7-Day',
                      )
                    : t.paywallSubscribeNow));

    final canPurchaseSubscription =
        !isAlreadyCurrent && (selectedStoreProduct != null || kDebugMode);

    final packProducts = offerings.creditPackProducts;

    final plusCard = _PlanOptionCard(
      title: t.sleraPlusTitle,
      subtitle: t.sleraPlusSubtitle,
      price: plusPrice,
      billingPeriod: plusPeriod,
      isPopular: true,
      isSelected: _selectedTier == SubscriptionTier.plus,
      isCurrent: currentTier == SubscriptionTier.plus && !isTrialing,
      onTap: () => setState(() => _selectedTier = SubscriptionTier.plus),
      highlights: [
        t.planHighlightPlusCredits,
        t.planHighlightPlusFairUse,
        t.planHighlightPlusAccounts,
        t.planHighlightAdFree,
        t.planHighlightRecipeAdapt,
      ],
    );
    final proCard = _PlanOptionCard(
      title: t.sleraProTitle,
      subtitle: t.sleraProSubtitle,
      price: proPrice,
      billingPeriod: proPeriod,
      isPopular: false,
      isSelected: _selectedTier == SubscriptionTier.pro,
      isCurrent: currentTier == SubscriptionTier.pro,
      onTap: () => setState(() => _selectedTier = SubscriptionTier.pro),
      highlights: [
        t.planHighlightProCredits,
        t.planHighlightProFairUse,
        t.planHighlightProAccounts,
        t.planHighlightAdFree,
        t.planHighlightPrioritySupport,
      ],
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
          if (isTrialing) ...[
            SleraCard.tonal(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AppIcon(
                        AppIcons.aiSparkles,
                        selected: true,
                        size: AppIconSize.control,
                        color: ext.primaryText,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          t.paywallTrialBannerTitle,
                          style: AppTypography.footnoteEmphasized.copyWith(
                            color: ext.primaryText,
                          ),
                        ),
                      ),
                      SleraBadge(
                        label: t.subscriptionStatusTrialing,
                        tone: SleraBadgeTone.ai,
                        compact: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    t.paywallTrialBannerSubtitle(trialDaysLeft ?? 0),
                    style: AppTypography.caption1.copyWith(
                      color: ext.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (widget.reason != null && widget.reason!.trim().isNotEmpty) ...[
            SleraCard.tonal(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  AppIcon(
                    AppIcons.aiSparkles,
                    selected: true,
                    size: AppIconSize.control,
                    color: ext.primaryText,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      widget.reason!.trim(),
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

          if (offerings.isLoading) ...[
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: AppleLoadingIndicator.small(),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ] else if (showPreviewPricing) ...[
            SleraCard.filled(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Text(
                kIsWeb
                    ? (Localizations.localeOf(context).languageCode.startsWith('id')
                        ? 'Harga pratinjau untuk ${previewConfig.regionName}. Langganan aktif melalui aplikasi Slera Android atau iOS.'
                        : 'Preview prices shown for ${previewConfig.regionName}. Subscribe inside the Slera Android or iOS app to activate.')
                    : t.paywallDebugPreviewPricesNotice,
                style: AppTypography.caption2.copyWith(
                  color: ext.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ] else if (!offerings.isAvailable &&
              plusStoreProduct == null &&
              proStoreProduct == null) ...[
            SleraCard.outlined(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    t.paywallStorePricingUnavailable,
                    style: AppTypography.caption1.copyWith(
                      color: ext.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SleraButton.ghost(
                      size: SleraButtonSize.small,
                      label: t.retry,
                      onPressed: () => billing.loadProducts(),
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
                badge: annualDiscountPercent != null
                    ? t.savePercent('$annualDiscountPercent')
                    : null,
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),

          // Plan Selection Cards (stack vertically on narrow screens to prevent bullet truncation)
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 460) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    plusCard,
                    const SizedBox(height: AppSpacing.sm),
                    proCard,
                  ],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: plusCard),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: proCard),
                  ],
                ),
              );
            },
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
                _FeatureRow(text: t.paywallFeatureOfflineCache),
              ],
            ),
          ),

          if (packProducts.isNotEmpty || kDebugMode) ...[
            const SizedBox(height: AppSpacing.xl),
            Divider(key: _creditPacksKey, height: 1, color: ext.dividerColor),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: Text(
                    t.paywallCreditPacksTitle,
                    style: AppTypography.headline.copyWith(color: ext.textPrimary),
                  ),
                ),
                if (previewConfig.emphasizeOneTimePacks)
                  SleraBadge(
                    label: t.paywallPopularPayAsYouGoBadge,
                    tone: SleraBadgeTone.ai,
                    compact: true,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              t.paywallCreditPacksSubtitle,
              style: AppTypography.caption1.copyWith(color: ext.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            if (packProducts.isNotEmpty)
              Row(
                children: [
                  for (var i = 0; i < packProducts.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _CreditPackCard(
                        credits: packProducts[i].creditGrant,
                        priceLabel: packProducts[i].priceString,
                        isBuying: _buyingPackId == packProducts[i].id,
                        onTap: (_isSubscribing || _buyingPackId != null)
                            ? null
                            : () => _handleBuyCreditPack(packProducts[i]),
                      ),
                    ),
                  ],
                ],
              )
            else if (kDebugMode)
              Row(
                children: [
                  for (var i = 0; i < AiCreditPolicy.creditPacks.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _CreditPackCard(
                        credits: AiCreditPolicy.creditPacks[i].credits,
                        priceLabel: previewConfig.regionCode == 'ID'
                            ? (AiCreditPolicy.creditPacks[i].credits == 25
                                  ? 'Rp 15.000'
                                  : 'Rp 39.000')
                            : (AiCreditPolicy.creditPacks[i].credits == 25
                                  ? '\$1.99'
                                  : '\$4.99'),
                        isBuying:
                            _buyingPackId == AiCreditPolicy.creditPacks[i].id,
                        onTap: (_isSubscribing || _buyingPackId != null)
                            ? null
                            : () => _handleBuyDebugPack(
                                AiCreditPolicy.creditPacks[i],
                              ),
                      ),
                    ),
                  ],
                ],
              ),
          ],

          if (currentTier == SubscriptionTier.free &&
              previewConfig.showRewardedAdsOnPaywall) ...[
            const SizedBox(height: AppSpacing.md),
            const EarnAiCreditsAdButton(fullWidth: true),
          ],

          const SizedBox(height: AppSpacing.md),
          Center(
            child: SleraButton.ghost(
              label: t.restorePurchasesAction,
              size: SleraButtonSize.small,
              foregroundColor: ext.primaryText,
              onPressed: _isRestoring || _isSubscribing
                  ? null
                  : _handleRestorePurchases,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            t.paywallAutoRenewDisclosure,
            textAlign: TextAlign.center,
            style: AppTypography.caption2.copyWith(color: ext.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SleraButton.ghost(
                label: LegalDocuments.getTermsOfServiceTitle(
                  Localizations.localeOf(context),
                ),
                size: SleraButtonSize.small,
                foregroundColor: ext.primaryText,
                onPressed: () => _openLegalSheet(context, isTerms: true),
              ),
              Text(
                '•',
                style: AppTypography.caption2.copyWith(
                  color: ext.textSecondary,
                ),
              ),
              SleraButton.ghost(
                label: LegalDocuments.getPrivacyPolicyTitle(
                  Localizations.localeOf(context),
                ),
                size: SleraButtonSize.small,
                foregroundColor: ext.primaryText,
                onPressed: () => _openLegalSheet(context, isTerms: false),
              ),
            ],
          ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Divider(height: 1, color: ext.dividerColor),
        const SizedBox(height: AppSpacing.sm),
        // Sticky Primary Action CTA
        SleraButton.filled(
          label: ctaLabel,
          size: SleraButtonSize.large,
          width: double.infinity,
          isLoading: _isSubscribing,
          onPressed: (_isSubscribing || !canPurchaseSubscription)
              ? null
              : () => _handleSubscribe(selectedStoreProduct),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          t.riskFreeCancelAnytime,
          textAlign: TextAlign.center,
          style: AppTypography.caption2.copyWith(color: ext.textSecondary),
        ),
      ],
    );
  }

  int? _computeAnnualSavePercent(
    StoreOfferProduct? monthly,
    StoreOfferProduct? annual,
  ) {
    if (monthly == null || annual == null) return null;
    if (monthly.priceAmount <= 0 || annual.priceAmount <= 0) return null;
    final yearlyAtMonthly = monthly.priceAmount * 12.0;
    final pct = ((1.0 - (annual.priceAmount / yearlyAtMonthly)) * 100.0)
        .round();
    return pct > 0 ? pct : null;
  }

  String _formatDisplayPrice(
    AppLocalizations t,
    StoreOfferProduct? product, {
    required bool isAnnual,
    RegionalPricePlan? debugFallback,
  }) {
    if (product != null) {
      if (!isAnnual) {
        return t.paywallPerMonthEquivalent(product.priceString);
      }
      if (product.priceAmount > 0 && product.currencyCode.isNotEmpty) {
        final monthlyEq = product.priceAmount / 12.0;
        final zeroDecimals =
            product.currencyCode == 'IDR' || product.currencyCode == 'JPY';
        final formatted = NumberFormat.simpleCurrency(
          name: product.currencyCode,
          decimalDigits: zeroDecimals ? 0 : 2,
        ).format(monthlyEq);
        return t.paywallPerMonthEquivalent(formatted);
      }
      return product.priceString;
    }

    if (debugFallback != null) {
      return isAnnual
          ? t.paywallPerMonthEquivalent(debugFallback.annualPerMonthFormatted)
          : t.paywallPerMonthEquivalent(debugFallback.monthlyPriceFormatted);
    }

    return '--';
  }

  String _formatBillingPeriod(
    AppLocalizations t,
    StoreOfferProduct? product, {
    required bool isAnnual,
    RegionalPricePlan? debugFallback,
  }) {
    if (product != null) {
      return isAnnual ? t.billedYearly(product.priceString) : t.billedMonthly;
    }
    if (debugFallback != null) {
      return isAnnual
          ? t.billedYearly(debugFallback.annualPriceFormatted)
          : t.billedMonthly;
    }
    return isAnnual ? t.annualBilling : t.monthlyBilling;
  }

  void _openLegalSheet(BuildContext context, {required bool isTerms}) {
    final locale = Localizations.localeOf(context);
    final raw = isTerms
        ? LegalDocuments.getTermsOfService(locale)
        : LegalDocuments.getPrivacyPolicy(locale);
    final stripped = raw.replaceFirst(RegExp(r'^#\s+[^\r\n]+\r?\n+'), '');
    AppBottomSheet.show<void>(
      context: context,
      title: isTerms
          ? LegalDocuments.getTermsOfServiceTitle(locale)
          : LegalDocuments.getPrivacyPolicyTitle(locale),
      child: MarkdownContentView(data: stripped),
    );
  }

  Future<void> _handleRestorePurchases() async {
    if (_isRestoring || _isSubscribing) return;
    final t = AppLocalizations.of(context)!;
    final billing = ref.read(inAppBillingServiceProvider);
    if (!billing.isAvailable) {
      if (mounted) {
        SleraToast.warning(context, t.storeBillingNotAvailable);
      }
      return;
    }

    setState(() => _isRestoring = true);
    try {
      await billing.restorePurchases();
    } catch (_) {
      if (mounted) {
        SleraToast.error(context, t.subscriptionVerifyFailed);
      }
    } finally {
      if (mounted) setState(() => _isRestoring = false);
    }
  }

  Future<void> _handleSubscribe(StoreOfferProduct? product) async {
    setState(() => _isSubscribing = true);
    try {
      ref
          .read(kitchenMetricsTrackerProvider)
          .trackPaywallCtaTapped(
            source: 'paywall_sheet',
            productId:
                product?.id ??
                (_selectedTier == SubscriptionTier.pro
                    ? 'slera_pro'
                    : 'slera_plus'),
            billingCycle: _isAnnual ? 'annual' : 'monthly',
            isCreditPack: false,
          );
    } catch (_) {}

    try {
      final billing = ref.read(inAppBillingServiceProvider);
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
          final updatedUser = user.copyWith(
            subscriptionTier: _selectedTier,
            subscriptionStatus: SubscriptionStatus.active,
          );
          final notifier = ref.read(authStateProvider.notifier);
          try {
            (notifier as dynamic).state = AsyncValue.data(updatedUser);
          } catch (_) {}
        }

        if (mounted) {
          final t = AppLocalizations.of(context)!;
          final tierName = _selectedTier == SubscriptionTier.plus
              ? t.sleraPlusTitle
              : t.sleraProTitle;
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

  Future<void> _handleBuyCreditPack(StoreOfferProduct pack) async {
    setState(() => _buyingPackId = pack.id);
    try {
      ref
          .read(kitchenMetricsTrackerProvider)
          .trackPaywallCtaTapped(
            source: 'paywall_sheet',
            productId: pack.id,
            billingCycle: 'one_time',
            isCreditPack: true,
          );
    } catch (_) {}
    try {
      final billing = ref.read(inAppBillingServiceProvider);
      final success = await billing.buyProduct(pack);
      if (!success && mounted) {
        setState(() => _buyingPackId = null);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _buyingPackId = null);
        SleraToast.error(
          context,
          AppLocalizations.of(context)!.subscriptionVerifyFailed,
        );
      }
    }
  }

  Future<void> _handleBuyDebugPack(AiCreditPack pack) async {
    if (!kDebugMode) return;
    final t = AppLocalizations.of(context)!;
    SleraToast.success(context, t.paywallCreditPackPurchased(pack.credits));
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop(true);
    }
  }
}

class _CreditPackCard extends StatelessWidget {
  const _CreditPackCard({
    required this.credits,
    required this.priceLabel,
    required this.isBuying,
    this.onTap,
  });

  final int credits;
  final String priceLabel;
  final bool isBuying;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;

    return SleraCard.outlined(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppIcon(
                AppIcons.aiSparkles,
                selected: true,
                size: AppIconSize.inline,
                color: ext.primaryText,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  t.paywallCreditPackTitle(credits),
                  style: AppTypography.footnoteEmphasized.copyWith(
                    color: ext.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            priceLabel,
            style: AppTypography.title3Emphasized.copyWith(
              color: ext.primaryText,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SleraButton.tonal(
            size: SleraButtonSize.small,
            label: t.paywallBuyPackAction,
            isLoading: isBuying,
            onPressed: isBuying ? null : onTap,
          ),
        ],
      ),
    );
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
              )
            else
              const SizedBox(height: 22 + AppSpacing.xs),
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
                        maxLines: 2,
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
    final cleanText = text.replaceFirst(
      RegExp(r'^[\u{2600}-\u{27BF}\u{1F300}-\u{1FAFF}\u{FE0F}\u{200D}]+\s*', unicode: true),
      '',
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: AppIcon(
              AppIcons.checkCircle,
              selected: true,
              size: AppIconSize.inline,
              color: ext.primaryText,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              cleanText,
              style: AppTypography.caption1.copyWith(color: ext.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
