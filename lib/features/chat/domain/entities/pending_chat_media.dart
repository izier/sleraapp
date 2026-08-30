import 'dart:io';

class PendingChatMedia {
  const PendingChatMedia({
    required this.file,
    this.isVideo = false,
    this.isViewOnce = false,
    this.ephemeralSeconds,
    this.durationSeconds,
    this.isMuted = false,
    this.startSeconds,
    this.endSeconds,
  });

  final File file;
  final bool isVideo;
  final bool isViewOnce;
  final int? ephemeralSeconds;
  final double? durationSeconds;
  final bool isMuted;
  final double? startSeconds;
  final double? endSeconds;

  PendingChatMedia copyWith({
    File? file,
    bool? isVideo,
    bool? isViewOnce,
    int? ephemeralSeconds,
    double? durationSeconds,
    bool? isMuted,
    double? startSeconds,
    double? endSeconds,
    bool clearEphemeral = false,
  }) {
    return PendingChatMedia(
      file: file ?? this.file,
      isVideo: isVideo ?? this.isVideo,
      isViewOnce: clearEphemeral ? false : (isViewOnce ?? this.isViewOnce),
      ephemeralSeconds: clearEphemeral ? null : (ephemeralSeconds ?? this.ephemeralSeconds),
      durationSeconds: durationSeconds ?? this.durationSeconds,
      isMuted: isMuted ?? this.isMuted,
      startSeconds: startSeconds ?? this.startSeconds,
      endSeconds: endSeconds ?? this.endSeconds,
    );
  }
}
