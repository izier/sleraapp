import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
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
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final coChefs = session.coChefs;

    if (coChefs.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          const AppIcon(
            AppIcons.people,
            selected: true,
            color: AppColors.secondary,
            size: 18,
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
                          message: '${chef.displayName} (Step ${chef.assignedStepIndex + 1})',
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
                    style: AppTypography.footnote.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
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
