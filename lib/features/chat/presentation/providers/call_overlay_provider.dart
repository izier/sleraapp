import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../services/audio/sound_service.dart';
import '../../domain/entities/chat_message.dart';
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
    );
  }
}

class CallOverlayNotifier extends Notifier<CallOverlayState> {
  Timer? _durationTimer;
  ProviderSubscription<AsyncValue<CallSession?>>? _sessionSubscription;

  @override
  CallOverlayState build() {
    ref.onDispose(() {
      _durationTimer?.cancel();
      _sessionSubscription?.close();
      _sessionSubscription = null;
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
    _sessionSubscription = ref.listen<AsyncValue<CallSession?>>(
      callSessionDocStreamProvider(callId),
      (previous, next) {
        final session = next.value;
        if (session != null) {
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
      isSpeakerOn: isVideo ? true : true, // Default to loudspeaker
      isVideoEnabled: isVideo,
      isFrontCamera: true,
      isMinimized: false,
    );

    // Apply audio routing
    ref.read(soundServiceProvider).setSpeakerphoneOn(true);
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
    state = state.copyWith(isMuted: !state.isMuted);
  }

  void toggleSpeaker() {
    final nextSpeaker = !state.isSpeakerOn;
    state = state.copyWith(isSpeakerOn: nextSpeaker);
    ref.read(soundServiceProvider).setSpeakerphoneOn(nextSpeaker);
  }

  void setVideoEnabled(bool enabled) {
    state = state.copyWith(isVideoEnabled: enabled);
  }

  void toggleCamera() {
    state = state.copyWith(isVideoEnabled: !state.isVideoEnabled);
  }

  void flipCamera() {
    state = state.copyWith(isFrontCamera: !state.isFrontCamera);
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
    state = state.copyWith(status: CallStatus.connected);

    final soundService = ref.read(soundServiceProvider);
    soundService.stopLoop();
    soundService.play(SleraSound.callConnected);
    soundService.setSpeakerphoneOn(state.isSpeakerOn);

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
    ref.read(soundServiceProvider).stopLoop();
    state = const CallOverlayState();
  }
}

final callOverlayProvider =
    NotifierProvider<CallOverlayNotifier, CallOverlayState>(
      CallOverlayNotifier.new,
    );
