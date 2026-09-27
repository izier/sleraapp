import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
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
    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context)!;
    try {
      messenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const SizedBox(
                width: 16,
                height: 16,
                child: AppleLoadingIndicator(size: 16, color: AppColors.textOnDark),
              ),
              const SizedBox(width: 12),
              Text(t.savingToGalleryWait),
            ],
          ),
          duration: const Duration(seconds: 1),
        ),
      );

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
            messenger.showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(CupertinoIcons.checkmark_alt, color: AppColors.textOnDark, size: 18),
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
    final messenger = ScaffoldMessenger.of(context);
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
          messenger.showSnackBar(SnackBar(content: Text(t.imageCopied)));
        }
      } else {
        ref.read(copiedChatImageProvider.notifier).state = item.url;
        await Clipboard.setData(ClipboardData(text: item.url));
        if (mounted) {
          messenger.showSnackBar(SnackBar(content: Text(t.imageCopied)));
        }
      }
    } catch (_) {
      ref.read(copiedChatImageProvider.notifier).state = item.url;
      await Clipboard.setData(ClipboardData(text: item.url));
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(t.imageCopied)));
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
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surfaceAltDark,
              borderRadius: BorderRadius.circular(32),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.overlayMid,
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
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
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      child: Text(
                        emoji,
                        style: const TextStyle(fontSize: 26),
                      ),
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
                    margin: const EdgeInsets.only(left: 4),
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.textOnDark.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      CupertinoIcons.add,
                      color: AppColors.textOnDark,
                      size: 18,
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
                  8,
                  MediaQuery.paddingOf(context).top + 8,
                  8,
                  16,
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
                    IconButton(
                      icon: const Icon(CupertinoIcons.xmark, color: AppColors.textOnDark),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (senderName != null && senderName.isNotEmpty)
                            Text(
                              senderName,
                              style: const TextStyle(
                                color: AppColors.textOnDark,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          if (subtitleText.isNotEmpty)
                            Text(
                              subtitleText,
                              style: const TextStyle(
                                color: AppColors.textSecondaryDark,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Action 1: React
                    IconButton(
                      icon: const Icon(CupertinoIcons.heart, color: AppColors.textOnDark),
                      tooltip: t.reactTooltip,
                      onPressed: () => _showReactionModal(context),
                    ),

                    // Action 2: Edit
                    IconButton(
                      icon: const Icon(CupertinoIcons.crop_rotate, color: AppColors.textOnDark),
                      tooltip: t.edit,
                      onPressed: () {
                        if (widget.onEdit != null) {
                          widget.onEdit!(_currentIndex);
                        }
                      },
                    ),

                    // Action 3: Contextual Options Dropdown
                    PopupMenuButton<String>(
                      icon: const Icon(CupertinoIcons.ellipsis_vertical, color: AppColors.textOnDark),
                      tooltip: t.moreOptionsTooltip,
                      elevation: 8,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      color: AppColors.surfaceAltDark,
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
                            PopupMenuItem(
                              value: 'goto',
                              child: Row(
                                children: [
                                  const Icon(CupertinoIcons.bubble_left, size: 18, color: AppColors.textOnDark),
                                  const SizedBox(width: 12),
                                  Text(
                                    t.goToMessage,
                                    style: const TextStyle(color: AppColors.textOnDark, fontSize: 14),
                                  ),
                                ],
                              ),
                            ),
                          if (widget.onReply != null)
                            PopupMenuItem(
                              value: 'reply',
                              child: Row(
                                children: [
                                  const Icon(CupertinoIcons.reply, size: 18, color: AppColors.textOnDark),
                                  const SizedBox(width: 12),
                                  Text(
                                    t.chatReply,
                                    style: const TextStyle(color: AppColors.textOnDark, fontSize: 14),
                                  ),
                                ],
                              ),
                            ),
                          PopupMenuItem(
                            value: 'pin',
                            child: Row(
                              children: [
                                Icon(
                                  isPinned ? CupertinoIcons.pin_slash : CupertinoIcons.pin,
                                  size: 18,
                                  color: AppColors.textOnDark,
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  isPinned ? 'Unpin' : 'Pin',
                                  style: const TextStyle(color: AppColors.textOnDark, fontSize: 14),
                                ),
                                if (isPinned) ...[
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.textOnDark.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      t.pinnedLabel,
                                      style: const TextStyle(
                                        color: AppColors.textSecondaryDark,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'save',
                            child: Row(
                              children: [
                                const Icon(CupertinoIcons.arrow_down_to_line, size: 18, color: AppColors.textOnDark),
                                const SizedBox(width: 12),
                                Text(
                                  t.savedToPhotos,
                                  style: const TextStyle(color: AppColors.textOnDark, fontSize: 14),
                                ),
                              ],
                            ),
                          ),
                          if (!currentItem.isVideo)
                            PopupMenuItem(
                              value: 'copy',
                              child: Row(
                                children: [
                                  const Icon(CupertinoIcons.doc_on_doc, size: 18, color: AppColors.textOnDark),
                                  const SizedBox(width: 12),
                                  Text(
                                    t.chatCopyMessage,
                                    style: const TextStyle(color: AppColors.textOnDark, fontSize: 14),
                                  ),
                                ],
                              ),
                            ),
                          if (!widget.isSharingRestricted) ...[
                            PopupMenuItem(
                              value: 'forward',
                              child: Row(
                                children: [
                                  const Icon(CupertinoIcons.arrowshape_turn_up_right, size: 18, color: AppColors.textOnDark),
                                  const SizedBox(width: 12),
                                  Text(
                                    t.forwardAction,
                                    style: const TextStyle(color: AppColors.textOnDark, fontSize: 14),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'share',
                              child: Row(
                                children: [
                                  const Icon(CupertinoIcons.share, size: 18, color: AppColors.textOnDark),
                                  const SizedBox(width: 12),
                                  Text(
                                    t.shareAction,
                                    style: const TextStyle(color: AppColors.textOnDark, fontSize: 14),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const PopupMenuDivider(),
                          PopupMenuItem(
                            value: 'delete_for_me',
                            child: Row(
                              children: [
                                const Icon(CupertinoIcons.eye_slash, size: 18, color: AppColors.error),
                                const SizedBox(width: 12),
                                Text(
                                  t.chatDeleteForMe,
                                  style: const TextStyle(color: AppColors.error, fontSize: 14),
                                ),
                              ],
                            ),
                          ),
                          if (currentItem.isMe && widget.onDeleteForEveryone != null)
                            PopupMenuItem(
                              value: 'delete_for_everyone',
                              child: Row(
                                children: [
                                  const Icon(CupertinoIcons.trash, size: 18, color: AppColors.error),
                                  const SizedBox(width: 12),
                                  Text(
                                    t.chatDeleteForEveryone,
                                    style: const TextStyle(
                                      color: AppColors.error,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ];
                      },
                    ),
                  ],
                ),
              ),
            ),

          // Bottom Caption Overlay
          if (_showControls && currentItem.caption != null && currentItem.caption!.isNotEmpty)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  20,
                  24,
                  20,
                  MediaQuery.paddingOf(context).bottom + 16,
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
                  style: const TextStyle(
                    color: AppColors.textOnDark,
                    fontSize: 15,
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
            const Icon(CupertinoIcons.exclamationmark_circle, color: AppColors.textSecondaryDark, size: 48),
            const SizedBox(height: 8),
            Text(t.failedToLoadVideo, style: const TextStyle(color: AppColors.textSecondaryDark)),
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
                duration: const Duration(milliseconds: 200),
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.overlayMid,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.play_arrow_solid,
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
      duration: const Duration(milliseconds: 250),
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
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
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
                      child: Icon(
                        CupertinoIcons.photo,
                        color: AppColors.textSecondaryDark,
                        size: 48,
                      ),
                    ),
                  )
                : Image.file(
                    File(widget.url),
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Center(
                      child: Icon(
                        CupertinoIcons.photo,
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
