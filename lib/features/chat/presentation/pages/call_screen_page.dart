import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../domain/entities/chat_message.dart';
import '../providers/chat_provider.dart';

class CallScreenPage extends ConsumerStatefulWidget {
  const CallScreenPage({
    super.key,
    required this.callId,
    required this.roomId,
    required this.isCaller,
    required this.receiverName,
    this.receiverAvatarUrl,
    this.isVideo = false,
  });

  final String callId;
  final String roomId;
  final bool isCaller;
  final String receiverName;
  final String? receiverAvatarUrl;
  final bool isVideo;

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

  @override
  void initState() {
    super.initState();
    _isVideoEnabled = widget.isVideo;
    _status = widget.isCaller ? CallStatus.calling : CallStatus.ringing;

    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    if (_isVideoEnabled) {
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    if (_isCameraInitializing) return;
    setState(() => _isCameraInitializing = true);

    try {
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

        final controller = CameraController(
          selectedCamera,
          ResolutionPreset.medium,
          enableAudio: true,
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
    setState(() => _isVideoEnabled = nextState);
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
    await _initCamera();
  }

  @override
  void dispose() {
    _durationTimer?.cancel();
    _rippleController.dispose();
    _cameraController?.dispose();
    super.dispose();
  }

  void _onCallConnected() {
    if (_status == CallStatus.connected) return;
    setState(() => _status = CallStatus.connected);

    _durationTimer?.cancel();
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() => _callSeconds++);
      }
    });
  }

  Future<void> _answerCall() async {
    _onCallConnected();
    await ref.read(chatControllerProvider).answerCall(widget.callId);
  }

  Future<void> _endCall() async {
    _durationTimer?.cancel();
    await ref.read(chatControllerProvider).endCall(
          widget.callId,
          durationSeconds: _callSeconds,
        );
    if (mounted) {
      context.pop();
    }
  }

  Future<void> _declineCall() async {
    _durationTimer?.cancel();
    await ref.read(chatControllerProvider).declineCall(widget.callId);
    if (mounted) {
      context.pop();
    }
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

    // Watch live call session doc stream from Firestore
    ref.listen<AsyncValue<CallSession?>>(
      callSessionDocStreamProvider(widget.callId),
      (_, next) {
        final session = next.value;
        if (session != null) {
          if (session.status == CallStatus.connected && _status != CallStatus.connected) {
            _onCallConnected();
          } else if (session.status == CallStatus.ended || session.status == CallStatus.declined) {
            if (mounted) context.pop();
          }
        }
      },
    );

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Stack(
        children: [
          // Background Camera Preview or Gradient
          if (_isVideoEnabled &&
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
                  colors: [Color(0xFF1E293B), Color(0xFF090D16)],
                ),
              ),
            ),

          // Calling State UI Overlay
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(CupertinoIcons.back, color: Colors.white70),
                        onPressed: () => context.pop(),
                      ),
                      const Spacer(),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // Top Room / Call Label
                Text(
                  _isVideoEnabled ? t.chatVideoCall : t.chatAudioCall,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),

                // Receiver / Remote Party Name
                Text(
                  widget.receiverName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),

                // Status or Active Duration Timer
                if (_status == CallStatus.connected)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black45,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _formatDuration(_callSeconds),
                      style: const TextStyle(
                        color: Colors.greenAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Courier',
                      ),
                    ),
                  )
                else
                  Text(
                    widget.isCaller ? t.chatCalling : t.chatCalling,
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 15,
                    ),
                  ),

                const Spacer(),

                // Center Avatar with Pulsating Radar Waves (for audio or ringing state)
                if (!_isVideoEnabled || _status != CallStatus.connected)
                  Center(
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
                          child: UserAvatar(
                            radius: 64,
                            url: widget.receiverAvatarUrl,
                          ),
                        ),
                      ],
                    ),
                  ),

                const Spacer(),

                // Receiver Incoming Action Bar (Answer / Decline)
                if (_status == CallStatus.ringing && !widget.isCaller)
                  Container(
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
                                  color: Colors.redAccent,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  CupertinoIcons.phone_down_fill,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                t.chatEndCall,
                                style: const TextStyle(color: Colors.white, fontSize: 13),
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
                                  color: Colors.green,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  CupertinoIcons.phone_fill,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                t.chatCallConnected,
                                style: const TextStyle(color: Colors.white, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  // Connected or Caller Controls
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Mute Mic Button
                        _buildCallButton(
                          icon: _isMuted
                              ? CupertinoIcons.mic_off
                              : CupertinoIcons.mic_fill,
                          isActive: _isMuted,
                          label: _isMuted ? t.chatUnmuteNotifications : t.chatMute,
                          onTap: () => setState(() => _isMuted = !_isMuted),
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

                        if (_isVideoEnabled)
                          _buildCallButton(
                            icon: CupertinoIcons.switch_camera,
                            isActive: false,
                            label: t.chatCamera,
                            onTap: _flipCamera,
                          )
                        else
                          // Speakerphone Button
                          _buildCallButton(
                            icon: _isSpeakerOn
                                ? CupertinoIcons.volume_up
                                : CupertinoIcons.volume_down,
                            isActive: _isSpeakerOn,
                            label: t.chatSpeaker,
                            onTap: () =>
                                setState(() => _isSpeakerOn = !_isSpeakerOn),
                          ),

                        // End Call Button
                        GestureDetector(
                          onTap: _endCall,
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: const BoxDecoration(
                              color: Colors.redAccent,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              CupertinoIcons.phone_down_fill,
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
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
              color: isActive ? Colors.white : Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: isActive ? Colors.black87 : Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
