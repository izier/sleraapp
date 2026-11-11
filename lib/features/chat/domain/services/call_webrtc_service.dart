import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../../domain/entities/chat_message.dart';

class _PeerConnectionEntry {
  _PeerConnectionEntry({
    required this.peerId,
    required this.pc,
    required this.renderer,
  });

  final String peerId;
  final RTCPeerConnection pc;
  final RTCVideoRenderer renderer;
  MediaStream? remoteStream;
  bool remoteDescriptionSet = false;
  bool initialOfferSent = false;
  bool isMakingOffer = false;
  final List<RTCIceCandidate> pendingRemoteCandidates = [];
}

/// Manages WebRTC local media capture, peer connections, and Firestore signaling
/// for 1-on-1 and group audio/video calls.
class CallWebRtcService {
  CallWebRtcService({
    required this.onStateChanged,
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final VoidCallback onStateChanged;
  final FirebaseFirestore _firestore;

  static const Map<String, dynamic> _rtcConfiguration = {
    'iceServers': [
      {
        'urls': [
          'stun:stun.l.google.com:19302',
          'stun:stun1.l.google.com:19302',
          'stun:stun2.l.google.com:19302',
        ],
      },
    ],
    'sdpSemantics': 'unified-plan',
  };

  final RTCVideoRenderer localRenderer = RTCVideoRenderer();
  bool _localRendererInitialized = false;

  MediaStream? _localStream;
  Future<void>? _localMediaInitFuture;

  String? _callId;
  String? _currentUserId;
  bool _isCaller = true;
  bool _isGroupCall = false;
  bool _isVideoEnabled = false;
  bool _isFrontCamera = true;
  bool _isMuted = false;
  bool _isSpeakerOn = true;
  bool _isDisposed = false;

  String? _directRemotePeerId;
  final Set<String> _knownActivePeerIds = {};

  final Map<String, _PeerConnectionEntry> _peers = {};
  final Map<String, bool> _remoteVideoEnabled = {};
  final Map<String, bool> _remoteAudioMuted = {};

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _signalsSub;
  final Set<String> _processedSignalIds = {};
  Future<void> _signalProcessingChain = Future.value();

  bool get isLocalRendererReady =>
      _localRendererInitialized && localRenderer.srcObject != null;

  Map<String, RTCVideoRenderer> get remoteRenderers => {
    for (final entry in _peers.entries) entry.key: entry.value.renderer,
  };

  Map<String, bool> get remoteVideoEnabled =>
      Map.unmodifiable(_remoteVideoEnabled);

  Map<String, bool> get remoteAudioMuted => Map.unmodifiable(_remoteAudioMuted);

  RTCVideoRenderer? get primaryRemoteRenderer {
    if (_directRemotePeerId != null &&
        _peers.containsKey(_directRemotePeerId)) {
      return _peers[_directRemotePeerId]!.renderer;
    }
    if (_peers.isNotEmpty) {
      return _peers.values.first.renderer;
    }
    return null;
  }

  bool hasRemoteVideoFor(String peerId) {
    final entry = _peers[peerId];
    if (entry == null) return false;
    final explicitlyEnabled = _remoteVideoEnabled[peerId];
    if (explicitlyEnabled == false) return false;

    final stream = entry.remoteStream ?? entry.renderer.srcObject;
    final hasVideoTracks =
        stream != null &&
        stream.getVideoTracks().any((track) => track.enabled);
    final hasDimensions =
        entry.renderer.videoWidth > 0 && entry.renderer.videoHeight > 0;

    return hasDimensions || (explicitlyEnabled == true && hasVideoTracks);
  }

  bool get hasPrimaryRemoteVideo {
    if (_directRemotePeerId != null && _peers.containsKey(_directRemotePeerId)) {
      return hasRemoteVideoFor(_directRemotePeerId!);
    }
    for (final peerId in _peers.keys) {
      if (hasRemoteVideoFor(peerId)) return true;
    }
    return false;
  }

  Future<void> initCall({
    required String callId,
    required String currentUserId,
    required bool isCaller,
    required bool isVideo,
    required bool isGroupCall,
    bool isFrontCamera = true,
    bool isMuted = false,
    bool isSpeakerOn = true,
  }) async {
    if (_callId == callId && !_isDisposed) {
      return;
    }

    await disposeCall();
    _isDisposed = false;

    _callId = callId;
    _currentUserId = currentUserId;
    _isCaller = isCaller;
    _isGroupCall = isGroupCall;
    _isVideoEnabled = isVideo;
    _isFrontCamera = isFrontCamera;
    _isMuted = isMuted;
    _isSpeakerOn = isSpeakerOn;

    await _ensureLocalRendererInitialized();

    // Caller initializes local media immediately so camera preview & mic are ready.
    // Callee also initializes local camera preview if video call, or waits until answer.
    if (isCaller || isVideo) {
      unawaited(_ensureLocalMedia());
    }
    if (isCaller) {
      _ensureSignalingSubscription();
    }
  }

  Future<void> _ensureLocalRendererInitialized() async {
    if (_localRendererInitialized) return;
    try {
      await localRenderer.initialize();
      localRenderer.muted = true;
      _localRendererInitialized = true;
    } catch (e) {
      debugPrint('[CallWebRtcService] localRenderer init error: $e');
    }
  }

  Future<void> _ensureLocalMedia() {
    return _localMediaInitFuture ??= _initLocalMediaInternal();
  }

  Future<void> _initLocalMediaInternal() async {
    if (_isDisposed) return;
    await _ensureLocalRendererInitialized();

    if (_localStream != null) {
      _applyLocalTrackStates();
      return;
    }

    final audioConstraints = <String, dynamic>{
      'echoCancellation': true,
      'noiseSuppression': true,
      'autoGainControl': true,
    };

    final videoConstraints = _isVideoEnabled
        ? <String, dynamic>{
            'facingMode': _isFrontCamera ? 'user' : 'environment',
            'width': {'ideal': 640},
            'height': {'ideal': 480},
            'frameRate': {'ideal': 24},
          }
        : false;

    try {
      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': audioConstraints,
        'video': videoConstraints,
      });
    } catch (e) {
      debugPrint('[CallWebRtcService] Primary getUserMedia failed: $e');
      if (_isVideoEnabled) {
        // Fallback to audio-only if camera is unavailable or busy
        try {
          _localStream = await navigator.mediaDevices.getUserMedia({
            'audio': audioConstraints,
            'video': false,
          });
        } catch (audioErr) {
          debugPrint(
            '[CallWebRtcService] Audio fallback getUserMedia failed: $audioErr',
          );
        }
      }
    }

    if (_isDisposed) {
      await _disposeLocalStream();
      return;
    }

    if (_localStream != null) {
      _applyLocalTrackStates();
      localRenderer.srcObject = _localStream;
      localRenderer.muted = true;
      await setSpeakerphoneOn(_isSpeakerOn);
      onStateChanged();
    }
  }

  void _applyLocalTrackStates() {
    final stream = _localStream;
    if (stream == null) return;

    for (final audioTrack in stream.getAudioTracks()) {
      audioTrack.enabled = !_isMuted;
      try {
        Helper.setMicrophoneMute(_isMuted, audioTrack);
      } catch (_) {}
    }

    for (final videoTrack in stream.getVideoTracks()) {
      videoTrack.enabled = _isVideoEnabled;
    }
  }

  /// Called when the local user answers an incoming call.
  Future<void> onLocalUserAnswered() async {
    if (_isDisposed) return;
    await _ensureLocalMedia();
    _ensureSignalingSubscription();
  }

  /// Called whenever the Firestore `CallSession` document updates.
  Future<void> onCallSessionUpdated(CallSession session) async {
    if (_isDisposed || _callId != session.id) return;

    final myId = _currentUserId;
    if (myId == null || myId.isEmpty) return;

    if (!session.isGroupCall) {
      final otherId = myId == session.callerId
          ? session.receiverId
          : session.callerId;
      if (otherId.isNotEmpty) {
        _directRemotePeerId = otherId;
      }
    }

    if (session.status == CallStatus.ended ||
        session.status == CallStatus.declined ||
        session.status == CallStatus.missed) {
      await disposeCall();
      return;
    }

    if (session.status != CallStatus.connected) {
      return;
    }

    // Call is connected -> ensure local media & signaling are active
    await _ensureLocalMedia();
    _ensureSignalingSubscription();

    if (!session.isGroupCall) {
      final remoteId =
          _directRemotePeerId ??
          (myId == session.callerId ? session.receiverId : session.callerId);
      if (remoteId.isEmpty || remoteId == myId) return;

      final entry = await _getOrCreatePeerConnection(remoteId);
      if (_isCaller && !entry.initialOfferSent) {
        entry.initialOfferSent = true;
        await _createAndSendOffer(entry);
        await _sendMediaStateSignal(remoteId);
      }
    } else {
      final activeRemotePeers = session.activeParticipantIds
          .where((id) => id.isNotEmpty && id != myId)
          .toSet();

      // Remove peers that have left the group call
      final departedPeers = _peers.keys
          .where((id) => !activeRemotePeers.contains(id))
          .toList();
      for (final departedId in departedPeers) {
        await _closePeerConnection(departedId);
      }

      _knownActivePeerIds
        ..clear()
        ..addAll(activeRemotePeers);

      // Connect to each active remote participant using deterministic offerer ordering
      for (final peerId in activeRemotePeers) {
        final entry = await _getOrCreatePeerConnection(peerId);
        final shouldInitiateOffer = myId.compareTo(peerId) < 0;
        if (shouldInitiateOffer && !entry.initialOfferSent) {
          entry.initialOfferSent = true;
          await _createAndSendOffer(entry);
          await _sendMediaStateSignal(peerId);
        }
      }
    }
  }

  void _ensureSignalingSubscription() {
    if (_signalsSub != null || _isDisposed) return;
    final callId = _callId;
    final myId = _currentUserId;
    if (callId == null || callId.isEmpty || myId == null || myId.isEmpty) {
      return;
    }

    _signalsSub = _firestore
        .collection('call_sessions')
        .doc(callId)
        .collection('signals')
        .where('targetId', isEqualTo: myId)
        .snapshots()
        .listen(
          (snapshot) {
            final addedDocs = <DocumentSnapshot<Map<String, dynamic>>>[];
            for (final change in snapshot.docChanges) {
              if (change.type == DocumentChangeType.added) {
                final doc = change.doc;
                if (_processedSignalIds.add(doc.id)) {
                  addedDocs.add(doc);
                }
              }
            }
            if (addedDocs.isEmpty) return;

            // Process SDP offers/answers before ICE candidates within the same batch
            addedDocs.sort((a, b) {
              final typeA = a.data()?['type']?.toString() ?? '';
              final typeB = b.data()?['type']?.toString() ?? '';
              final priorityA = (typeA == 'offer' || typeA == 'answer') ? 0 : 1;
              final priorityB = (typeB == 'offer' || typeB == 'answer') ? 0 : 1;
              return priorityA.compareTo(priorityB);
            });

            for (final doc in addedDocs) {
              final data = doc.data();
              if (data == null) continue;
              _signalProcessingChain = _signalProcessingChain.then(
                (_) => _handleIncomingSignal(data),
              );
            }
          },
          onError: (e) {
            debugPrint('[CallWebRtcService] Signals stream error: $e');
          },
        );
  }

  Future<void> _handleIncomingSignal(Map<String, dynamic> data) async {
    if (_isDisposed) return;

    final senderId = data['senderId']?.toString() ?? '';
    final type = data['type']?.toString() ?? '';
    if (senderId.isEmpty || senderId == _currentUserId) return;

    if (!_isGroupCall && _directRemotePeerId == null) {
      _directRemotePeerId = senderId;
    }

    if (type == 'media_state') {
      final videoEnabled = data['videoEnabled'] as bool?;
      final audioMuted = data['audioMuted'] as bool?;
      if (videoEnabled != null) {
        _remoteVideoEnabled[senderId] = videoEnabled;
      }
      if (audioMuted != null) {
        _remoteAudioMuted[senderId] = audioMuted;
      }
      onStateChanged();
      return;
    }

    await _ensureLocalMedia();
    if (_isDisposed) return;

    final entry = await _getOrCreatePeerConnection(senderId);

    try {
      if (type == 'offer') {
        final sdp = data['sdp']?.toString();
        final sdpType = data['sdpType']?.toString() ?? 'offer';
        if (sdp == null || sdp.isEmpty) return;

        final myId = _currentUserId ?? '';
        final isPolite = myId.compareTo(senderId) > 0 || !_isCaller;
        final signalingState = entry.pc.signalingState;
        final offerCollision =
            entry.isMakingOffer ||
            (signalingState != null &&
                signalingState != RTCSignalingState.RTCSignalingStateStable);

        if (offerCollision) {
          if (!isPolite) {
            return;
          }
          try {
            await entry.pc.setLocalDescription(
              RTCSessionDescription('', 'rollback'),
            );
          } catch (_) {}
        }

        await entry.pc.setRemoteDescription(
          RTCSessionDescription(sdp, sdpType),
        );
        entry.remoteDescriptionSet = true;
        await _flushPendingCandidates(entry);

        final answer = await entry.pc.createAnswer({
          'offerToReceiveAudio': 1,
          'offerToReceiveVideo': 1,
        });
        await entry.pc.setLocalDescription(answer);

        await _writeSignal(
          targetId: senderId,
          payload: {
            'type': 'answer',
            'sdp': answer.sdp ?? '',
            'sdpType': answer.type ?? 'answer',
          },
        );
        await _sendMediaStateSignal(senderId);
      } else if (type == 'answer') {
        final sdp = data['sdp']?.toString();
        final sdpType = data['sdpType']?.toString() ?? 'answer';
        if (sdp == null || sdp.isEmpty) return;

        await entry.pc.setRemoteDescription(
          RTCSessionDescription(sdp, sdpType),
        );
        entry.remoteDescriptionSet = true;
        await _flushPendingCandidates(entry);
      } else if (type == 'candidate') {
        final candidateStr = data['candidate']?.toString();
        if (candidateStr == null || candidateStr.isEmpty) return;
        final sdpMid = data['sdpMid']?.toString();
        final sdpMLineIndex = (data['sdpMLineIndex'] as num?)?.toInt();

        final candidate = RTCIceCandidate(
          candidateStr,
          sdpMid,
          sdpMLineIndex,
        );

        if (entry.remoteDescriptionSet) {
          await entry.pc.addCandidate(candidate);
        } else {
          entry.pendingRemoteCandidates.add(candidate);
        }
      }
    } catch (e) {
      debugPrint(
        '[CallWebRtcService] Error handling "$type" from $senderId: $e',
      );
    }
  }

  Future<void> _flushPendingCandidates(_PeerConnectionEntry entry) async {
    if (entry.pendingRemoteCandidates.isEmpty) return;
    final candidates = List<RTCIceCandidate>.from(
      entry.pendingRemoteCandidates,
    );
    entry.pendingRemoteCandidates.clear();

    for (final c in candidates) {
      try {
        await entry.pc.addCandidate(c);
      } catch (e) {
        debugPrint('[CallWebRtcService] addCandidate error: $e');
      }
    }
  }

  Future<_PeerConnectionEntry> _getOrCreatePeerConnection(String peerId) async {
    final existing = _peers[peerId];
    if (existing != null) return existing;

    final renderer = RTCVideoRenderer();
    await renderer.initialize();
    renderer.muted = false;
    renderer.onResize = () {
      if (!_isDisposed) {
        onStateChanged();
      }
    };

    final pc = await createPeerConnection(_rtcConfiguration);
    final entry = _PeerConnectionEntry(
      peerId: peerId,
      pc: pc,
      renderer: renderer,
    );
    _peers[peerId] = entry;

    // Attach existing local tracks
    final localStream = _localStream;
    if (localStream != null) {
      for (final track in localStream.getTracks()) {
        try {
          await pc.addTrack(track, localStream);
        } catch (e) {
          debugPrint('[CallWebRtcService] addTrack error: $e');
        }
      }
    }

    pc.onIceCandidate = (RTCIceCandidate candidate) {
      final candidateStr = candidate.candidate;
      if (_isDisposed || candidateStr == null || candidateStr.isEmpty) return;
      unawaited(
        _writeSignal(
          targetId: peerId,
          payload: {
            'type': 'candidate',
            'candidate': candidateStr,
            'sdpMid': candidate.sdpMid ?? '',
            'sdpMLineIndex': candidate.sdpMLineIndex ?? 0,
          },
        ),
      );
    };

    pc.onTrack = (RTCTrackEvent event) async {
      if (_isDisposed) return;
      if (event.streams.isNotEmpty) {
        final stream = event.streams.first;
        entry.remoteStream = stream;
        entry.renderer.srcObject = stream;
      } else {
        var stream = entry.remoteStream;
        if (stream == null) {
          stream = await createLocalMediaStream('remote_$peerId');
          entry.remoteStream = stream;
        }
        await stream.addTrack(event.track);
        entry.renderer.srcObject = stream;
      }
      if (event.track.kind == 'video') {
        _remoteVideoEnabled.putIfAbsent(peerId, () => true);
      }
      onStateChanged();
    };

    pc.onAddStream = (MediaStream stream) {
      if (_isDisposed) return;
      entry.remoteStream = stream;
      entry.renderer.srcObject = stream;
      if (stream.getVideoTracks().isNotEmpty) {
        _remoteVideoEnabled.putIfAbsent(peerId, () => true);
      }
      onStateChanged();
    };

    pc.onIceConnectionState = (RTCIceConnectionState state) {
      if (_isDisposed) return;
      if (state == RTCIceConnectionState.RTCIceConnectionStateFailed) {
        final myId = _currentUserId ?? '';
        final shouldRestart = _isGroupCall
            ? myId.compareTo(peerId) < 0
            : _isCaller;
        if (shouldRestart) {
          unawaited(_createAndSendOffer(entry, iceRestart: true));
        }
      }
      onStateChanged();
    };

    onStateChanged();
    return entry;
  }

  Future<void> _createAndSendOffer(
    _PeerConnectionEntry entry, {
    bool iceRestart = false,
  }) async {
    if (_isDisposed) return;
    try {
      entry.isMakingOffer = true;
      final offer = await entry.pc.createOffer({
        'offerToReceiveAudio': 1,
        'offerToReceiveVideo': 1,
        if (iceRestart) 'iceRestart': true,
      });
      await entry.pc.setLocalDescription(offer);

      await _writeSignal(
        targetId: entry.peerId,
        payload: {
          'type': 'offer',
          'sdp': offer.sdp ?? '',
          'sdpType': offer.type ?? 'offer',
        },
      );
    } catch (e) {
      debugPrint(
        '[CallWebRtcService] _createAndSendOffer error for ${entry.peerId}: $e',
      );
    } finally {
      entry.isMakingOffer = false;
    }
  }

  Future<void> _sendMediaStateSignal(String targetPeerId) async {
    await _writeSignal(
      targetId: targetPeerId,
      payload: {
        'type': 'media_state',
        'videoEnabled': _isVideoEnabled,
        'audioMuted': _isMuted,
      },
    );
  }

  Future<void> _broadcastMediaState() async {
    final peerIds = _peers.keys.toList();
    if (peerIds.isEmpty && _directRemotePeerId != null) {
      peerIds.add(_directRemotePeerId!);
    }
    for (final peerId in peerIds) {
      await _sendMediaStateSignal(peerId);
    }
  }

  Future<void> _writeSignal({
    required String targetId,
    required Map<String, dynamic> payload,
  }) async {
    final callId = _callId;
    final senderId = _currentUserId;
    if (_isDisposed ||
        callId == null ||
        callId.isEmpty ||
        senderId == null ||
        senderId.isEmpty ||
        targetId.isEmpty) {
      return;
    }

    try {
      await _firestore
          .collection('call_sessions')
          .doc(callId)
          .collection('signals')
          .add({
            'senderId': senderId,
            'targetId': targetId,
            ...payload,
            'createdAt': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      debugPrint('[CallWebRtcService] _writeSignal error: $e');
    }
  }

  /// Toggles microphone mute state on the live audio track(s).
  Future<void> setMuted(bool muted) async {
    _isMuted = muted;
    _applyLocalTrackStates();
    await _broadcastMediaState();
    onStateChanged();
  }

  /// Toggles local camera transmission on/off, upgrading an audio-only stream
  /// with a video track and renegotiating if needed.
  Future<void> setVideoEnabled(bool enabled) async {
    _isVideoEnabled = enabled;

    if (enabled) {
      await _ensureLocalMedia();
      final stream = _localStream;
      if (stream != null && stream.getVideoTracks().isEmpty) {
        // Call started as audio-only; acquire a camera video track and renegotiate
        try {
          final videoStream = await navigator.mediaDevices.getUserMedia({
            'audio': false,
            'video': {
              'facingMode': _isFrontCamera ? 'user' : 'environment',
              'width': {'ideal': 640},
              'height': {'ideal': 480},
              'frameRate': {'ideal': 24},
            },
          });
          final newVideoTracks = videoStream.getVideoTracks();
          if (newVideoTracks.isNotEmpty) {
            final videoTrack = newVideoTracks.first;
            await stream.addTrack(videoTrack);
            localRenderer.srcObject = stream;
            localRenderer.muted = true;

            for (final entry in _peers.values) {
              await entry.pc.addTrack(videoTrack, stream);
              await _createAndSendOffer(entry);
            }
          }
        } catch (e) {
          debugPrint('[CallWebRtcService] Upgrade to video error: $e');
        }
      } else {
        _applyLocalTrackStates();
      }
    } else {
      _applyLocalTrackStates();
    }

    await _broadcastMediaState();
    onStateChanged();
  }

  /// Switches between front and back camera.
  Future<void> flipCamera(bool isFrontCamera) async {
    _isFrontCamera = isFrontCamera;
    final stream = _localStream;
    if (stream == null) return;

    final videoTracks = stream.getVideoTracks();
    if (videoTracks.isEmpty) return;

    final currentTrack = videoTracks.first;
    var switched = false;

    if (!kIsWeb) {
      try {
        switched = await Helper.switchCamera(currentTrack);
      } catch (e) {
        debugPrint('[CallWebRtcService] Helper.switchCamera error: $e');
      }
    }

    if (!switched) {
      try {
        final newVideoStream = await navigator.mediaDevices.getUserMedia({
          'audio': false,
          'video': {
            'facingMode': _isFrontCamera ? 'user' : 'environment',
            'width': {'ideal': 640},
            'height': {'ideal': 480},
            'frameRate': {'ideal': 24},
          },
        });
        final newTracks = newVideoStream.getVideoTracks();
        if (newTracks.isNotEmpty) {
          final newTrack = newTracks.first;
          newTrack.enabled = _isVideoEnabled;

          for (final entry in _peers.values) {
            final senders = await entry.pc.getSenders();
            for (final sender in senders) {
              if (sender.track?.kind == 'video') {
                await sender.replaceTrack(newTrack);
              }
            }
          }

          await stream.removeTrack(currentTrack);
          await currentTrack.stop();
          await stream.addTrack(newTrack);
          localRenderer.srcObject = stream;
          localRenderer.muted = true;
        }
      } catch (e) {
        debugPrint('[CallWebRtcService] Fallback flipCamera error: $e');
      }
    }

    onStateChanged();
  }

  /// Configures speakerphone output on native platforms.
  Future<void> setSpeakerphoneOn(bool enabled) async {
    _isSpeakerOn = enabled;
    if (kIsWeb) return;
    try {
      await Helper.setSpeakerphoneOn(enabled);
    } catch (e) {
      debugPrint('[CallWebRtcService] setSpeakerphoneOn error: $e');
    }
  }

  Future<void> _closePeerConnection(String peerId) async {
    final entry = _peers.remove(peerId);
    _remoteVideoEnabled.remove(peerId);
    _remoteAudioMuted.remove(peerId);
    if (entry == null) return;

    try {
      entry.renderer.srcObject = null;
      await entry.renderer.dispose();
    } catch (_) {}

    try {
      await entry.remoteStream?.dispose();
    } catch (_) {}

    try {
      await entry.pc.close();
      await entry.pc.dispose();
    } catch (_) {}

    onStateChanged();
  }

  Future<void> _disposeLocalStream() async {
    final stream = _localStream;
    _localStream = null;
    _localMediaInitFuture = null;

    if (_localRendererInitialized) {
      try {
        localRenderer.srcObject = null;
      } catch (_) {}
    }

    if (stream != null) {
      try {
        for (final track in stream.getTracks()) {
          await track.stop();
        }
        await stream.dispose();
      } catch (_) {}
    }
  }

  /// Releases all media streams, peer connections, and signaling listeners for the call.
  Future<void> disposeCall() async {
    _isDisposed = true;
    _callId = null;
    _directRemotePeerId = null;
    _knownActivePeerIds.clear();
    _processedSignalIds.clear();

    final sub = _signalsSub;
    _signalsSub = null;
    await sub?.cancel();

    final peerIds = _peers.keys.toList();
    for (final peerId in peerIds) {
      await _closePeerConnection(peerId);
    }
    _peers.clear();
    _remoteVideoEnabled.clear();
    _remoteAudioMuted.clear();

    await _disposeLocalStream();
  }

  Future<void> dispose() async {
    await disposeCall();
    if (_localRendererInitialized) {
      _localRendererInitialized = false;
      try {
        await localRenderer.dispose();
      } catch (_) {}
    }
  }
}
