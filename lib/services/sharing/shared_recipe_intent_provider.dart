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
