import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';

class ProfilePictureViewerPage extends StatefulWidget {
  const ProfilePictureViewerPage({
    super.key,
    required this.imageUrl,
    required this.title,
    this.heroTag,
  });

  final String imageUrl;
  final String title;
  final String? heroTag;

  static void show(
    BuildContext context, {
    required String imageUrl,
    required String title,
    String? heroTag,
  }) {
    Navigator.of(context).push<void>(
      PageRouteBuilder(
        opaque: false,
        barrierColor: AppColors.bgDark,
        pageBuilder: (routeContext, animation, secondaryAnimation) =>
            ProfilePictureViewerPage(
              imageUrl: imageUrl,
              title: title,
              heroTag: heroTag,
            ),
        transitionsBuilder:
            (routeContext, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
      ),
    );
  }

  @override
  State<ProfilePictureViewerPage> createState() =>
      _ProfilePictureViewerPageState();
}

class _ProfilePictureViewerPageState extends State<ProfilePictureViewerPage> {
  bool _isSaving = false;

  Future<void> _saveToPhotos() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context)!;

    try {
      File? file;
      if (widget.imageUrl.startsWith('http')) {
        file = await DefaultCacheManager().getSingleFile(widget.imageUrl);
      } else {
        file = File(widget.imageUrl);
      }

      if (await file.exists()) {
        final perm = await PhotoManager.requestPermissionExtend();
        if (perm.isAuth || perm.hasAccess) {
          await PhotoManager.editor.saveImageWithPath(
            file.path,
            title: 'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg',
          );
          if (mounted) {
            messenger.showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(
                      CupertinoIcons.checkmark_alt,
                      color: AppColors.textOnPrimary,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(t.savedToPhotos),
                  ],
                ),
                duration: const Duration(seconds: 2),
              ),
            );
          }
        } else {
          if (mounted) {
            messenger.showSnackBar(
              SnackBar(content: Text(t.storagePermissionDenied)),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(t.failedToSaveMedia(e.toString()))),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _shareImage() async {
    try {
      File? file;
      if (widget.imageUrl.startsWith('http')) {
        file = await DefaultCacheManager().getSingleFile(widget.imageUrl);
      } else {
        file = File(widget.imageUrl);
      }

      if (await file.exists()) {
        await SharePlus.instance.share(
          ShareParams(files: [XFile(file.path)], subject: widget.title),
        );
      } else {
        await SharePlus.instance.share(
          ShareParams(text: widget.imageUrl, subject: widget.title),
        );
      }
    } catch (_) {
      SharePlus.instance.share(ShareParams(text: widget.imageUrl));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final isNetwork = widget.imageUrl.startsWith('http');
    final tag = widget.heroTag ?? widget.imageUrl;

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: AppColors.overlayDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back, color: AppColors.textOnDark),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          widget.title,
          style: AppTypography.headline.copyWith(color: AppColors.textOnDark),
        ),
        actions: [
          IconButton(
            icon: _isSaving
                ? const AppleLoadingIndicator(size: 18, color: AppColors.textOnDark)
                : const Icon(
                    CupertinoIcons.arrow_down_to_line,
                    color: AppColors.textOnDark,
                  ),
            tooltip: t.savedToPhotos,
            onPressed: _saveToPhotos,
          ),
          IconButton(
            icon: const Icon(CupertinoIcons.share, color: AppColors.textOnDark),
            tooltip: t.shareAction,
            onPressed: _shareImage,
          ),
        ],
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 4.0,
          clipBehavior: Clip.none,
          child: Hero(
            tag: tag,
            child: isNetwork
                ? CachedNetworkImage(
                    imageUrl: widget.imageUrl,
                    fit: BoxFit.contain,
                    placeholder: (context, url) =>
                        const Center(child: AppleLoadingIndicator(size: 32)),
                    errorWidget: (context, url, error) => const Center(
                      child: Icon(
                        CupertinoIcons.photo,
                        size: 64,
                        color: AppColors.textTertiaryDark,
                      ),
                    ),
                  )
                : Image.file(
                    File(widget.imageUrl),
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Center(
                      child: Icon(
                        CupertinoIcons.photo,
                        size: 64,
                        color: AppColors.textTertiaryDark,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
