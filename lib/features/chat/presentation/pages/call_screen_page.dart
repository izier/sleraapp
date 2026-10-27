import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../domain/entities/chat_message.dart';
import '../providers/chat_provider.dart';
import '../providers/call_overlay_provider.dart';
import '../../../../services/audio/sound_service.dart';
import '../utils/call_permission_helper.dart';

class CallScreenPage extends ConsumerStatefulWidget {
  const CallScreenPage({
    super.key,
    required this.callId,
    required this.roomId,
    required this.isCaller,
    required this.receiverName,
    this.receiverAvatarUrl,
    this.isVideo = false,
    this.isGroupCall = false,
  });

  final String callId;
  final String roomId;
  final bool isCaller;
  final String receiverName;
  final String? receiverAvatarUrl;
  final bool isVideo;
  final bool isGroupCall;

  @override
  ConsumerState<CallScreenPage> createState() => _CallScreenPageState();
}

class _CallScreenPageState extends ConsumerState<CallScreenPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rippleController;
  Timer? _durationTimer;
  int _callSeconds = 0;

  bool _isMuted = false;
  bool _isSpeakerOn = true;
  bool _isVideoEnabled = false;
  bool _isFrontCamera = true;
  CallStatus _status = CallStatus.calling;

  CameraController? _cameraController;
  List<CameraDescription> _availableCameras = [];
  bool _isCameraInitializing = false;

  late final SoundService _soundService;
  late final CallOverlayNotifier _callOverlayNotifier;
  bool _isExiting = false;
  bool _isCallEndedOrDeclined = false;

  void _safePop() {
    if (_isExiting) return;
    _isExiting = true;
    if (mounted) {
      try {
        if (context.canPop()) {
          context.pop();
        }
      } catch (_) {}
    }
  }

  @override
  void initState() {
    super.initState();

    _soundService = ref.read(soundServiceProvider);
    _callOverlayNotifier = ref.read(callOverlayProvider.notifier);

    final overlayState = _callOverlayNotifier.currentCallState;
    if (overlayState.callId == widget.callId && overlayState.hasActiveCall) {
      _isMuted = overlayState.isMuted;
      _isSpeakerOn = overlayState.isSpeakerOn;
      _isVideoEnabled = overlayState.isVideoEnabled;
      _isFrontCamera = overlayState.isFrontCamera;
      _status = overlayState.status;
      _callSeconds = overlayState.callSeconds;
    } else {
      _isVideoEnabled = widget.isVideo;
      _status = widget.isCaller ? CallStatus.calling : CallStatus.ringing;
      _isSpeakerOn = true;
      _callOverlayNotifier.initCall(
        callId: widget.callId,
        roomId: widget.roomId,
        isCaller: widget.isCaller,
        receiverName: widget.receiverName,
        receiverAvatarUrl: widget.receiverAvatarUrl,
        isVideo: widget.isVideo,
        isGroupCall: widget.isGroupCall,
      );
    }

    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    if (_isVideoEnabled) {
      _initCamera();
    }

    // Set hardware audio routing
    _soundService.setSpeakerphoneOn(_isSpeakerOn);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_status == CallStatus.calling) {
        _soundService.startLoop(SleraSound.callOutgoing);
      } else if (_status == CallStatus.ringing) {
        _soundService.startLoop(SleraSound.callIncoming);
      }
    });
  }

  Future<void> _initCamera() async {
    if (_isCameraInitializing) return;
    setState(() => _isCameraInitializing = true);

    try {
      final hasPermission = await CallPermissionHelper.requestCallPermissions(
        context: context,
        isVideo: true,
      );
      if (!hasPermission) {
        if (mounted) setState(() => _isCameraInitializing = false);
        return;
      }

      if (_availableCameras.isEmpty) {
        _availableCameras = await availableCameras();
      }

      if (_availableCameras.isNotEmpty) {
        final targetLens = _isFrontCamera
            ? CameraLensDirection.front
            : CameraLensDirection.back;

        final selectedCamera = _availableCameras.firstWhere(
          (c) => c.lensDirection == targetLens,
          orElse: () => _availableCameras.first,
        );

        await _cameraController?.dispose();

        // enableAudio is set to false to prevent the camera plugin from muting device audio output
        final controller = CameraController(
          selectedCamera,
          ResolutionPreset.medium,
          enableAudio: false,
        );

        await controller.initialize();
        if (mounted) {
          setState(() {
            _cameraController = controller;
            _isCameraInitializing = false;
          });
        }
      } else {
        if (mounted) setState(() => _isCameraInitializing = false);
      }
    } catch (e) {
      debugPrint('[CallScreenPage] Camera init error: $e');
      if (mounted) setState(() => _isCameraInitializing = false);
    }
  }

  Future<void> _toggleCamera() async {
    final nextState = !_isVideoEnabled;
    if (nextState) {
      final hasPermission = await CallPermissionHelper.requestCallPermissions(
        context: context,
        isVideo: true,
      );
      if (!hasPermission || !mounted) return;
    }

    setState(() => _isVideoEnabled = nextState);
    _callOverlayNotifier.setVideoEnabled(nextState);
    if (nextState) {
      await _initCamera();
    } else {
      await _cameraController?.dispose();
      _cameraController = null;
      if (mounted) setState(() {});
    }
  }

  Future<void> _flipCamera() async {
    if (_availableCameras.isEmpty) return;
    setState(() => _isFrontCamera = !_isFrontCamera);
    _callOverlayNotifier.flipCamera();
    await _initCamera();
  }

  void _minimize() {
    _callOverlayNotifier.minimize();
    _safePop();
  }

  @override
  void dispose() {
    final overlayState = _callOverlayNotifier.currentCallState;
    if (overlayState.hasActiveCall &&
        !_isCallEndedOrDeclined &&
        !overlayState.isMinimized) {
      // Popped/dismissed while call is still active -> ensure PiP is shown
      _callOverlayNotifier.minimize();
    }
    final finalState = _callOverlayNotifier.currentCallState;
    if (!finalState.hasActiveCall || !finalState.isMinimized) {
      _soundService.stopLoop();
    }
    _durationTimer?.cancel();
    _rippleController.dispose();
    _cameraController?.dispose();
    super.dispose();
  }

  void _onCallConnected() {
    if (_status == CallStatus.connected) return;
    setState(() => _status = CallStatus.connected);

    _callOverlayNotifier.setCallStatus(CallStatus.connected);

    _soundService.stopLoop();
    _soundService.play(SleraSound.callConnected);
    _soundService.setSpeakerphoneOn(_isSpeakerOn);

    _durationTimer?.cancel();
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() => _callSeconds++);
      }
    });
  }

  Future<void> _answerCall() async {
    final hasPermission = await CallPermissionHelper.requestCallPermissions(
      context: context,
      isVideo: widget.isVideo,
    );
    if (!hasPermission || !mounted) return;

    _onCallConnected();
    await _callOverlayNotifier.answerCall();
  }

  Future<void> _endCall() async {
    _isCallEndedOrDeclined = true;
    _durationTimer?.cancel();
    _soundService.stopLoop();
    _safePop();
    await _callOverlayNotifier.endCall();
  }

  Future<void> _declineCall() async {
    _isCallEndedOrDeclined = true;
    _durationTimer?.cancel();
    _soundService.stopLoop();
    _safePop();
    await _callOverlayNotifier.declineCall();
  }

  String _formatDuration(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final currentUser = ref.watch(authStateProvider).value;
    final currentUserId = currentUser?.id ?? '';

    final sessionAsync = ref.watch(callSessionDocStreamProvider(widget.callId));
    final session = sessionAsync.value;

    // Listen to session status changes
    ref.listen<AsyncValue<CallSession?>>(
      callSessionDocStreamProvider(widget.callId),
      (_, next) {
        final current = next.value;
        if (current != null) {
          if (current.status == CallStatus.connected &&
              _status != CallStatus.connected) {
            _onCallConnected();
          } else if (current.status == CallStatus.ended ||
              current.status == CallStatus.declined) {
            _isCallEndedOrDeclined = true;
            _durationTimer?.cancel();
            _soundService.stopLoop();
            _soundService.play(SleraSound.callEnded);
            _callOverlayNotifier.clearCall();
            _safePop();
          }
        }
      },
    );

    final activeParticipantIds =
        session?.activeParticipantIds ??
        (widget.isCaller ? [currentUserId] : <String>[]);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _minimize();
      },
      child: Scaffold(
        backgroundColor: AppColors.bgDark,
        body: Stack(
          children: [
            // Background (for 1-on-1 video or gradient)
            if (!widget.isGroupCall &&
                _isVideoEnabled &&
                _cameraController != null &&
                _cameraController!.value.isInitialized)
              Positioned.fill(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _cameraController!.value.previewSize?.height ?? 1,
                    height: _cameraController!.value.previewSize?.width ?? 1,
                    child: CameraPreview(_cameraController!),
                  ),
                ),
              )
            else
              Container(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.center,
                    radius: 1.2,
                    colors: [AppColors.surfaceDark, AppColors.bgDark],
                  ),
                ),
              ),

            // Main Call Overlay
            SafeArea(
              child: Column(
                children: [
                  // Top App Bar / Header
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            CupertinoIcons.chevron_down,
                            color: AppColors.textSecondaryDark,
                            size: 26,
                          ),
                          tooltip: t.callMinimize,
                          onPressed: _minimize,
                        ),
                        const Spacer(),
                        if (_status == CallStatus.connected)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.overlayMid,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(color: AppColors.dividerDark),
                            ),
                            child: Text(
                              _formatDuration(_callSeconds),
                              style: const TextStyle(
                                color: AppColors.success,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                fontFamily: 'Courier',
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Call Mode & Title
                  Text(
                    widget.isGroupCall
                        ? (_isVideoEnabled
                              ? t.callGroupVideo
                              : t.callGroupAudio)
                        : (_isVideoEnabled ? t.chatVideoCall : t.chatAudioCall),
                    style: const TextStyle(
                      color: AppColors.textSecondaryDark,
                      fontSize: 13,
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Party or Group Name
                  Text(
                    widget.receiverName,
                    style: const TextStyle(
                      color: AppColors.textOnDark,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Subtitle: Status / Active Count
                  if (_status != CallStatus.connected)
                    Text(
                      widget.isCaller
                          ? t.chatCalling
                          : (_isVideoEnabled
                                ? t.callIncomingVideo
                                : t.callIncomingAudio),
                      style: TextStyle(
                        color: AppColors.textSecondaryDark.withValues(
                          alpha: 0.7,
                        ),
                        fontSize: 14,
                      ),
                    )
                  else if (widget.isGroupCall)
                    Text(
                      t.callParticipantsConnected(activeParticipantIds.length),
                      style: TextStyle(
                        color: AppColors.textSecondaryDark.withValues(
                          alpha: 0.7,
                        ),
                        fontSize: 13,
                      ),
                    ),

                  // Body Content: 1-on-1 vs Multi-Participant Group View
                  Expanded(
                    child: widget.isGroupCall && _status == CallStatus.connected
                        ? _buildGroupCallContent(
                            activeIds: activeParticipantIds,
                            currentUserId: currentUserId,
                          )
                        : _buildDirectCallCenterView(theme),
                  ),

                  // Bottom Action Controls
                  if (_status == CallStatus.ringing && !widget.isCaller)
                    _buildIncomingAnswerBar(t)
                  else
                    _buildConnectedControlsBar(theme, t),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 1-on-1 Center Avatar / Pulsating Waves View
  Widget _buildDirectCallCenterView(ThemeData theme) {
    if (_isVideoEnabled && _status == CallStatus.connected) {
      return const SizedBox.shrink();
    }

    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (_status != CallStatus.connected)
            AnimatedBuilder(
              animation: _rippleController,
              builder: (context, child) {
                return Container(
                  width: 140 + 60 * _rippleController.value,
                  height: 140 + 60 * _rippleController.value,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: theme.colorScheme.primary.withValues(
                        alpha: 1.0 - _rippleController.value,
                      ),
                      width: 2,
                    ),
                  ),
                );
              },
            ),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.primary.withValues(alpha: 0.3),
                  blurRadius: 30,
                  spreadRadius: 10,
                ),
              ],
            ),
            child: UserAvatar(radius: 64, url: widget.receiverAvatarUrl),
          ),
        ],
      ),
    );
  }

  /// Multi-Participant Group Call Grid / Audio Visualizer
  Widget _buildGroupCallContent({
    required List<String> activeIds,
    required String currentUserId,
  }) {
    if (_isVideoEnabled) {
      // Multi-participant Video Grid
      final allParticipants = activeIds.isNotEmpty
          ? activeIds
          : [currentUserId];
      final crossAxisCount = allParticipants.length > 2 ? 2 : 1;

      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: GridView.builder(
          itemCount: allParticipants.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: AppSpacing.sm,
            mainAxisSpacing: AppSpacing.sm,
            childAspectRatio: crossAxisCount == 1 ? 1.3 : 0.9,
          ),
          itemBuilder: (context, index) {
            final userId = allParticipants[index];
            final isLocal = userId == currentUserId;

            return _buildParticipantVideoTile(userId: userId, isLocal: isLocal);
          },
        ),
      );
    } else {
      // Multi-participant Audio View
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.lg,
            children: activeIds.map((userId) {
              final isLocal = userId == currentUserId;
              return _buildAudioParticipantBubble(
                userId: userId,
                isLocal: isLocal,
              );
            }).toList(),
          ),
        ),
      );
    }
  }

  Widget _buildParticipantVideoTile({
    required String userId,
    required bool isLocal,
  }) {
    final profileAsync = ref.watch(userProfileProvider(userId));

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.dividerDark),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (isLocal &&
              _cameraController != null &&
              _cameraController!.value.isInitialized)
            Positioned.fill(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _cameraController!.value.previewSize?.height ?? 1,
                  height: _cameraController!.value.previewSize?.width ?? 1,
                  child: CameraPreview(_cameraController!),
                ),
              ),
            )
          else
            Center(
              child: profileAsync.when(
                data: (profile) =>
                    UserAvatar(url: profile?.avatarUrl, radius: 36),
                loading: () => const AppleLoadingIndicator(size: 24),
                error: (_, _) => const Icon(
                  CupertinoIcons.person_fill,
                  size: 40,
                  color: AppColors.textTertiaryDark,
                ),
              ),
            ),

          // Name Tag & Mic Indicator at Bottom
          Positioned(
            bottom: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: const BoxDecoration(
                color: AppColors.overlayMid,
                borderRadius: AppRadius.pillRadius,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isLocal && _isMuted
                        ? CupertinoIcons.mic_off
                        : CupertinoIcons.mic_fill,
                    color: isLocal && _isMuted
                        ? AppColors.error
                        : AppColors.success,
                    size: 12,
                  ),
                  const SizedBox(width: 4),
                  profileAsync.when(
                    data: (profile) => Text(
                      isLocal
                          ? 'You'
                          : (profile?.displayName.isNotEmpty == true
                                ? profile!.displayName
                                : (profile?.username ?? 'Member')),
                      style: const TextStyle(
                        color: AppColors.textOnDark,
                        fontSize: 12,
                      ),
                    ),
                    loading: () => const Text(
                      '...',
                      style: TextStyle(
                        color: AppColors.textOnDark,
                        fontSize: 12,
                      ),
                    ),
                    error: (_, _) => Text(
                      isLocal ? 'You' : 'Member',
                      style: const TextStyle(
                        color: AppColors.textOnDark,
                        fontSize: 12,
                      ),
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

  Widget _buildAudioParticipantBubble({
    required String userId,
    required bool isLocal,
  }) {
    final profileAsync = ref.watch(userProfileProvider(userId));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _rippleController,
              builder: (context, child) {
                return Container(
                  width: 80 + 20 * _rippleController.value,
                  height: 80 + 20 * _rippleController.value,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.success.withValues(
                        alpha: 0.8 - _rippleController.value * 0.8,
                      ),
                      width: 2,
                    ),
                  ),
                );
              },
            ),
            Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surfaceDark,
              ),
              child: profileAsync.when(
                data: (profile) =>
                    UserAvatar(url: profile?.avatarUrl, radius: 34),
                loading: () => const CircleAvatar(
                  radius: 34,
                  backgroundColor: AppColors.dividerDark,
                ),
                error: (_, _) => const CircleAvatar(
                  radius: 34,
                  backgroundColor: AppColors.dividerDark,
                ),
              ),
            ),
            if (isLocal && _isMuted)
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.mic_off,
                    size: 12,
                    color: AppColors.textOnDark,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        profileAsync.when(
          data: (profile) => Text(
            isLocal
                ? 'You'
                : (profile?.displayName.isNotEmpty == true
                      ? profile!.displayName
                      : (profile?.username ?? 'Member')),
            style: AppTypography.subheadline.copyWith(
              color: AppColors.textOnDark,
              fontWeight: FontWeight.bold,
            ),
          ),
          loading: () => const SizedBox(width: 40, height: 12),
          error: (_, _) => Text(
            isLocal ? 'You' : 'Member',
            style: const TextStyle(color: AppColors.textOnDark),
          ),
        ),
      ],
    );
  }

  /// Receiver Incoming Action Bar (Answer / Decline)
  Widget _buildIncomingAnswerBar(AppLocalizations t) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Decline Call
          GestureDetector(
            onTap: _declineCall,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.phone_down_fill,
                    color: AppColors.textOnDark,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  t.callDecline,
                  style: const TextStyle(
                    color: AppColors.textOnDark,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          // Answer Call
          GestureDetector(
            onTap: _answerCall,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.phone_fill,
                    color: AppColors.textOnDark,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  t.callAnswer,
                  style: const TextStyle(
                    color: AppColors.textOnDark,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Connected or Caller Controls Bar
  Widget _buildConnectedControlsBar(ThemeData theme, AppLocalizations t) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.overlayMid,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: AppColors.dividerDark),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Mute Mic Button
          _buildCallButton(
            icon: _isMuted ? CupertinoIcons.mic_off : CupertinoIcons.mic_fill,
            isActive: _isMuted,
            label: _isMuted ? t.callUnmute : t.callMute,
            onTap: () {
              setState(() => _isMuted = !_isMuted);
              _callOverlayNotifier.toggleMute();
            },
          ),

          // Video Toggle Button
          _buildCallButton(
            icon: _isVideoEnabled
                ? CupertinoIcons.videocam_fill
                : CupertinoIcons.videocam,
            isActive: _isVideoEnabled,
            label: t.chatVideo,
            onTap: _toggleCamera,
          ),

          // Flip Camera Button (when video is enabled)
          if (_isVideoEnabled)
            _buildCallButton(
              icon: CupertinoIcons.switch_camera,
              isActive: false,
              label: t.callFlipCamera,
              onTap: _flipCamera,
            ),

          // Speaker Button (ALWAYS available, including video call!)
          _buildCallButton(
            icon: _isSpeakerOn
                ? CupertinoIcons.volume_up
                : CupertinoIcons.volume_down,
            isActive: _isSpeakerOn,
            label: _isSpeakerOn ? t.callSpeaker : t.callEarpiece,
            onTap: () {
              setState(() => _isSpeakerOn = !_isSpeakerOn);
              _callOverlayNotifier.toggleSpeaker();
            },
          ),

          // End / Leave Call Button
          GestureDetector(
            onTap: _endCall,
            child: Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(
                color: AppColors.error,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                CupertinoIcons.phone_down_fill,
                color: AppColors.textOnDark,
                size: 26,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCallButton({
    required IconData icon,
    required bool isActive,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: isActive
                  ? AppColors.surfaceLight
                  : AppColors.surfaceLight.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: isActive ? AppColors.textPrimary : AppColors.textOnDark,
              size: 24,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondaryDark,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
