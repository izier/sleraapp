import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_snapshot_provider.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../providers/reward_summary_provider.dart';

class AiCreditMeterCard extends ConsumerWidget {
  const AiCreditMeterCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final snapshotAsync = ref.watch(aiCreditSnapshotProvider);

    return _InsightCard(
      icon: CupertinoIcons.sparkles,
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
          icon: CupertinoIcons.exclamationmark_triangle,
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
      icon: CupertinoIcons.gift,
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
        error: (_, _) => _InlineIssue(
          icon: CupertinoIcons.exclamationmark_triangle,
          message: t.rewardLoadError,
        ),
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
            if (snapshot.isEstimated) _StatusPill(label: t.aiCreditEstimated),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ClipRRect(
          borderRadius: AppRadius.pillRadius,
          child: LinearProgressIndicator(
            minHeight: AppSpacing.sm,
            value: monthlyValue,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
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
            _MetricPill(
              icon: CupertinoIcons.calendar,
              label: t.aiCreditMonthlyRemaining(
                snapshot.monthlyRemaining,
                snapshot.monthlyGranted,
              ),
            ),
            _MetricPill(
              icon: CupertinoIcons.sun_max,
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
          child: OutlinedButton.icon(
            onPressed: () {
              SleraToast.info(
                context,
                t.billingProviderNotConfigured,
                actionLabel: t.tapToView,
                openRoute: RouteNames.billingPlansSettings,
              );
            },
            icon: const Icon(CupertinoIcons.creditcard),
            label: Text(t.aiCreditUpgradeCta),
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
                  Icon(
                    CupertinoIcons.checkmark_seal_fill,
                    size: 16,
                    color: theme.colorScheme.primary,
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

    return Text(
      label,
      style: AppTypography.caption2.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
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
            _MetricPill(
              icon: CupertinoIcons.hourglass,
              label: t.rewardPendingPoints(summary.pendingPoints),
            ),
            _MetricPill(
              icon: CupertinoIcons.checkmark_seal,
              label: t.rewardAcceptedPoints(summary.acceptedPoints),
            ),
            _MetricPill(
              icon: CupertinoIcons.xmark_circle,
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
            summary.monthlyAcceptedPoints,
            summary.monthlyRewardCap,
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

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;

    return Material(
      color: appTheme.cardColor,
      borderRadius: AppRadius.cardRadius,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(title, style: AppTypography.headline)),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle,
              style: AppTypography.footnote.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            child,
          ],
        ),
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: AppRadius.pillRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.base,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: theme.colorScheme.primary),
            const SizedBox(width: AppSpacing.xs),
            Text(label, style: AppTypography.caption1Emphasized),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: AppRadius.pillRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Text(
          label,
          style: AppTypography.caption2Emphasized.copyWith(
            color: theme.colorScheme.onSecondaryContainer,
          ),
        ),
      ),
    );
  }
}

class _InlineIssue extends StatelessWidget {
  const _InlineIssue({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.error),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            message,
            style: AppTypography.footnote.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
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
