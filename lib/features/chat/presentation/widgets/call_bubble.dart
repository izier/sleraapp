import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_shadows.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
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
      SleraToast.warning(context, t.callAlreadyActive);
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
        SleraToast.error(context, t.failedToStartCall(e.toString()));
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
    final String callIconAsset = isVideo
        ? SleraIcons.videocamFill
        : (isMissed ? SleraIcons.phone_down_fillFill : SleraIcons.phoneFill);

    String title;
    if (message.callStatus == 'declined') {
      title = t.callDeclined;
    } else if (isMissed) {
      title = t.callMissed;
    } else {
      title = isVideo ? t.chatVideoCall : t.chatAudioCall;
    }

    final timeStr = DateFormat('HH:mm').format(message.timestamp);
    final textPrimary = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimary;
    final textSecondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondary;

    return Container(
      constraints: const BoxConstraints(maxWidth: 280),
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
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
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: AppIcon.svg(
                  callIconAsset,
                  color: statusColor,
                  size: AppIconSize.nav,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.subheadline.copyWith(
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xs / 2),
                    Text(
                      !isMissed && duration > 0
                          ? '${t.callDuration(_formatDuration(duration))} · $timeStr'
                          : timeStr,
                      style: AppTypography.caption1.copyWith(
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Divider(
            height: 1,
            color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              style: TextButton.styleFrom(
                backgroundColor: isDark
                    ? AppColors.surfaceDark
                    : AppColors.surfaceAlt,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.buttonRadius,
                ),
              ),
              onPressed: () => _handleCallBack(context, ref),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon.svg(
                    isVideo
                        ? SleraIcons.videocam
                        : SleraIcons.phone_arrow_up_right,
                    size: AppIconSize.control,
                    color: statusColor,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    t.callBack,
                    style: AppTypography.caption1.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w600,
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
