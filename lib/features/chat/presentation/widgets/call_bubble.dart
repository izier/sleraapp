import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/chat_message.dart';
import '../providers/call_overlay_provider.dart';
import '../providers/chat_provider.dart';
import '../utils/call_permission_helper.dart';

class CallBubble extends ConsumerWidget {
  const CallBubble({
    super.key,
    required this.message,
    required this.roomId,
    required this.isCurrentUser,
  });

  final ChatMessage message;
  final String roomId;
  final bool isCurrentUser;

  String _formatDuration(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _handleCallBack(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context)!;
    final overlayState = ref.read(callOverlayProvider);
    if (overlayState.hasActiveCall) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.callAlreadyActive),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final isVideo = message.callType == 'video';
    final hasPermission = await CallPermissionHelper.requestCallPermissions(
      context: context,
      isVideo: isVideo,
    );
    if (!hasPermission || !context.mounted) return;

    final roomAsync = ref.read(singleChatRoomStreamProvider(roomId));
    final room = roomAsync.value;
    final otherParticipantName =
        room?.participantNames.entries
            .firstWhere(
              (e) => e.key != message.senderId,
              orElse: () => const MapEntry('', 'User'),
            )
            .value ??
        'User';
    final otherParticipantId =
        room?.participantIds.firstWhere(
          (id) => id != message.senderId,
          orElse: () => message.senderId,
        ) ??
        message.senderId;

    try {
      final callId = await ref
          .read(chatControllerProvider)
          .initiateCall(
            roomId: roomId,
            receiverId: otherParticipantId,
            receiverName: otherParticipantName,
            type: isVideo ? CallType.video : CallType.audio,
          );

      ref
          .read(callOverlayProvider.notifier)
          .initCall(
            callId: callId,
            roomId: roomId,
            isCaller: true,
            receiverName: otherParticipantName,
            isVideo: isVideo,
            isGroupCall: false,
          );

      if (context.mounted) {
        context.push(
          RouteNames.callScreen,
          extra: {
            'callId': callId,
            'roomId': roomId,
            'isCaller': true,
            'receiverName': otherParticipantName,
            'isVideo': isVideo,
            'isGroupCall': false,
          },
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.failedToStartCall(e.toString())),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final t = AppLocalizations.of(context)!;

    final isVideo = message.callType == 'video';
    final isMissed =
        message.callStatus == 'missed' || message.callStatus == 'declined';
    final duration = message.callDurationSeconds ?? 0;

    final Color statusColor = isMissed ? AppColors.error : AppColors.success;
    final IconData callIcon = isVideo
        ? (isMissed
              ? CupertinoIcons.videocam_fill
              : CupertinoIcons.videocam_fill)
        : (isMissed
              ? CupertinoIcons.phone_down_fill
              : CupertinoIcons.phone_fill);

    String title;
    if (message.callStatus == 'declined') {
      title = t.callDeclined;
    } else if (isMissed) {
      title = t.callMissed;
    } else {
      title = isVideo ? t.chatVideoCall : t.chatAudioCall;
    }

    final timeStr = DateFormat('HH:mm').format(message.timestamp);
    final bubbleColor = isCurrentUser
        ? (isDark
            ? theme.colorScheme.primaryContainer.withValues(alpha: 0.8)
            : theme.colorScheme.primaryContainer)
        : (isDark
            ? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.8)
            : theme.colorScheme.surfaceContainerHighest);
    final titleColor = isCurrentUser
        ? (isDark ? Colors.white : theme.colorScheme.onPrimaryContainer)
        : (isDark ? AppColors.textOnDark : AppColors.textPrimary);
    final subtitleColor = isCurrentUser
        ? (isDark ? Colors.white70 : theme.colorScheme.onPrimaryContainer.withValues(alpha: 0.75))
        : (isDark ? AppColors.textSecondaryDark : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.75));

    return Container(
      constraints: const BoxConstraints(maxWidth: 290),
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bubbleColor,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: isMissed
              ? AppColors.error.withValues(alpha: 0.3)
              : (isCurrentUser
                  ? theme.colorScheme.primary.withValues(alpha: 0.2)
                  : theme.colorScheme.outlineVariant.withValues(alpha: 0.4)),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? AppColors.overlayDark : AppColors.overlayLight)
                .withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(callIcon, color: statusColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.subheadline.copyWith(
                        fontWeight: FontWeight.bold,
                        color: titleColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      !isMissed && duration > 0
                          ? '${t.callDuration(_formatDuration(duration))} · $timeStr'
                          : timeStr,
                      style: AppTypography.caption1.copyWith(
                        color: subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(
            height: 1,
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: CupertinoButton(
              padding: const EdgeInsets.symmetric(vertical: 6),
              color: isDark
                  ? (isCurrentUser
                      ? Colors.white.withValues(alpha: 0.18)
                      : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6))
                  : statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              onPressed: () => _handleCallBack(context, ref),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isVideo
                        ? CupertinoIcons.videocam
                        : CupertinoIcons.phone_arrow_up_right,
                    size: 16,
                    color: isDark ? Colors.white : statusColor,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    t.callBack,
                    style: AppTypography.caption1.copyWith(
                      color: isDark ? Colors.white : statusColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
