import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/config/cloud_functions_config.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/feedback/slera_toast.dart';

class ShareCardService {
  const ShareCardService();

  static bool _isSharing = false;

  static String buildShareUrl({required String id, String type = 'recipe'}) {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return '';
    final endpoint = CloudFunctionsConfig.endpoint('rendersharecard');
    return '$endpoint?id=${Uri.encodeComponent(cleanId)}&type=${Uri.encodeComponent(type)}';
  }

  static Future<void> shareRecipe(
    BuildContext context, {
    required String recipeId,
    required String recipeTitle,
  }) async {
    if (_isSharing) return;
    _isSharing = true;

    final shareUrl = buildShareUrl(id: recipeId, type: 'recipe');
    final message = 'Check out "$recipeTitle" on Slera!\n$shareUrl';

    try {
      final box = context.findRenderObject() as RenderBox?;
      final sharePositionOrigin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : null;

      await SharePlus.instance.share(
        ShareParams(
          text: message,
          subject: recipeTitle,
          sharePositionOrigin: sharePositionOrigin,
        ),
      );
    } catch (e) {
      debugPrint('shareRecipe failed, copying to clipboard: $e');
      await Clipboard.setData(ClipboardData(text: shareUrl));
      if (context.mounted) {
        SleraToast.success(context, 'Recipe link copied to clipboard');
      }
    } finally {
      _isSharing = false;
    }
  }

  static Future<void> sharePlate(
    BuildContext context, {
    required String plateId,
    String? recipeTitle,
    required String authorName,
    String? caption,
  }) async {
    if (_isSharing) return;
    _isSharing = true;

    final shareUrl = buildShareUrl(id: plateId, type: 'post');
    final cleanRecipe = recipeTitle?.trim() ?? '';
    final cleanCaption = caption?.trim() ?? '';
    final subject = cleanRecipe.isNotEmpty
        ? '$cleanRecipe — $authorName'
        : authorName;
    final message = cleanRecipe.isNotEmpty
        ? '$authorName shared about "$cleanRecipe" on Slera!\n$shareUrl'
        : (cleanCaption.isNotEmpty
              ? '$authorName on Slera: "$cleanCaption"\n$shareUrl'
              : '$authorName posted on Slera!\n$shareUrl');

    try {
      final box = context.findRenderObject() as RenderBox?;
      final sharePositionOrigin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : null;

      await SharePlus.instance.share(
        ShareParams(
          text: message,
          subject: subject,
          sharePositionOrigin: sharePositionOrigin,
        ),
      );
    } catch (e) {
      debugPrint('sharePost failed, copying to clipboard: $e');
      await Clipboard.setData(ClipboardData(text: shareUrl));
      if (context.mounted) {
        SleraToast.success(context, 'Post link copied to clipboard');
      }
    } finally {
      _isSharing = false;
    }
  }

  static Future<void> shareBite(
    BuildContext context, {
    required String biteId,
    required String caption,
  }) async {
    if (_isSharing) return;
    _isSharing = true;

    final shareUrl = buildShareUrl(id: biteId, type: 'bite');
    final message = 'Watch this Bite on Slera: "$caption"\n$shareUrl';

    try {
      final box = context.findRenderObject() as RenderBox?;
      final sharePositionOrigin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : null;

      await SharePlus.instance.share(
        ShareParams(
          text: message,
          subject: caption,
          sharePositionOrigin: sharePositionOrigin,
        ),
      );
    } catch (e) {
      debugPrint('shareBite failed, copying to clipboard: $e');
      await Clipboard.setData(ClipboardData(text: shareUrl));
      if (context.mounted) {
        SleraToast.success(context, 'Bite link copied to clipboard');
      }
    } finally {
      _isSharing = false;
    }
  }

  static Future<void> shareStoryImage(
    BuildContext context, {
    required Uint8List imageBytes,
    required String title,
    String? caption,
  }) async {
    if (_isSharing) return;
    _isSharing = true;

    try {
      final box = context.findRenderObject() as RenderBox?;
      final sharePositionOrigin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : null;

      final tempDir = await getTemporaryDirectory();
      final fileName = 'slera_story_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(imageBytes);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: caption ?? title,
          subject: title,
          sharePositionOrigin: sharePositionOrigin,
        ),
      );
    } catch (e) {
      debugPrint('shareStoryImage failed: $e');
    } finally {
      _isSharing = false;
    }
  }

  static Future<void> shareHouseholdInvite(
    BuildContext context, {
    required String householdId,
    required String householdName,
  }) async {
    if (_isSharing) return;
    _isSharing = true;

    final message =
        'Join my kitchen household "$householdName" on Slera!\n'
        'Household Code: $householdId\n'
        'https://slera.app/household/join?id=$householdId';

    try {
      final box = context.findRenderObject() as RenderBox?;
      final sharePositionOrigin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : null;

      await SharePlus.instance.share(
        ShareParams(
          text: message,
          subject: 'Join $householdName on Slera',
          sharePositionOrigin: sharePositionOrigin,
        ),
      );
    } catch (e) {
      debugPrint('shareHouseholdInvite failed, falling back to clipboard: $e');
      await Clipboard.setData(ClipboardData(text: message));
      if (context.mounted) {
        final t = AppLocalizations.of(context);
        SleraToast.success(
          context,
          t?.householdCodeCopied ?? 'Household code copied to clipboard',
        );
      }
    } finally {
      _isSharing = false;
    }
  }
}
