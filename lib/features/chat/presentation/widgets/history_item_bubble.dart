import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_shadows.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/chat_message.dart';

class HistoryItemBubble extends StatelessWidget {
  const HistoryItemBubble({
    super.key,
    required this.message,
    required this.isCurrentUser,
  });

  final ChatMessage message;
  final bool isCurrentUser;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final isCooking = message.historyType == 'cooking';
    final title =
        message.historyTitle ??
        (isCooking ? t.cookingHistory : t.shoppingTripTitle);
    final subtitle = message.historySubtitle;
    final totalCost = message.historyTotalCost;
    final items = message.historyItems;
    final textPrimary = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimary;
    final textSecondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondary;
    final accentColor = isCooking ? AppColors.secondary : AppColors.primary;

    return Container(
      constraints: const BoxConstraints(maxWidth: 280),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceAltDark : AppColors.surfaceLight,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
        ),
        boxShadow: AppShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  alignment: Alignment.center,
                  child: AppIcon.svg(
                    isCooking ? SleraIcons.flameFill : SleraIcons.bagFill,
                    size: AppIconSize.inline,
                    color: accentColor,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    isCooking ? t.chatCookingActivity : t.chatGroceryTrip,
                    style: AppTypography.caption1.copyWith(
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // Title & Subtitle
            Text(
              title,
              style: AppTypography.headline.copyWith(color: textPrimary),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                subtitle,
                style: AppTypography.caption1.copyWith(color: textSecondary),
              ),
            ],
            if (totalCost != null && totalCost > 0) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                t.totalAmount('\$${totalCost.toStringAsFixed(2)}'),
                style: AppTypography.caption1.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.success,
                ),
              ),
            ],

            if (items.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              ...items
                  .take(3)
                  .map(
                    (item) => Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs / 2,
                      ),
                      child: Row(
                        children: [
                          AppIcon.svg(
                            SleraIcons.circleFill,
                            size: 6,
                            color: textSecondary,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              item,
                              style: AppTypography.caption1.copyWith(
                                color: textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],

            const SizedBox(height: AppSpacing.md),

            // View in Activity Page Button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: AppIcon.svg(
                  SleraIcons.arrow_up_right_square,
                  size: AppIconSize.control,
                  color: textPrimary,
                ),
                label: Text(
                  t.viewActivityAction,
                  style: AppTypography.footnote.copyWith(
                    color: textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: textPrimary,
                  side: BorderSide(
                    color: isDark
                        ? AppColors.dividerDark
                        : AppColors.dividerLight,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.buttonRadius,
                  ),
                ),
                onPressed: () {
                  context.push(RouteNames.activity);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
