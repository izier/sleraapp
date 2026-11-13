import 'dart:math' as math;
import 'dart:ui';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../domain/entities/chat_message.dart';
import '../providers/call_overlay_provider.dart';

class CallPipOverlay extends ConsumerStatefulWidget {
  const CallPipOverlay({super.key});

  @override
  ConsumerState<CallPipOverlay> createState() => _CallPipOverlayState();
}

class _CallPipOverlayState extends ConsumerState<CallPipOverlay>
    with SingleTickerProviderStateMixin {
  Offset? _offset;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  String _formatDuration(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final callState = ref.watch(callOverlayProvider);
    if (!callState.hasActiveCall || !callState.isMinimized) {
      return const SizedBox.shrink();
    }

    final t = AppLocalizations.of(context)!;
    final screenSize = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);

    final cardWidth = math.min(320.0, math.max(260.0, screenSize.width - 16.0));
    const cardHeight = 68.0;

    final defaultOffset = Offset(
      (screenSize.width - cardWidth) / 2,
      padding.top + 8,
    );

    final currentOffset = _offset ?? defaultOffset;

    final topBound = padding.top + 4;
    final bottomBound = (screenSize.height - padding.bottom - cardHeight - 8)
        .clamp(topBound, screenSize.height);
    const leftBound = 8.0;
    final rightBound = (screenSize.width - cardWidth - 8).clamp(
      leftBound,
      screenSize.width,
    );

    final clampedOffset = Offset(
      currentOffset.dx.clamp(leftBound, rightBound),
      currentOffset.dy.clamp(topBound, bottomBound),
    );

    return Positioned(
      left: clampedOffset.dx,
      top: clampedOffset.dy,
      child: GestureDetector(
        onPanUpdate: (details) {
          setState(() {
            _offset = Offset(
              clampedOffset.dx + details.delta.dx,
              clampedOffset.dy + details.delta.dy,
            );
          });
        },
        child: Material(
          color: Colors.transparent,
          child: _buildFloatingCard(
            context,
            ref,
            callState,
            t,
            cardWidth,
            cardHeight,
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingCard(
    BuildContext context,
    WidgetRef ref,
    CallOverlayState callState,
    AppLocalizations t,
    double width,
    double height,
  ) {
    final notifier = ref.read(callOverlayProvider.notifier);
    final isConnected = callState.status == CallStatus.connected;
    final isIncoming =
        callState.status == CallStatus.ringing && !callState.isCaller;
    final remoteRenderers = notifier.remoteRenderers;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surfaceDark.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(
          color: isConnected
              ? AppColors.success.withValues(alpha: 0.5)
              : AppColors.dividerDark,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: InkWell(
            borderRadius: BorderRadius.circular(34),
            onTap: () => notifier.expand(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  // Keep remote WebRTC audio/video renderers mounted while minimized
                  if (remoteRenderers.isNotEmpty)
                    SizedBox(
                      width: 1,
                      height: 1,
                      child: Opacity(
                        opacity: 0.01,
                        child: Stack(
                          children: remoteRenderers.entries
                              .map(
                                (entry) => RTCVideoView(
                                  entry.value,
                                  key: ValueKey('pip_rtc_${entry.key}'),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                  // Avatar with status ring
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      if (!isConnected)
                        AnimatedBuilder(
                          animation: _pulseController,
                          builder: (context, child) {
                            return Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color:
                                    (isIncoming
                                            ? AppColors.success
                                            : AppColors.secondary)
                                        .withValues(
                                          alpha:
                                              0.2 +
                                              _pulseController.value * 0.2,
                                        ),
                              ),
                            );
                          },
                        ),
                      UserAvatar(url: callState.receiverAvatarUrl, radius: 20),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isConnected
                                ? AppColors.success
                                : (isIncoming
                                      ? AppColors.warning
                                      : AppColors.secondary),
                            border: Border.all(
                              color: AppColors.surfaceDark,
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            callState.isVideo
                                ? CupertinoIcons.videocam_fill
                                : CupertinoIcons.phone_fill,
                            size: 8,
                            color: AppColors.textOnDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 10),

                  // Name & Call status/timer
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          callState.receiverName.isNotEmpty
                              ? callState.receiverName
                              : 'Call',
                          style: AppTypography.caption1.copyWith(
                            color: AppColors.textOnDark,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isConnected
                              ? _formatDuration(callState.callSeconds)
                              : (isIncoming
                                    ? (callState.isVideo
                                          ? t.callIncomingVideo
                                          : t.callIncomingAudio)
                                    : t.chatCalling),
                          style: TextStyle(
                            color: isConnected
                                ? AppColors.success
                                : AppColors.textSecondaryDark,
                            fontSize: 11,
                            fontWeight: isConnected
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),

                  // Action Controls
                  if (isIncoming) ...[
                    // Decline
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(36, 36),
                      onPressed: () => notifier.declineCall(),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          CupertinoIcons.phone_down_fill,
                          color: AppColors.textOnDark,
                          size: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Answer
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(36, 36),
                      onPressed: () => notifier.answerCall(),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          CupertinoIcons.phone_fill,
                          color: AppColors.textOnDark,
                          size: 16,
                        ),
                      ),
                    ),
                  ] else ...[
                    // Mute Toggle
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(34, 34),
                      onPressed: () => notifier.toggleMute(),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: callState.isMuted
                              ? AppColors.error.withValues(alpha: 0.25)
                              : AppColors.overlayMid,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          callState.isMuted
                              ? CupertinoIcons.mic_off
                              : CupertinoIcons.mic_fill,
                          color: callState.isMuted
                              ? AppColors.error
                              : AppColors.textOnDark,
                          size: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),

                    // Speaker Output Toggle
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(34, 34),
                      onPressed: () => notifier.toggleSpeaker(),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: callState.isSpeakerOn
                              ? AppColors.primary.withValues(alpha: 0.3)
                              : AppColors.overlayMid,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          callState.isSpeakerOn
                              ? CupertinoIcons.volume_up
                              : CupertinoIcons.volume_down,
                          color: callState.isSpeakerOn
                              ? AppColors.primaryLight
                              : AppColors.textOnDark,
                          size: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),

                    // End Call Button
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(36, 36),
                      onPressed: () => notifier.endCall(),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          CupertinoIcons.phone_down_fill,
                          color: AppColors.textOnDark,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
