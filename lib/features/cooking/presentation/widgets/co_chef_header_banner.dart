import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../domain/entities/group_cook_session.dart';

class CoChefHeaderBanner extends StatelessWidget {
  const CoChefHeaderBanner({
    super.key,
    required this.session,
    required this.currentUserId,
    this.onAssignStep,
  });

  final GroupCookSession session;
  final String currentUserId;
  final VoidCallback? onAssignStep;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final coChefs = session.coChefs;

    if (coChefs.isEmpty) return const SizedBox.shrink();

    return SleraCard.tonal(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs6,
      ),
      borderRadius: AppRadius.lg,
      child: Row(
        children: [
          AppIcon(
            AppIcons.people,
            selected: true,
            color: ext.primaryText,
            size: AppIconSize.inline,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Row(
              children: [
                SizedBox(
                  height: 24,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    shrinkWrap: true,
                    itemCount: coChefs.length,
                    itemBuilder: (context, index) {
                      final chef = coChefs[index];
                      return Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.xs),
                        child: Tooltip(
                          message:
                              '${chef.displayName} (Step ${chef.assignedStepIndex + 1})',
                          child: UserAvatar(
                            url: chef.avatarUrl,
                            radius: 12,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    t.groupCookActive(coChefs.length),
                    style: AppTypography.footnoteEmphasized.copyWith(
                      color: ext.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          if (onAssignStep != null) ...[
            const SizedBox(width: AppSpacing.xs),
            SleraButton.filled(
              size: SleraButtonSize.small,
              label: t.assignStep,
              onPressed: onAssignStep,
            ),
          ],
        ],
      ),
    );
  }
}
