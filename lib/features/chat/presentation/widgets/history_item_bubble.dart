import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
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
    final ext = AppThemeExtension.of(context);

    final isCooking = message.historyType == 'cooking';
    final title =
        message.historyTitle ??
        (isCooking ? t.cookingHistory : t.shoppingTripTitle);
    final subtitle = message.historySubtitle;
    final totalCost = message.historyTotalCost;
    final items = message.historyItems;
    final accentBg = isCooking ? ext.warningBg : ext.tonalBg;
    final accentFg = isCooking ? ext.warningText : ext.primaryText;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280),
      child: SleraCard.elevated(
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
                    color: accentBg,
                    borderRadius: AppRadius.xsRadius,
                  ),
                  alignment: Alignment.center,
                  child: AppIcon.svg(
                    isCooking ? SleraIcons.flameFill : SleraIcons.bagFill,
                    size: AppIconSize.inline,
                    color: accentFg,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    isCooking ? t.chatCookingActivity : t.chatGroceryTrip,
                    style: AppTypography.caption1Emphasized.copyWith(
                      color: ext.textSecondary,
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
              style: AppTypography.headline.copyWith(color: ext.textPrimary),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                subtitle,
                style: AppTypography.caption1.copyWith(
                  color: ext.textSecondary,
                ),
              ),
            ],
            if (totalCost != null && totalCost > 0) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                t.totalAmount('\$${totalCost.toStringAsFixed(2)}'),
                style: AppTypography.caption1Emphasized
                    .copyWith(color: ext.successText)
                    .tabularFigures(),
              ),
            ],

            if (items.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              ...items
                  .take(3)
                  .map(
                    (item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          AppIcon.svg(
                            SleraIcons.circleFill,
                            size: 6,
                            color: ext.textSecondary,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              item,
                              style: AppTypography.caption1.copyWith(
                                color: ext.textPrimary,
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
            SleraButton.outlined(
              size: SleraButtonSize.small,
              width: double.infinity,
              foregroundColor: ext.textPrimary,
              icon: AppIcon.svg(
                SleraIcons.arrow_up_right_square,
                size: AppIconSize.control,
                color: ext.textPrimary,
              ),
              label: t.viewActivityAction,
              onPressed: () {
                context.push(RouteNames.activity);
              },
            ),
          ],
        ),
      ),
    );
  }
}
