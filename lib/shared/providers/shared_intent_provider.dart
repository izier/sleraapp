import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

final sharedIntentProvider = StreamProvider<String?>((ref) {
  if (kIsWeb) return Stream.value(null);

  return ReceiveSharingIntent.instance.getMediaStream().map((value) {
    if (value.isNotEmpty) {
      return value.first.path;
    }
    return null;
  });
});

final initialSharedIntentProvider = FutureProvider<String?>((ref) async {
  if (kIsWeb) return null;

  final value = await ReceiveSharingIntent.instance.getInitialMedia();
  if (value.isNotEmpty) {
    return value.first.path;
  }
  return null;
});
