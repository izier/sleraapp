import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_shadows.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/chat_message.dart';
import '../providers/chat_provider.dart';

class PollBubble extends ConsumerWidget {
  const PollBubble({
    super.key,
    required this.message,
    required this.roomId,
    required this.isCurrentUser,
  });

  final ChatMessage message;
  final String roomId;
  final bool isCurrentUser;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final t = AppLocalizations.of(context)!;
    final user = ref.watch(authStateProvider).value;
    final currentUserId = user?.id;

    final isCreator = message.senderId == currentUserId;
    final isClosed = message.pollClosed;
    final isAnonymous = message.isAnonymousPoll;
    final allowMultiple = message.allowMultipleAnswers;
    final options = message.pollOptions;

    // Calculate total votes across all options
    final allVoterIds = options.expand((o) => o.voterIds).toSet();
    final totalVotes = options.fold<int>(
      0,
      (sum, opt) => sum + opt.voterIds.length,
    );
    final userHasVoted =
        currentUserId != null &&
        options.any((o) => o.voterIds.contains(currentUserId));
    final textPrimary = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimary;
    final textSecondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondary;

    return Container(
      constraints: const BoxConstraints(maxWidth: 320),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceAltDark : AppColors.surfaceLight,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
        ),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header: Poll Icon, Question & Badges
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const AppIcon.svg(
                  SleraIcons.chart_bar_pollFill,
                  color: AppColors.primary,
                  size: AppIconSize.control,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message.pollQuestion ?? message.text,
                      style: AppTypography.headline.copyWith(
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.xs,
                      children: [
                        if (isAnonymous)
                          Text(
                            '${t.pollAnonymous} · ',
                            style: AppTypography.caption1.copyWith(
                              color: textSecondary,
                            ),
                          ),
                        Text(
                          allowMultiple
                              ? t.chatPollMultipleAnswers
                              : t.chatPoll,
                          style: AppTypography.caption1.copyWith(
                            color: textSecondary,
                          ),
                        ),
                        if (isClosed)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(AppRadius.xs),
                            ),
                            child: Text(
                              t.pollClosed,
                              style: AppTypography.caption2.copyWith(
                                color: AppColors.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Options List
          ...options.map((opt) {
            final isSelected =
                currentUserId != null && opt.voterIds.contains(currentUserId);
            final voteCount = opt.voterIds.length;
            final percentage = totalVotes > 0 ? (voteCount / totalVotes) : 0.0;

            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: InkWell(
                borderRadius: AppRadius.buttonRadius,
                onTap: isClosed
                    ? null
                    : () {
                        ref
                            .read(chatControllerProvider)
                            .votePoll(
                              roomId: roomId,
                              messageId: message.id,
                              optionId: opt.id,
                            );
                      },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: AppRadius.buttonRadius,
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary
                          : (isDark
                                ? AppColors.dividerDark
                                : AppColors.dividerLight),
                      width: isSelected ? 1.5 : 1.0,
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Animated Progress Fill Bar
                      Positioned.fill(
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: percentage.clamp(0.0, 1.0),
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(
                                alpha: isDark ? 0.22 : 0.12,
                              ),
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                          ),
                        ),
                      ),

                      // Option Text & Vote Checkbox
                      Row(
                        children: [
                          AppIcon.svg(
                            allowMultiple
                                ? (isSelected
                                      ? SleraIcons.checkmark_squareFill
                                      : SleraIcons.square)
                                : (isSelected
                                      ? SleraIcons.radio_buttonFill
                                      : SleraIcons.circle),
                            size: AppIconSize.control,
                            color: isSelected
                                ? AppColors.primary
                                : textSecondary,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              opt.text,
                              style: AppTypography.subheadline.copyWith(
                                color: textPrimary,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                          if (userHasVoted || isClosed) ...[
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              '${(percentage * 100).round()}%',
                              style: AppTypography.caption1.copyWith(
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? AppColors.primary
                                    : textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),

          const SizedBox(height: AppSpacing.xs),

          // Footer: Total Votes & Close Poll action
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                t.chatVotesCount(allVoterIds.length),
                style: AppTypography.caption1.copyWith(color: textSecondary),
              ),
              if (isCreator && !isClosed)
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: AppSpacing.xs / 2,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () {
                    ref
                        .read(chatControllerProvider)
                        .closePoll(roomId: roomId, messageId: message.id);
                  },
                  child: Text(
                    t.closePollAction,
                    style: AppTypography.caption1.copyWith(
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
