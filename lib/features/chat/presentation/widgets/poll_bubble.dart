import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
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
    final totalVotes = options.fold<int>(0, (sum, opt) => sum + opt.voterIds.length);
    final userHasVoted = currentUserId != null &&
        options.any((o) => o.voterIds.contains(currentUserId));

    return Container(
      constraints: const BoxConstraints(maxWidth: 320),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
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
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  CupertinoIcons.chart_bar_fill,
                  color: theme.colorScheme.primary,
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message.pollQuestion ?? message.text,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        if (isAnonymous)
                          Text(
                            '${t.pollAnonymous} · ',
                            style: TextStyle(
                              fontSize: 11,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        Text(
                          allowMultiple ? t.chatPollMultipleAnswers : t.chatPoll,
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (isClosed) ...[
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(AppRadius.xs),
                            ),
                            child: Text(
                              t.pollClosed,
                              style: const TextStyle(color: AppColors.error, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Options List
          ...options.map((opt) {
            final isSelected = currentUserId != null && opt.voterIds.contains(currentUserId);
            final voteCount = opt.voterIds.length;
            final percentage = totalVotes > 0 ? (voteCount / totalVotes) : 0.0;

            return Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: InkWell(
                borderRadius: AppRadius.buttonRadius,
                onTap: isClosed
                    ? null
                    : () {
                        ref.read(chatControllerProvider).votePoll(
                              roomId: roomId,
                              messageId: message.id,
                              optionId: opt.id,
                            );
                      },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: AppRadius.buttonRadius,
                    border: Border.all(
                      color: isSelected
                          ? theme.colorScheme.primary
                          : (isDark ? AppColors.dividerDark : AppColors.dividerLight),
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
                              color: theme.colorScheme.primary.withValues(
                                alpha: isDark ? 0.25 : 0.12,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),

                      // Option Text & Vote Checkbox
                      Row(
                        children: [
                          Icon(
                            allowMultiple
                                ? (isSelected
                                    ? CupertinoIcons.checkmark_square_fill
                                    : CupertinoIcons.square)
                                : (isSelected
                                    ? CupertinoIcons.largecircle_fill_circle
                                    : CupertinoIcons.circle),
                            size: 18,
                            color: isSelected
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              opt.text,
                              style: TextStyle(
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                              ),
                            ),
                          ),
                          if (userHasVoted || isClosed) ...[
                            const SizedBox(width: 6),
                            Text(
                              '${(percentage * 100).round()}%',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isSelected
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurfaceVariant,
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

          const SizedBox(height: 4),

          // Footer: Total Votes & Close Poll action
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                t.chatVotesCount(allVoterIds.length),
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (isCreator && !isClosed)
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () {
                    ref.read(chatControllerProvider).closePoll(
                          roomId: roomId,
                          messageId: message.id,
                        );
                  },
                  child: Text(t.closePollAction, style: const TextStyle(fontSize: 11, color: AppColors.error)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
