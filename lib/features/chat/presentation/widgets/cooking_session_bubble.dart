import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../domain/entities/chat_message.dart';

class CookingSessionBubble extends StatelessWidget {
  const CookingSessionBubble({
    super.key,
    required this.message,
    required this.isCurrentUser,
  });

  final ChatMessage message;
  final bool isCurrentUser;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280),
      child: SleraCard.elevated(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Banner Image or Header
            if (message.cookingRecipeImageUrl != null &&
                message.cookingRecipeImageUrl!.isNotEmpty)
              RecipeImage(
                url: message.cookingRecipeImageUrl!,
                height: 120,
                width: double.infinity,
                fit: BoxFit.cover,
                borderRadius: BorderRadius.zero,
              ),

            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: ext.warningBg,
                          borderRadius: AppRadius.xsRadius,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppIcon.svg(
                              SleraIcons.flameFill,
                              size: AppIconSize.xs,
                              color: ext.warningText,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              t.chatCookingSessionLive,
                              style: AppTypography.caption2Emphasized.copyWith(
                                color: ext.warningText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (message.cookingStepCount != null) ...[
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            t.chatStepsCount(message.cookingStepCount!),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption1.copyWith(
                              color: ext.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),

                  Text(
                    message.cookingRecipeTitle ?? t.chatCookingSessionLive,
                    style: AppTypography.headline.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Join Button
                  SleraButton.filled(
                    size: SleraButtonSize.small,
                    width: double.infinity,
                    icon: const AppIcon.svg(
                      SleraIcons.play_circleFill,
                      size: AppIconSize.control,
                      color: AppColors.textOnPrimary,
                    ),
                    label: t.chatJoinCooking,
                    onPressed: () {
                      if (message.recipeId != null) {
                        context.push(
                          RouteNames.recipeDetailPath(message.recipeId!),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
