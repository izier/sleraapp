import 'dart:io';
import 'package:flutter/foundation.dart';

class PendingChatMedia {
  const PendingChatMedia({
    this.file,
    this.bytes,
    this.fileName,
    this.isVideo = false,
    this.isViewOnce = false,
    this.ephemeralSeconds,
    this.durationSeconds,
    this.isMuted = false,
    this.startSeconds,
    this.endSeconds,
  });

  final File? file;
  final Uint8List? bytes;
  final String? fileName;
  final bool isVideo;
  final bool isViewOnce;
  final int? ephemeralSeconds;
  final double? durationSeconds;
  final bool isMuted;
  final double? startSeconds;
  final double? endSeconds;

  String get path => file?.path ?? '';

  Future<Uint8List> getBytes() async {
    if (bytes != null && bytes!.isNotEmpty) {
      return bytes!;
    }
    if (file != null) {
      return await file!.readAsBytes();
    }
    return Uint8List(0);
  }

  PendingChatMedia copyWith({
    File? file,
    Uint8List? bytes,
    String? fileName,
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
      bytes: bytes ?? this.bytes,
      fileName: fileName ?? this.fileName,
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
