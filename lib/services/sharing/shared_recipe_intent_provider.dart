import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

final sharedRecipeIntentProvider =
    NotifierProvider<SharedRecipeIntentController, String?>(
      SharedRecipeIntentController.new,
    );

class SharedRecipeIntentController extends Notifier<String?> {
  StreamSubscription<List<SharedMediaFile>>? _subscription;

  @override
  String? build() {
    if (!_supportsReceiveSharingIntent) return null;

    _subscription = ReceiveSharingIntent.instance.getMediaStream().listen(
      _handleSharedMedia,
      onError: (_) {},
    );
    _loadInitialMedia();
    ref.onDispose(() => _subscription?.cancel());
    return null;
  }

  void consume() {
    state = null;
  }

  Future<void> _loadInitialMedia() async {
    final media = await ReceiveSharingIntent.instance.getInitialMedia();
    _handleSharedMedia(media);
    await ReceiveSharingIntent.instance.reset();
  }

  void _handleSharedMedia(List<SharedMediaFile> media) {
    if (media.isEmpty) return;

    // Preserve local video/image file paths when shared from Gallery/TikTok/WhatsApp
    // instead of discarding the file path in favor of an empty/short message.
    for (final item in media) {
      final path = item.path.trim();
      if (path.isNotEmpty &&
          (item.type == SharedMediaType.video ||
              item.type == SharedMediaType.image ||
              item.type == SharedMediaType.file)) {
        state = path;
        return;
      }
    }

    final input = media
        .map(
          (item) => item.message?.trim().isNotEmpty == true
              ? item.message!.trim()
              : item.path.trim(),
        )
        .where((value) => value.isNotEmpty)
        .join('\n')
        .trim();

    if (input.isEmpty) return;
    state = input;
  }

  bool get _supportsReceiveSharingIntent {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }
}
