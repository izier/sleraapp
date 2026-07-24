import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../app/theme/tokens/app_colors.dart';

import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../recipe/domain/services/recipe_pantry_matcher.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import '../providers/video_post_provider.dart';
import '../../../../services/ads/ad_service.dart';
import 'package:image_picker/image_picker.dart';

class VideoFeedPage extends ConsumerStatefulWidget {
  const VideoFeedPage({super.key, this.initialIndex = 0});
  final int initialIndex;

  @override
  ConsumerState<VideoFeedPage> createState() => _VideoFeedPageState();
}

class _VideoFeedPageState extends ConsumerState<VideoFeedPage> {
  late final PageController _pageController;
  int _currentIndex = 0;
  bool _pageControllerInitialized = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reelsAsync = ref.watch(videoPostsProvider);
    final subscriptionTier =
        ref.watch(authStateProvider).value?.subscriptionTier ??
        SubscriptionTier.free;
    final isPremium =
        subscriptionTier == SubscriptionTier.plus ||
        subscriptionTier == SubscriptionTier.pro;

    return Scaffold(
      backgroundColor: Colors.black,
      body: reelsAsync.when(
        data: (reels) {
          // Intersperse fullscreen video ad if user is on Free tier
          final listWithAds = <VideoPost>[];
          for (int i = 0; i < reels.length; i++) {
            listWithAds.add(reels[i]);
            if (!isPremium && i == 0) {
              listWithAds.add(
                VideoPost(
                  id: 'ad_reel_1',
                  creatorId: 'ad_creator',
                  creatorName: 'Kecap Bango (Ad)',
                  creatorAvatar:
                      'https://images.unsplash.com/photo-1577219491135-ce391730fb2c?w=150',
                  videoUrl:
                      'https://player.vimeo.com/external/371433846.sd.mp4?s=236da2f3c93a5db38ce3e7a339baf90b63ec2534&profile_id=165&oauth2_token_id=57447761',
                  caption:
                      'Masak lezat dengan Kecap Bango Pilihan Ibu! Penuh cita rasa otentik Indonesia. 🍲✨ #ad #bango #indonesianfood',
                  category: 'ad',
                  thumbnail:
                      'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=400',
                  likesCount: 999,
                  commentsCount: 154,
                ),
              );
            }
          }

          if (listWithAds.isEmpty) {
            return const Center(
              child: Text(
                'No videos available',
                style: TextStyle(color: Colors.white),
              ),
            );
          }

          // Ensure index stays bounded if lists dynamically change
          final safeInitialIndex = widget.initialIndex < listWithAds.length
              ? widget.initialIndex
              : 0;
          if (!_pageControllerInitialized) {
            _currentIndex = safeInitialIndex;
            _pageController.dispose();
            _pageController = PageController(initialPage: safeInitialIndex);
            _pageControllerInitialized = true;
          }

          return Stack(
            children: [
              PageView.builder(
                controller: _pageController,
                scrollDirection: Axis.vertical,
                itemCount: listWithAds.length,
                onPageChanged: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                  if (!isPremium && index > 0 && index % 4 == 0) {
                    ref.read(adServiceProvider).showInterstitialAd(
                          userTier: subscriptionTier,
                        );
                  }
                },
                itemBuilder: (context, index) {
                  final post = listWithAds[index];
                  return _VideoReelItem(
                    post: post,
                    isActive: index == _currentIndex,
                  );
                },
              ),
              Positioned(
                top: MediaQuery.of(context).padding.top + AppSpacing.sm,
                left: AppSpacing.sm,
                child: const SleraBackButton(color: Colors.white),
              ),
              Positioned(
                top: MediaQuery.of(context).padding.top + AppSpacing.sm,
                right: AppSpacing.sm,
                child: IconButton(
                  icon: const Icon(
                    CupertinoIcons.plus_circle,
                    color: Colors.white,
                    size: 28,
                  ),
                  onPressed: () => _showUploadSheet(context),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(
          child: AppleLoadingIndicator(size: 28, color: Colors.white),
        ),
        error: (err, _) => const Center(
          child: Text(
            'Failed to load video feed',
            style: TextStyle(color: AppColors.error),
          ),
        ),
      ),
    );
  }

  Future<void> _showUploadSheet(BuildContext context) async {
    final picker = ImagePicker();
    final file = await picker.pickVideo(source: ImageSource.gallery);
    if (file == null) return;

    if (!context.mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _BitesVideoUploadSheet(videoPath: file.path),
    );
  }
}

class _VideoReelItem extends StatefulWidget {
  const _VideoReelItem({required this.post, required this.isActive});
  final VideoPost post;
  final bool isActive;

  @override
  State<_VideoReelItem> createState() => _VideoReelItemState();
}

class _VideoReelItemState extends State<_VideoReelItem> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _isPlaying = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    try {
      final uri = Uri.parse(widget.post.videoUrl);
      _controller = VideoPlayerController.networkUrl(uri);
      await _controller!.initialize();
      _controller!.setLooping(true);
      if (mounted) {
        setState(() {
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
    if (_controller == null || !_isInitialized) return;

    if (widget.isActive) {
      _controller!.play();
      setState(() => _isPlaying = true);
    } else {
      _controller!.pause();
      setState(() => _isPlaying = false);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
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
                child: VideoPlayer(_controller!),
              ),
            )
          else if (_hasError)
            const Center(
              child: Icon(
                CupertinoIcons.exclamationmark_triangle_fill,
                color: Colors.white60,
                size: 48,
              ),
            )
          else
            const Center(
              child: AppleLoadingIndicator(size: 24, color: Colors.white70),
            ),
          // Play/pause feedback icon overlay
          if (!_isPlaying && _isInitialized)
            const Center(
              child: Icon(
                CupertinoIcons.play_fill,
                color: Colors.white54,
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
                  backgroundColor: Colors.white30,
                  backgroundImage: NetworkImage(widget.post.creatorAvatar),
                ),
                const SizedBox(height: AppSpacing.md),
                const Icon(
                  CupertinoIcons.heart_fill,
                  color: Colors.red,
                  size: 28,
                ),
                const SizedBox(height: 4),
                Text(
                  '${widget.post.likesCount}',
                  style: AppTypography.subheadline.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                const Icon(
                  CupertinoIcons.chat_bubble_fill,
                  color: Colors.white,
                  size: 26,
                ),
                const SizedBox(height: 4),
                Text(
                  '${widget.post.commentsCount}',
                  style: AppTypography.subheadline.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                const Icon(CupertinoIcons.share, color: Colors.white, size: 26),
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
                        color: Colors.white,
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
                          color: Colors.amber,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'SPONSORED',
                          style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 8,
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
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(20),
                    onPressed: () {
                      context.push(RouteNames.billingPlansSettings);
                    },
                    child: Text(
                      'Upgrade for Ad-Free Experience',
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: Colors.white,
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
                    color: Colors.white.withValues(alpha: 0.9),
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

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: Colors.white12, width: 0.5),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white10,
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
                    color: Colors.white54,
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
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  missingCount == 0
                      ? 'Ready to cook (0 missing)'
                      : 'Needs $missingCount ingredients',
                  style: AppTypography.caption1.copyWith(
                    color: missingCount == 0
                        ? Colors.greenAccent
                        : Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            color: theme.colorScheme.primary,
            borderRadius: BorderRadius.circular(20),
            onPressed: () {
              // Navigate to recipe detail page
              context.push(RouteNames.recipeDetailPath(recipe.id));
            },
            child: Text(
              'Cook',
              style: AppTypography.caption1Emphasized.copyWith(
                color: theme.colorScheme.onPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BitesVideoUploadSheet extends ConsumerStatefulWidget {
  const _BitesVideoUploadSheet({required this.videoPath});
  final String videoPath;

  @override
  ConsumerState<_BitesVideoUploadSheet> createState() => _BitesVideoUploadSheetState();
}

class _BitesVideoUploadSheetState extends ConsumerState<_BitesVideoUploadSheet> {
  final _captionController = TextEditingController();
  String _selectedCategory = 'cooking_hacks';
  String? _selectedRecipeId;
  bool _isUploading = false;
  String? _errorMessage;

  final List<Map<String, String>> _categories = const [
    {'value': 'cooking_hacks', 'label': 'Cooking Hacks'},
    {'value': 'urban_garden', 'label': 'Urban Garden'},
    {'value': 'hardware_review', 'label': 'Hardware Review'},
    {'value': 'other', 'label': 'Other'},
  ];

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _handleUpload() async {
    final user = ref.read(authStateProvider).value;
    if (user == null) {
      setState(() => _errorMessage = 'Not signed in');
      return;
    }

    setState(() {
      _isUploading = true;
      _errorMessage = null;
    });

    try {
      await ref.read(uploadVideoPostProvider)(
        userId: user.id,
        creatorName: user.displayName.isNotEmpty ? user.displayName : user.username,
        creatorAvatar: user.avatarUrl ?? '',
        filePath: widget.videoPath,
        caption: _captionController.text.trim(),
        category: _selectedCategory,
        recipeId: _selectedRecipeId,
      );
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bite uploaded successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isUploading = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final recipesAsync = ref.watch(allSearchableRecipesProvider);
    final theme = Theme.of(context);

    return Container(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Upload Bite Video',
                  style: AppTypography.headline.copyWith(color: Colors.white),
                ),
                IconButton(
                  icon: const Icon(CupertinoIcons.xmark, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (_errorMessage != null) ...[
              Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.redAccent),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            TextField(
              controller: _captionController,
              maxLines: 3,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Enter caption...',
                hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                fillColor: Colors.white12,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            // Category Dropdown
            DropdownButtonFormField<String>(
              initialValue: _selectedCategory,
              dropdownColor: Colors.grey[900],
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Category',
                labelStyle: const TextStyle(color: Colors.white70),
                fillColor: Colors.white12,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              items: _categories.map((cat) {
                return DropdownMenuItem<String>(
                  value: cat['value'],
                  child: Text(cat['label']!),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedCategory = val);
                }
              },
            ),
            const SizedBox(height: AppSpacing.md),
            // Recipe Dropdown
            recipesAsync.when(
              data: (recipes) {
                return DropdownButtonFormField<String?>(
                  initialValue: _selectedRecipeId,
                  dropdownColor: Colors.grey[900],
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Link to Recipe (Optional)',
                    labelStyle: const TextStyle(color: Colors.white70),
                    fillColor: Colors.white12,
                    filled: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('None'),
                    ),
                    ...recipes.map((rec) {
                      return DropdownMenuItem<String?>(
                        value: rec.id,
                        child: Text(rec.title),
                      );
                    }),
                  ],
                  onChanged: (val) {
                    setState(() => _selectedRecipeId = val);
                  },
                );
              },
              loading: () => const Center(
                child: AppleLoadingIndicator(size: 20, color: Colors.white),
              ),
              error: (_, st) => const Text(
                'Failed to load recipes',
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            CupertinoButton(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(12),
              onPressed: _isUploading ? null : _handleUpload,
              child: _isUploading
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppleLoadingIndicator(size: 16, color: Colors.white),
                        SizedBox(width: AppSpacing.sm),
                        Text('Uploading...'),
                      ],
                    )
                  : const Text('Publish Bite'),
            ),
          ],
        ),
      ),
    );
  }
}
