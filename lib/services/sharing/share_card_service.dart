import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/config/cloud_functions_config.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/utils/web_download_helper.dart';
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

  /// Resolves the [ImageProvider] used by `RecipeImage` for [photoUrl],
  /// returning `null` when [photoUrl] is empty.
  static ImageProvider? resolveStoryImageProvider(
    String? photoUrl, {
    int memCacheWidth = 1080,
  }) {
    final cleanUrl = photoUrl?.trim();
    if (cleanUrl == null || cleanUrl.isEmpty) return null;
    final ImageProvider baseProvider;
    if (!kIsWeb &&
        !cleanUrl.startsWith('http') &&
        !cleanUrl.startsWith('blob:')) {
      baseProvider = FileImage(File(cleanUrl));
    } else if (kIsWeb &&
        (cleanUrl.startsWith('blob:') || cleanUrl.startsWith('data:'))) {
      baseProvider = NetworkImage(cleanUrl);
    } else {
      baseProvider = CachedNetworkImageProvider(cleanUrl);
    }
    return ResizeImage.resizeIfNeeded(memCacheWidth, null, baseProvider);
  }

  /// Preloads [photoUrl] into Flutter's image cache before `toImage()` capture,
  /// failing safely on broken URLs or slow networks.
  static Future<bool> preloadImageIfPresent(
    BuildContext context,
    String? photoUrl, {
    int memCacheWidth = 1080,
    Duration timeout = const Duration(seconds: 6),
    Future<void> Function(ImageProvider provider, BuildContext context)?
    precacher,
  }) async {
    final provider = resolveStoryImageProvider(
      photoUrl,
      memCacheWidth: memCacheWidth,
    );
    if (provider == null) return true;

    var failed = false;
    try {
      final future = precacher != null
          ? precacher(provider, context)
          : precacheImage(
              provider,
              context,
              onError: (_, _) {
                failed = true;
              },
            );
      await future.timeout(
        timeout,
        onTimeout: () {
          failed = true;
        },
      );
    } catch (_) {
      failed = true;
    }
    return !failed;
  }

  /// Preloads the dish photo (if present), awaits a painted frame, and exports
  /// the [RepaintBoundary] referenced by [repaintKey] as PNG bytes so exported
  /// 9:16 Story cards never render blank image placeholders.
  static Future<Uint8List?> captureCookCardPng({
    required BuildContext context,
    required GlobalKey repaintKey,
    String? photoUrl,
    double pixelRatio = 3.0,
    int memCacheWidth = 1080,
    Duration imageTimeout = const Duration(seconds: 6),
    Duration renderTimeout = const Duration(seconds: 8),
    Future<void> Function(ImageProvider provider, BuildContext context)?
    precacher,
    Future<void> Function()? frameWaiter,
  }) async {
    await preloadImageIfPresent(
      context,
      photoUrl,
      memCacheWidth: memCacheWidth,
      timeout: imageTimeout,
      precacher: precacher,
    );
    if (!context.mounted) return null;

    if (frameWaiter != null) {
      await frameWaiter();
    } else {
      WidgetsBinding.instance.scheduleFrame();
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!context.mounted) return null;

    final renderObject = repaintKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) return null;
    if (frameWaiter == null && renderObject.debugNeedsPaint) {
      WidgetsBinding.instance.scheduleFrame();
      await WidgetsBinding.instance.endOfFrame;
      if (!context.mounted || renderObject.debugNeedsPaint) return null;
    }

    ui.Image? image;
    try {
      image = await renderObject
          .toImage(pixelRatio: pixelRatio)
          .timeout(renderTimeout);
      final byteData = await image
          .toByteData(format: ui.ImageByteFormat.png)
          .timeout(renderTimeout);
      return byteData?.buffer.asUint8List();
    } on TimeoutException {
      return null;
    } finally {
      image?.dispose();
    }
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

  static Future<bool> shareStoryImage(
    BuildContext context, {
    required Uint8List imageBytes,
    required String title,
    String? caption,
    Future<Directory> Function()? tempDirProvider,
    Future<void> Function(ShareParams params)? shareInvoker,
    Future<ShareResult> Function(ShareParams params)? shareResultInvoker,
    bool Function({
      required Uint8List bytes,
      required String fileName,
      required String mimeType,
    })?
    webDownloadInvoker,
    bool? isWebOverride,
    Duration webShareTimeout = const Duration(seconds: 4),
  }) async {
    if (_isSharing) return false;
    _isSharing = true;

    try {
      final box = context.findRenderObject() as RenderBox?;
      final sharePositionOrigin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : null;

      final fileName = 'slera_story_${DateTime.now().millisecondsSinceEpoch}.png';
      final isWeb = isWebOverride ?? kIsWeb;

      if (isWeb && tempDirProvider == null) {
        final downloader = webDownloadInvoker ?? triggerWebFileDownload;
        if (shareInvoker == null && shareResultInvoker == null) {
          return downloader(
            bytes: imageBytes,
            fileName: fileName,
            mimeType: 'image/png',
          );
        }

        final params = ShareParams(
          files: [
            XFile.fromData(
              imageBytes,
              mimeType: 'image/png',
              name: fileName,
            ),
          ],
          text: caption ?? title,
          subject: title,
          sharePositionOrigin: sharePositionOrigin,
        );
        try {
          if (shareResultInvoker != null) {
            final result = await shareResultInvoker(
              params,
            ).timeout(webShareTimeout);
            if (result.status == ShareResultStatus.unavailable) {
              return downloader(
                bytes: imageBytes,
                fileName: fileName,
                mimeType: 'image/png',
              );
            }
          } else {
            await shareInvoker!(params).timeout(webShareTimeout);
          }
          return true;
        } catch (_) {
          return downloader(
            bytes: imageBytes,
            fileName: fileName,
            mimeType: 'image/png',
          );
        }
      }

      final tempDir = tempDirProvider != null
          ? await tempDirProvider()
          : await getTemporaryDirectory();
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(imageBytes);

      final params = ShareParams(
        files: [XFile(file.path)],
        text: caption ?? title,
        subject: title,
        sharePositionOrigin: sharePositionOrigin,
      );
      if (shareResultInvoker != null) {
        await shareResultInvoker(params);
      } else if (shareInvoker != null) {
        await shareInvoker(params);
      } else {
        await SharePlus.instance.share(params);
      }
      return true;
    } catch (e) {
      debugPrint('shareStoryImage failed: $e');
      return false;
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
        'https://slera.web.app/household/join?id=$householdId';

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
