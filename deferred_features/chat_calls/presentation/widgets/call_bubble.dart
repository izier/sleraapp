import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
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

  static final DateFormat _callTimeFormat = DateFormat('HH:mm');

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
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;

    final isVideo = message.callType == 'video';
    final isMissed =
        message.callStatus == 'missed' || message.callStatus == 'declined';
    final duration = message.callDurationSeconds ?? 0;

    final Color statusFg = isMissed ? ext.errorText : ext.successText;
    final Color statusBg = isMissed ? ext.errorBg : ext.successBg;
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

    final timeStr = _callTimeFormat.format(message.timestamp);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280),
      child: SleraCard.elevated(
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        padding: const EdgeInsets.all(AppSpacing.md),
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
                    color: statusBg,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: AppIcon.svg(
                    callIconAsset,
                    color: statusFg,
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
                        style: AppTypography.subheadlineEmphasized.copyWith(
                          color: ext.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        !isMissed && duration > 0
                            ? '${t.callDuration(_formatDuration(duration))} · $timeStr'
                            : timeStr,
                        style: AppTypography.caption1
                            .copyWith(color: ext.textSecondary)
                            .tabularFigures(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Divider(height: 1, color: ext.dividerColor),
            const SizedBox(height: AppSpacing.xs),
            SleraButton.tonal(
              size: SleraButtonSize.small,
              width: double.infinity,
              backgroundColor: ext.surfaceAltColor,
              foregroundColor: statusFg,
              icon: AppIcon.svg(
                isVideo
                    ? SleraIcons.videocam
                    : SleraIcons.phone_arrow_up_right,
                size: AppIconSize.control,
                color: statusFg,
              ),
              label: t.callBack,
              onPressed: () => _handleCallBack(context, ref),
            ),
          ],
        ),
      ),
    );
  }
}
