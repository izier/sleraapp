import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_snapshot_provider.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../providers/reward_summary_provider.dart';

class AiCreditMeterCard extends ConsumerWidget {
  const AiCreditMeterCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final snapshotAsync = ref.watch(aiCreditSnapshotProvider);

    return _InsightCard(
      icon: AppIcons.aiSparkles,
      title: t.aiCreditMeterTitle,
      subtitle: t.aiCreditMeterSubtitle,
      child: snapshotAsync.when(
        data: (snapshot) => _AiCreditMeter(snapshot: snapshot),
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: AppleLoadingIndicator(),
          ),
        ),
        error: (_, _) => _InlineIssue(
          icon: AppIcons.warning,
          message: t.aiCreditUsageUnavailable,
        ),
      ),
    );
  }
}

class RewardSummaryCard extends ConsumerWidget {
  const RewardSummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final rewardsAsync = ref.watch(rewardSummaryProvider);

    return _InsightCard(
      icon: AppIcons.gift,
      title: t.rewardsTitle,
      subtitle: t.rewardsSubtitle,
      child: rewardsAsync.when(
        data: (summary) => _RewardSummary(summary: summary),
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: AppleLoadingIndicator(),
          ),
        ),
        error: (_, _) =>
            _InlineIssue(icon: AppIcons.warning, message: t.rewardLoadError),
      ),
    );
  }
}

class _AiCreditMeter extends StatelessWidget {
  const _AiCreditMeter({required this.snapshot});

  final AiCreditSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final resetDate = DateFormat.yMMMd(
      locale,
    ).add_Hm().format(snapshot.monthlyResetAt.toLocal());
    final monthlyValue = snapshot.monthlyGranted <= 0
        ? 0.0
        : (snapshot.monthlyUsed / snapshot.monthlyGranted)
              .clamp(0.0, 1.0)
              .toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                t.subscriptionTierLabel(_tierLabel(t, snapshot.tier)),
                style: AppTypography.footnoteEmphasized.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            if (snapshot.isEstimated)
              SleraBadge(
                label: t.aiCreditEstimated,
                tone: SleraBadgeTone.neutral,
                compact: true,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ClipRRect(
          borderRadius: AppRadius.pillRadius,
          child: LinearProgressIndicator(
            minHeight: AppSpacing.sm,
            value: monthlyValue,
            backgroundColor: theme.colorScheme.outlineVariant.withValues(
              alpha: 0.45,
            ),
            valueColor: AlwaysStoppedAnimation<Color>(
              theme.colorScheme.primary,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.base),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            SleraBadge(
              icon: AppIcons.calendar,
              label: t.aiCreditMonthlyRemaining(
                snapshot.monthlyRemaining,
                snapshot.monthlyGranted,
              ),
            ),
            SleraBadge(
              icon: AppIcons.sun,
              label: t.aiCreditDailyRemaining(
                snapshot.dailyRemaining,
                snapshot.dailyGuardrail,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.base),
        Text(
          t.aiCreditResetDate(resetDate),
          style: AppTypography.footnote.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          t.aiCreditResetUtcNote,
          style: AppTypography.caption1.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          snapshot.isPooled ? t.aiCreditPooled : t.aiCreditSolo,
          style: AppTypography.footnote.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const Divider(height: AppSpacing.lg),
        Text(t.aiCreditCostsTitle, style: AppTypography.footnoteEmphasized),
        const SizedBox(height: AppSpacing.xs),
        Text(
          t.aiCreditCostSummary(
            AiCreditPolicy.costFor(AiCreditAction.recipeTextImport),
            AiCreditPolicy.costFor(AiCreditAction.recipeVideoImport),
          ),
          style: AppTypography.footnote.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.base),
        Text(t.planOptionsTitle, style: AppTypography.footnoteEmphasized),
        const SizedBox(height: AppSpacing.xs),
        ...SubscriptionTier.values.map(
          (tier) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: _PlanOptionRow(tier: tier, isCurrent: tier == snapshot.tier),
          ),
        ),
        const SizedBox(height: AppSpacing.base),
        Align(
          alignment: Alignment.centerLeft,
          child: SleraButton.outlined(
            label: t.aiCreditUpgradeCta,
            icon: const AppIcon(AppIcons.creditCard, size: AppIconSize.control),
            onPressed: () {
              SleraToast.info(
                context,
                t.billingProviderNotConfigured,
                actionLabel: t.tapToView,
                openRoute: RouteNames.billingPlansSettings,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PlanOptionRow extends StatelessWidget {
  const _PlanOptionRow({required this.tier, required this.isCurrent});

  final SubscriptionTier tier;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final entitlement = AiCreditPolicy.entitlementFor(tier);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isCurrent
            ? theme.colorScheme.primaryContainer.withValues(alpha: 0.22)
            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: isCurrent
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _tierLabel(t, tier),
                    style: AppTypography.footnoteEmphasized.copyWith(
                      color: isCurrent
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                if (isCurrent)
                  AppIcon(
                    AppIcons.verifiedSeal,
                    size: AppIconSize.inline,
                    color: theme.colorScheme.primary,
                    selected: true,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                _TinyPlanFact(
                  label: t.planOptionCredits(entitlement.monthlyCredits),
                ),
                _TinyPlanFact(
                  label: t.planOptionDaily(entitlement.dailyGuardrail),
                ),
                _TinyPlanFact(
                  label: t.planOptionAccounts(entitlement.maxAccounts),
                ),
                _TinyPlanFact(
                  label: t.planOptionKitchens(entitlement.maxKitchens),
                ),
                _TinyPlanFact(
                  label: entitlement.isPooled
                      ? t.planOptionPooled
                      : t.planOptionSolo,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TinyPlanFact extends StatelessWidget {
  const _TinyPlanFact({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 3),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: AppRadius.pillRadius,
      ),
      child: Text(
        label,
        style: AppTypography.caption2.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _RewardSummary extends StatelessWidget {
  const _RewardSummary({required this.summary});

  final RewardSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            SleraBadge(
              icon: AppIcons.hourglass,
              label: t.rewardPendingPoints(summary.pendingPoints),
            ),
            SleraBadge(
              icon: AppIcons.verifiedSeal,
              tone: SleraBadgeTone.success,
              label: t.rewardAcceptedPoints(summary.acceptedPoints),
            ),
            SleraBadge(
              icon: AppIcons.close,
              tone: SleraBadgeTone.neutral,
              label: t.rewardRejectedSubmissions(summary.rejectedSubmissions),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.base),
        Text(
          t.rewardTrustLevel(_trustLabel(t, summary.trustLevel)),
          style: AppTypography.footnoteEmphasized.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        if (!summary.hasEvents) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            t.rewardNoEventsYet,
            style: AppTypography.footnote.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const Divider(height: AppSpacing.lg),
        Text(t.rewardRedemptionTitle, style: AppTypography.footnoteEmphasized),
        const SizedBox(height: AppSpacing.xs),
        Text(
          t.rewardRedemptionBody,
          style: AppTypography.footnote.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          t.rewardMonthlyCap(
            summary.monthlyRewardCap,
            summary.monthlyAcceptedPoints,
          ),
          style: AppTypography.caption1.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final AppIconPair icon;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = AppThemeExtension.of(context);

    return SleraCard.elevated(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcon(
                icon,
                color: theme.colorScheme.primary,
                size: AppIconSize.nav,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(title, style: AppTypography.headline)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: AppTypography.footnote.copyWith(color: ext.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

class _InlineIssue extends StatelessWidget {
  const _InlineIssue({required this.icon, required this.message});

  final AppIconPair icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppIcon(icon, size: AppIconSize.control, color: ext.errorText),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            message,
            style: AppTypography.footnote.copyWith(color: ext.textSecondary),
          ),
        ),
      ],
    );
  }
}

String _tierLabel(AppLocalizations t, SubscriptionTier tier) {
  return switch (tier) {
    SubscriptionTier.free => t.subscriptionFree,
    SubscriptionTier.plus => t.subscriptionPlus,
    SubscriptionTier.pro => t.subscriptionPro,
  };
}

String _trustLabel(AppLocalizations t, RewardTrustLevel level) {
  return switch (level) {
    RewardTrustLevel.newContributor => t.rewardTrustNew,
    RewardTrustLevel.growing => t.rewardTrustGrowing,
    RewardTrustLevel.trusted => t.rewardTrustTrusted,
  };
}
