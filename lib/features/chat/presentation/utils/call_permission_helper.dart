import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';

/// Helper to check and request permissions before initiating or joining audio/video calls.
class CallPermissionHelper {
  const CallPermissionHelper._();

  /// Requests necessary call permissions.
  /// Audio calls require microphone permission.
  /// Video calls require both microphone and camera permissions.
  static Future<bool> requestCallPermissions({
    required BuildContext context,
    required bool isVideo,
  }) async {
    // Browsers handle WebRTC media device permissions natively via the browser prompt.
    if (kIsWeb) return true;

    try {
      // 1. Microphone check & request
      var micStatus = await Permission.microphone.status;
      if (!micStatus.isGranted) {
        micStatus = await Permission.microphone.request();
      }

      if (micStatus.isPermanentlyDenied) {
        if (context.mounted) {
          await _showPermissionDeniedDialog(context: context, isVideo: false);
        }
        return false;
      }

      if (!micStatus.isGranted) {
        return false;
      }

      // 2. Camera check & request (only for video calls)
      if (isVideo) {
        var camStatus = await Permission.camera.status;
        if (!camStatus.isGranted) {
          camStatus = await Permission.camera.request();
        }

        if (camStatus.isPermanentlyDenied) {
          if (context.mounted) {
            await _showPermissionDeniedDialog(context: context, isVideo: true);
          }
          return false;
        }

        if (!camStatus.isGranted) {
          return false;
        }
      }

      return true;
    } catch (e) {
      debugPrint('[CallPermissionHelper] Error requesting permissions: $e');
      return false;
    }
  }

  static Future<void> _showPermissionDeniedDialog({
    required BuildContext context,
    required bool isVideo,
  }) async {
    final t = AppLocalizations.of(context);
    if (t == null) return;

    final confirmed = await AdaptiveDialog.showConfirmation(
      context: context,
      title: isVideo
          ? t.callCameraPermissionRequired
          : t.callMicrophonePermissionRequired,
      message: isVideo
          ? t.callCameraPermissionExplanation
          : t.callMicrophonePermissionExplanation,
      confirmText: t.openSettings,
      cancelText: t.cancel,
    );

    if (confirmed == true) {
      await openAppSettings();
    }
  }
}
