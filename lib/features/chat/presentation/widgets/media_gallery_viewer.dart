import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../shared/widgets/menus/slera_menu_item.dart';
import '../providers/chat_provider.dart';
import 'chat_emoji_picker_sheet.dart';

class ChatMediaItem {
  const ChatMediaItem({
    required this.url,
    this.thumbnailUrl,
    this.isVideo = false,
    this.caption,
    this.senderName,
    this.timestamp,
    this.messageId,
    this.isMe = false,
    this.isPinned = false,
  });

  final String url;
  final String? thumbnailUrl;
  final bool isVideo;
  final String? caption;
  final String? senderName;
  final DateTime? timestamp;
  final String? messageId;
  final bool isMe;
  final bool isPinned;

  ChatMediaItem copyWith({
    String? url,
    String? thumbnailUrl,
    bool? isVideo,
    String? caption,
    String? senderName,
    DateTime? timestamp,
    String? messageId,
    bool? isMe,
    bool? isPinned,
  }) {
    return ChatMediaItem(
      url: url ?? this.url,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      isVideo: isVideo ?? this.isVideo,
      caption: caption ?? this.caption,
      senderName: senderName ?? this.senderName,
      timestamp: timestamp ?? this.timestamp,
      messageId: messageId ?? this.messageId,
      isMe: isMe ?? this.isMe,
      isPinned: isPinned ?? this.isPinned,
    );
  }
}

class MediaGalleryViewer extends ConsumerStatefulWidget {
  const MediaGalleryViewer({
    super.key,
    this.mediaItems = const [],
    this.imageUrls = const [],
    this.initialIndex = 0,
    this.senderNames,
    this.timestamps,
    this.isSharingRestricted = false,
    this.onGoToMessage,
    this.onDeleteMessage,
    this.onReply,
    this.onEdit,
    this.onReact,
    this.onPinToggle,
    this.onForward,
    this.onDeleteForMe,
    this.onDeleteForEveryone,
  });

  final List<ChatMediaItem> mediaItems;
  final List<String> imageUrls;
  final int initialIndex;
  final List<String>? senderNames;
  final List<DateTime>? timestamps;
  final bool isSharingRestricted;
  final ValueChanged<int>? onGoToMessage;
  final ValueChanged<int>? onDeleteMessage;
  final ValueChanged<int>? onReply;
  final ValueChanged<int>? onEdit;
  final void Function(int index, String emoji)? onReact;
  final ValueChanged<int>? onPinToggle;
  final ValueChanged<int>? onForward;
  final ValueChanged<int>? onDeleteForMe;
  final ValueChanged<int>? onDeleteForEveryone;

  static void show(
    BuildContext context, {
    List<ChatMediaItem>? mediaItems,
    List<String>? imageUrls,
    int initialIndex = 0,
    List<String>? senderNames,
    List<DateTime>? timestamps,
    bool isSharingRestricted = false,
    ValueChanged<int>? onGoToMessage,
    ValueChanged<int>? onDeleteMessage,
    ValueChanged<int>? onReply,
    ValueChanged<int>? onEdit,
    void Function(int index, String emoji)? onReact,
    ValueChanged<int>? onPinToggle,
    ValueChanged<int>? onForward,
    ValueChanged<int>? onDeleteForMe,
    ValueChanged<int>? onDeleteForEveryone,
  }) {
    final resolvedItems = mediaItems != null && mediaItems.isNotEmpty
        ? mediaItems
        : (imageUrls ?? []).asMap().entries.map((entry) {
            final idx = entry.key;
            final url = entry.value;
            final isVid = url.endsWith('.mp4') ||
                url.endsWith('.mov') ||
                url.endsWith('.webm');
            return ChatMediaItem(
              url: url,
              isVideo: isVid,
              senderName: senderNames != null && idx < senderNames.length
                  ? senderNames[idx]
                  : null,
              timestamp: timestamps != null && idx < timestamps.length
                  ? timestamps[idx]
                  : null,
            );
          }).toList();

    if (resolvedItems.isEmpty) return;

    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: AppColors.bgDark,
        pageBuilder: (context, _, _) => MediaGalleryViewer(
          mediaItems: resolvedItems,
          initialIndex: initialIndex,
          isSharingRestricted: isSharingRestricted,
          onGoToMessage: onGoToMessage,
          onDeleteMessage: onDeleteMessage,
          onReply: onReply,
          onEdit: onEdit,
          onReact: onReact,
          onPinToggle: onPinToggle,
          onForward: onForward,
          onDeleteForMe: onDeleteForMe,
          onDeleteForEveryone: onDeleteForEveryone,
        ),
      ),
    );
  }

  @override
  ConsumerState<MediaGalleryViewer> createState() => _MediaGalleryViewerState();
}

class _MediaGalleryViewerState extends ConsumerState<MediaGalleryViewer> {
  late final PageController _pageController;
  late int _currentIndex;
  bool _showControls = true;
  bool _isZoomed = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(
      0,
      widget.mediaItems.isNotEmpty ? widget.mediaItems.length - 1 : 0,
    );
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
  }

  String _formatTimestamp(DateTime? dt) {
    if (dt == null) return '';
    final now = DateTime.now();
    final isToday = dt.year == now.year && dt.month == now.month && dt.day == now.day;
    final timeStr = DateFormat.jm().format(dt);
    if (isToday) return 'Today at $timeStr';
    final isYesterday = dt.year == now.year &&
        dt.month == now.month &&
        dt.day == now.subtract(const Duration(days: 1)).day;
    if (isYesterday) return 'Yesterday at $timeStr';
    return '${DateFormat.MMMd().format(dt)} at $timeStr';
  }

  Future<void> _saveMediaToGallery(ChatMediaItem item) async {
    final t = AppLocalizations.of(context)!;
    try {
      SleraToast.loading(context, t.savingToGalleryWait);

      File? fileToSave;
      if (item.url.startsWith('http')) {
        final fileInfo = await DefaultCacheManager().getFileFromCache(item.url);
        fileToSave = fileInfo?.file ?? await DefaultCacheManager().getSingleFile(item.url);
      } else {
        fileToSave = File(item.url);
      }

      if (await fileToSave.exists()) {
        final perm = await PhotoManager.requestPermissionExtend();
        if (perm.isAuth || perm.hasAccess) {
          if (item.isVideo) {
            await PhotoManager.editor.saveVideo(fileToSave);
          } else {
            await PhotoManager.editor.saveImageWithPath(
              fileToSave.path,
              title: 'slera_${DateTime.now().millisecondsSinceEpoch}.jpg',
            );
          }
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
    }
  }

  Future<void> _shareMedia(ChatMediaItem item) async {
    try {
      File? fileToShare;
      if (item.url.startsWith('http')) {
        final fileInfo = await DefaultCacheManager().getFileFromCache(item.url);
        fileToShare = fileInfo?.file ?? await DefaultCacheManager().getSingleFile(item.url);
      } else {
        fileToShare = File(item.url);
      }

      if (await fileToShare.exists()) {
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(fileToShare.path)],
            subject: item.caption ?? 'Shared Media',
          ),
        );
      } else {
        await SharePlus.instance.share(
          ShareParams(text: item.url, subject: item.caption ?? 'Shared Media'),
        );
      }
    } catch (_) {
      SharePlus.instance.share(ShareParams(text: item.url));
    }
  }

  Future<void> _copyImage(ChatMediaItem item) async {
    final t = AppLocalizations.of(context)!;
    try {
      File? file;
      if (item.url.startsWith('http')) {
        file = await DefaultCacheManager().getSingleFile(item.url);
      } else {
        file = File(item.url);
      }
      if (await file.exists()) {
        ref.read(copiedChatImageProvider.notifier).state = file.path;
        await Clipboard.setData(ClipboardData(text: file.path));
        if (mounted) {
          SleraToast.success(context, t.imageCopied);
        }
      } else {
        ref.read(copiedChatImageProvider.notifier).state = item.url;
        await Clipboard.setData(ClipboardData(text: item.url));
        if (mounted) {
          SleraToast.success(context, t.imageCopied);
        }
      }
    } catch (_) {
      ref.read(copiedChatImageProvider.notifier).state = item.url;
      await Clipboard.setData(ClipboardData(text: item.url));
      if (mounted) {
        SleraToast.success(context, t.imageCopied);
      }
    }
  }

  void _showReactionModal(BuildContext context) {
    HapticFeedback.lightImpact();
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: AppColors.overlayLight,
      builder: (ctx) => Center(
        child: Material(
          color: AppColors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm + 2,
              vertical: AppSpacing.xs6,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surfaceAltDark,
              borderRadius: AppRadius.pillRadius,
              boxShadow: AppShadows.floatingNavDark,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...['❤️', '👍', '😂', '😮', '😢', '🙏', '🔥'].map((emoji) {
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      Navigator.of(ctx).pop();
                      widget.onReact?.call(_currentIndex, emoji);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs6,
                        vertical: 2,
                      ),
                      child: Text(emoji, style: AppTypography.title1),
                    ),
                  );
                }),
                GestureDetector(
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    final emoji = await ChatEmojiPickerSheet.show(context);
                    if (emoji != null && mounted) {
                      widget.onReact?.call(_currentIndex, emoji);
                    }
                  },
                  child: Container(
                    margin: const EdgeInsets.only(left: AppSpacing.xs),
                    padding: const EdgeInsets.all(AppSpacing.xs6),
                    decoration: BoxDecoration(
                      color: AppColors.textOnDark.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const AppIcon(
                      AppIcons.add,
                      color: AppColors.textOnDark,
                      size: AppIconSize.inline,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.mediaItems.isEmpty) {
      return const Scaffold(backgroundColor: AppColors.bgDark);
    }

    final t = AppLocalizations.of(context)!;
    final currentItem = widget.mediaItems[_currentIndex];
    final totalCount = widget.mediaItems.length;
    final senderName = currentItem.senderName;
    final timeFormatted = _formatTimestamp(currentItem.timestamp);

    // Build subtitle text: only show "X of Y" when there is more than 1 item!
    final subtitleParts = <String>[];
    if (totalCount > 1) {
      subtitleParts.add('${_currentIndex + 1} of $totalCount');
    }
    if (timeFormatted.isNotEmpty) {
      subtitleParts.add(timeFormatted);
    }
    final subtitleText = subtitleParts.join(' • ');

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: Stack(
        children: [
          // Swipable PageView across all media items
          PageView.builder(
            controller: _pageController,
            itemCount: totalCount,
            physics: _isZoomed
                ? const NeverScrollableScrollPhysics()
                : const PageScrollPhysics(),
            onPageChanged: (index) => setState(() {
              _currentIndex = index;
              _isZoomed = false;
            }),
            itemBuilder: (context, index) {
              final item = widget.mediaItems[index];
              return item.isVideo
                  ? GestureDetector(
                      onTap: _toggleControls,
                      child: Center(
                        child: _GalleryVideoPlayer(
                          videoUrl: item.url,
                          isActive: index == _currentIndex,
                        ),
                      ),
                    )
                  : _ZoomablePhotoItem(
                      url: item.url,
                      onTap: _toggleControls,
                      onZoomChanged: (zoomed) {
                        if (_isZoomed != zoomed) {
                          setState(() => _isZoomed = zoomed);
                        }
                      },
                    );
            },
          ),

          // Top Navigation & Actions Bar
          if (_showControls)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  MediaQuery.paddingOf(context).top + AppSpacing.sm,
                  AppSpacing.screenPadding,
                  AppSpacing.md,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.overlayDark, AppColors.transparent],
                  ),
                ),
                child: Row(
                  children: [
                    SleraIconButton.tonal(
                      appIcon: AppIcons.close,
                      color: AppColors.overlayMid,
                      iconColor: AppColors.textOnDark,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (senderName != null && senderName.isNotEmpty)
                            Text(
                              senderName,
                              style: AppTypography.subheadlineEmphasized.copyWith(
                                color: AppColors.textOnDark,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          if (subtitleText.isNotEmpty)
                            Text(
                              subtitleText,
                              style: AppTypography.caption1.copyWith(
                                color: AppColors.textSecondaryDark,
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Action 1: React
                    SleraIconButton.tonal(
                      appIcon: AppIcons.heart,
                      color: AppColors.overlayMid,
                      iconColor: AppColors.textOnDark,
                      tooltip: t.reactTooltip,
                      onPressed: () => _showReactionModal(context),
                    ),
                    const SizedBox(width: AppSpacing.sm),

                    // Action 2: Edit
                    SleraIconButton.tonal(
                      appIcon: AppIcons.crop,
                      color: AppColors.overlayMid,
                      iconColor: AppColors.textOnDark,
                      tooltip: t.edit,
                      onPressed: () {
                        if (widget.onEdit != null) {
                          widget.onEdit!(_currentIndex);
                        }
                      },
                    ),
                    const SizedBox(width: AppSpacing.sm),

                    // Action 3: Contextual Options Dropdown
                    SleraHeaderPopupButton<String>(
                      appIcon: AppIcons.ellipsisVertical,
                      color: AppColors.overlayMid,
                      iconColor: AppColors.textOnDark,
                      tooltip: t.moreOptionsTooltip,
                      onSelected: (action) {
                        switch (action) {
                          case 'goto':
                            if (widget.onGoToMessage != null) {
                              Navigator.of(context).pop();
                              widget.onGoToMessage!(_currentIndex);
                            }
                            break;
                          case 'reply':
                            if (widget.onReply != null) {
                              Navigator.of(context).pop();
                              widget.onReply!(_currentIndex);
                            }
                            break;
                          case 'pin':
                            widget.onPinToggle?.call(_currentIndex);
                            break;
                          case 'save':
                            _saveMediaToGallery(currentItem);
                            break;
                          case 'copy':
                            _copyImage(currentItem);
                            break;
                          case 'forward':
                            widget.onForward?.call(_currentIndex);
                            break;
                          case 'share':
                            _shareMedia(currentItem);
                            break;
                          case 'delete_for_me':
                            if (widget.onDeleteForMe != null) {
                              Navigator.of(context).pop();
                              widget.onDeleteForMe!(_currentIndex);
                            } else if (widget.onDeleteMessage != null) {
                              Navigator.of(context).pop();
                              widget.onDeleteMessage!(_currentIndex);
                            }
                            break;
                          case 'delete_for_everyone':
                            if (widget.onDeleteForEveryone != null) {
                              Navigator.of(context).pop();
                              widget.onDeleteForEveryone!(_currentIndex);
                            }
                            break;
                        }
                      },
                      itemBuilder: (context) {
                        final isPinned = currentItem.isPinned;
                        return [
                          if (widget.onGoToMessage != null)
                            SleraPopupMenuItem<String>(
                              value: 'goto',
                              text: t.goToMessage,
                              appIcon: AppIcons.chat,
                              color: AppColors.textOnDark,
                            ),
                          if (widget.onReply != null)
                            SleraPopupMenuItem<String>(
                              value: 'reply',
                              text: t.chatReply,
                              appIcon: AppIcons.reply,
                              color: AppColors.textOnDark,
                            ),
                          PopupMenuItem<String>(
                            value: 'pin',
                            child: Row(
                              children: [
                                AppIcon(
                                  isPinned ? AppIcons.pinSlash : AppIcons.pin,
                                  size: AppIconSize.inline,
                                  color: AppColors.textOnDark,
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Text(
                                  isPinned ? 'Unpin' : 'Pin',
                                  style: AppTypography.subheadline.copyWith(
                                    color: AppColors.textOnDark,
                                  ),
                                ),
                                if (isPinned) ...[
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.xs,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.textOnDark.withValues(
                                        alpha: 0.15,
                                      ),
                                      borderRadius: AppRadius.smRadius,
                                    ),
                                    child: Text(
                                      t.pinnedLabel,
                                      style: AppTypography.caption2Emphasized
                                          .copyWith(
                                            color: AppColors.textSecondaryDark,
                                          ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          SleraPopupMenuItem<String>(
                            value: 'save',
                            text: t.savedToPhotos,
                            appIcon: AppIcons.cloudDownload,
                            color: AppColors.textOnDark,
                          ),
                          if (!currentItem.isVideo)
                            SleraPopupMenuItem<String>(
                              value: 'copy',
                              text: t.chatCopyMessage,
                              appIcon: AppIcons.copy,
                              color: AppColors.textOnDark,
                            ),
                          if (!widget.isSharingRestricted) ...[
                            SleraPopupMenuItem<String>(
                              value: 'forward',
                              text: t.forwardAction,
                              appIcon: AppIcons.socialForward,
                              color: AppColors.textOnDark,
                            ),
                            SleraPopupMenuItem<String>(
                              value: 'share',
                              text: t.shareAction,
                              appIcon: AppIcons.share,
                              color: AppColors.textOnDark,
                            ),
                          ],
                          const PopupMenuDivider(),
                          SleraPopupMenuItem<String>(
                            value: 'delete_for_me',
                            text: t.chatDeleteForMe,
                            appIcon: AppIcons.eyeSlash,
                            color: AppColors.errorTextDark,
                          ),
                          if (currentItem.isMe &&
                              widget.onDeleteForEveryone != null)
                            SleraPopupMenuItem<String>(
                              value: 'delete_for_everyone',
                              text: t.chatDeleteForEveryone,
                              appIcon: AppIcons.delete,
                              color: AppColors.errorTextDark,
                            ),
                        ];
                      },
                    ),
                  ],
                ),
              ),
            ),

          // Bottom Caption Overlay
          if (_showControls &&
              currentItem.caption != null &&
              currentItem.caption!.isNotEmpty)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.lg,
                  MediaQuery.paddingOf(context).bottom + AppSpacing.md,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [AppColors.overlayDark, AppColors.transparent],
                  ),
                ),
                child: Text(
                  currentItem.caption!,
                  style: AppTypography.body.copyWith(
                    color: AppColors.textOnDark,
                    height: 1.3,
                  ),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GalleryVideoPlayer extends StatefulWidget {
  const _GalleryVideoPlayer({
    required this.videoUrl,
    required this.isActive,
  });

  final String videoUrl;
  final bool isActive;

  @override
  State<_GalleryVideoPlayer> createState() => _GalleryVideoPlayerState();
}

class _GalleryVideoPlayerState extends State<_GalleryVideoPlayer> {
  late VideoPlayerController _controller;
  bool _initialized = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    try {
      if (widget.videoUrl.startsWith('http')) {
        _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
      } else {
        _controller = VideoPlayerController.file(File(widget.videoUrl));
      }
      await _controller.initialize();
      if (mounted) {
        setState(() {
          _initialized = true;
        });
        if (widget.isActive) {
          _controller.play();
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() => _hasError = true);
      }
    }
  }

  @override
  void didUpdateWidget(covariant _GalleryVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isActive && oldWidget.isActive && _initialized) {
      _controller.pause();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      final t = AppLocalizations.of(context)!;
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppIcon(
              AppIcons.error,
              color: AppColors.textSecondaryDark,
              size: AppIconSize.hero,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              t.failedToLoadVideo,
              style: AppTypography.subheadline.copyWith(
                color: AppColors.textSecondaryDark,
              ),
            ),
          ],
        ),
      );
    }

    if (!_initialized) {
      return const Center(
        child: AppleLoadingIndicator(size: 28, color: AppColors.textOnDark),
      );
    }

    return Center(
      child: AspectRatio(
        aspectRatio: _controller.value.aspectRatio,
        child: Stack(
          alignment: Alignment.center,
          children: [
            VideoPlayer(_controller),
            GestureDetector(
              onTap: () {
                setState(() {
                  _controller.value.isPlaying
                      ? _controller.pause()
                      : _controller.play();
                });
              },
              child: AnimatedOpacity(
                opacity: _controller.value.isPlaying ? 0.0 : 0.8,
                duration: AppAnimations.fast,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.overlayMid,
                    shape: BoxShape.circle,
                  ),
                  child: const AppIcon(
                    AppIcons.play,
                    selected: true,
                    color: AppColors.textOnDark,
                    size: 32,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ZoomablePhotoItem extends StatefulWidget {
  const _ZoomablePhotoItem({
    required this.url,
    required this.onTap,
    required this.onZoomChanged,
  });

  final String url;
  final VoidCallback onTap;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomablePhotoItem> createState() => _ZoomablePhotoItemState();
}

class _ZoomablePhotoItemState extends State<_ZoomablePhotoItem>
    with SingleTickerProviderStateMixin {
  late final TransformationController _transformationController;
  late final AnimationController _animationController;
  Animation<Matrix4>? _zoomAnimation;
  TapDownDetails? _doubleTapDetails;

  @override
  void initState() {
    super.initState();
    _transformationController = TransformationController();
    _animationController = AnimationController(
      vsync: this,
      duration: AppAnimations.medium,
    )..addListener(() {
        if (_zoomAnimation != null) {
          _transformationController.value = _zoomAnimation!.value;
        }
      });
  }

  @override
  void dispose() {
    _transformationController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _handleDoubleTap() {
    final currentScale = _transformationController.value.getMaxScaleOnAxis();
    final isZoomed = currentScale > 1.2;

    final Matrix4 endMatrix;
    if (isZoomed) {
      endMatrix = Matrix4.identity();
      widget.onZoomChanged(false);
    } else {
      final position = _doubleTapDetails?.localPosition ?? Offset.zero;
      final tx = -position.dx * 1.5;
      final ty = -position.dy * 1.5;
      endMatrix = Matrix4.diagonal3Values(2.5, 2.5, 1.0)
        ..setTranslationRaw(tx, ty, 0.0);
      widget.onZoomChanged(true);
    }

    _zoomAnimation = Matrix4Tween(
      begin: _transformationController.value,
      end: endMatrix,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: AppAnimations.decelerate,
      ),
    );

    _animationController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onDoubleTapDown: (details) => _doubleTapDetails = details,
      onDoubleTap: _handleDoubleTap,
      child: Center(
        child: InteractiveViewer(
          transformationController: _transformationController,
          clipBehavior: Clip.none,
          boundaryMargin: EdgeInsets.zero,
          minScale: 1.0,
          maxScale: 5.0,
          onInteractionUpdate: (details) {
            final scale = _transformationController.value.getMaxScaleOnAxis();
            widget.onZoomChanged(scale > 1.05);
          },
          onInteractionEnd: (details) {
            final scale = _transformationController.value.getMaxScaleOnAxis();
            widget.onZoomChanged(scale > 1.05);
          },
          child: SizedBox.expand(
            child: widget.url.startsWith('http')
                ? CachedNetworkImage(
                    imageUrl: widget.url,
                    fit: BoxFit.contain,
                    fadeInDuration: Duration.zero,
                    fadeOutDuration: Duration.zero,
                    placeholder: (context, url) => const Center(
                      child: AppleLoadingIndicator(
                        size: 24,
                        color: AppColors.textOnDark,
                      ),
                    ),
                    errorWidget: (context, url, error) => const Center(
                      child: AppIcon(
                        AppIcons.gallery,
                        color: AppColors.textSecondaryDark,
                        size: 48,
                      ),
                    ),
                  )
                : Image.file(
                    File(widget.url),
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Center(
                      child: AppIcon(
                        AppIcons.gallery,
                        color: AppColors.textSecondaryDark,
                        size: 48,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
