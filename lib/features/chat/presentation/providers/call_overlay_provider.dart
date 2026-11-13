import 'dart:async';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../services/audio/sound_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/services/call_webrtc_service.dart';
import 'chat_provider.dart';

class CallOverlayState {
  const CallOverlayState({
    this.callId,
    this.roomId,
    this.isCaller = true,
    this.receiverName = '',
    this.receiverAvatarUrl,
    this.isVideo = false,
    this.isGroupCall = false,
    this.status = CallStatus.calling,
    this.callSeconds = 0,
    this.isMuted = false,
    this.isSpeakerOn = true,
    this.isVideoEnabled = false,
    this.isFrontCamera = true,
    this.isMinimized = false,
    this.mediaRevision = 0,
  });

  final String? callId;
  final String? roomId;
  final bool isCaller;
  final String receiverName;
  final String? receiverAvatarUrl;
  final bool isVideo;
  final bool isGroupCall;
  final CallStatus status;
  final int callSeconds;
  final bool isMuted;
  final bool isSpeakerOn;
  final bool isVideoEnabled;
  final bool isFrontCamera;
  final bool isMinimized;
  final int mediaRevision;

  bool get hasActiveCall =>
      callId != null &&
      callId!.isNotEmpty &&
      (status == CallStatus.calling ||
          status == CallStatus.ringing ||
          status == CallStatus.connected);

  CallOverlayState copyWith({
    String? callId,
    String? roomId,
    bool? isCaller,
    String? receiverName,
    String? receiverAvatarUrl,
    bool? isVideo,
    bool? isGroupCall,
    CallStatus? status,
    int? callSeconds,
    bool? isMuted,
    bool? isSpeakerOn,
    bool? isVideoEnabled,
    bool? isFrontCamera,
    bool? isMinimized,
    int? mediaRevision,
    bool clearCall = false,
  }) {
    if (clearCall) {
      return const CallOverlayState();
    }
    return CallOverlayState(
      callId: callId ?? this.callId,
      roomId: roomId ?? this.roomId,
      isCaller: isCaller ?? this.isCaller,
      receiverName: receiverName ?? this.receiverName,
      receiverAvatarUrl: receiverAvatarUrl ?? this.receiverAvatarUrl,
      isVideo: isVideo ?? this.isVideo,
      isGroupCall: isGroupCall ?? this.isGroupCall,
      status: status ?? this.status,
      callSeconds: callSeconds ?? this.callSeconds,
      isMuted: isMuted ?? this.isMuted,
      isSpeakerOn: isSpeakerOn ?? this.isSpeakerOn,
      isVideoEnabled: isVideoEnabled ?? this.isVideoEnabled,
      isFrontCamera: isFrontCamera ?? this.isFrontCamera,
      isMinimized: isMinimized ?? this.isMinimized,
      mediaRevision: mediaRevision ?? this.mediaRevision,
    );
  }
}

class CallOverlayNotifier extends Notifier<CallOverlayState> {
  Timer? _durationTimer;
  ProviderSubscription<AsyncValue<CallSession?>>? _sessionSubscription;
  CallWebRtcService? _webRtcService;

  CallWebRtcService get webRtcService =>
      _webRtcService ??= CallWebRtcService(
        onStateChanged: () {
          state = state.copyWith(mediaRevision: state.mediaRevision + 1);
        },
      );

  RTCVideoRenderer get localRenderer => webRtcService.localRenderer;
  bool get isLocalRendererReady => webRtcService.isLocalRendererReady;
  RTCVideoRenderer? get primaryRemoteRenderer =>
      webRtcService.primaryRemoteRenderer;
  bool get hasPrimaryRemoteVideo => webRtcService.hasPrimaryRemoteVideo;
  Map<String, RTCVideoRenderer> get remoteRenderers =>
      webRtcService.remoteRenderers;
  bool hasRemoteVideoFor(String userId) =>
      webRtcService.hasRemoteVideoFor(userId);
  bool isRemoteAudioMuted(String userId) =>
      webRtcService.remoteAudioMuted[userId] ?? false;

  @override
  CallOverlayState build() {
    _webRtcService ??= CallWebRtcService(
      onStateChanged: () {
        state = state.copyWith(mediaRevision: state.mediaRevision + 1);
      },
    );
    ref.onDispose(() {
      _durationTimer?.cancel();
      _sessionSubscription?.close();
      _sessionSubscription = null;
      final rtc = _webRtcService;
      _webRtcService = null;
      if (rtc != null) {
        unawaited(rtc.dispose());
      }
    });
    return const CallOverlayState();
  }

  CallOverlayState get currentCallState => state;

  void initCall({
    required String callId,
    required String roomId,
    required bool isCaller,
    required String receiverName,
    String? receiverAvatarUrl,
    bool isVideo = false,
    bool isGroupCall = false,
  }) {
    // If same call already active, just bring it to foreground
    if (state.callId == callId && state.hasActiveCall) {
      state = state.copyWith(isMinimized: false);
      return;
    }

    _durationTimer?.cancel();
    _sessionSubscription?.close();

    final currentUserId = ref.read(authStateProvider).value?.id ?? '';
    unawaited(
      webRtcService.initCall(
        callId: callId,
        currentUserId: currentUserId,
        isCaller: isCaller,
        isVideo: isVideo,
        isGroupCall: isGroupCall,
        isFrontCamera: true,
        isMuted: false,
        isSpeakerOn: true,
      ),
    );

    _sessionSubscription = ref.listen<AsyncValue<CallSession?>>(
      callSessionDocStreamProvider(callId),
      (previous, next) {
        final session = next.value;
        if (session != null) {
          unawaited(webRtcService.onCallSessionUpdated(session));

          if (session.status == CallStatus.connected &&
              state.status != CallStatus.connected) {
            _onConnected();
          } else if (session.status == CallStatus.ended ||
              session.status == CallStatus.declined) {
            if (state.status != CallStatus.ended &&
                state.status != CallStatus.declined) {
              _onTerminated(session.status);
            }
          }
        }
      },
      fireImmediately: true,
    );

    final initialStatus = isCaller ? CallStatus.calling : CallStatus.ringing;

    state = CallOverlayState(
      callId: callId,
      roomId: roomId,
      isCaller: isCaller,
      receiverName: receiverName,
      receiverAvatarUrl: receiverAvatarUrl,
      isVideo: isVideo,
      isGroupCall: isGroupCall,
      status: initialStatus,
      callSeconds: 0,
      isMuted: false,
      isSpeakerOn: true,
      isVideoEnabled: isVideo,
      isFrontCamera: true,
      isMinimized: false,
    );

    // Apply audio routing
    ref.read(soundServiceProvider).setSpeakerphoneOn(true);
    unawaited(webRtcService.setSpeakerphoneOn(true));
  }

  void minimize() {
    state = state.copyWith(isMinimized: true);
  }

  void expand([BuildContext? context]) {
    if (!state.hasActiveCall) return;
    state = state.copyWith(isMinimized: false);

    final extra = {
      'callId': state.callId,
      'roomId': state.roomId,
      'isCaller': state.isCaller,
      'receiverName': state.receiverName,
      'receiverAvatarUrl': state.receiverAvatarUrl,
      'isVideo': state.isVideo,
      'isGroupCall': state.isGroupCall,
    };

    try {
      ref.read(appRouterProvider).push(
        RouteNames.callScreen,
        extra: extra,
      );
    } catch (e) {
      final navCtx = rootNavigatorKey.currentContext ?? context;
      if (navCtx != null && navCtx.mounted) {
        try {
          GoRouter.of(navCtx).push(
            RouteNames.callScreen,
            extra: extra,
          );
        } catch (_) {
          state = state.copyWith(isMinimized: true);
        }
      } else {
        state = state.copyWith(isMinimized: true);
      }
    }
  }

  void toggleMute() {
    final nextMuted = !state.isMuted;
    state = state.copyWith(isMuted: nextMuted);
    unawaited(webRtcService.setMuted(nextMuted));
  }

  void toggleSpeaker() {
    final nextSpeaker = !state.isSpeakerOn;
    state = state.copyWith(isSpeakerOn: nextSpeaker);
    ref.read(soundServiceProvider).setSpeakerphoneOn(nextSpeaker);
    unawaited(webRtcService.setSpeakerphoneOn(nextSpeaker));
  }

  Future<void> setVideoEnabled(bool enabled) async {
    state = state.copyWith(isVideoEnabled: enabled);
    await webRtcService.setVideoEnabled(enabled);
  }

  Future<void> toggleCamera() async {
    final nextEnabled = !state.isVideoEnabled;
    state = state.copyWith(isVideoEnabled: nextEnabled);
    await webRtcService.setVideoEnabled(nextEnabled);
  }

  Future<void> flipCamera() async {
    final nextFront = !state.isFrontCamera;
    state = state.copyWith(isFrontCamera: nextFront);
    await webRtcService.flipCamera(nextFront);
  }

  void setCallStatus(CallStatus nextStatus) {
    if (state.status == nextStatus) return;

    if (nextStatus == CallStatus.connected) {
      _onConnected();
    } else if (nextStatus == CallStatus.ended ||
        nextStatus == CallStatus.declined) {
      _onTerminated(nextStatus);
    } else {
      state = state.copyWith(status: nextStatus);
    }
  }

  void _onConnected() {
    if (state.status == CallStatus.connected) return;
    state = state.copyWith(status: CallStatus.connected);

    final soundService = ref.read(soundServiceProvider);
    soundService.stopLoop();
    soundService.play(SleraSound.callConnected);
    soundService.setSpeakerphoneOn(state.isSpeakerOn);
    unawaited(webRtcService.setSpeakerphoneOn(state.isSpeakerOn));

    _durationTimer?.cancel();
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.status == CallStatus.connected) {
        state = state.copyWith(callSeconds: state.callSeconds + 1);
      } else {
        timer.cancel();
      }
    });
  }

  void _onTerminated(CallStatus finalStatus) {
    _durationTimer?.cancel();
    _sessionSubscription?.close();
    _sessionSubscription = null;
    unawaited(webRtcService.disposeCall());

    final soundService = ref.read(soundServiceProvider);
    soundService.stopLoop();
    soundService.play(SleraSound.callEnded);

    state = state.copyWith(status: finalStatus);

    // Give a brief moment for UI transition, then clear call
    Future.delayed(const Duration(milliseconds: 600), () {
      if (state.status == CallStatus.ended ||
          state.status == CallStatus.declined) {
        state = state.copyWith(clearCall: true);
      }
    });
  }

  Future<void> answerCall() async {
    final callId = state.callId;
    final roomId = state.roomId;
    if (callId == null) return;

    await webRtcService.onLocalUserAnswered();
    _onConnected();

    if (state.isGroupCall && roomId != null) {
      await ref
          .read(chatControllerProvider)
          .joinGroupCall(callId: callId, roomId: roomId);
    } else {
      await ref.read(chatControllerProvider).answerCall(callId);
    }
  }

  Future<void> endCall() async {
    final callId = state.callId;
    final roomId = state.roomId;
    final seconds = state.callSeconds;
    final isGroup = state.isGroupCall;

    _onTerminated(CallStatus.ended);

    if (callId != null) {
      if (isGroup && roomId != null) {
        await ref
            .read(chatControllerProvider)
            .leaveGroupCall(
              callId: callId,
              roomId: roomId,
              durationSeconds: seconds,
            );
      } else {
        await ref
            .read(chatControllerProvider)
            .endCall(callId, durationSeconds: seconds, roomId: roomId);
      }
    }
  }

  Future<void> declineCall() async {
    final callId = state.callId;
    final roomId = state.roomId;
    final isGroup = state.isGroupCall;

    _onTerminated(CallStatus.declined);

    if (callId != null) {
      if (!isGroup) {
        await ref
            .read(chatControllerProvider)
            .declineCall(callId, roomId: roomId);
      }
    }
  }

  void clearCall() {
    _durationTimer?.cancel();
    _sessionSubscription?.close();
    _sessionSubscription = null;
    unawaited(webRtcService.disposeCall());
    ref.read(soundServiceProvider).stopLoop();
    state = const CallOverlayState();
  }
}

final callOverlayProvider =
    NotifierProvider<CallOverlayNotifier, CallOverlayState>(
      CallOverlayNotifier.new,
    );
