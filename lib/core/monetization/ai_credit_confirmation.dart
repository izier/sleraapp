import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router/route_names.dart';
import '../../app/theme/app_theme_extension.dart';
import '../../app/theme/tokens/app_icons.dart';
import '../../app/theme/tokens/app_radius.dart';
import '../../app/theme/tokens/app_spacing.dart';
import '../../app/theme/tokens/app_typography.dart';
import '../../l10n/app_localizations.dart';
import '../../services/ads/ad_service.dart';
import '../../services/feature_flags/feature_flag_service.dart';
import '../../shared/widgets/badges/slera_badge.dart';
import '../../shared/widgets/buttons/slera_button.dart';
import '../../shared/widgets/feedback/slera_toast.dart';
import '../../shared/widgets/layout/slera_card.dart';
import '../../shared/widgets/modals/app_bottom_sheet.dart';
import '../feature_flags/app_features.dart';

Future<bool> confirmAiCreditSpend(
  BuildContext context, {
  required AppLocalizations t,
  required String action,
  required int cost,
  String? detail,
}) async {
  final confirmed = await AppBottomSheet.show<bool>(
    context: context,
    title: t.aiCreditConfirmTitle,
    child: _AiCreditConfirmationSheet(
      t: t,
      action: action,
      cost: cost,
      detail: detail,
    ),
  );

  return confirmed == true;
}

class _AiCreditConfirmationSheet extends ConsumerWidget {
  const _AiCreditConfirmationSheet({
    required this.t,
    required this.action,
    required this.cost,
    this.detail,
  });

  final AppLocalizations t;
  final String action;
  final int cost;
  final String? detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appTheme = AppThemeExtension.of(context);
    final cleanDetail = detail?.trim();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SleraCard.elevated(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _IconBubble(icon: AppIcons.aiSparkles),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.aiCreditConfirmTrustTitle,
                          style: AppTypography.headline.copyWith(
                            color: appTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          t.aiCreditConfirmSummary(action, cost),
                          style: AppTypography.footnote.copyWith(
                            color: appTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  SleraBadge(
                    icon: AppIcons.creditCard,
                    label: t.aiCreditConfirmCostLabel(cost),
                    tone: SleraBadgeTone.primary,
                  ),
                  SleraBadge(
                    icon: AppIcons.trayInbox,
                    label: t.aiCreditConfirmCacheNote,
                    tone: SleraBadgeTone.neutral,
                  ),
                  SleraBadge(
                    icon: AppIcons.undo,
                    label: t.aiCreditConfirmRefundNote,
                    tone: SleraBadgeTone.neutral,
                  ),
                ],
              ),
            ],
          ),
        ),
        if (cleanDetail != null && cleanDetail.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          SleraCard.filled(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: Text(
              cleanDetail,
              style: AppTypography.footnote.copyWith(
                color: appTheme.textSecondary,
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        SleraButton.filled(
          width: double.infinity,
          onPressed: () => Navigator.of(context).pop(true),
          icon: const AppIcon(AppIcons.aiSparkles),
          label: t.aiCreditConfirmUse(cost),
        ),
        if (ref.watch(isFeatureEnabledProvider(AppFeature.ads))) ...[
          const SizedBox(height: AppSpacing.xs),
          SleraButton.outlined(
            width: double.infinity,
            onPressed: () {
              ref.read(adServiceProvider).showRewardedAd(
                onUserRewarded: (amount) {
                  SleraToast.success(
                    context,
                    t.earnedBonusCredits(amount),
                    actionLabel: t.tapToView,
                    openRoute: RouteNames.aiCreditsSettings,
                  );
                },
                onAdDismissedOrFailed: () {},
              );
            },
            icon: const AppIcon(AppIcons.play),
            label: t.watchAdForBonusCredits,
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        SleraButton.ghost(
          width: double.infinity,
          onPressed: () => Navigator.of(context).pop(false),
          label: t.cancel,
        ),
      ],
    );
  }
}

class _IconBubble extends StatelessWidget {
  const _IconBubble({required this.icon});

  final AppIconPair icon;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: ext.aiBg,
        borderRadius: AppRadius.mediaRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: AppIcon(
          icon,
          selected: true,
          size: AppIconSize.control,
          color: ext.aiText,
        ),
      ),
    );
  }
}
