import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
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
    if (_isSaving || kIsWeb) return;
    setState(() => _isSaving = true);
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
            SleraToast.success(context, t.savedToPhotos);
          }
        } else {
          if (mounted) {
            SleraToast.warning(context, t.storagePermissionDenied);
          }
        }
      }
    } catch (e) {
      if (mounted) {
        SleraToast.error(context, t.failedToSaveMedia(e.toString()));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _shareImage() async {
    try {
      if (kIsWeb) {
        await SharePlus.instance.share(
          ShareParams(text: widget.imageUrl, subject: widget.title),
        );
        return;
      }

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
    final isMediumUp = SleraBreakpoints.of(context).isMediumUp;

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: AppColors.overlayDark,
        surfaceTintColor: AppColors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        leadingWidth: SleraBackButton.appBarLeadingWidth,
        leading: SleraBackButton(
          color: AppColors.textOnDark,
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          widget.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.headline.copyWith(color: AppColors.textOnDark),
        ),
        actions: [
          if (!kIsWeb) ...[
            if (_isSaving)
              const SizedBox(
                width: 44,
                height: 44,
                child: Center(
                  child: AppleLoadingIndicator(
                    size: 18,
                    color: AppColors.textOnDark,
                  ),
                ),
              )
            else
              SleraIconButton.tonal(
                appIcon: AppIcons.cloudDownload,
                color: AppColors.overlayMid,
                iconColor: AppColors.textOnDark,
                tooltip: t.savedToPhotos,
                onPressed: _saveToPhotos,
              ),
            const SizedBox(width: AppSpacing.sm),
          ],
          SleraIconButton.tonal(
            appIcon: AppIcons.share,
            color: AppColors.overlayMid,
            iconColor: AppColors.textOnDark,
            tooltip: t.shareAction,
            onPressed: _shareImage,
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxViewportWidth = isMediumUp
                  ? constraints.maxWidth.clamp(0.0, 680.0)
                  : constraints.maxWidth;
              final maxViewportHeight = isMediumUp
                  ? constraints.maxHeight.clamp(0.0, 680.0)
                  : constraints.maxHeight;

              return ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: maxViewportWidth,
                  maxHeight: maxViewportHeight,
                ),
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4.0,
                  clipBehavior: Clip.hardEdge,
                  child: Hero(
                    tag: tag,
                    child: isNetwork
                        ? CachedNetworkImage(
                            imageUrl: widget.imageUrl,
                            fit: BoxFit.contain,
                            placeholder: (context, url) => const Center(
                              child: AppleLoadingIndicator(
                                size: 32,
                                color: AppColors.textOnDark,
                              ),
                            ),
                            errorWidget: (context, url, error) => const Center(
                              child: AppIcon(
                                AppIcons.gallery,
                                size: 64,
                                color: AppColors.textTertiaryDark,
                              ),
                            ),
                          )
                        : (!kIsWeb
                              ? Image.file(
                                  File(widget.imageUrl),
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Center(
                                        child: AppIcon(
                                          AppIcons.gallery,
                                          size: 64,
                                          color: AppColors.textTertiaryDark,
                                        ),
                                      ),
                                )
                              : const Center(
                                  child: AppIcon(
                                    AppIcons.gallery,
                                    size: 64,
                                    color: AppColors.textTertiaryDark,
                                  ),
                                )),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
