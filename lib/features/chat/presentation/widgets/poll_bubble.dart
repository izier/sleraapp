import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_animations.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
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
    final ext = AppThemeExtension.of(context);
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

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: SleraCard.elevated(
        padding: const EdgeInsets.all(AppSpacing.md),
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
                    color: ext.tonalBg,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: AppIcon.svg(
                    SleraIcons.chart_bar_pollFill,
                    color: ext.primaryText,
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
                          color: ext.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          if (isAnonymous)
                            Text(
                              '${t.pollAnonymous} · ',
                              style: AppTypography.caption1.copyWith(
                                color: ext.textSecondary,
                              ),
                            ),
                          Text(
                            allowMultiple
                                ? t.chatPollMultipleAnswers
                                : t.chatPoll,
                            style: AppTypography.caption1.copyWith(
                              color: ext.textSecondary,
                            ),
                          ),
                          if (isClosed)
                            SleraBadge(
                              label: t.pollClosed,
                              tone: SleraBadgeTone.error,
                              compact: true,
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
              final percentage = totalVotes > 0
                  ? (voteCount / totalVotes)
                  : 0.0;

              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: ClipRRect(
                  borderRadius: AppRadius.mdRadius,
                  child: Material(
                    color: AppColors.transparent,
                    child: InkWell(
                      borderRadius: AppRadius.mdRadius,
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
                        constraints: const BoxConstraints(minHeight: 40),
                        decoration: BoxDecoration(
                          borderRadius: AppRadius.mdRadius,
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : ext.borderHairline,
                            width: isSelected ? 1.5 : 1.0,
                          ),
                        ),
                        child: Stack(
                          alignment: Alignment.centerLeft,
                          children: [
                            // Animated Progress Fill Bar
                            Positioned.fill(
                              child: AnimatedFractionallySizedBox(
                                duration: AppAnimations.medium,
                                curve: AppAnimations.decelerate,
                                alignment: Alignment.centerLeft,
                                widthFactor: percentage.clamp(0.0, 1.0),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(color: ext.tonalBg),
                                ),
                              ),
                            ),

                            // Option Text & Vote Checkbox
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: AppSpacing.sm,
                              ),
                              child: Row(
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
                                        ? ext.primaryText
                                        : ext.textSecondary,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      opt.text,
                                      style: AppTypography.subheadline.copyWith(
                                        color: ext.textPrimary,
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
                                      style: AppTypography.caption1Emphasized
                                          .copyWith(
                                            color: isSelected
                                                ? ext.primaryText
                                                : ext.textSecondary,
                                          )
                                          .tabularFigures(),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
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
                  style: AppTypography.caption1
                      .copyWith(color: ext.textSecondary)
                      .tabularFigures(),
                ),
                if (isCreator && !isClosed)
                  SleraButton.ghost(
                    size: SleraButtonSize.small,
                    foregroundColor: ext.errorText,
                    label: t.closePollAction,
                    onPressed: () {
                      ref
                          .read(chatControllerProvider)
                          .closePoll(roomId: roomId, messageId: message.id);
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
