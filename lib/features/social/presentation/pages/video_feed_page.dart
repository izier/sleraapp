import 'package:cached_network_image/cached_network_image.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/gates/feature_gate.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../app/theme/tokens/app_colors.dart';

import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../recipe/domain/services/recipe_pantry_matcher.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../providers/video_post_provider.dart';
import '../../domain/services/video_preload_manager.dart';
import '../../../../services/sharing/share_card_service.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../chat/presentation/widgets/share_to_chat_sheet.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../lists/domain/entities/slera_list_item.dart';
import '../../../lists/presentation/widgets/save_to_list_sheet.dart';
import '../providers/repost_provider.dart';
import '../providers/social_actions_provider.dart';
import '../widgets/report_sheet.dart';

class VideoFeedPage extends ConsumerStatefulWidget {
  const VideoFeedPage({
    super.key,
    this.initialIndex = 0,
    this.biteId,
    this.creatorId,
  });

  final int initialIndex;
  final String? biteId;
  final String? creatorId;

  @override
  ConsumerState<VideoFeedPage> createState() => _VideoFeedPageState();
}

class _VideoFeedPageState extends ConsumerState<VideoFeedPage> {
  PageController? _pageController;
  int _currentIndex = 0;
  bool _hasResolvedInitialTarget = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex < 0 ? 0 : widget.initialIndex;
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  void _syncPreloadForIndex(List<VideoPost> reels, int index) {
    if (reels.isEmpty) return;
    final preloadUrls = <String>[];
    for (final offset in [1, 2, -1]) {
      final targetIndex = index + offset;
      if (targetIndex >= 0 && targetIndex < reels.length) {
        final url = reels[targetIndex].videoUrl;
        if (url.isNotEmpty) preloadUrls.add(url);
      }
    }
    ref.read(videoPreloadManagerProvider).preload(preloadUrls);

    final activeUrls = <String>{};
    for (var i = index - 1; i <= index + 2; i++) {
      if (i >= 0 && i < reels.length) {
        activeUrls.add(reels[i].videoUrl);
      }
    }
    ref.read(videoPreloadManagerProvider).evictExcept(activeUrls);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final feedStatus = ref.watch(
      featureAccessStatusProvider(AppFeature.bitesVideoFeed),
    );
    if (feedStatus.isGloballyDisabled) {
      return Scaffold(
        backgroundColor: AppColors.bgDark,
        appBar: AppBar(
          backgroundColor: AppColors.bgDark,
          leading: const SleraBackButton(color: AppColors.textOnDark),
        ),
        body: const FeatureDisabledView(feature: AppFeature.bitesVideoFeed),
      );
    }

    final cleanCreatorId = widget.creatorId?.trim() ?? '';
    final hasCreatorFilter = cleanCreatorId.isNotEmpty;
    final cleanBiteId = widget.biteId?.trim() ?? '';
    final reelsAsync = hasCreatorFilter
        ? ref.watch(userBitesProvider(cleanCreatorId))
        : ref.watch(filteredVideoPostsProvider);
    final currentFilter = ref.watch(videoFeedFilterProvider);
    final directBiteAsync = cleanBiteId.isNotEmpty
        ? ref.watch(biteByIdProvider(cleanBiteId))
        : const AsyncData<VideoPost?>(null);

    Widget buildTopOverlay() {
      final topPadding = MediaQuery.paddingOf(context).top + AppSpacing.xs;
      return Positioned(
        top: topPadding,
        left: 0,
        right: 0,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SleraBackButton(color: AppColors.textOnDark),
              if (!hasCreatorFilter)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 200),
                  child: CupertinoSlidingSegmentedControl<VideoFeedFilter>(
                    groupValue: currentFilter,
                    backgroundColor: AppColors.dividerDark,
                    thumbColor: AppColors.primary,
                    children: {
                      VideoFeedFilter.all: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        child: Text(
                          t.feedAll,
                          style: AppTypography.caption1Emphasized.copyWith(
                            color: AppColors.textOnDark,
                          ),
                        ),
                      ),
                      VideoFeedFilter.cookableNow: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              CupertinoIcons.flame_fill,
                              color: AppColors.warning,
                              size: 13,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              t.feedCookable,
                              style: AppTypography.caption1Emphasized.copyWith(
                                color: AppColors.textOnDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    },
                    onValueChanged: (val) {
                      if (val != null) {
                        ref.read(videoFeedFilterProvider.notifier).state = val;
                      }
                    },
                  ),
                ),
              FeatureGate(
                feature: AppFeature.bitesUpload,
                child: IconButton(
                  icon: const Icon(
                    CupertinoIcons.plus_circle,
                    color: AppColors.textOnDark,
                    size: 28,
                  ),
                  onPressed: () => _showUploadSheet(context),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: reelsAsync.when(
        data: (reels) {
          var displayReels = reels;
          if (cleanBiteId.isNotEmpty) {
            final foundInList = displayReels.any((r) => r.id == cleanBiteId);
            if (!foundInList) {
              if (directBiteAsync.isLoading) {
                return const Center(
                  child: AppleLoadingIndicator(
                    size: 28,
                    color: AppColors.textOnDark,
                  ),
                );
              }
              final directBite = directBiteAsync.asData?.value;
              if (directBite != null) {
                displayReels = [directBite, ...displayReels];
              }
            }
          }

          if (displayReels.isEmpty) {
            return Stack(
              children: [
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          CupertinoIcons.flame,
                          color: AppColors.secondary,
                          size: 56,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          !hasCreatorFilter &&
                                  currentFilter == VideoFeedFilter.cookableNow
                              ? t.noCookableVideos
                              : t.noVideosAvailable,
                          style: AppTypography.headline.copyWith(
                            color: AppColors.textOnDark,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          !hasCreatorFilter &&
                                  currentFilter == VideoFeedFilter.cookableNow
                              ? t.noCookableVideosDesc
                              : t.checkBackLaterBites,
                          textAlign: TextAlign.center,
                          style: AppTypography.caption1.copyWith(
                            color: AppColors.textSecondaryDark,
                          ),
                        ),
                        if (!hasCreatorFilter &&
                            currentFilter == VideoFeedFilter.cookableNow) ...[
                          const SizedBox(height: AppSpacing.md),
                          CupertinoButton(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(20),
                            onPressed: () {
                              context.push(RouteNames.pantry);
                            },
                            child: Text(
                              t.goToPantry,
                              style: AppTypography.bodyEmphasized.copyWith(
                                color: AppColors.textOnPrimary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                buildTopOverlay(),
              ],
            );
          }

          if (!_hasResolvedInitialTarget) {
            var resolved = widget.initialIndex < 0 ? 0 : widget.initialIndex;
            if (cleanBiteId.isNotEmpty) {
              final targetIdx =
                  displayReels.indexWhere((r) => r.id == cleanBiteId);
              if (targetIdx != -1) {
                resolved = targetIdx;
              }
            }
            resolved = resolved.clamp(0, displayReels.length - 1);
            _currentIndex = resolved;
            _pageController?.dispose();
            _pageController = PageController(initialPage: resolved);
            _hasResolvedInitialTarget = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _syncPreloadForIndex(displayReels, resolved);
            });
          } else {
            _currentIndex = _currentIndex.clamp(0, displayReels.length - 1);
          }

          return Stack(
            children: [
              PageView.builder(
                controller: _pageController!,
                scrollDirection: Axis.vertical,
                itemCount: displayReels.length,
                onPageChanged: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                  _syncPreloadForIndex(displayReels, index);
                },
                itemBuilder: (context, index) {
                  final post = displayReels[index];
                  return _VideoReelItem(
                    key: ValueKey(post.id),
                    post: post,
                    isActive: index == _currentIndex,
                  );
                },
              ),
              buildTopOverlay(),
            ],
          );
        },
        loading: () => const Center(
          child: AppleLoadingIndicator(size: 28, color: AppColors.textOnDark),
        ),
        error: (err, _) => Center(
          child: Text(
            t.failedToLoadVideoFeed,
            style: AppTypography.caption1.copyWith(color: AppColors.error),
          ),
        ),
      ),
    );

  }

  Future<void> _showUploadSheet(BuildContext context) async {
    if (!FeatureGate.checkOrPrompt(context, ref, AppFeature.bitesUpload)) {
      return;
    }
    context.push(RouteNames.bitesUpload);
  }
}

class _VideoReelItem extends ConsumerStatefulWidget {
  const _VideoReelItem({
    super.key,
    required this.post,
    required this.isActive,
  });
  final VideoPost post;
  final bool isActive;

  @override
  ConsumerState<_VideoReelItem> createState() => _VideoReelItemState();
}

class _VideoReelItemState extends ConsumerState<_VideoReelItem> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _isPlaying = false;
  bool _hasError = false;

  bool _isLiked = false;
  late int _likesCount;
  bool _isSaved = false;

  @override
  void initState() {
    super.initState();
    _likesCount = widget.post.likesCount;
    _initializePlayer();
  }

  Future<void> _toggleLike() async {
    final currentlyLiked = ref.read(isBiteLikedProvider(widget.post.id)).value ?? _isLiked;
    final nextLiked = !currentlyLiked;
    setState(() {
      _isLiked = nextLiked;
      _likesCount += nextLiked ? 1 : -1;
    });

    try {
      await ref.read(socialActionsProvider.notifier).toggleBiteLike(
            widget.post.id,
            currentlyLiked,
          );
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLiked = currentlyLiked;
          _likesCount += currentlyLiked ? 1 : -1;
        });
        SleraToast.error(context, AppLocalizations.of(context)!.likeBiteFailed);
      }
    }
  }

  Future<void> _toggleSave() async {
    final currentlySaved = ref.read(isBiteSavedProvider(widget.post.id)).value ?? _isSaved;
    final nextSaved = !currentlySaved;
    setState(() {
      _isSaved = nextSaved;
    });

    try {
      await ref.read(socialActionsProvider.notifier).toggleBiteSave(
            widget.post.id,
            currentlySaved,
            recipeId: widget.post.recipeId,
          );
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSaved = currentlySaved;
        });
        SleraToast.error(context, AppLocalizations.of(context)!.saveBiteFailed);
      }
    }
  }

  Future<void> _initializePlayer() async {
    try {
      final preloadManager = ref.read(videoPreloadManagerProvider);
      final controller = await preloadManager.getOrCreateController(
        widget.post.videoUrl,
      );

      if (controller == null) {
        if (mounted) setState(() => _hasError = true);
        return;
      }

      if (mounted) {
        setState(() {
          _controller = controller;
          _isInitialized = true;
          _hasError = false;
        });
        if (widget.isActive) {
          _controller!.play();
          _isPlaying = true;
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _hasError = true;
        });
      }
    }
  }


  @override
  void didUpdateWidget(covariant _VideoReelItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.post.id != widget.post.id ||
        oldWidget.post.videoUrl != widget.post.videoUrl) {
      _controller?.pause();
      _controller = null;
      _isInitialized = false;
      _isPlaying = false;
      _hasError = false;
      _likesCount = widget.post.likesCount;
      _initializePlayer();
      return;
    }

    if (oldWidget.post.likesCount != widget.post.likesCount) {
      _likesCount = widget.post.likesCount;
    }

    if (_controller == null || !_isInitialized) return;

    if (oldWidget.isActive != widget.isActive) {
      if (widget.isActive) {
        _controller!.play();
        setState(() => _isPlaying = true);
      } else {
        _controller!.pause();
        setState(() => _isPlaying = false);
      }
    }
  }

  @override
  void dispose() {
    _controller?.pause();
    _controller = null;
    super.dispose();
  }

  void _togglePlay() {
    if (_controller == null || !_isInitialized) return;

    if (_isPlaying) {
      _controller!.pause();
      setState(() => _isPlaying = false);
    } else {
      _controller!.play();
      setState(() => _isPlaying = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final isLikedStream = ref.watch(isBiteLikedProvider(widget.post.id)).value;
    final isSavedStream = ref.watch(isBiteSavedProvider(widget.post.id)).value;
    final isLiked = isLikedStream ?? _isLiked;
    final isSaved = isSavedStream ?? _isSaved;

    return GestureDetector(
      onTap: _togglePlay,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_isInitialized && _controller != null)
            Center(
              child: AspectRatio(
                aspectRatio: _controller!.value.aspectRatio,
                child: RepaintBoundary(
                  child: VideoPlayer(_controller!),
                ),
              ),
            )
          else if (_hasError)
            const Center(
              child: Icon(
                CupertinoIcons.exclamationmark_triangle_fill,
                color: AppColors.textSecondaryDark,
                size: 48,
              ),
            )
          else
            const Center(
              child: AppleLoadingIndicator(size: 24, color: AppColors.textSecondaryDark),
            ),
          // Play/pause feedback icon overlay
          if (!_isPlaying && _isInitialized)
            const Center(
              child: Icon(
                CupertinoIcons.play_fill,
                color: AppColors.textSecondaryDark,
                size: 64,
              ),
            ),
          // Sidebar metrics
          Positioned(
            bottom: 120,
            right: AppSpacing.md,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.overlayLight,
                  backgroundImage: widget.post.creatorAvatar.trim().isNotEmpty
                      ? CachedNetworkImageProvider(
                          widget.post.creatorAvatar.trim(),
                          maxHeight: 120,
                          maxWidth: 120,
                        )
                      : null,
                  child: widget.post.creatorAvatar.trim().isEmpty
                      ? const Icon(
                          CupertinoIcons.person_fill,
                          color: AppColors.textOnDark,
                        )
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                GestureDetector(
                  onTap: _toggleLike,
                  child: Column(
                    children: [
                      Icon(
                        isLiked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                        color: isLiked ? AppColors.primary : AppColors.textOnDark,
                        size: 28,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$_likesCount',
                        style: AppTypography.caption1Emphasized.copyWith(
                          color: AppColors.textOnDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                GestureDetector(
                  onTap: _toggleSave,
                  child: Column(
                    children: [
                      Icon(
                        isSaved ? CupertinoIcons.bookmark_fill : CupertinoIcons.bookmark,
                        color: isSaved ? AppColors.primary : AppColors.textOnDark,
                        size: 26,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isSaved ? t.savedAction : t.saveAction,
                        style: AppTypography.caption1Emphasized.copyWith(
                          color: AppColors.textOnDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Consumer(
                  builder: (context, ref, _) {
                    final isReposted = ref
                            .watch(isItemRepostedProvider(widget.post.id))
                            .value ??
                        false;
                    final t = AppLocalizations.of(context)!;
                    return GestureDetector(
                      onTap: () async {
                        final added = await ref
                            .read(repostControllerProvider)
                            .toggleRepost(
                              targetId: widget.post.id,
                              targetType: 'bite',
                              targetTitle: widget.post.caption.isNotEmpty
                                  ? widget.post.caption
                                  : 'Video Bite',
                              targetImageUrl: widget.post.thumbnail,
                              originalAuthorId: widget.post.creatorId,
                              originalAuthorName: widget.post.creatorName,
                            );
                        if (context.mounted) {
                          if (added) {
                            SleraToast.success(
                              context,
                              t.repostBiteSuccess,
                              actionLabel: t.tapToView,
                              openRoute: RouteNames.profile,
                            );
                          } else {
                            SleraToast.info(context, t.repostRemoved);
                          }
                        }
                      },
                      child: Column(
                        children: [
                          Icon(
                            CupertinoIcons.arrow_2_squarepath,
                            color: isReposted ? AppColors.primary : AppColors.textOnDark,
                            size: 26,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isReposted ? t.reposted : t.repost,
                            style: AppTypography.caption1Emphasized.copyWith(
                              color: AppColors.textOnDark,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                GestureDetector(
                  onTap: () {
                    if (widget.post.recipeId != null &&
                        widget.post.recipeId!.isNotEmpty) {
                      context.push('/recipe/${widget.post.recipeId}');
                    } else {
                      SleraToast.info(context, t.biteCommentsAttachedRecipe);
                    }
                  },
                  child: Column(
                    children: [
                      const Icon(
                        CupertinoIcons.chat_bubble_fill,
                        color: AppColors.textOnDark,
                        size: 26,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${widget.post.commentsCount}',
                        style: AppTypography.caption1Emphasized.copyWith(
                          color: AppColors.textOnDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                GestureDetector(
                  onTap: () {
                    AppBottomSheet.show<void>(
                      context: context,
                      title: t.shareBiteTooltip,
                      useNavbarPadding: true,
                      child: Builder(
                        builder: (menuContext) => Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                CupertinoIcons.folder_badge_plus,
                                color: AppColors.secondary,
                              ),
                              title: Text(
                                t.saveToCollectionEllipsis,
                                style: AppTypography.labelMedium,
                              ),
                              onTap: () {
                                Navigator.pop(menuContext);
                                SaveToListSheet.show(
                                  context,
                                  itemType: SleraListItemType.bite,
                                  refId: widget.post.id,
                                  title: widget.post.caption,
                                  thumbnailUrl: widget.post.thumbnail,
                                  authorName: widget.post.creatorName,
                                );
                              },
                            ),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                CupertinoIcons.paperplane_fill,
                                color: AppColors.info,
                              ),
                              title: Text(
                                t.sendToSleraChat,
                                style: AppTypography.labelMedium,
                              ),
                              onTap: () {
                                Navigator.pop(menuContext);
                                ShareToChatSheet.show(
                                  context,
                                  content: ShareableBiteContent(
                                    videoPostId: widget.post.id,
                                    title: widget.post.caption,
                                    thumbnailUrl: widget.post.thumbnail,
                                    authorName: widget.post.creatorName,
                                    authorAvatarUrl: widget.post.creatorAvatar,
                                  ),
                                );
                              },
                            ),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                CupertinoIcons.flag_fill,
                                color: AppColors.error,
                              ),
                              title: Text(
                                t.reportBite,
                                style: AppTypography.labelMedium,
                              ),
                              onTap: () {
                                Navigator.pop(menuContext);
                                ReportSheet.show(
                                  context: context,
                                  contentId: widget.post.id,
                                  contentType: 'bite',
                                );
                              },
                            ),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                CupertinoIcons.share,
                                color: AppColors.success,
                              ),
                              title: Text(
                                t.shareViaOtherApps,
                                style: AppTypography.labelMedium,
                              ),
                              onTap: () {
                                Navigator.pop(menuContext);
                                ShareCardService.shareBite(
                                  context,
                                  biteId: widget.post.id,
                                  caption: widget.post.caption,
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  child: const Icon(
                    CupertinoIcons.share,
                    color: AppColors.textOnDark,
                    size: 26,
                  ),
                ),

              ],
            ),
          ),
          // Bottom info and recipe overlay
          Positioned(
            left: AppSpacing.md,
            bottom: AppSpacing.md + 40,
            right: AppSpacing.lg + 48,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      '@${widget.post.creatorName}',
                      style: AppTypography.bodyEmphasized.copyWith(
                        color: AppColors.textOnDark,
                      ),
                    ),
                    if (widget.post.category == 'ad') ...[
                      const SizedBox(width: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.star,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          t.homeSponsoredBadge,
                          style: AppTypography.caption2.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (widget.post.category == 'ad') ...[
                  const SizedBox(height: AppSpacing.sm),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    color: AppColors.dividerDark,
                    borderRadius: AppRadius.pillRadius,
                    onPressed: () {
                      context.push(RouteNames.billingPlansSettings);
                    },
                    child: Text(
                      t.upgradeAdFree,
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: AppColors.textOnDark,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xs),
                Text(
                  widget.post.caption,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.subheadline.copyWith(
                    color: AppColors.textOnDark,
                  ),
                ),
                if (widget.post.recipeId != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _AttachedRecipeOverlayCard(recipeId: widget.post.recipeId!),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AttachedRecipeOverlayCard extends ConsumerWidget {
  const _AttachedRecipeOverlayCard({required this.recipeId});
  final String recipeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pantry = ref.watch(pantryLinesProvider).asData?.value ?? [];

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('recipes')
          .doc(recipeId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data?.exists != true) {
          return const SizedBox.shrink();
        }

        final doc = snapshot.data!;
        final recipe = RecipeModel.fromMap(doc.id, doc.data()!);
        return _buildCard(context, recipe: recipe, pantry: pantry);
      },
    );
  }

  Widget _buildCard(
    BuildContext context, {
    required Recipe recipe,
    required List<PantryLine> pantry,
  }) {
    final missingCount = const RecipePantryMatcher().countMissing(
      recipe,
      pantry,
    );
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.overlayMid,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.dividerDark, width: 0.5),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.dividerDark,
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadius.sm),
              ),
              image: recipe.mainImageUrl != null
                  ? DecorationImage(
                      image: NetworkImage(recipe.mainImageUrl!),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: recipe.mainImageUrl == null
                ? const Icon(
                    CupertinoIcons.doc_text,
                    color: AppColors.textSecondaryDark,
                    size: 20,
                  )
                : null,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  recipe.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.subheadlineEmphasized.copyWith(
                    color: AppColors.textOnDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  missingCount == 0
                      ? t.cookableNow100
                      : t.pantryMatchNeedsItems(
                          const RecipePantryMatcher()
                              .calculateMatchPercentage(recipe, pantry)
                              .round(),
                          missingCount,
                        ),
                  style: AppTypography.caption1.copyWith(
                    color: missingCount == 0
                        ? AppColors.success
                        : AppColors.warning,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (missingCount > 0)
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(20),
                  onPressed: () {
                    context.push(RouteNames.recipeDetailPath(recipe.id));
                  },
                  child: Text(
                    t.addShoppingAction,
                    style: AppTypography.caption2Emphasized.copyWith(
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
              if (missingCount > 0) const SizedBox(width: 4),
              CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(20),
                onPressed: () {
                  context.push(RouteNames.recipeDetailPath(recipe.id));
                },
                child: Text(
                  t.cookAction,
                  style: AppTypography.caption1Emphasized.copyWith(
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
