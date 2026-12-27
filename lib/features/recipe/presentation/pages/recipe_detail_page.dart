import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart' show Drag;
import 'package:flutter/services.dart' show HapticFeedback;

import 'package:slera/features/chat/presentation/providers/chat_provider.dart';
import 'package:slera/features/cooking/presentation/widgets/step_video_sync.dart';
import 'package:slera/features/cooking/presentation/widgets/step_youtube_embed.dart';
import 'package:share_plus/share_plus.dart';
import 'package:slera/app/theme/tokens/app_typography.dart';
import 'package:slera/shared/widgets/modals/adaptive_dialog.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:slera/shared/utils/allergen_dictionary.dart';
import 'package:slera/shared/utils/auth_action_guard.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/profile/domain/entities/user_profile.dart';
import 'package:material_ui/material_ui.dart' hide Step;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/shell/pages/app_shell.dart';
import '../../../../services/sharing/share_card_service.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_animations.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_shadows.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_filter_chip.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../core/monetization/ai_credit_confirmation.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_service.dart';
import '../../../../core/monetization/ai_credit_snapshot_provider.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/gates/feature_gate.dart';
import '../../../../shared/widgets/ads/slera_native_ad_card.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../providers/creator_claim_provider.dart';
import '../widgets/creator_claim_sheet.dart';
import '../../../../shared/utils/tag_translator.dart';
import '../../../lists/domain/entities/slera_list_item.dart';
import '../../../lists/presentation/widgets/save_to_list_sheet.dart';
import '../../../nutrition/presentation/widgets/nutrition_facts_card.dart';
import '../../../../shared/widgets/ds/slera_page_header.dart';
import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/badges/user_tier_badge.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/media/web_embed_pointer_guard.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../../shared/widgets/layout/slera_bottom_action_bar.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../pantry/domain/entities/confidence_level.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/domain/services/pantry_ingredient.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../../shared/models/integrated_ingredient.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../../cooking/presentation/providers/cooking_provider.dart';
import '../../../cooking/presentation/widgets/meal_prep_scheduler_sheet.dart';
import '../../../social/presentation/widgets/report_sheet.dart';
import '../../../meal_planning/presentation/widgets/meal_plan_scheduling_sheet.dart';
import '../../domain/entities/ingredient.dart';
import '../../domain/entities/recipe.dart';
import '../../domain/entities/recipe_rating.dart';
import '../../domain/entities/step.dart';
import '../../domain/services/recipe_dietary_tagger.dart';
import '../../domain/services/recipe_pantry_matcher.dart';
import '../providers/pantry_recipe_matcher_provider.dart';
import '../../domain/services/variation_goal_catalog.dart';
import '../../data/services/public_variation_service.dart';
import '../providers/recipe_provider.dart';
import '../widgets/rating_list_sheet.dart';
import '../providers/recipe_translation_provider.dart';
import '../../../../services/ai/recipe_translation_service.dart';
import '../../../../shared/widgets/social/social_action_bar.dart'
    show resolveDisplayedSocialCount;
import '../../../../shared/widgets/social/threaded_comments_sheet.dart';
import '../../../plates/domain/entities/plate_post.dart';
import '../../../plates/presentation/providers/plate_providers.dart';
import '../../../plates/presentation/widgets/share_plate_sheet.dart';
import '../../../recipe_parser/data/services/recipe_library_export_service.dart';
import '../providers/recipe_adaptation_provider.dart';
import '../providers/recipe_cost_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../../shared/providers/app_settings_provider.dart';
import '../../../../shared/utils/culinary_quantity_formatter.dart';
import '../../../../shared/utils/unit_converter.dart';
import '../../../shopping/domain/services/ingredient_cost_resolver.dart';
import '../../../shopping/domain/services/price_trust_summary.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../../chat/presentation/pages/chat_page.dart';
import '../../../social/presentation/providers/repost_provider.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import '../widgets/price_contribution_sheet.dart';
import '../widgets/recipe_cost_tier_breakdown_sheet.dart';
import '../widgets/recipe_trust_labels.dart';
import '../widgets/variation_selection_sheet.dart';
import '../widgets/variation_selector.dart';

bool recipeDetailUsesTwoPaneForWidth(double width) {
  return SleraBreakpoints.supportsTwoPane(width);
}

@visibleForTesting
double clampRecipeOverlayPlayerHeight(double paintHeight, double screenHeight) {
  final maxHeight = math.max(80.0, screenHeight);
  return paintHeight.clamp(80.0, maxHeight).toDouble();
}

class RecipeDetailPage extends ConsumerStatefulWidget {
  const RecipeDetailPage({super.key, required this.id});
  final String id;

  @override
  ConsumerState<RecipeDetailPage> createState() => _RecipeDetailPageState();
}

enum _SharedVideoPlacement { hidden, hero, pip }

class _RecipeDetailPageState extends ConsumerState<RecipeDetailPage>
    with TickerProviderStateMixin {
  static const double _toolbarHeight = AppSpacing.xxl + AppSpacing.lg;

  var _showTranslated = false;
  var _showAdapted = false;
  var _servingScale = 1.0;
  var _hasExplicitServingScale = false;
  int? _activeStepVideoTimestamp;
  int? _activeStepVideoEndTimestamp;
  var _autoActivateSharedVideo = false;
  var _videoEngaged = false;
  var _isVideoPipExpanded = false;
  var _pipDismissedWhileObstructed = false;
  var _pipDockedLeft = false;
  double? _pipCustomTop;
  final ValueNotifier<Offset?> _pipDragOffsetNotifier = ValueNotifier<Offset?>(
    null,
  );
  var _geometrySyncScheduled = false;
  final Map<String, double> _heroAspectRatios = {};
  final Set<String> _probedHeroUrls = {};
  final _videoHostStackKey = GlobalKey();
  final _heroViewportKey = GlobalKey();
  final _tabBarHeaderKey = GlobalKey();
  final _tabViewportKey = GlobalKey();
  final _sharedStepsVideoPlayerKey = GlobalKey<StepVideoSyncState>();
  final ValueNotifier<
    ({
      Rect? heroRect,
      double heroFullHeight,
      Rect? viewport,
      double? tabBarBottom,
      int tabIndex,
    })
  >
  _videoGeometryNotifier =
      ValueNotifier<
        ({
          Rect? heroRect,
          double heroFullHeight,
          Rect? viewport,
          double? tabBarBottom,
          int tabIndex,
        })
      >((
        heroRect: null,
        heroFullHeight: 0,
        viewport: null,
        tabBarBottom: null,
        tabIndex: 0,
      ));
  final _headerController = PageController();
  late final TabController _tabController;
  late final AnimationController _videoFlightController;
  _SharedVideoPlacement _currentPlacement = _SharedVideoPlacement.hidden;
  Rect? _flightFromRect;
  double _flightFromRadius = 0.0;
  Rect? _lastPaintedRect;
  double _lastPaintedRadius = 0.0;
  Drag? _activeVideoScrollDrag;
  double _activeHeroFullHeight = 0.0;

  void _probeHeroImageAspectRatio(String url) {
    if (kIsWeb) return;
    final trimmed = url.trim();
    if (trimmed.isEmpty || _probedHeroUrls.contains(trimmed)) return;
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      return;
    }
    _probedHeroUrls.add(trimmed);
    final provider = CachedNetworkImageProvider(trimmed);
    final stream = provider.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (ImageInfo info, bool _) {
        final w = info.image.width.toDouble();
        final h = info.image.height.toDouble();
        stream.removeListener(listener);
        if (w > 0 && h > 0 && mounted) {
          final ratio = w / h;
          if ((_heroAspectRatios[trimmed] ?? -1) != ratio) {
            setState(() => _heroAspectRatios[trimmed] = ratio);
          }
        }
      },
      onError: (_, _) {
        stream.removeListener(listener);
      },
    );
    stream.addListener(listener);
  }

  Widget _buildAmbientHeroBackdrop({
    required ThemeData theme,
    required List<String> allImages,
    required String? sharedVideoUrl,
    required String? fallbackSourceUrl,
    required bool isEngaged,
  }) {
    final isDark = theme.brightness == Brightness.dark;
    final thumbnailUrl = allImages.isNotEmpty
        ? allImages.first
        : youtubeVideoThumbnailUrl(sharedVideoUrl ?? fallbackSourceUrl);

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: theme.scaffoldBackgroundColor),
          if (thumbnailUrl != null && thumbnailUrl.trim().isNotEmpty)
            RepaintBoundary(
              child: Opacity(
                opacity: isEngaged ? (isDark ? 0.35 : 0.28) : 0.35,
                child: RecipeImage(
                  url: thumbnailUrl,
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.cover,
                  borderRadius: BorderRadius.zero,
                  memCacheWidthOverride: 32,
                ),
              ),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  theme.scaffoldBackgroundColor.withValues(
                    alpha: isEngaged
                        ? (isDark ? 0.48 : 0.42)
                        : (isDark ? 0.52 : 0.48),
                  ),
                  theme.scaffoldBackgroundColor.withValues(
                    alpha: isDark ? 0.72 : 0.68,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  ({double width, double height}) _resolveVideoPipSize({
    required Size screenSize,
    required EdgeInsets safePadding,
    required double bottomReserve,
    required bool isPortrait,
    required bool isExpanded,
  }) {
    if (isPortrait) {
      const portraitAspect = 9 / 16;
      final maxPipVideoH = math.max(
        260.0,
        screenSize.height -
            safePadding.vertical -
            _toolbarHeight -
            bottomReserve -
            AppSpacing.md,
      );
      final maxPipW = math.max(148.0, screenSize.width - AppSpacing.xl);
      final targetVideoH = isExpanded
          ? math.min(maxPipVideoH, 600.0)
          : math.min(maxPipVideoH, 296.0);
      final w = math.min(maxPipW, targetVideoH * portraitAspect);
      return (width: w, height: w / portraitAspect);
    }
    const landscapeAspect = 16 / 9;
    final maxPipW = screenSize.width - AppSpacing.xl;
    final w = math.min(maxPipW, isExpanded ? 360.0 : 272.0);
    return (width: w, height: w / landscapeAspect);
  }

  double _resolveHeroContentHeight({
    required double containerWidth,
    required double screenHeight,
    required List<String> allImages,
    required String? sharedVideoUrl,
    required bool isPortraitHeroVideo,
    required bool isTwoPane,
  }) {
    if (_videoEngaged && sharedVideoUrl != null) {
      if (isPortraitHeroVideo) {
        if (isTwoPane) {
          return (screenHeight * 0.62).clamp(440.0, 580.0).toDouble();
        }
        final maxH = math.max(180.0, screenHeight * 0.68);
        final minH = math.min(460.0, maxH);
        return (containerWidth * (16 / 9)).clamp(minH, maxH).toDouble();
      }
      return (containerWidth * (9 / 16)).clamp(230.0, 340.0).toDouble();
    }

    if (sharedVideoUrl != null) {
      if (isPortraitHeroVideo) {
        if (isTwoPane) return 440.0;
        final maxH = math.max(180.0, math.min(screenHeight * 0.60, 520.0));
        final minH = math.min(380.0, maxH);
        return (containerWidth / 0.70).clamp(minH, maxH).toDouble();
      }
      return (containerWidth * (9 / 16)).clamp(220.0, 340.0).toDouble();
    }

    if (allImages.isEmpty) {
      return isTwoPane ? 0.0 : _toolbarHeight;
    }

    final activeIdx = _headerController.hasClients
        ? (_headerController.page?.round() ?? 0).clamp(0, allImages.length - 1)
        : 0;
    final activeUrl = allImages[activeIdx];
    final probed = _heroAspectRatios[activeUrl];
    final clampedRatio = (probed ?? (4 / 3)).clamp(0.75, 1.75).toDouble();
    final maxH = math.max(
      120.0,
      isTwoPane ? 440.0 : math.min(screenHeight * 0.58, 480.0),
    ).toDouble();
    final minH = math.min(220.0, maxH);
    return (containerWidth / clampedRatio).clamp(minH, maxH).toDouble();
  }

  String? _resolveSharedVideoUrl(Recipe displayRecipe) {
    final direct = displayRecipe.videoUrl?.trim();
    if (direct != null && direct.isNotEmpty) return direct;
    final src = displayRecipe.sourceUrl?.trim();
    if (src != null && src.isNotEmpty && extractYouTubeVideoId(src) != null) {
      return src;
    }
    for (final step in displayRecipe.steps) {
      for (final v in step.videoUrls) {
        if (v.trim().isNotEmpty) return v.trim();
      }
    }
    return null;
  }

  void _onTabChangedForVideo() {
    _scheduleVideoGeometrySync();
  }

  bool _handleScrollNotification(
    ScrollNotification notification, {
    bool adjustHero = true,
  }) {
    if (!_videoEngaged) return false;

    if (notification is ScrollUpdateNotification &&
        notification.metrics.axis == Axis.vertical &&
        notification.scrollDelta != null &&
        notification.scrollDelta != 0.0) {
      if (notification.depth > 0) {
        return false;
      }

      final prev = _videoGeometryNotifier.value;
      if (prev.heroRect == null) {
        _scheduleVideoGeometrySync();
        return false;
      }

      if (adjustHero) {
        final h = prev.heroRect!;
        final maxBottom = prev.heroFullHeight > 0
            ? h.top + prev.heroFullHeight
            : double.infinity;
        final nextBottom = (h.bottom - notification.scrollDelta!).clamp(
          h.top,
          maxBottom,
        );
        if ((nextBottom - h.bottom).abs() > 0.5) {
          final nextHero = Rect.fromLTRB(h.left, h.top, h.right, nextBottom);
          _videoGeometryNotifier.value = (
            heroRect: nextHero,
            heroFullHeight: prev.heroFullHeight,
            viewport: prev.viewport,
            tabBarBottom: prev.tabBarBottom,
            tabIndex: prev.tabIndex,
          );
          final stackBox =
              _videoHostStackKey.currentContext?.findRenderObject() as RenderBox?;
          if (stackBox != null && stackBox.hasSize) {
            _syncPlacementAnimation(
              useTwoPane: recipeDetailUsesTwoPaneForWidth(stackBox.size.width),
              stackSize: stackBox.size,
            );
          }
        }
      }
      return false;
    }

    if (notification is ScrollEndNotification ||
        notification is ScrollMetricsNotification) {
      _scheduleVideoGeometrySync();
    }
    return false;
  }

  Rect? _measureBoxInStack(GlobalKey key, RenderBox stackBox) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    final topLeft = box.localToGlobal(Offset.zero, ancestor: stackBox);
    return topLeft & box.size;
  }

  bool _rectNearlyEqual(Rect? a, Rect? b) {
    if (a == null && b == null) return true;
    if (a == null || b == null) return false;
    return (a.top - b.top).abs() < 0.5 &&
        (a.left - b.left).abs() < 0.5 &&
        (a.width - b.width).abs() < 0.5 &&
        (a.height - b.height).abs() < 0.5;
  }

  void _scheduleVideoGeometrySync() {
    if (_geometrySyncScheduled) return;
    _geometrySyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _geometrySyncScheduled = false;
      if (!mounted) return;
      final stackBox =
          _videoHostStackKey.currentContext?.findRenderObject() as RenderBox?;
      if (stackBox == null || !stackBox.hasSize) return;

      final nextHeroRect = _measureBoxInStack(_heroViewportKey, stackBox);
      final nextViewportRect = _measureBoxInStack(_tabViewportKey, stackBox);
      final tabBarRect = _measureBoxInStack(_tabBarHeaderKey, stackBox);
      final nextTabBarBottom = tabBarRect?.bottom;
      final nextHeroFullHeight = _activeHeroFullHeight;

      final tabIdx = _tabController.index;
      final prev = _videoGeometryNotifier.value;
      final unchanged =
          _rectNearlyEqual(prev.heroRect, nextHeroRect) &&
          (prev.heroFullHeight - nextHeroFullHeight).abs() < 0.5 &&
          _rectNearlyEqual(prev.viewport, nextViewportRect) &&
          ((prev.tabBarBottom == null && nextTabBarBottom == null) ||
              (prev.tabBarBottom != null &&
                  nextTabBarBottom != null &&
                  (prev.tabBarBottom! - nextTabBarBottom).abs() < 0.5)) &&
          prev.tabIndex == tabIdx;
      if (unchanged) return;

      final isHeroVisibleUnobstructed =
          nextHeroRect != null &&
          nextHeroFullHeight > 0 &&
          nextHeroRect.height >= nextHeroFullHeight * 0.78 &&
          nextHeroRect.top >= -2.0;
      if (isHeroVisibleUnobstructed && _pipDismissedWhileObstructed) {
        _pipDismissedWhileObstructed = false;
      }

      _videoGeometryNotifier.value = (
        heroRect: nextHeroRect,
        heroFullHeight: nextHeroFullHeight,
        viewport: nextViewportRect,
        tabBarBottom: nextTabBarBottom,
        tabIndex: tabIdx,
      );
      _syncPlacementAnimation(
        useTwoPane: recipeDetailUsesTwoPaneForWidth(stackBox.size.width),
        stackSize: stackBox.size,
      );
    });
  }

  _SharedVideoPlacement _computeDesiredPlacement({
    required ({
      Rect? heroRect,
      double heroFullHeight,
      Rect? viewport,
      double? tabBarBottom,
      int tabIndex,
    }) geo,
    required bool useTwoPane,
  }) {
    if (!_videoEngaged) return _SharedVideoPlacement.hidden;

    final isHeroUnobstructed =
        geo.heroRect != null &&
        geo.heroFullHeight > 0 &&
        geo.heroRect!.height >= geo.heroFullHeight * 0.78 &&
        geo.heroRect!.top >= -2.0;

    if (isHeroUnobstructed) return _SharedVideoPlacement.hero;
    if (!_pipDismissedWhileObstructed) return _SharedVideoPlacement.pip;
    return _SharedVideoPlacement.hidden;
  }

  void _syncPlacementAnimation({
    required bool useTwoPane,
    required Size stackSize,
  }) {
    final desired = _computeDesiredPlacement(
      geo: _videoGeometryNotifier.value,
      useTwoPane: useTwoPane,
    );
    if (desired == _currentPlacement) return;

    final shouldAnimate =
        _lastPaintedRect != null &&
        _currentPlacement != _SharedVideoPlacement.hidden &&
        desired != _SharedVideoPlacement.hidden;

    _currentPlacement = desired;
    if (shouldAnimate) {
      _flightFromRect = _lastPaintedRect;
      _flightFromRadius = _lastPaintedRadius;
      _videoFlightController.forward(from: 0.0);
    } else {
      _flightFromRect = null;
      _videoFlightController.value = 1.0;
    }
  }

  void _triggerPlacementUpdateAfterState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final stackBox =
          _videoHostStackKey.currentContext?.findRenderObject() as RenderBox?;
      if (stackBox == null || !stackBox.hasSize) return;
      _syncPlacementAnimation(
        useTwoPane: recipeDetailUsesTwoPaneForWidth(stackBox.size.width),
        stackSize: stackBox.size,
      );
      _scheduleVideoGeometrySync();
    });
  }

  void _handleInlineVideoDragStart(DragStartDetails details) {
    _activeVideoScrollDrag?.cancel();
    _activeVideoScrollDrag = null;
    final targetContext = _heroViewportKey.currentContext;
    final scrollable = targetContext != null
        ? Scrollable.maybeOf(targetContext)
        : null;
    if (scrollable == null) return;
    _activeVideoScrollDrag = scrollable.position.drag(details, () {
      _activeVideoScrollDrag = null;
    });
  }

  void _handleInlineVideoDragUpdate(DragUpdateDetails details) {
    _activeVideoScrollDrag?.update(details);
  }

  void _handleInlineVideoDragEnd(DragEndDetails details) {
    _activeVideoScrollDrag?.end(details);
    _activeVideoScrollDrag = null;
  }

  void _handleInlineVideoDragCancel() {
    _activeVideoScrollDrag?.cancel();
    _activeVideoScrollDrag = null;
  }

  void _openHeroVideo() {
    setState(() {
      _videoEngaged = true;
      _pipDismissedWhileObstructed = false;
      _autoActivateSharedVideo = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _sharedStepsVideoPlayerKey.currentState?.playVideo();
      _triggerPlacementUpdateAfterState();
    });
  }

  void _jumpToStepTimestamp(Step step) {
    setState(() {
      _videoEngaged = true;
      _pipDismissedWhileObstructed = false;
      _activeStepVideoTimestamp = step.videoTimestamp ?? 0;
      _activeStepVideoEndTimestamp = step.videoEndTimestamp;
      _autoActivateSharedVideo = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _sharedStepsVideoPlayerKey.currentState?.restartFromTimestamp();
      _triggerPlacementUpdateAfterState();
    });
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChangedForVideo);
    _videoFlightController = AnimationController(
      vsync: this,
      duration: AppAnimations.medium,
      value: 1.0,
    );
    _loadRecipe();
  }

  @override
  void dispose() {
    _activeVideoScrollDrag?.cancel();
    _tabController.removeListener(_onTabChangedForVideo);
    _tabController.dispose();
    _videoFlightController.dispose();
    _headerController.dispose();
    _videoGeometryNotifier.dispose();
    _pipDragOffsetNotifier.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant RecipeDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      _activeVideoScrollDrag?.cancel();
      _activeVideoScrollDrag = null;
      _showTranslated = false;
      _showAdapted = false;
      _activeStepVideoTimestamp = null;
      _activeStepVideoEndTimestamp = null;
      _autoActivateSharedVideo = false;
      _videoEngaged = false;
      _isVideoPipExpanded = false;
      _pipDockedLeft = false;
      _pipCustomTop = null;
      _pipDragOffsetNotifier.value = null;
      _pipDismissedWhileObstructed = false;
      _currentPlacement = _SharedVideoPlacement.hidden;
      _flightFromRect = null;
      _lastPaintedRect = null;
      _videoFlightController.value = 1.0;
      _probedHeroUrls.clear();
      _heroAspectRatios.clear();
      _loadRecipe();
    }
  }

  void _loadRecipe() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(recipeControllerProvider.notifier).load(widget.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final recipeAsync = ref.watch(recipeStreamProvider(widget.id));
    final authState = ref.watch(authStateProvider);
    final currentUser = authState.value;

    final translationState = ref.watch(recipeTranslationProvider(widget.id));
    final adaptationState = ref.watch(recipeAdaptationProvider(widget.id));
    final personalizationAsync = ref.watch(personalizationProvider);

    return recipeAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: AppleLoadingIndicator())),
      error: (e, _) => Scaffold(
        appBar: SleraDesktopAppBar(leading: const SleraBackButton()),
        body: Center(
          child: AdaptiveContentWidth(
            maxWidth: 640,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: AppEmptyState.error(
              title: t.couldNotLoadRecipes,
              message: e.toString(),
              action: SleraButton.outlined(
                label: t.tryAgain,
                onPressed: () {
                  ref.invalidate(recipeStreamProvider(widget.id));
                  _loadRecipe();
                },
              ),
            ),
          ),
        ),
      ),
      data: (recipe) {
        if (recipe == null) {
          return Scaffold(
            appBar: SleraDesktopAppBar(leading: const SleraBackButton()),
            body: Center(
              child: AdaptiveContentWidth(
                maxWidth: 640,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: AppEmptyState(
                  iconPair: AppIcons.search,
                  title: t.errorSomethingWentWrong,
                  message: t.recipeNotFound,
                ),
              ),
            ),
          );
        }

        final isExternalImport = recipe.isExternalImport;
        final isOwner = !isExternalImport && currentUser?.id == recipe.authorId;
        final authorAsync = ref.watch(userProfileProvider(recipe.authorId));
        final personalization =
            personalizationAsync.asData?.value ?? UserPersonalization.empty();

        final isVariationDerived =
            recipe.sourceType == 'variation' ||
            (recipe.parentRecipeId != null &&
                recipe.parentRecipeId!.isNotEmpty) ||
            (recipe.inspiredByRecipeId != null &&
                recipe.inspiredByRecipeId!.isNotEmpty) ||
            recipe.variationKind != null;

        final List<String> matchedAllergens;
        final List<String> matchedProhibitions;
        if (personalization.allergies.isNotEmpty ||
            personalization.foodProhibitions.isNotEmpty) {
          final haystack =
              '${recipe.title} ${recipe.description} ${recipe.ingredients.map((e) => e.name).join(' ')}'
                  .toLowerCase();
          final risks = AllergenDictionary.matchDietaryRisks(
            haystack: haystack,
            allergies: personalization.allergies,
            prohibitions: personalization.foodProhibitions,
          );
          matchedAllergens = risks.allergies;
          matchedProhibitions = risks.prohibitions;
        } else {
          matchedAllergens = const [];
          matchedProhibitions = const [];
        }

        final locale = Localizations.localeOf(context).languageCode;
        final canTranslate =
            RecipeTranslationService.shouldOfferRecipeTranslation(
              recipe: recipe,
              targetLanguage: locale,
            );

        var activeRecipe = recipe;
        if (_showAdapted && adaptationState.adaptedRecipe != null) {
          activeRecipe = adaptationState.adaptedRecipe!;
        } else if (_showTranslated &&
            translationState.translatedRecipe != null) {
          activeRecipe = translationState.translatedRecipe!;
        }

        // Item 2 Fix: Stable serving scaling
        // Calculate scale properly to avoid halving when same as original
        final baseServings = activeRecipe.servings > 0
            ? activeRecipe.servings
            : (recipe.servings > 0 ? recipe.servings : 1);
        final displayServings = math.max(1, (baseServings * _servingScale).round());
        final effectiveScale = displayServings == baseServings
            ? 1.0
            : _servingScale;

        // Apply default household size only before the user explicitly picks a serving scale
        var finalScale = effectiveScale;
        var finalServings = displayServings;
        if (!_hasExplicitServingScale &&
            effectiveScale == 1.0 &&
            personalization.householdSize > 0 &&
            baseServings != personalization.householdSize) {
          finalScale = personalization.householdSize / baseServings;
          finalServings = personalization.householdSize;
        }

        final displayRecipe = activeRecipe.copyWith(
          servings: finalServings,
          ingredients: activeRecipe.ingredients.map((ing) {
            final scaledQty = ing.quantity * finalScale;
            return ing.copyWith(quantity: scaledQty, unit: ing.unit);
          }).toList(),
        );

        final costRequest = RecipeCostRequest.forRecipe(
          activeRecipe,
          region: personalization.region,
          currency: personalization.currency,
        );
        final costState = ref.watch(recipeCostProvider(costRequest));

        final width = MediaQuery.sizeOf(context).width;
        final useTwoPane = recipeDetailUsesTwoPaneForWidth(width);
        final sharedVideoUrl = _resolveSharedVideoUrl(displayRecipe);
        final rawSourceUrl = displayRecipe.sourceUrl?.trim();
        final fallbackYoutubeThumb = youtubeVideoThumbnailUrl(
          sharedVideoUrl ?? rawSourceUrl,
        );
        final allImages = _deduplicateImageUrls([
          if (recipe.mainImageUrl != null &&
              recipe.mainImageUrl!.trim().isNotEmpty)
            recipe.mainImageUrl!,
          if (recipe.thumbnailUrl != null &&
              recipe.thumbnailUrl!.trim().isNotEmpty)
            recipe.thumbnailUrl!,
          ...recipe.imageUrls,
          if (recipe.mainImageUrl == null &&
              recipe.thumbnailUrl == null &&
              recipe.imageUrls.isEmpty &&
              fallbackYoutubeThumb != null)
            fallbackYoutubeThumb,
        ]);

        final publicVariations =
            ref
                .watch(publicRecipeVariationsProvider(recipe.id))
                .asData
                ?.value ??
            const <Recipe>[];
        final variations = _mergedVariationList(
          inlineVariations: recipe.variations.values,
          publicVariations: publicVariations,
        );
        final variationSuggestions = VariationGoalCatalog.suggestions(
          dietaryPreferences: personalization.dietaryPreferences,
          foodProhibitions: personalization.foodProhibitions,
          allergies: personalization.allergies,
          cuisinePreferences: personalization.cuisinePreferences,
          primaryGoals: personalization.primaryGoals,
          appliances: personalization.appliances,
          mealFocus: personalization.mealFocus,
          region: personalization.region,
          householdSize: personalization.householdSize,
        );
        final isPortraitHeroVideo =
            (sharedVideoUrl != null &&
                isPortraitSocialVideoUrl(sharedVideoUrl)) ||
            (rawSourceUrl != null && isPortraitSocialVideoUrl(rawSourceUrl));
        final screenHeight = MediaQuery.sizeOf(context).height;
        if (sharedVideoUrl == null && allImages.isNotEmpty) {
          _probeHeroImageAspectRatio(allImages.first);
        }
        final safeTop = MediaQuery.paddingOf(context).top;
        final mobileHeroExpandedHeight = _resolveHeroContentHeight(
          containerWidth: width,
          screenHeight: screenHeight,
          allImages: allImages,
          sharedVideoUrl: sharedVideoUrl,
          isPortraitHeroVideo: isPortraitHeroVideo,
          isTwoPane: false,
        );
        final twoPaneHeroHeight = _resolveHeroContentHeight(
          containerWidth: (width * 0.42).clamp(280.0, 560.0),
          screenHeight: screenHeight,
          allImages: allImages,
          sharedVideoUrl: sharedVideoUrl,
          isPortraitHeroVideo: isPortraitHeroVideo,
          isTwoPane: true,
        );
        _activeHeroFullHeight = useTwoPane
            ? (allImages.isNotEmpty || (_videoEngaged && sharedVideoUrl != null)
                  ? twoPaneHeroHeight
                  : 0.0)
            : ((allImages.isNotEmpty || (_videoEngaged && sharedVideoUrl != null))
                  ? (mobileHeroExpandedHeight + safeTop)
                  : 0.0);

        final mountSharedVideo = sharedVideoUrl != null && _videoEngaged;

        if (mountSharedVideo) {
          _scheduleVideoGeometrySync();
        }

        final pageScaffold = useTwoPane
            ? _buildTwoPaneLayout(
                context: context,
                recipe: recipe,
                displayRecipe: displayRecipe,
                activeRecipe: activeRecipe,
                isVariationDerived: isVariationDerived,
                isOwner: isOwner,
                currentUser: currentUser,
                authorAsync: authorAsync,
                personalization: personalization,
                matchedAllergens: matchedAllergens,
                matchedProhibitions: matchedProhibitions,
                locale: locale,
                canTranslate: canTranslate,
                translationState: translationState,
                adaptationState: adaptationState,
                costState: costState,
                finalScale: finalScale,
                allImages: allImages,
                twoPaneHeroHeight: twoPaneHeroHeight,
                variations: variations,
                variationSuggestions: variationSuggestions,
                theme: theme,
                t: t,
              )
            : Scaffold(
                bottomNavigationBar: _buildBottomCtaBar(
                  context: context,
                  activeDisplay: displayRecipe,
                  t: t,
                  theme: theme,
                ),
                body: NotificationListener<ScrollNotification>(
                  onNotification: _handleScrollNotification,
                  child: SleraFloatingAppBarShell(
                    appBar: SleraFloatingPillBar(
                      leading: const SleraBackButton(),
                      title: displayRecipe.title,
                      actions: _buildAppBarActions(
                        recipe: recipe,
                        displayRecipe: displayRecipe,
                        isOwner: isOwner,
                        canTranslate: canTranslate,
                        locale: locale,
                      ),
                    ),
                    builder: (context, topClearanceSliver) => NestedScrollView(
                      floatHeaderSlivers: false,
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      headerSliverBuilder: (context, innerBoxIsScrolled) => [
                        topClearanceSliver,
                      if (allImages.isNotEmpty ||
                          (sharedVideoUrl != null && _videoEngaged))
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.screenPadding,
                              AppSpacing.xs,
                              AppSpacing.screenPadding,
                              AppSpacing.sm,
                            ),
                            child: ClipRRect(
                              borderRadius: AppRadius.cardRadius,
                              child: SizedBox(
                                height: mobileHeroExpandedHeight,
                                width: double.infinity,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    if (sharedVideoUrl != null && _videoEngaged)
                                      _buildAmbientHeroBackdrop(
                                        theme: theme,
                                        allImages: allImages,
                                        sharedVideoUrl: sharedVideoUrl,
                                        fallbackSourceUrl:
                                            displayRecipe.sourceUrl,
                                        isEngaged: true,
                                      )
                                    else if (allImages.isNotEmpty)
                                      Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          PageView.builder(
                                            controller: _headerController,
                                            physics:
                                                const BouncingScrollPhysics(),
                                            itemCount: allImages.length,
                                            onPageChanged: (index) {
                                              if (sharedVideoUrl == null &&
                                                  index >= 0 &&
                                                  index < allImages.length) {
                                                _probeHeroImageAspectRatio(
                                                  allImages[index],
                                                );
                                              }
                                            },
                                            itemBuilder: (context, index) {
                                              final url = allImages[index];
                                              final image = RecipeImage(
                                                url: url,
                                                fit: BoxFit.cover,
                                                borderRadius: BorderRadius.zero,
                                                enableFullscreen:
                                                    sharedVideoUrl == null,
                                                galleryUrls: allImages,
                                              );
                                              if (sharedVideoUrl == null) {
                                                return image;
                                              }
                                              return GestureDetector(
                                                behavior:
                                                    HitTestBehavior.opaque,
                                                onTap: _openHeroVideo,
                                                child: image,
                                              );
                                            },
                                          ),
                                          const Positioned.fill(
                                            child: IgnorePointer(
                                              child: DecoratedBox(
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    begin: Alignment.topCenter,
                                                    end: Alignment.bottomCenter,
                                                    colors: [
                                                      AppColors.transparent,
                                                      AppColors.transparent,
                                                      AppColors.overlayMid,
                                                    ],
                                                    stops: [0.0, 0.72, 1.0],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (sharedVideoUrl != null)
                                            Center(
                                              child: SleraIconButton.filled(
                                                size: SleraIconButtonSize.large,
                                                appIcon: AppIcons.play,
                                                selected: true,
                                                color: AppColors.overlayMid,
                                                iconColor: AppColors.textOnDark,
                                                tooltip: t.chatVideo,
                                                onPressed: _openHeroVideo,
                                              ),
                                            ),
                                          if (allImages.length > 1)
                                            Positioned(
                                              bottom: AppSpacing.base,
                                              left: 0,
                                              right: 0,
                                              child: Center(
                                                child: ListenableBuilder(
                                                  listenable: _headerController,
                                                  builder: (context, _) {
                                                    final currentPage =
                                                        (_headerController
                                                                    .hasClients &&
                                                                _headerController
                                                                        .page !=
                                                                    null)
                                                            ? _headerController
                                                                .page!
                                                                .round()
                                                            : 0;
                                                    return Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        SleraIconButton.ghost(
                                                          size:
                                                              SleraIconButtonSize
                                                                  .small,
                                                          appIcon:
                                                              AppIcons.back,
                                                          iconColor: AppColors
                                                              .textOnPrimary,
                                                          onPressed: currentPage >
                                                                  0
                                                              ? () {
                                                                  _headerController
                                                                      .previousPage(
                                                                    duration:
                                                                        AppAnimations
                                                                            .medium,
                                                                    curve: Curves
                                                                        .easeInOut,
                                                                  );
                                                                }
                                                              : null,
                                                        ),
                                                        const SizedBox(
                                                          width: AppSpacing.xs,
                                                        ),
                                                        ...List.generate(
                                                          allImages.length,
                                                          (i) {
                                                            final isActive =
                                                                currentPage ==
                                                                i;
                                                            return GestureDetector(
                                                              onTap: () {
                                                                _headerController
                                                                    .animateToPage(
                                                                  i,
                                                                  duration:
                                                                      AppAnimations
                                                                          .medium,
                                                                  curve: Curves
                                                                      .easeInOut,
                                                                );
                                                              },
                                                              child: Container(
                                                                width:
                                                                    AppSpacing
                                                                        .sm,
                                                                height:
                                                                    AppSpacing
                                                                        .sm,
                                                                margin: const EdgeInsets.symmetric(
                                                                  horizontal:
                                                                      AppSpacing
                                                                          .xs,
                                                                ),
                                                                decoration: BoxDecoration(
                                                                  shape: BoxShape
                                                                      .circle,
                                                                  color: isActive
                                                                      ? AppColors
                                                                          .textOnPrimary
                                                                      : AppColors
                                                                          .textOnPrimary
                                                                          .withValues(
                                                                            alpha:
                                                                                0.5,
                                                                          ),
                                                                ),
                                                              ),
                                                            );
                                                          },
                                                        ),
                                                        const SizedBox(
                                                          width: AppSpacing.xs,
                                                        ),
                                                        SleraIconButton.ghost(
                                                          size:
                                                              SleraIconButtonSize
                                                                  .small,
                                                          appIcon:
                                                              AppIcons.forward,
                                                          iconColor: AppColors
                                                              .textOnPrimary,
                                                          onPressed: currentPage <
                                                                  allImages
                                                                          .length -
                                                                      1
                                                              ? () {
                                                                  _headerController
                                                                      .nextPage(
                                                                    duration:
                                                                        AppAnimations
                                                                            .medium,
                                                                    curve: Curves
                                                                        .easeInOut,
                                                                  );
                                                                }
                                                              : null,
                                                        ),
                                                      ],
                                                    );
                                                  },
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    Positioned.fill(
                                      child: IgnorePointer(
                                        child: SizedBox.expand(
                                          key: _heroViewportKey,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
              SliverToBoxAdapter(
                child: AdaptiveContentWidth(
                  padding: EdgeInsets.all(
                    SleraBreakpoints.contentSidePaddingForWidth(
                      MediaQuery.sizeOf(context).width,
                      compactPadding: AppSpacing.screenPadding,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (matchedAllergens.isNotEmpty) ...[
                        _PersonalizationWarning(
                          iconPair: AppIcons.error,
                          color: theme.colorScheme.error,
                          message: t.containsAllergen(
                            matchedAllergens.join(', '),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      if (matchedProhibitions.isNotEmpty) ...[
                        _PersonalizationWarning(
                          iconPair: AppIcons.info,
                          color: theme.colorScheme.tertiary,
                          message: t.containsProhibition(
                            matchedProhibitions.join(', '),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      Text(
                        displayRecipe.title,
                        style: AppTypography.title2Emphasized,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      if (recipe.resolvedSourceAuthor != null) ...[
                        Text(
                          t.byAuthor(recipe.resolvedSourceAuthor!),
                          style: AppTypography.subheadlineEmphasized.copyWith(
                            color: AppThemeExtension.of(context).primaryText,
                          ),
                        ),
                      ] else if (recipe.authorId != 'external_source' &&
                          recipe.sourceType != 'imported') ...[
                        isOwner && currentUser != null
                            ? InkWell(
                                onTap: () => context.push(
                                  RouteNames.userProfilePath(currentUser.id),
                                ),
                                borderRadius: AppRadius.smRadius,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    UserAvatar(
                                      url: currentUser.avatarUrl,
                                      radius: 14,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Flexible(
                                      child: Text(
                                        t.byAuthor(
                                          currentUser.displayName.isNotEmpty
                                              ? currentUser.displayName
                                              : currentUser.username,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.subheadlineEmphasized
                                            .copyWith(
                                              color: AppThemeExtension.of(
                                                context,
                                              ).primaryText,
                                            ),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    UserTierBadge(
                                      tier: currentUser.subscriptionTier,
                                      size: 16,
                                    ),
                                  ],
                                ),
                              )
                            : authorAsync.when(
                                data: (author) => author != null
                                    ? InkWell(
                                        onTap: () => context.push(
                                          RouteNames.userProfilePath(author.id),
                                        ),
                                        borderRadius: AppRadius.smRadius,
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            UserAvatar(
                                              url: author.avatarUrl,
                                              radius: 14,
                                            ),
                                            const SizedBox(
                                              width: AppSpacing.sm,
                                            ),
                                            Flexible(
                                              child: Text(
                                                t.byAuthor(author.displayName),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTypography
                                                    .subheadlineEmphasized
                                                    .copyWith(
                                                      color:
                                                          AppThemeExtension.of(
                                                            context,
                                                          ).primaryText,
                                                    ),
                                              ),
                                            ),
                                            const SizedBox(
                                              width: AppSpacing.xs,
                                            ),
                                            UserTierBadge(
                                              tier: author.subscriptionTier,
                                              size: 16,
                                            ),
                                          ],
                                        ),
                                      )
                                    : const SizedBox.shrink(),
                                loading: () => const SizedBox.shrink(),
                                error: (_, _) => const SizedBox.shrink(),
                              ),
                      ],
                      const SizedBox(height: AppSpacing.xs),
                      Builder(
                        builder: (context) {
                          final ext = AppThemeExtension.of(context);
                          final ratings =
                              ref
                                  .watch(recipeRatingsProvider(recipe.id))
                                  .asData
                                  ?.value ??
                              const <RecipeRating>[];
                          final plates =
                              ref
                                  .watch(recipePlatesProvider(recipe.id))
                                  .asData
                                  ?.value ??
                              const <PlatePost>[];
                          final summary = _mergeRatingAndPlateSummary(
                            ratings,
                            plates,
                          );
                          final count = summary.count;
                          final avg = summary.average;

                          return InkWell(
                            onTap: () => RatingListSheet.show(
                              context,
                              recipe.id,
                              recipeTitle: displayRecipe.title,
                            ),
                            borderRadius: AppRadius.mdRadius,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.xs,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AppIcon(
                                    AppIcons.star,
                                    selected: count > 0,
                                    color: count > 0
                                        ? ext.starColor
                                        : ext.textTertiary,
                                    size: AppIconSize.inline,
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Text(
                                    avg > 0 ? avg.toStringAsFixed(1) : '—',
                                    style: AppTypography.title3Emphasized
                                        .copyWith(
                                          color: count > 0
                                              ? ext.textPrimary
                                              : ext.textTertiary,
                                        )
                                        .tabularFigures(),
                                  ),
                                  const SizedBox(width: AppSpacing.xs6),
                                  Flexible(
                                    child: Text(
                                      '($count ${count == 1 ? t.review : t.reviews})',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.caption1.copyWith(
                                        color: ext.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (displayRecipe.description.isNotEmpty) ...[
                        _CollapsableDescription(
                          description: displayRecipe.description,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                      ],
                      if (recipe.sourceUrl != null &&
                          recipe.sourceUrl!.isNotEmpty) ...[
                        SleraButton.ghost(
                          size: SleraButtonSize.small,
                          padding: EdgeInsets.zero,
                          foregroundColor:
                              AppThemeExtension.of(context).primaryText,
                          onPressed: () =>
                              launchUrl(Uri.parse(recipe.sourceUrl!)),
                          icon: const AppIcon.svg(
                            SleraIcons.link,
                            size: AppIconSize.xs,
                          ),
                          label: t.viewOriginalOn(
                            _getSourceName(recipe.sourceUrl!),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (isOwner)
                            _buildVisibilityBadge(
                              recipe,
                              t,
                              onTap: () => _showVisibilitySheet(recipe),
                            ),
                          if (canTranslate || _showTranslated)
                            _buildTranslateButton(
                              context: context,
                              recipe: recipe,
                              locale: locale,
                              translationState: translationState,
                              t: t,
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      RepeatCookBanner(recipe: recipe),
                      _SocialInteractionRow(recipe: recipe),
                      const SizedBox(height: AppSpacing.md),
                      _buildQuickSpecsRow(
                        context: context,
                        recipe: recipe,
                        displayRecipe: displayRecipe,
                        finalScale: finalScale,
                        t: t,
                        theme: theme,
                      ),
                      Builder(
                        builder: (context) {
                          final effectiveTags = RecipeDietaryTagger.effectiveTags(
                            displayRecipe,
                          );
                          if (effectiveTags.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.md),
                            child: Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xs,
                              children: effectiveTags.map((tag) {
                                final translated = TagTranslator.translate(
                                  tag,
                                  locale,
                                );
                                final capitalized = translated.isEmpty
                                    ? translated
                                    : translated[0].toUpperCase() +
                                          translated.substring(1).toLowerCase();
                                return _DetailTagChip(
                                  label: capitalized,
                                  onTap: () => context.push(
                                    '${RouteNames.search}?tag=${Uri.encodeComponent(tag)}',
                                  ),
                                );
                              }).toList(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: SliverSleraTabBarDelegate(
                  containerKey: _tabBarHeaderKey,
                  tabController: _tabController,
                  isScrollable: false,
                  collapseInactive: false,
                  items: [
                    SleraTabItem(
                      value: 0,
                      label: t.recipeTabIngredients,
                      svgAsset: SleraIcons.list_bullet,
                    ),
                    SleraTabItem(
                      value: 1,
                      label: t.recipeTabSteps,
                      svgAsset: SleraIcons.flame,
                    ),
                    SleraTabItem(
                      value: 2,
                      label: t.recipeTabVariations,
                      svgAsset: SleraIcons.sparkles,
                    ),
                  ],
                ),
              ),
            ],
            body: Container(
              key: _tabViewportKey,
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildIngredientsTab(
                    context: context,
                    recipe: recipe,
                    displayRecipe: displayRecipe,
                    activeRecipe: activeRecipe,
                    finalScale: finalScale,
                    costState: costState,
                    personalization: personalization,
                    theme: theme,
                    t: t,
                  ),
                  _buildStepsTab(
                    context: context,
                    recipe: recipe,
                    displayRecipe: displayRecipe,
                    theme: theme,
                    t: t,
                  ),
                  _buildVariationsTab(
                    context: context,
                    recipe: recipe,
                    displayRecipe: displayRecipe,
                    isVariationDerived: isVariationDerived,
                    variations: variations,
                    variationSuggestions: variationSuggestions,
                    adaptationState: adaptationState,
                    matchedProhibitions: matchedProhibitions,
                    matchedAllergens: matchedAllergens,
                    theme: theme,
                    t: t,
                  ),
                ],
              ),
            ),
          ),
          ),
        ),
      );

        return Stack(
          key: _videoHostStackKey,
          children: [
            pageScaffold,
            if (mountSharedVideo)
              _buildPersistentSharedVideoOverlay(
                context: context,
                recipe: recipe,
                displayRecipe: displayRecipe,
                isOwner: isOwner,
                canTranslate: canTranslate,
                locale: locale,
                sharedVideoUrl: sharedVideoUrl,
                fallbackSourceUrl: displayRecipe.sourceUrl,
                useTwoPane: useTwoPane,
                theme: theme,
                t: t,
              ),
          ],
        );
      },
    );
  }

  Widget _buildPersistentSharedVideoOverlay({
    required BuildContext context,
    required Recipe recipe,
    required Recipe displayRecipe,
    required bool isOwner,
    required bool canTranslate,
    required String locale,
    required String sharedVideoUrl,
    required String? fallbackSourceUrl,
    required bool useTwoPane,
    required ThemeData theme,
    required AppLocalizations t,
  }) {
    final screenSize = MediaQuery.sizeOf(context);
    final safePadding = MediaQuery.paddingOf(context);
    final bottomReserve = useTwoPane
        ? AppSpacing.lg
        : FloatingNavBar.totalHeight(context) + AppSpacing.lg;
    final inlineHeight = StepVideoSync.preferredInlineHeight(
      context,
      videoUrl: sharedVideoUrl,
      fallbackSourceUrl: fallbackSourceUrl,
    );
    final isPortrait =
        isPortraitSocialVideoUrl(sharedVideoUrl) ||
        (fallbackSourceUrl != null &&
            isPortraitSocialVideoUrl(fallbackSourceUrl));

    return Positioned.fill(
      child: Consumer(
        builder: (context, ref, _) {
          final cookingPipRect = ref.watch(cookingPipRectProvider);
          return ValueListenableBuilder<
              ({
                Rect? heroRect,
                double heroFullHeight,
                Rect? viewport,
                double? tabBarBottom,
                int tabIndex,
              })>(
            valueListenable: _videoGeometryNotifier,
            builder: (context, geo, _) {
              return ValueListenableBuilder<Offset?>(
                valueListenable: _pipDragOffsetNotifier,
                builder: (context, pipDragOffset, _) {
                  final targetPlacement = _computeDesiredPlacement(
                    geo: geo,
                    useTwoPane: useTwoPane,
                  );
                  final isPip = targetPlacement == _SharedVideoPlacement.pip;
                  final isHero = targetPlacement == _SharedVideoPlacement.hero;

                  final pipSize = _resolveVideoPipSize(
                    screenSize: screenSize,
                    safePadding: safePadding,
                    bottomReserve: bottomReserve,
                    isPortrait: isPortrait,
                    isExpanded: _isVideoPipExpanded,
                  );
                  final pipWidth = pipSize.width;
                  final pipTotalHeight = pipSize.height;

                  final Rect targetRect;
                  final double targetRadius;
                  final double targetClipTop;
                  final double targetClipBottom;
                  final bool targetVisible;

                  switch (targetPlacement) {
                    case _SharedVideoPlacement.pip:
                      const minPipLeft = AppSpacing.md;
                      final maxPipLeft = math.max(
                        minPipLeft,
                        screenSize.width - pipWidth - AppSpacing.md,
                      );
                      final minPipTop =
                          safePadding.top + _toolbarHeight + AppSpacing.sm;
                      final maxPipTop = math.max(
                        minPipTop,
                        screenSize.height - bottomReserve - pipTotalHeight,
                      );
                      final dockedLeftX = _pipDockedLeft
                          ? minPipLeft
                          : maxPipLeft;
                      final overlapsCookingPipHorizontally =
                          cookingPipRect != null &&
                          cookingPipRect.right > dockedLeftX &&
                          cookingPipRect.left < (dockedLeftX + pipWidth);
                      final defaultTop = overlapsCookingPipHorizontally
                          ? math.max(
                              minPipTop,
                              cookingPipRect.top -
                                  AppSpacing.sm -
                                  pipTotalHeight,
                            )
                          : maxPipTop;
                      final desiredOffset =
                          pipDragOffset ??
                          Offset(dockedLeftX, _pipCustomTop ?? defaultTop);
                      targetRect = Rect.fromLTWH(
                        desiredOffset.dx.clamp(minPipLeft, maxPipLeft),
                        desiredOffset.dy.clamp(minPipTop, maxPipTop),
                        pipWidth,
                        pipTotalHeight,
                      );
                      targetRadius = AppRadius.xl;
                      targetClipTop = 0.0;
                      targetClipBottom = 0.0;
                      targetVisible = true;
                    case _SharedVideoPlacement.hero:
                      final heroRect = geo.heroRect!;
                      if (useTwoPane) {
                        targetRect = heroRect;
                        targetRadius = AppRadius.lg;
                        targetClipTop = safePadding.top;
                        targetClipBottom = 0.0;
                      } else {
                        final heroFullH = geo.heroFullHeight > 0
                            ? geo.heroFullHeight
                            : heroRect.height;
                        final videoBoxHeight = math.max(180.0, heroFullH);
                        targetRect = Rect.fromLTWH(
                          heroRect.left,
                          heroRect.bottom - videoBoxHeight,
                          heroRect.width > 0
                              ? heroRect.width
                              : screenSize.width,
                          videoBoxHeight,
                        );
                        targetRadius = 0.0;
                        targetClipTop = math.max(0.0, heroRect.top);
                        targetClipBottom = math.max(
                          0.0,
                          screenSize.height - heroRect.bottom,
                        );
                      }
                      targetVisible = true;
                    case _SharedVideoPlacement.hidden:
                      targetRect = Rect.fromLTWH(
                        0,
                        -inlineHeight - AppSpacing.xxl,
                        screenSize.width,
                        inlineHeight,
                      );
                      targetRadius = 0.0;
                      targetClipTop = 0.0;
                      targetClipBottom = 0.0;
                      targetVisible = false;
                  }

                  final playerHeight = clampRecipeOverlayPlayerHeight(
                    targetRect.height,
                    screenSize.height,
                  );

                  final playerWidget = StepVideoSync(
                    key: _sharedStepsVideoPlayerKey,
                    imageUrls: const [],
                    videoUrls: [sharedVideoUrl],
                    videoTimestamp: _activeStepVideoTimestamp,
                    videoEndTimestamp: _activeStepVideoEndTimestamp,
                    fallbackVideoUrl: sharedVideoUrl,
                    fallbackSourceUrl: fallbackSourceUrl,
                    enforceClipEnd: false,
                    autoActivateEmbed: _autoActivateSharedVideo,
                    compactMode: isPip && !_isVideoPipExpanded,
                    fillFrame: isHero || isPip,
                    fillAvailableWidth: isHero && !useTwoPane,
                    borderRadius: BorderRadius.zero,
                    showTimestampBadge: false,
                    height: playerHeight,
                    onActivated: () {
                      if (!_videoEngaged && mounted) {
                        setState(() => _videoEngaged = true);
                        _triggerPlacementUpdateAfterState();
                      }
                    },
                  );

                  final stablePlayerChild = RepaintBoundary(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onVerticalDragStart: (!kIsWeb && isHero)
                              ? _handleInlineVideoDragStart
                              : null,
                          onVerticalDragUpdate: (!kIsWeb && isHero)
                              ? _handleInlineVideoDragUpdate
                              : null,
                          onVerticalDragEnd: (!kIsWeb && isHero)
                              ? _handleInlineVideoDragEnd
                              : null,
                          onVerticalDragCancel: (!kIsWeb && isHero)
                              ? _handleInlineVideoDragCancel
                              : null,
                          child: playerWidget,
                        ),
                        if (isPip)
                          Positioned(
                            top: AppSpacing.xs,
                            left: AppSpacing.xs,
                            child: WebPointerBarrier(
                              child: GestureDetector(
                                behavior: HitTestBehavior.translucent,
                                onPanUpdate: (details) {
                                  final current =
                                      _pipDragOffsetNotifier.value ??
                                      targetRect.topLeft;
                                  _pipDragOffsetNotifier.value =
                                      current + details.delta;
                                },
                                onPanEnd: (_) {
                                  final drag = _pipDragOffsetNotifier.value;
                                  if (drag == null) return;
                                  final minTop =
                                      safePadding.top +
                                      _toolbarHeight +
                                      AppSpacing.sm;
                                  final maxTop = math.max(
                                    minTop,
                                    screenSize.height -
                                        bottomReserve -
                                        pipTotalHeight,
                                  );
                                  final centerX = drag.dx + pipWidth / 2;
                                  _pipDragOffsetNotifier.value = null;
                                  setState(() {
                                    _pipDockedLeft =
                                        centerX < screenSize.width / 2;
                                    _pipCustomTop = drag.dy.clamp(
                                      minTop,
                                      maxTop,
                                    );
                                  });
                                },
                                onPanCancel: () {
                                  final drag = _pipDragOffsetNotifier.value;
                                  if (drag == null) return;
                                  final minTop =
                                      safePadding.top +
                                      _toolbarHeight +
                                      AppSpacing.sm;
                                  final maxTop = math.max(
                                    minTop,
                                    screenSize.height -
                                        bottomReserve -
                                        pipTotalHeight,
                                  );
                                  final centerX = drag.dx + pipWidth / 2;
                                  _pipDragOffsetNotifier.value = null;
                                  setState(() {
                                    _pipDockedLeft =
                                        centerX < screenSize.width / 2;
                                    _pipCustomTop = drag.dy.clamp(
                                      minTop,
                                      maxTop,
                                    );
                                  });
                                },
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SleraIconButton.tonal(
                                      size: SleraIconButtonSize.small,
                                      color: theme.scaffoldBackgroundColor
                                          .withValues(alpha: 0.75),
                                      appIcon: AppIconPair.svg(
                                        svgOutline: _isVideoPipExpanded
                                            ? SleraIcons.arrow_down_right
                                            : SleraIcons.arrow_up_left,
                                        svgFill: _isVideoPipExpanded
                                            ? SleraIcons.arrow_down_rightFill
                                            : SleraIcons.arrow_up_leftFill,
                                      ),
                                      tooltip: _isVideoPipExpanded
                                          ? t.pipCollapseTooltip
                                          : t.pipExpandTooltip,
                                      onPressed: () {
                                        final nextExpanded =
                                            !_isVideoPipExpanded;
                                        final nextSize = _resolveVideoPipSize(
                                          screenSize: screenSize,
                                          safePadding: safePadding,
                                          bottomReserve: bottomReserve,
                                          isPortrait: isPortrait,
                                          isExpanded: nextExpanded,
                                        );
                                        final minTop =
                                            safePadding.top +
                                            _toolbarHeight +
                                            AppSpacing.sm;
                                        final nextMaxTop = math.max(
                                          minTop,
                                          screenSize.height -
                                              bottomReserve -
                                              nextSize.height,
                                        );
                                        final bottomAnchor =
                                            targetRect.top + targetRect.height;
                                        _pipDragOffsetNotifier.value = null;
                                        setState(() {
                                          _isVideoPipExpanded = nextExpanded;
                                          _pipCustomTop =
                                              (bottomAnchor - nextSize.height)
                                                  .clamp(minTop, nextMaxTop);
                                        });
                                      },
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    SleraIconButton.tonal(
                                      size: SleraIconButtonSize.small,
                                      color: theme.scaffoldBackgroundColor
                                          .withValues(alpha: 0.75),
                                      appIcon: AppIcons.close,
                                      tooltip: MaterialLocalizations.of(
                                        context,
                                      ).closeButtonTooltip,
                                      onPressed: () {
                                        _sharedStepsVideoPlayerKey.currentState
                                            ?.pauseVideo();
                                        if (mounted) {
                                          setState(() {
                                            _pipDismissedWhileObstructed = true;
                                            _isVideoPipExpanded = false;
                                            if (geo.heroRect == null) {
                                              _videoEngaged = false;
                                            }
                                          });
                                          _triggerPlacementUpdateAfterState();
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );

                  return AnimatedBuilder(
                    animation: _videoFlightController,
                    child: stablePlayerChild,
                    builder: (context, cachedPlayer) {
                      final flightT = Curves.easeOutCubic.transform(
                        _videoFlightController.value,
                      );
                      final isFlying =
                          flightT < 1.0 &&
                          _flightFromRect != null &&
                          targetVisible;
                      final paintRect = isFlying
                          ? Rect.lerp(_flightFromRect!, targetRect, flightT)!
                          : targetRect;
                      final paintRadius = isFlying
                          ? (_flightFromRadius +
                                (targetRadius - _flightFromRadius) * flightT)
                          : targetRadius;
                      final effectiveClipTop = isFlying ? 0.0 : targetClipTop;
                      final effectiveClipBottom = isFlying
                          ? 0.0
                          : targetClipBottom;

                      if (targetVisible) {
                        _lastPaintedRect = paintRect;
                        _lastPaintedRadius = paintRadius;
                      }

                      final safeTargetW = targetRect.width > 0
                          ? targetRect.width
                          : 1.0;
                      final safeTargetH = targetRect.height > 0
                          ? targetRect.height
                          : 1.0;
                      final scaleX = isFlying
                          ? (paintRect.width / safeTargetW).clamp(0.1, 4.0)
                          : 1.0;
                      final scaleY = isFlying
                          ? (paintRect.height / safeTargetH).clamp(0.1, 4.0)
                          : 1.0;

                      final playerSurface = DecoratedBox(
                        decoration: isPip
                            ? BoxDecoration(
                                borderRadius: AppRadius.xlRadius,
                                border: Border.all(
                                  color: AppThemeExtension.of(
                                    context,
                                  ).borderHairline,
                                  width: 1,
                                ),
                                boxShadow: theme.brightness == Brightness.dark
                                    ? AppShadows.floatingNavDark
                                    : AppShadows.floatingNav,
                              )
                            : const BoxDecoration(),
                        child: ClipRRect(
                          clipBehavior: paintRadius > 0
                              ? Clip.antiAlias
                              : Clip.none,
                          borderRadius: paintRadius > 0
                              ? BorderRadius.circular(paintRadius)
                              : BorderRadius.zero,
                          child: cachedPlayer,
                        ),
                      );

                      return Stack(
                        children: [
                          Positioned(
                            top: effectiveClipTop,
                            bottom: effectiveClipBottom,
                            left: 0,
                            right: 0,
                            child: ClipRect(
                              child: Stack(
                                clipBehavior: Clip.hardEdge,
                                children: [
                                  Positioned(
                                    left: paintRect.left,
                                    top: paintRect.top - effectiveClipTop,
                                    width: safeTargetW,
                                    height: safeTargetH,
                                    child: Offstage(
                                      offstage: !targetVisible,
                                      child: isFlying
                                          ? Transform(
                                              alignment: Alignment.topLeft,
                                              transform:
                                                  Matrix4.diagonal3Values(
                                                    scaleX,
                                                    scaleY,
                                                    1.0,
                                                  ),
                                              child: playerSurface,
                                            )
                                          : playerSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildIngredientsTab({
    required BuildContext context,
    required Recipe recipe,
    required Recipe displayRecipe,
    required Recipe activeRecipe,
    required double finalScale,
    required RecipeCostState costState,
    required UserPersonalization personalization,
    required ThemeData theme,
    required AppLocalizations t,
  }) {
    final pantryIndex = ref.watch(pantryMatchIndexWithStaplesProvider);
    final missingIngredientCount = const RecipePantryMatcher()
        .countMissingWithIndex(displayRecipe, pantryIndex);
    return SingleChildScrollView(
      key: const PageStorageKey<String>('ingredientsTab'),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: SleraBreakpoints.contentSidePaddingForWidth(
          MediaQuery.sizeOf(context).width,
          compactPadding: AppSpacing.screenPadding,
        ),
        vertical: AppSpacing.md,
      ),
      child: AdaptiveContentWidth(
        maxWidth: 720,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Builder(
            builder: (context) {
              final ext = AppThemeExtension.of(context);
              return SleraCard.tonal(
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      decoration: BoxDecoration(
                        color: ext.primaryText.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: AppIcon.svg(
                        SleraIcons.cart_badge_plus,
                        color: ext.primaryText,
                        size: AppIconSize.control,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.shoppingAddItem,
                            style: AppTypography.headline.copyWith(
                              color: ext.textPrimary,
                            ),
                          ),
                          Text(
                            missingIngredientCount == 0
                                ? t.shoppingRecipeAlreadyCovered
                                : t.shoppingAddMissingIngredientsPrompt(
                                    missingIngredientCount,
                                  ),
                            style: AppTypography.caption1.copyWith(
                              color: ext.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    SleraButton.tonal(
                      onPressed: () => _addMissingIngredients(displayRecipe),
                      size: SleraButtonSize.small,
                      label: t.add,
                    ),
                  ],
                ),
              );
            },
          ),
          _RecipeCostSummary(
            recipe: activeRecipe,
            scale: finalScale,
            costState: costState,
            personalization: personalization,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  t.ingredients,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.title3Emphasized,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: _Metric(
                  svgAsset: SleraIcons.person_2,
                  label: (recipe.servings * finalScale).round() != recipe.servings
                      ? '${friendlyServingsLabel(t, (recipe.servings * finalScale).round())} · ${t.servingsScaledFrom(recipe.servings)}'
                      : friendlyServingsLabel(
                          t,
                          (recipe.servings * finalScale).round(),
                        ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          const _MeasurementSystemToggleRow(),
          const SizedBox(height: AppSpacing.sm),
          _buildIngredientsList(
            context: context,
            recipe: recipe,
            displayRecipe: displayRecipe,
            costState: costState,
            finalScale: finalScale,
            personalization: personalization,
            t: t,
            theme: theme,
          ),
          if (displayRecipe.hardware.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            _HardwareSection(
              requiredHardware: displayRecipe.hardware,
              userHardware: personalization.appliances,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          RecipeTrustLabels(recipe: recipe),
          if (activeRecipe.nutrition != null) ...[
            const SizedBox(height: AppSpacing.md),
            NutritionFactsCard(
              nutrition: activeRecipe.nutrition!,
              servings: (activeRecipe.servings * finalScale).round().clamp(
                1,
                99,
              ),
            ),
          ],
          const SleraNativeAdCard(
            compact: true,
            margin: EdgeInsets.only(top: AppSpacing.md),
          ),
          SizedBox(height: FloatingNavBar.totalHeight(context) + 70),
        ],
      ),
      ),
    );
  }

  Widget _buildStepsTab({
    required BuildContext context,
    required Recipe recipe,
    required Recipe displayRecipe,
    required ThemeData theme,
    required AppLocalizations t,
  }) {
    final sharedVideoUrl = _resolveSharedVideoUrl(displayRecipe);
    return SingleChildScrollView(
      key: const PageStorageKey<String>('stepsTab'),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: SleraBreakpoints.contentSidePaddingForWidth(
          MediaQuery.sizeOf(context).width,
          compactPadding: AppSpacing.screenPadding,
        ),
        vertical: AppSpacing.md,
      ),
      child: AdaptiveContentWidth(
        maxWidth: 720,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t.steps, style: AppTypography.title3Emphasized),
            const SizedBox(height: AppSpacing.sm),
            for (var index = 0; index < displayRecipe.steps.length; index++)
              _StepItem(
                index: index,
                step: displayRecipe.steps[index],
                sharedVideoUrl: sharedVideoUrl,
                activeVideoTimestamp: _activeStepVideoTimestamp,
                onSelectSharedTimestamp: _jumpToStepTimestamp,
              ),
            const SizedBox(height: AppSpacing.lg),
            _CookRatingsSection(recipe: recipe),
            SizedBox(height: FloatingNavBar.totalHeight(context) + 70),
          ],
        ),
      ),
    );
  }

  Widget _buildVariationsTab({
    required BuildContext context,
    required Recipe recipe,
    required Recipe displayRecipe,
    required bool isVariationDerived,
    required List<Recipe> variations,
    required List<VariationGoalSuggestion> variationSuggestions,
    required RecipeAdaptationState adaptationState,
    required List<String> matchedProhibitions,
    required List<String> matchedAllergens,
    required ThemeData theme,
    required AppLocalizations t,
  }) {
    return SingleChildScrollView(
      key: const PageStorageKey<String>('variationsTab'),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: SleraBreakpoints.contentSidePaddingForWidth(
          MediaQuery.sizeOf(context).width,
          compactPadding: AppSpacing.screenPadding,
        ),
        vertical: AppSpacing.md,
      ),
      child: AdaptiveContentWidth(
        maxWidth: 720,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          if (!isVariationDerived) ...[
            Text(t.variations, style: AppTypography.title3Emphasized),
            const SizedBox(height: AppSpacing.sm),
            if (variations.isNotEmpty)
              VariationSelector(
                activeTitle:
                    _showAdapted && adaptationState.adaptedRecipe != null
                    ? adaptationState.adaptedRecipe!.title
                    : '${t.original}: ${recipe.title}',
                onTap: () {
                  VariationSelectionSheet.show(
                    context: context,
                    originalRecipe: recipe,
                    variations: variations,
                    suggestions: variationSuggestions,
                    onSelected: (v) {
                      setState(() {
                        if (v == null) {
                          _showAdapted = false;
                        } else {
                          ref
                              .read(
                                recipeAdaptationProvider(widget.id).notifier,
                              )
                              .selectVariation(v);
                          _showAdapted = true;
                        }
                      });
                    },
                    onGenerate: (goal, {goalKey, visibility}) {
                      Navigator.pop(context);
                      _adaptRecipe(
                        recipe,
                        goal,
                        goalKey: goalKey,
                        visibility: visibility,
                      );
                    },
                  );
                },
              )
            else
              AppEmptyState.empty(
                compact: true,
                iconPair: AppIcons.aiSparkles,
                title: t.noVariationsYet,
                message: t.noVariationsYetSubtitle,
                action: SleraButton.tonal(
                  size: SleraButtonSize.small,
                  icon: const AppIcon(AppIcons.add, size: AppIconSize.inline),
                  label: t.generateNewWithAi,
                  onPressed: () => _showAdaptationMenu(
                    recipe,
                    variations,
                    variationSuggestions,
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (!isVariationDerived &&
              (matchedProhibitions.isNotEmpty ||
                  matchedAllergens.isNotEmpty)) ...[
            Builder(
              builder: (context) {
                final ext = AppThemeExtension.of(context);
                return SleraButton.tonal(
                  size: SleraButtonSize.small,
                  backgroundColor: ext.aiBg,
                  foregroundColor: ext.aiText,
                  onPressed: () =>
                      _adaptRecipe(recipe, t.variationGoalPersonalizedProfile),
                  icon: AppIcon.svg(
                    SleraIcons.sparkles,
                    size: AppIconSize.xs,
                    color: ext.aiText,
                  ),
                  label: t.personalizeWithAi,
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (recipe.inspiredByRecipeId != null &&
              recipe.inspiredByRecipeId!.isNotEmpty) ...[
            _InspiredBySection(
              inspiredByRecipeId: recipe.inspiredByRecipeId!,
              variationRequest: recipe.inspiredByVariationRequest,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (displayRecipe.notes != null &&
              displayRecipe.notes!.isNotEmpty) ...[
            Builder(
              builder: (context) {
                final ext = AppThemeExtension.of(context);
                return SleraCard.outlined(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  color: ext.surfaceAltColor,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.notes,
                        style: AppTypography.headline.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        displayRecipe.notes!,
                        style: AppTypography.subheadline.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
          SizedBox(height: FloatingNavBar.totalHeight(context) + 70),
        ],
      ),
      ),
    );
  }

  Widget _buildTwoPaneLayout({
    required BuildContext context,
    required Recipe recipe,
    required Recipe displayRecipe,
    required Recipe activeRecipe,
    required bool isVariationDerived,
    required bool isOwner,
    required AppUser? currentUser,
    required AsyncValue<UserProfile?> authorAsync,
    required UserPersonalization personalization,
    required List<String> matchedAllergens,
    required List<String> matchedProhibitions,
    required String locale,
    required bool canTranslate,
    required RecipeTranslationState translationState,
    required RecipeAdaptationState adaptationState,
    required RecipeCostState costState,
    required double finalScale,
    required List<String> allImages,
    required double twoPaneHeroHeight,
    required List<Recipe> variations,
    required List<VariationGoalSuggestion> variationSuggestions,
    required ThemeData theme,
    required AppLocalizations t,
  }) {
    final ext = AppThemeExtension.of(context);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: SleraDesktopAppBar(
        leading: const SleraBackButton(),
        title: displayRecipe.title,
        maxWidth: SleraBreakpoints.workspaceMaxWidth,
        actions: _buildAppBarActions(
          recipe: recipe,
          displayRecipe: displayRecipe,
          isOwner: isOwner,
          canTranslate: canTranslate,
          locale: locale,
        ),
      ),
      body: SafeArea(
        top: false,
        child: AdaptiveContentWidth(
          maxWidth: SleraBreakpoints.workspaceMaxWidth,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              MediaQuery.paddingOf(context).top + _toolbarHeight + AppSpacing.lg,
              AppSpacing.screenPadding,
              AppSpacing.md,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left Column
                Expanded(
                  flex: 5,
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (_) {
                      _scheduleVideoGeometrySync();
                      return false;
                    },
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (allImages.isNotEmpty) ...[
                              Builder(
                                builder: (context) {
                                  final heroVideoUrl = _resolveSharedVideoUrl(
                                    displayRecipe,
                                  );
                                  return SizedBox(
                                    key: _heroViewportKey,
                                    height: twoPaneHeroHeight,
                                    width: double.infinity,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            AppRadius.lg,
                                          ),
                                          child: RecipeImage(
                                            url: allImages.first,
                                            height: twoPaneHeroHeight,
                                            fit: BoxFit.cover,
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.lg,
                                            ),
                                            enableFullscreen: true,
                                            galleryUrls: allImages,
                                          ),
                                        ),
                                        if (heroVideoUrl != null)
                                          Center(
                                            child: SleraIconButton.filled(
                                              size: SleraIconButtonSize.large,
                                              appIcon: AppIcons.play,
                                              selected: true,
                                              color: AppColors.overlayMid,
                                              iconColor: AppColors.textOnDark,
                                              tooltip: t.chatVideo,
                                              onPressed: _openHeroVideo,
                                            ),
                                          ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ],
                          if (matchedAllergens.isNotEmpty) ...[
                            _PersonalizationWarning(
                              iconPair: AppIcons.error,
                              color: theme.colorScheme.error,
                              message: t.containsAllergen(
                                matchedAllergens.join(', '),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                          if (matchedProhibitions.isNotEmpty) ...[
                            _PersonalizationWarning(
                              iconPair: AppIcons.info,
                              color: theme.colorScheme.tertiary,
                              message: t.containsProhibition(
                                matchedProhibitions.join(', '),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          if (recipe.inspiredByRecipeId != null &&
                              recipe.inspiredByRecipeId!.isNotEmpty) ...[
                            _InspiredBySection(
                              inspiredByRecipeId: recipe.inspiredByRecipeId!,
                              variationRequest:
                                  recipe.inspiredByVariationRequest,
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          Text(
                            displayRecipe.title,
                            style: AppTypography.title2Emphasized,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          if (recipe.resolvedSourceAuthor != null) ...[
                            Text(
                              t.byAuthor(recipe.resolvedSourceAuthor!),
                              style: AppTypography.subheadlineEmphasized.copyWith(
                                color: ext.primaryText,
                              ),
                            ),
                          ] else if (recipe.authorId != 'external_source' &&
                              recipe.sourceType != 'imported') ...[
                            isOwner && currentUser != null
                                ? InkWell(
                                    onTap: () => context.push(
                                      RouteNames.userProfilePath(
                                        currentUser.id,
                                      ),
                                    ),
                                    borderRadius: AppRadius.smRadius,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        UserAvatar(
                                          url: currentUser.avatarUrl,
                                          radius: 14,
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        Flexible(
                                          child: Text(
                                            t.byAuthor(
                                              currentUser.displayName.isNotEmpty
                                                  ? currentUser.displayName
                                                  : currentUser.username,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography
                                                .subheadlineEmphasized
                                                .copyWith(
                                                  color: ext.primaryText,
                                                ),
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.xs),
                                        UserTierBadge(
                                          tier: currentUser.subscriptionTier,
                                          size: 16,
                                        ),
                                      ],
                                    ),
                                  )
                                : authorAsync.when(
                                    data: (author) => author != null
                                        ? InkWell(
                                            onTap: () => context.push(
                                              RouteNames.userProfilePath(
                                                author.id,
                                              ),
                                            ),
                                            borderRadius: AppRadius.smRadius,
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                UserAvatar(
                                                  url: author.avatarUrl,
                                                  radius: 14,
                                                ),
                                                const SizedBox(
                                                  width: AppSpacing.sm,
                                                ),
                                                Flexible(
                                                  child: Text(
                                                    t.byAuthor(
                                                      author.displayName,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: AppTypography
                                                        .subheadlineEmphasized
                                                        .copyWith(
                                                          color:
                                                              ext.primaryText,
                                                        ),
                                                  ),
                                                ),
                                                const SizedBox(
                                                  width: AppSpacing.xs,
                                                ),
                                                UserTierBadge(
                                                  tier: author.subscriptionTier,
                                                  size: 16,
                                                ),
                                              ],
                                            ),
                                          )
                                        : const SizedBox.shrink(),
                                    loading: () => const SizedBox.shrink(),
                                    error: (e, s) => const SizedBox.shrink(),
                                  ),
                          ],
                          const SizedBox(height: AppSpacing.md),
                          Builder(
                            builder: (context) {
                              final ratings =
                                  ref
                                      .watch(recipeRatingsProvider(recipe.id))
                                      .asData
                                      ?.value ??
                                  const <RecipeRating>[];
                              final plates =
                                  ref
                                      .watch(recipePlatesProvider(recipe.id))
                                      .asData
                                      ?.value ??
                                  const <PlatePost>[];
                              final summary = _mergeRatingAndPlateSummary(
                                ratings,
                                plates,
                              );
                              final count = summary.count;
                              final avg = summary.average;

                              return InkWell(
                                onTap: () => RatingListSheet.show(
                                  context,
                                  recipe.id,
                                  recipeTitle: displayRecipe.title,
                                ),
                                borderRadius: AppRadius.mdRadius,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AppIcon(
                                      AppIcons.star,
                                      selected: count > 0,
                                      color: count > 0
                                          ? ext.starColor
                                          : ext.textTertiary,
                                      size: AppIconSize.control,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Text(
                                      avg > 0 ? avg.toStringAsFixed(1) : '—',
                                      style: AppTypography.title3Emphasized
                                          .copyWith(
                                            color: count > 0
                                                ? ext.textPrimary
                                                : ext.textTertiary,
                                          )
                                          .tabularFigures(),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Text(
                                      '($count ${count == 1 ? t.review : t.reviews})',
                                      style: AppTypography.caption1.copyWith(
                                        color: ext.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              SleraButton.filled(
                                onPressed: () {
                                  ref
                                      .read(cookingProvider.notifier)
                                      .startCooking(displayRecipe);
                                  context.push(
                                    RouteNames.cooking,
                                    extra: displayRecipe,
                                  );
                                },
                                icon: const AppIcon(
                                  AppIcons.cook,
                                  selected: true,
                                  size: AppIconSize.inline,
                                ),
                                label: t.startCookingCta,
                              ),
                              SleraIconButton.outlined(
                                onPressed: () =>
                                    _addMissingIngredients(displayRecipe),
                                size: SleraIconButtonSize.large,
                                appIcon: const AppIconPair.svg(
                                  svgOutline: SleraIcons.cart_badge_plus,
                                  svgFill: SleraIcons.cart_badge_plus,
                                ),
                                tooltip: t.addMissingToShoppingTooltip,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          RecipeTrustLabels(recipe: recipe),
                          const SizedBox(height: AppSpacing.md),
                          Builder(
                            builder: (context) {
                              final effectiveTags =
                                  RecipeDietaryTagger.effectiveTags(
                                    displayRecipe,
                                  );
                              if (effectiveTags.isEmpty) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.md,
                                ),
                                child: Wrap(
                                  spacing: AppSpacing.xs,
                                  runSpacing: AppSpacing.xs,
                                  children: effectiveTags.map((tag) {
                                    final translated = TagTranslator.translate(
                                      tag,
                                      locale,
                                    );
                                    final capitalized = translated.isEmpty
                                        ? translated
                                        : translated[0].toUpperCase() +
                                              translated
                                                  .substring(1)
                                                  .toLowerCase();
                                    return _DetailTagChip(
                                      label: capitalized,
                                      onTap: () => context.push(
                                        '${RouteNames.search}?tag=${Uri.encodeComponent(tag)}',
                                      ),
                                    );
                                  }).toList(),
                                ),
                              );
                            },
                          ),
                          if (recipe.sourceUrl != null &&
                              recipe.sourceUrl!.isNotEmpty) ...[
                            SleraButton.ghost(
                              size: SleraButtonSize.small,
                              padding: EdgeInsets.zero,
                              foregroundColor: theme.colorScheme.primary,
                              onPressed: () =>
                                  launchUrl(Uri.parse(recipe.sourceUrl!)),
                              icon: const AppIcon.svg(
                                SleraIcons.link,
                                size: 14,
                              ),
                              label: t.viewOriginalOn(
                                _getSourceName(recipe.sourceUrl!),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (isOwner)
                            _buildVisibilityBadge(
                              recipe,
                              t,
                              onTap: () => _showVisibilitySheet(recipe),
                            ),
                          if (canTranslate || _showTranslated)
                            _buildTranslateButton(
                              context: context,
                              recipe: recipe,
                              locale: locale,
                              translationState: translationState,
                              t: t,
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      RepeatCookBanner(recipe: recipe),
                      _SocialInteractionRow(recipe: recipe),
                          const SizedBox(height: AppSpacing.md),
                          _CookRatingsSection(recipe: recipe),
                          if (!isVariationDerived) ...[
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              t.variations,
                              style: AppTypography.title3Emphasized,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            if (variations.isNotEmpty)
                              VariationSelector(
                                activeTitle:
                                    _showAdapted &&
                                        adaptationState.adaptedRecipe != null
                                    ? adaptationState.adaptedRecipe!.title
                                    : '${t.original}: ${recipe.title}',
                                onTap: () {
                                  VariationSelectionSheet.show(
                                    context: context,
                                    originalRecipe: recipe,
                                    variations: variations,
                                    suggestions: variationSuggestions,
                                    onSelected: (v) {
                                      setState(() {
                                        if (v == null) {
                                          _showAdapted = false;
                                        } else {
                                          ref
                                              .read(
                                                recipeAdaptationProvider(
                                                  widget.id,
                                                ).notifier,
                                              )
                                              .selectVariation(v);
                                          _showAdapted = true;
                                        }
                                      });
                                    },
                                    onGenerate: (goal, {goalKey, visibility}) {
                                      Navigator.pop(context);
                                      _adaptRecipe(
                                        recipe,
                                        goal,
                                        goalKey: goalKey,
                                        visibility: visibility,
                                      );
                                    },
                                  );
                                },
                              )
                            else
                              AppEmptyState.empty(
                                compact: true,
                                iconPair: AppIcons.aiSparkles,
                                title: t.noVariationsYet,
                                message: t.noVariationsYetSubtitle,
                                action: SleraButton.tonal(
                                  size: SleraButtonSize.small,
                                  icon: const AppIcon(
                                    AppIcons.add,
                                    size: AppIconSize.inline,
                                  ),
                                  label: t.generateNewWithAi,
                                  onPressed: () => _showAdaptationMenu(
                                    recipe,
                                    variations,
                                    variationSuggestions,
                                  ),
                                ),
                              ),
                          ],
                          if (displayRecipe.description.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              displayRecipe.description,
                              style: AppTypography.subheadline.copyWith(
                                height: 1.5,
                              ),
                            ),
                          ],
                          if (displayRecipe.portionSize != null &&
                              displayRecipe.portionSize!.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.md),
                            _RecipeMetricRow(
                              iconPair: AppIcons.info,
                              label:
                                  '${t.portionSize}: ${displayRecipe.portionSize}',
                            ),
                          ],
                          if (displayRecipe.notes != null &&
                              displayRecipe.notes!.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.lg),
                            SleraCard.outlined(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              color: ext.surfaceAltColor,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.notes,
                                    style: AppTypography.headline.copyWith(
                                      color: ext.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    displayRecipe.notes!,
                                    style: AppTypography.subheadline,
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.xxl),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Divider
                Container(
                  width: 1,
                  height: double.infinity,
                  color: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.5,
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                // Right Column
                Expanded(
                  flex: 6,
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (n) => _handleScrollNotification(
                      n,
                      adjustHero: false,
                    ),
                    child: Container(
                      key: _tabViewportKey,
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.servings,
                                    style: AppTypography.caption1.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  InkWell(
                                    borderRadius: AppRadius.mdRadius,
                                    onTap: () {
                                      const scales = [
                                        0.25,
                                        0.5,
                                        1.0,
                                        2.0,
                                        3.0,
                                        4.0,
                                      ];
                                      final items = <SleraActionSheetItem>[];
                                      final seenServings = <int>{};
                                      for (final s in scales) {
                                        final count =
                                            (recipe.servings * s).round();
                                        if (count < 1 ||
                                            !seenServings.add(count)) {
                                          continue;
                                        }
                                        items.add(
                                          SleraActionSheetItem(
                                            title: friendlyServingsLabel(
                                              t,
                                              count,
                                            ),
                                            appIcon: s == _servingScale
                                                ? AppIcons.checkCircle
                                                : null,
                                            selected: s == _servingScale,
                                            iconColor: s == _servingScale
                                                ? ext.primaryText
                                                : null,
                                            onTap: () {
                                              setState(() {
                                                _servingScale = s;
                                                _hasExplicitServingScale = true;
                                              });
                                            },
                                          ),
                                        );
                                      }
                                      items.add(
                                        SleraActionSheetItem(
                                          title: t.customServings,
                                          appIcon: AppIcons.edit,
                                          showDividerBefore: true,
                                          onTap: () => _showCustomServingsDialog(
                                            recipe.servings,
                                          ),
                                        ),
                                      );
                                      AppBottomSheet.showActionMenu(
                                        context: context,
                                        title: t.servings,
                                        items: items,
                                      );
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.base,
                                        vertical: AppSpacing.sm,
                                      ),
                                      decoration: BoxDecoration(
                                        color: ext.surfaceAltColor,
                                        borderRadius: AppRadius.mdRadius,
                                        border: Border.all(
                                          color: ext.borderHairline,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            '${displayRecipe.servings}',
                                            style: AppTypography.subheadline
                                                .copyWith(
                                                  color: ext.textPrimary,
                                                )
                                                .tabularFigures(),
                                          ),
                                          const SizedBox(width: AppSpacing.sm),
                                          AppIcon.svg(
                                            SleraIcons.chevron_down,
                                            size: AppIconSize.xs,
                                            color: ext.textSecondary,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (!isVariationDerived &&
                                (matchedProhibitions.isNotEmpty ||
                                    matchedAllergens.isNotEmpty)) ...[
                              const SizedBox(width: AppSpacing.sm),
                              SleraButton.tonal(
                                size: SleraButtonSize.small,
                                backgroundColor: ext.aiBg,
                                foregroundColor: ext.aiText,
                                onPressed: () => _adaptRecipe(
                                  recipe,
                                  t.variationGoalPersonalizedProfile,
                                ),
                                icon: AppIcon.svg(
                                  SleraIcons.sparkles,
                                  size: AppIconSize.xs,
                                  color: ext.aiText,
                                ),
                                label: t.personalizeWithAi,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        if (displayRecipe.hardware.isNotEmpty) ...[
                          _HardwareSection(
                            requiredHardware: displayRecipe.hardware,
                            userHardware: personalization.appliances,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],
                        _RecipeCostSummary(
                          recipe: activeRecipe,
                          scale: finalScale,
                          costState: costState,
                          personalization: personalization,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          t.ingredients,
                          style: AppTypography.title3Emphasized,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        const _MeasurementSystemToggleRow(),
                        const SizedBox(height: AppSpacing.md),
                        _buildIngredientsList(
                          context: context,
                          recipe: recipe,
                          displayRecipe: displayRecipe,
                          costState: costState,
                          finalScale: finalScale,
                          personalization: personalization,
                          t: t,
                          theme: theme,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(t.steps, style: AppTypography.title3Emphasized),
                        const SizedBox(height: AppSpacing.md),
                        Builder(
                          builder: (context) {
                            final sharedVideoUrl = _resolveSharedVideoUrl(
                              displayRecipe,
                            );
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (
                                  var index = 0;
                                  index < displayRecipe.steps.length;
                                  index++
                                )
                                  _StepItem(
                                    index: index,
                                    step: displayRecipe.steps[index],
                                    sharedVideoUrl: sharedVideoUrl,
                                    activeVideoTimestamp:
                                        _activeStepVideoTimestamp,
                                    onSelectSharedTimestamp:
                                        _jumpToStepTimestamp,
                                  ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                      ],
                    ),
                  ),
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

  String _getSourceName(String url) {
    try {
      final uri = Uri.parse(url);
      final host = uri.host.toLowerCase();
      if (host.contains('youtube.com') || host.contains('youtu.be')) {
        return 'YouTube';
      }
      if (host.contains('tiktok.com')) return 'TikTok';
      if (host.contains('instagram.com')) return 'Instagram';
      if (host.contains('cookpad.com')) return 'Cookpad';
      return host.replaceFirst('www.', '');
    } catch (_) {
      return 'Source';
    }
  }

  void _showCustomServingsDialog(int originalServings) {
    final t = AppLocalizations.of(context)!;
    final safeOriginal = originalServings > 0 ? originalServings : 1;
    final initialCount = (safeOriginal * _servingScale).round();
    var currentText = initialCount > 0 ? initialCount.toString() : '';
    AdaptiveDialog.show(
      context,
      title: t.customServings,
      contentWidget: _CommercialServingsDialogContent(
        initialValue: currentText,
        onChanged: (value) => currentText = value,
      ),
      actions: [
        AdaptiveDialogAction(
          onAction: (dialogContext) =>
              Navigator.of(dialogContext, rootNavigator: true).pop(),
          child: Text(t.cancel),
        ),
        AdaptiveDialogAction(
          isDefault: true,
          onAction: (dialogContext) {
            final val = double.tryParse(currentText);
            if (val != null && val > 0) {
              setState(() {
                _servingScale = val / safeOriginal;
                _hasExplicitServingScale = true;
              });
            }
            Navigator.of(dialogContext, rootNavigator: true).pop();
          },
          child: Text(t.save),
        ),
      ],
    );
  }

  Widget _buildTranslateButton({
    required BuildContext context,
    required Recipe recipe,
    required String locale,
    required RecipeTranslationState translationState,
    required AppLocalizations t,
  }) {
    final ext = AppThemeExtension.of(context);
    final isTranslating = translationState.isTranslating;
    return SleraButton.tonal(
      size: SleraButtonSize.small,
      isLoading: isTranslating,
      backgroundColor: _showTranslated ? ext.tonalBg : ext.surfaceAltColor,
      foregroundColor: _showTranslated ? ext.primaryText : ext.textPrimary,
      icon: const AppIcon(
        AppIcons.globe,
        size: AppIconSize.inline,
      ),
      label: isTranslating
          ? t.translatingRecipe
          : (_showTranslated ? t.showOriginalRecipe : t.translateRecipe),
      onPressed: isTranslating
          ? null
          : () => _toggleTranslation(recipe, locale),
    );
  }

  Widget _buildVisibilityBadge(
    Recipe recipe,
    AppLocalizations t, {
    VoidCallback? onTap,
  }) {
    final (label, icon, tone) = switch (recipe.visibility) {
      'private' => (
        t.visibilityPrivate,
        AppIcons.lock,
        SleraBadgeTone.neutral,
      ),
      'draft' => (
        t.visibilityDraft,
        AppIcons.docText,
        SleraBadgeTone.warning,
      ),
      _ => (
        t.visibilityPublic,
        AppIcons.globe,
        SleraBadgeTone.primary,
      ),
    };
    final badge = SleraBadge(
      label: label,
      icon: icon,
      tone: tone,
      compact: true,
      showBorder: true,
    );
    if (onTap == null) return badge;
    return GestureDetector(onTap: onTap, child: badge);
  }

  Widget _buildMoreActionsButton({
    required Recipe recipe,
    required Recipe displayRecipe,
    required bool isOwner,
    bool canTranslate = false,
    String? locale,
    Color? backgroundColor,
    bool useTonalBackground = true,
  }) {
    final t = AppLocalizations.of(context)!;
    void onPressed() {
      if (isOwner) {
        _showEditMenu(
          recipe,
          displayRecipe: displayRecipe,
          locale: locale,
          canTranslate: canTranslate,
        );
      } else {
        _showSocialMenu(
          recipe,
          displayRecipe: displayRecipe,
          canTranslate: canTranslate,
          locale: locale,
        );
      }
    }

    if (!useTonalBackground) {
      return SleraIconButton.ghost(
        appIcon: AppIcons.more,
        tooltip: t.menu,
        onPressed: onPressed,
      );
    }

    return SleraIconButton.tonal(
      appIcon: AppIcons.more,
      tooltip: t.menu,
      color: backgroundColor,
      onPressed: onPressed,
    );
  }

  List<Widget> _buildAppBarActions({
    required Recipe recipe,
    required Recipe displayRecipe,
    required bool isOwner,
    bool canTranslate = false,
    String? locale,
  }) {
    return [
      _buildMoreActionsButton(
        recipe: recipe,
        displayRecipe: displayRecipe,
        isOwner: isOwner,
        canTranslate: canTranslate,
        locale: locale,
      ),
      if (SleraBreakpoints.navigationModeForWidth(
            MediaQuery.sizeOf(context).width,
          ) ==
          SleraNavigationMode.bottom)
        const SleraNavigationMenuButton(),
    ];
  }

  void _showEditMenu(
    Recipe recipe, {
    Recipe? displayRecipe,
    String? locale,
    bool canTranslate = false,
  }) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final user = ref.read(authStateProvider).value;
    final isAuthor = user?.id == recipe.authorId;
    final activeDisplay = displayRecipe ?? recipe;
    final activeLocale = locale ?? Localizations.localeOf(context).languageCode;

    if (!isAuthor) return;

    AppBottomSheet.showActionMenu(
      context: context,
      title: t.menu,
      items: [
        if (canTranslate || _showTranslated)
          SleraActionSheetItem(
            svgAsset: SleraIcons.globe,
            iconColor: _showTranslated ? ext.primaryText : null,
            title: _showTranslated
                ? t.showOriginalRecipe
                : t.translateRecipe,
            onTap: () => _toggleTranslation(recipe, activeLocale),
          ),
        SleraActionSheetItem(
          appIcon: recipe.visibility == 'private'
              ? AppIcons.lock
              : (recipe.visibility == 'draft'
                    ? AppIcons.docText
                    : AppIcons.globe),
          title: t.changeVisibility,
          onTap: () => _showVisibilitySheet(recipe),
        ),
        SleraActionSheetItem(
          svgAsset: SleraIcons.folder_badge_plus,
          title: t.saveToCollectionEllipsis,
          onTap: () => SaveToListSheet.show(
            context,
            itemType: SleraListItemType.recipe,
            refId: recipe.id,
            title: recipe.title,
            thumbnailUrl: recipe.mainImageUrl ?? recipe.thumbnailUrl,
            authorName: recipe.sourceAuthor,
          ),
        ),
        SleraActionSheetItem(
          svgAsset: SleraIcons.calendar_schedule,
          title: t.scheduleMealPrepEllipsis,
          onTap: () => MealPrepSchedulerSheet.show(
            context,
            initialRecipes: [activeDisplay],
          ),
        ),
        SleraActionSheetItem(
          appIcon: AppIcons.share,
          title: t.share,
          onTap: () => ShareCardService.shareRecipe(
            context,
            recipeId: recipe.id,
            recipeTitle: recipe.title,
          ),
        ),
        SleraActionSheetItem(
          appIcon: AppIcons.docText,
          title: t.exportRecipeAction,
          onTap: () => _showSingleRecipeExportSheet(context, activeDisplay),
        ),
        SleraActionSheetItem(
          appIcon: AppIcons.edit,
          title: t.editRecipe,
          onTap: () => context.push(RouteNames.recipeEditor, extra: recipe),
        ),
        SleraActionSheetItem(
          appIcon: AppIcons.delete,
          title: t.deleteRecipe,
          destructive: true,
          onTap: () async {
            final confirmed = await AdaptiveDialog.showConfirmation(
              context: context,
              title: t.deleteRecipe,
              message: t.deleteRecipeConfirmation,
              confirmText: t.delete,
              isDestructive: true,
            );
            if (confirmed == true && mounted) {
              final goRouter = GoRouter.of(context);
              await ref
                  .read(recipeControllerProvider.notifier)
                  .delete(recipe.id);
              if (!mounted) return;
              if (ref.read(recipeControllerProvider).hasError) {
                SleraToast.error(context, t.errorSomethingWentWrong);
                return;
              }
              if (goRouter.canPop()) {
                goRouter.pop();
              }
            }
          },
        ),
      ],
    );
  }

  void _showSocialMenu(
    Recipe recipe, {
    Recipe? displayRecipe,
    bool canTranslate = false,
    String? locale,
  }) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final social = ref.read(socialActionsProvider.notifier);
    final blockedUsers = ref.watch(blockedUsersProvider).value ?? const {};
    final isBlocked = blockedUsers.contains(recipe.authorId);
    final claimService = ref.read(creatorClaimServiceProvider);
    final user = ref.read(authStateProvider).value;
    final canClaim = claimService.canUserClaimRecipe(recipe, user);
    final activeDisplay = displayRecipe ?? recipe;

    AppBottomSheet.showActionMenu(
      context: context,
      title: t.menu,
      items: [
        if ((canTranslate || _showTranslated) && locale != null)
          SleraActionSheetItem(
            svgAsset: SleraIcons.globe,
            iconColor: _showTranslated ? ext.primaryText : null,
            title: _showTranslated
                ? t.showOriginalRecipe
                : t.translateRecipe,
            onTap: () => _toggleTranslation(recipe, locale),
          ),
        SleraActionSheetItem(
          svgAsset: SleraIcons.folder_badge_plus,
          title: t.saveToCollectionEllipsis,
          onTap: () {
            if (!requireSignedInUser(context, ref)) return;
            SaveToListSheet.show(
              context,
              itemType: SleraListItemType.recipe,
              refId: recipe.id,
              title: recipe.title,
              thumbnailUrl: recipe.mainImageUrl ?? recipe.thumbnailUrl,
              authorName: recipe.sourceAuthor,
            );
          },
        ),
        SleraActionSheetItem(
          svgAsset: SleraIcons.calendar_schedule,
          title: t.scheduleMealPrepEllipsis,
          onTap: () {
            if (!requireSignedInUser(context, ref)) return;
            MealPrepSchedulerSheet.show(
              context,
              initialRecipes: [activeDisplay],
            );
          },
        ),
        SleraActionSheetItem(
          appIcon: AppIcons.share,
          title: t.share,
          onTap: () => ShareCardService.shareRecipe(
            context,
            recipeId: recipe.id,
            recipeTitle: recipe.title,
          ),
        ),
        SleraActionSheetItem(
          appIcon: AppIcons.docText,
          title: t.exportRecipeAction,
          onTap: () => _showSingleRecipeExportSheet(context, activeDisplay),
        ),
        if (canClaim)
          SleraActionSheetItem(
            appIcon: AppIcons.verifiedSeal,
            iconColor: ext.starColor,
            title: t.claimAsCreator,
            onTap: () {
              if (!requireSignedInUser(context, ref)) return;
              CreatorClaimSheet.show(context, recipe);
            },
          ),
        SleraActionSheetItem(
          svgAsset: SleraIcons.flag,
          title: t.reportRecipe,
          onTap: () {
            if (!requireSignedInUser(context, ref)) return;
            ReportSheet.show(
              context: context,
              contentId: recipe.id,
              contentType: 'recipe',
            );
          },
        ),
        SleraActionSheetItem(
          svgAsset: isBlocked
              ? SleraIcons.person_crop_circle_badge_checkmark
              : SleraIcons.person_badge_minus,
          title: isBlocked ? t.unblockUser : t.blockUser,
          destructive: !isBlocked,
          onTap: () async {
            if (!requireSignedInUser(context, ref)) return;
            if (isBlocked) {
              await social.unblockUser(recipe.authorId);
              if (mounted) {
                SleraToast.success(context, t.userUnblocked);
              }
            } else {
              await social.blockUser(recipe.authorId);
              if (mounted) {
                SleraToast.info(
                  context,
                  t.userBlocked,
                  actionLabel: t.blockedUsers,
                  openRoute: RouteNames.blockedUsers,
                );
              }
            }
          },
        ),
      ],
    );
  }

  Future<void> _addMissingIngredients(Recipe recipe) async {
    if (!mounted) return;
    if (!requireSignedInUser(context, ref)) return;
    final t = AppLocalizations.of(context)!;

    try {
      final pantryLines = ref
          .read(pantryLinesProvider)
          .maybeWhen<List<PantryLine>>(
            data: (lines) => lines,
            orElse: () => const <PantryLine>[],
          );
      final added = await ref
          .read(shoppingListControllerProvider)
          .addMissingRecipeIngredients(
            recipe: recipe,
            pantryLines: pantryLines,
            scale: 1.0,
          );
      if (!mounted) return;

      if (added == 0) {
        SleraToast.info(
          context,
          t.shoppingRecipeAlreadyCovered,
          actionLabel: t.tapToView,
          openRoute: '${RouteNames.kitchen}?tab=shopping',
        );
      } else {
        SleraToast.success(
          context,
          t.shoppingRecipeIngredientsAdded(added),
          actionLabel: t.tapToView,
          openRoute: '${RouteNames.kitchen}?tab=shopping',
        );
      }
    } on ShoppingListConflictException {
      if (!mounted) return;
      SleraToast.info(context, t.errorSomethingWentWrong);
    } catch (e, st) {
      debugPrint('[RecipeDetailPage] Error adding recipe to shopping: $e\n$st');
      if (!mounted) return;
      SleraToast.error(context, t.errorSomethingWentWrong);
    }
  }

  Future<void> _toggleTranslation(Recipe recipe, String locale) async {
    if (_showTranslated) {
      setState(() => _showTranslated = false);
      return;
    }
    final translationController = ref.read(
      recipeTranslationProvider(widget.id).notifier,
    );
    final currentState = ref.read(recipeTranslationProvider(widget.id));

    if (currentState.translatedRecipe != null) {
      setState(() => _showTranslated = true);
      return;
    }

    if (!requireSignedInUser(context, ref)) return;

    final t = AppLocalizations.of(context)!;

    await translationController.translate(recipe, locale);

    if (!mounted) return;

    final newState = ref.read(recipeTranslationProvider(widget.id));
    if (newState.error != null) {
      SleraToast.error(context, t.translationFailed(newState.error!));
    } else if (newState.translatedRecipe != null) {
      setState(() => _showTranslated = true);
    }
  }

  void _showAdaptationMenu(
    Recipe recipe,
    List<Recipe> variations, [
    List<VariationGoalSuggestion> suggestions = const [],
  ]) {
    if (_showAdapted) {
      setState(() => _showAdapted = false);
      return;
    }

    VariationSelectionSheet.show(
      context: context,
      originalRecipe: recipe,
      variations: variations,
      suggestions: suggestions,
      onSelected: (v) {
        setState(() {
          if (v == null) {
            _showAdapted = false;
          } else {
            _showAdapted = true;
          }
        });
      },
      onGenerate: (goal, {goalKey, visibility}) {
        Navigator.pop(context);
        _adaptRecipe(recipe, goal, goalKey: goalKey, visibility: visibility);
      },
    );
  }

  void _showVisibilitySheet(Recipe recipe) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final allowPublic =
        recipe.sourceType != 'imported' || recipe.visibility == 'public';

    Future<void> selectVisibility(BuildContext sheetCtx, String next) async {
      Navigator.pop(sheetCtx);
      if (next == recipe.visibility) return;
      await ref
          .read(recipeControllerProvider.notifier)
          .updateRecipe(recipe.copyWith(visibility: next));
      if (!mounted) return;
      final controllerState = ref.read(recipeControllerProvider);
      if (controllerState.hasError) {
        SleraToast.error(
          context,
          controllerState.error?.toString() ?? t.errorSomethingWentWrong,
        );
      } else {
        SleraToast.success(context, t.visibilityUpdated);
      }
    }

    AppBottomSheet.show(
      context: context,
      title: t.changeVisibility,
      child: Builder(
        builder: (sheetCtx) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!allowPublic) ...[
              Text(
                t.importedRecipeVisibilityHint,
                style: AppTypography.footnote.copyWith(
                  color: ext.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            SleraGroupedSection(
              dividerIndent: 68,
              children: [
                if (allowPublic)
                  SleraListTile(
                    leadingIcon: AppIcons.globe,
                    title: t.visibilityPublic,
                    subtitle: t.visibilityPublicSubtitle,
                    trailing: recipe.visibility == 'public'
                        ? AppIcon(AppIcons.check, color: ext.primaryText)
                        : null,
                    onTap: () => selectVisibility(sheetCtx, 'public'),
                  ),
                SleraListTile(
                  leadingIcon: AppIcons.lock,
                  title: t.visibilityPrivate,
                  subtitle: t.visibilityPrivateSubtitle,
                  trailing: recipe.visibility == 'private'
                      ? AppIcon(AppIcons.check, color: ext.primaryText)
                      : null,
                  onTap: () => selectVisibility(sheetCtx, 'private'),
                ),
                SleraListTile(
                  leadingIcon: AppIcons.docText,
                  title: t.visibilityDraft,
                  subtitle: t.visibilityDraftSubtitle,
                  trailing: recipe.visibility == 'draft'
                      ? AppIcon(AppIcons.check, color: ext.primaryText)
                      : null,
                  onTap: () => selectVisibility(sheetCtx, 'draft'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _adaptRecipe(
    Recipe recipe,
    String goal, {
    String? goalKey,
    String? visibility,
  }) async {
    final t = AppLocalizations.of(context)!;
    final normalizedKey = goalKey ?? normalizedVariationGoalKey(goal);

    if (recipe.variations.containsKey(normalizedKey)) {
      setState(() => _showAdapted = true);
      return;
    }

    if (!requireSignedInUser(context, ref)) return;

    if (!FeatureGate.checkOrPrompt(
      context,
      ref,
      AppFeature.aiRecipeAdaptation,
    )) {
      return;
    }

    final creditSnapshot = ref.read(aiCreditSnapshotProvider).asData?.value;
    final confirmed = await confirmAiCreditSpend(
      context,
      t: t,
      action: t.generateNewWithAi,
      cost: AiCreditPolicy.costFor(AiCreditAction.recipeAdaptation),
      currentTier: creditSnapshot?.tier,
      remainingSparks: creditSnapshot?.totalAvailableCredits,
    );
    if (!confirmed || !mounted) return;

    SleraToast.loading(
      context,
      t.variationGenerationStarted,
      duration: const Duration(minutes: 2),
    );

    final adaptationController = ref.read(
      recipeAdaptationProvider(widget.id).notifier,
    );
    await adaptationController.adapt(
      recipe,
      goal,
      goalKey: goalKey,
      visibility: visibility,
    );

    if (!mounted) return;

    final newState = ref.read(recipeAdaptationProvider(widget.id));
    SleraToast.dismiss();
    if (newState.error != null) {
      SleraToast.error(
        context,
        t.adaptationFailed(newState.error!),
        actionLabel: t.retry,
        onAction: () => _adaptRecipe(recipe, goal, goalKey: goalKey),
      );
    } else if (newState.adaptedRecipe != null) {
      final adapted = newState.adaptedRecipe!;
      setState(() => _showAdapted = true);
      final canOpenAdapted = adapted.id.isNotEmpty && adapted.id != recipe.id;
      SleraToast.success(
        context,
        t.variationGenerationFinished(adapted.title),
        actionLabel: canOpenAdapted ? t.openRecipe : null,
        openRoute: canOpenAdapted
            ? RouteNames.recipeDetailPath(adapted.id)
            : null,
      );
    }
  }

  void _showIngredientAlternatives(
    Ingredient ingredient,
    List<String> violations,
    Recipe recipe,
  ) {
    final alternatives = _getAlternatives(ingredient.name);
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    AppBottomSheet.show(
      context: context,
      title: ingredient.name,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (violations.isNotEmpty) ...[
            Text(
              t.matchesYourRestrictions(violations.join(', ')),
              style: AppTypography.footnote.copyWith(
                color: theme.colorScheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (alternatives.isNotEmpty) ...[
            Text(t.commonAlternatives, style: AppTypography.labelMedium),
            const SizedBox(height: AppSpacing.sm),
            SleraGroupedSection(
              dividerIndent: 68,
              children: [
                for (final alt in alternatives)
                  SleraListTile(
                    leadingIcon: AppIcons.forward,
                    title: alt,
                  ),
              ],
            ),
          ] else ...[
            AppEmptyState.empty(
              compact: true,
              iconPair: AppIcons.search,
              title: t.noIngredientAlternativesFound,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          if (!(recipe.sourceType == 'variation' ||
              (recipe.parentRecipeId != null &&
                  recipe.parentRecipeId!.isNotEmpty) ||
              (recipe.inspiredByRecipeId != null &&
                  recipe.inspiredByRecipeId!.isNotEmpty) ||
              recipe.variationKind != null)) ...[
            SleraButton.filled(
              onPressed: () {
                Navigator.pop(context);
                final goal = violations.isNotEmpty
                    ? t.variationGoalReplaceUnsafeIngredient(
                        violations.first,
                        ingredient.name,
                      )
                    : t.variationGoalPersonalizedProfile;
                _adaptRecipe(recipe, goal);
              },
              icon: const AppIcon.svg(
                SleraIcons.sparkles,
                size: AppIconSize.inline,
              ),
              label: t.personalizeWithAi,
              width: double.infinity,
            ),
          ],
        ],
      ),
    );
  }

  List<String> _getAlternatives(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('pork') || lower.contains('babi')) {
      return ['Beef', 'Chicken', 'Tofu', 'Tempeh'];
    }
    if (lower.contains('milk') || lower.contains('susu')) {
      return ['Soy Milk', 'Oat Milk', 'Almond Milk', 'Coconut Milk'];
    }
    if (lower.contains('butter') || lower.contains('mentega')) {
      return ['Margarine', 'Olive Oil', 'Coconut Oil'];
    }
    if (lower.contains('egg') || lower.contains('telur')) {
      return ['Flax egg', 'Applesauce', 'Mashed Banana'];
    }
    return [];
  }

  Widget _buildBottomCtaBar({
    required BuildContext context,
    required Recipe activeDisplay,
    required AppLocalizations t,
    required ThemeData theme,
  }) {
    final isMediumUp = SleraBreakpoints.of(context).isMediumUp;
    return SleraBottomActionBar(
      maxWidth: isMediumUp ? 640.0 : double.infinity,
      child: Row(
        children: [
          SleraIconButton.outlined(
            onPressed: () => _addMissingIngredients(activeDisplay),
            size: SleraIconButtonSize.large,
            appIcon: const AppIconPair.svg(
              svgOutline: SleraIcons.cart_badge_plus,
              svgFill: SleraIcons.cart_badge_plus,
            ),
            tooltip: t.addMissingToShoppingTooltip,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: SleraButton.filled(
              onPressed: () {
                ref.read(cookingProvider.notifier).startCooking(activeDisplay);
                context.push(RouteNames.cooking, extra: activeDisplay);
              },
              icon: const AppIcon(
                AppIcons.cook,
                selected: true,
                size: AppIconSize.inline,
              ),
              label: t.startCookingCta,
              width: double.infinity,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickSpecsRow({
    required BuildContext context,
    required Recipe recipe,
    required Recipe displayRecipe,
    required double finalScale,
    required AppLocalizations t,
    required ThemeData theme,
  }) {
    final totalDurationSeconds = displayRecipe.steps.fold(
      0,
      (total, step) => total + step.timers.fold(0, (s, t) => s + t),
    );
    final totalMinutes = (totalDurationSeconds / 60).ceil();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          _QuickSpecPill(
            svgAsset: SleraIcons.person_2,
            label: friendlyServingsLabel(
              t,
              (recipe.servings * finalScale).round(),
            ),
            onTap: () => _showCustomServingsDialog(recipe.servings),
          ),
          const SizedBox(width: AppSpacing.xs),
          _QuickSpecPill(
            svgAsset: SleraIcons.list_bullet,
            label: '${displayRecipe.ingredients.length} ${t.ingredients}',
          ),
          const SizedBox(width: AppSpacing.xs),
          _QuickSpecPill(
            svgAsset: SleraIcons.checkmark_circle,
            label: '${displayRecipe.steps.length} ${t.steps}',
          ),
          if (totalMinutes > 0) ...[
            const SizedBox(width: AppSpacing.xs),
            _QuickSpecPill(
              svgAsset: SleraIcons.timer,
              label: '${totalMinutes}m',
            ),
          ],
          if (displayRecipe.portionSize != null &&
              displayRecipe.portionSize!.isNotEmpty) ...[
            const SizedBox(width: AppSpacing.xs),
            _QuickSpecPill(
              svgAsset: SleraIcons.pantry_container,
              label: displayRecipe.portionSize!,
            ),
          ],
          if (recipe.originRegion != null &&
              recipe.originRegion!.isNotEmpty) ...[
            const SizedBox(width: AppSpacing.xs),
            _QuickSpecPill(
              svgAsset: SleraIcons.location_placemark,
              label: recipe.originRegion!,
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _toggleIngredientPantryStatus(
    Ingredient ing,
    String? currentStatus,
    PantryLine? matchedLine,
  ) async {
    if (!requireSignedInUser(context, ref)) return;
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    final t = AppLocalizations.of(context)!;

    HapticFeedback.selectionClick();
    try {
      final householdId = await resolvePantryHouseholdId(user);
      final repo = ref.read(pantryRepositoryProvider);
      if (currentStatus == 'in_stock' && matchedLine != null) {
        await repo.deleteLine(householdId: householdId, lineId: matchedLine.id);
        if (!mounted) return;
        SleraToast.info(context, t.ingredientMarkedOutOfStock(ing.name));
      } else if (currentStatus == 'unsure' && matchedLine != null) {
        await repo.confirmLineInStock(
          householdId: householdId,
          actorUserId: user.id,
          lineId: matchedLine.id,
        );
        if (!mounted) return;
        SleraToast.success(context, t.ingredientMarkedInStock(ing.name));
      } else {
        await repo.appendSmartParseAdd(
          userId: user.id,
          householdId: householdId,
          actorUserId: user.id,
          draft: (
            name: ing.name.toLowerCase(),
            amount: ing.quantity > 0 ? ing.quantity : 1.0,
            unit: ing.unit.trim().isNotEmpty ? ing.unit.trim() : 'pack',
            confidence: ConfidenceLevel.high,
          ),
        );
        if (!mounted) return;
        SleraToast.success(context, t.ingredientMarkedInStock(ing.name));
      }
    } catch (e) {
      if (!mounted) return;
      SleraToast.error(context, e.toString());
    }
  }

  Widget _buildIngredientsList({
    required BuildContext context,
    required Recipe recipe,
    required Recipe displayRecipe,
    required RecipeCostState costState,
    required double finalScale,
    required UserPersonalization personalization,
    required AppLocalizations t,
    required ThemeData theme,
  }) {
    final pantry =
        ref.watch(pantryLinesProvider).asData?.value ?? const <PantryLine>[];
    final pantryIndex = ref.watch(pantryMatchIndexWithStaplesProvider);

    int statusRank(PantryLine line) {
      final conf = line.effectiveConfidence;
      if (line.status != 'empty' && conf >= 0.5) return 2;
      if (line.status != 'empty' && conf > 0) return 1;
      return 0;
    }

    PantryLine? pickBetter(PantryLine? existing, PantryLine candidate) {
      if (existing == null) return candidate;
      final existingRank = statusRank(existing);
      final candidateRank = statusRank(candidate);
      if (candidateRank != existingRank) {
        return candidateRank > existingRank ? candidate : existing;
      }
      return candidate.effectiveConfidence > existing.effectiveConfidence
          ? candidate
          : existing;
    }

    final byCanonicalId = <String, PantryLine>{};
    final byLocalAliasId = <String, PantryLine>{};
    final byNormalizedName = <String, PantryLine>{};
    for (final line in pantry) {
      final canonical = line.ingredientId.trim().toLowerCase();
      if (canonical.isNotEmpty) {
        byCanonicalId[canonical] = pickBetter(byCanonicalId[canonical], line)!;
      }
      final displayName = line.displayName.trim();
      if (displayName.isNotEmpty) {
        final localId = PantryIngredientIds.localFromDisplayName(displayName);
        if (localId != 'unknown_ingredient') {
          byLocalAliasId[localId] = pickBetter(byLocalAliasId[localId], line)!;
        }
        final norm = IntegratedIngredient.normalizeName(displayName);
        if (norm.isNotEmpty) {
          byNormalizedName[norm] = pickBetter(byNormalizedName[norm], line)!;
        }
      }
    }

    final originalById = <String, Ingredient>{
      for (final x in recipe.ingredients) x.id: x,
    };

    return Column(
      children: [
        for (var idx = 0; idx < displayRecipe.ingredients.length; idx++)
          Builder(
            builder: (context) {
              final ing = displayRecipe.ingredients[idx];
              final name = ing.name.toLowerCase();
              final ingCanonical = ing.ingredientId?.trim().toLowerCase();
              final ingLocalId = ing.name.trim().isNotEmpty
                  ? PantryIngredientIds.localFromDisplayName(ing.name.trim())
                  : 'unknown_ingredient';
              final ingNorm = IntegratedIngredient.normalizeName(ing.name);

              PantryLine? matchedLine;
              if (ingCanonical != null && ingCanonical.isNotEmpty) {
                final candidate =
                    byCanonicalId[ingCanonical] ?? byLocalAliasId[ingCanonical];
                if (candidate != null) {
                  matchedLine = pickBetter(matchedLine, candidate);
                }
              }
              if (ingLocalId != 'unknown_ingredient' &&
                  byLocalAliasId[ingLocalId] != null) {
                matchedLine = pickBetter(
                  matchedLine,
                  byLocalAliasId[ingLocalId]!,
                );
              }
              if (ingNorm.isNotEmpty && byNormalizedName[ingNorm] != null) {
                matchedLine = pickBetter(
                  matchedLine,
                  byNormalizedName[ingNorm]!,
                );
              }

              String? itemStatus;
              String? statusLabel;
              if (matchedLine != null) {
                final conf = matchedLine.effectiveConfidence;
                if (matchedLine.status != 'empty' && conf >= 0.5) {
                  itemStatus = 'in_stock';
                  statusLabel = t.inStock;
                } else if (matchedLine.status != 'empty' && conf > 0) {
                  itemStatus = 'unsure';
                  statusLabel = t.pantryStatusUnsure;
                } else {
                  itemStatus = 'empty';
                  statusLabel = t.pantryStatusOut;
                }
              } else if (pantryIndex.containsIngredient(
                name: ing.name,
                ingredientId: ing.ingredientId,
              )) {
                itemStatus = 'in_stock';
                statusLabel = t.inStock;
              }

              bool isSwitched = false;
              String? originalName;
              final originalIng =
                  originalById[ing.id] ??
                  (idx < recipe.ingredients.length
                      ? recipe.ingredients[idx]
                      : ing);

              if (originalIng.name.toLowerCase() != name) {
                isSwitched = true;
                originalName = originalIng.name;
              }

              final List<String> ingViolations = [];
              if (!isSwitched) {
                for (final allergy in personalization.allergies) {
                  if (AllergenDictionary.matchesAllergy(allergy, ing.name)) {
                    ingViolations.add(allergy);
                  }
                }
                for (final prohibition in personalization.foodProhibitions) {
                  if (AllergenDictionary.matchesProhibition(
                    prohibition,
                    ing.name,
                  )) {
                    ingViolations.add(prohibition);
                  }
                }
              }

              final resolution = costState.ingredientResolutions[ing.id];
              final rawCost =
                  resolution?.estimatedPrice ??
                  costState.ingredientCosts[ing.id];
              final scaledCost = rawCost != null ? rawCost * finalScale : null;
              final priceLabel = scaledCost != null && scaledCost > 0
                  ? _formatRecipeCurrency(
                      scaledCost,
                      resolution?.currency ?? costState.currency,
                      personalization,
                    )
                  : null;
              final priceSourceLabel = resolution != null
                  ? _recipeCostSourceLabel(t, resolution.source)
                  : null;

              return _IngredientListItem(
                ingredient: ing,
                status: itemStatus,
                statusLabel: statusLabel,
                isSwitched: isSwitched,
                originalName: originalName,
                violations: ingViolations,
                priceLabel: priceLabel,
                priceSourceLabel: priceSourceLabel,
                onTogglePantry: () => _toggleIngredientPantryStatus(
                  ing,
                  itemStatus,
                  matchedLine,
                ),
                onTap: () => _showIngredientAlternatives(
                  ing,
                  ingViolations,
                  recipe,
                ),
              );
            },
          ),
      ],
    );
  }
}

class _QuickSpecPill extends StatelessWidget {
  const _QuickSpecPill({
    required this.svgAsset,
    required this.label,
    this.onTap,
  });

  final String svgAsset;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final child = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: ext.surfaceAltColor,
        borderRadius: AppRadius.pillRadius,
        border: Border.all(color: ext.borderHairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon.svg(svgAsset, size: AppIconSize.xs, color: ext.primaryText),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: AppTypography.footnote.copyWith(
              color: ext.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 2),
            AppIcon.svg(
              SleraIcons.chevron_down,
              size: AppIconSize.micro,
              color: ext.textTertiary,
            ),
          ],
        ],
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: AppRadius.pillRadius,
        child: child,
      );
    }
    return child;
  }
}

class _StepItem extends ConsumerWidget {
  const _StepItem({
    required this.index,
    required this.step,
    this.sharedVideoUrl,
    this.activeVideoTimestamp,
    this.onSelectSharedTimestamp,
  });
  final int index;
  final Step step;
  final String? sharedVideoUrl;
  final int? activeVideoTimestamp;
  final ValueChanged<Step>? onSelectSharedTimestamp;

  bool get _hasStepClipTiming =>
      (step.videoTimestamp != null && step.videoTimestamp! > 0) ||
      (step.videoEndTimestamp != null &&
          step.videoEndTimestamp! > (step.videoTimestamp ?? 0));

  bool get _hasDistinctStepVideos {
    if (step.videoUrls.isEmpty) return false;
    final shared = sharedVideoUrl?.trim();
    if (shared == null || shared.isEmpty) return true;
    return step.videoUrls.any((url) => url.trim() != shared);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final measurementSystem = ref.watch(measurementSystemProvider);
    final instructionText = UnitConverter.convertTemperaturesInText(
      step.instruction,
      measurementSystem: measurementSystem,
    );
    final distinctVideos = _hasDistinctStepVideos
        ? step.videoUrls
              .where((u) => u.trim() != (sharedVideoUrl?.trim() ?? ''))
              .toList(growable: false)
        : const <String>[];
    final showInlineDistinctVideo = distinctVideos.isNotEmpty;
    final showSharedTimestampJump =
        !showInlineDistinctVideo &&
        sharedVideoUrl != null &&
        (_hasStepClipTiming ||
            step.videoTimestamp != null ||
            step.videoUrls.any((u) => u.trim() == sharedVideoUrl!.trim()));
    final isCurrentSharedClip =
        showSharedTimestampJump &&
        activeVideoTimestamp != null &&
        activeVideoTimestamp == (step.videoTimestamp ?? 0);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: AppColors.primary,
            child: Text(
              '${index + 1}',
              style: AppTypography.labelMedium
                  .copyWith(color: AppColors.textOnPrimary)
                  .tabularFigures(),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  instructionText,
                  style: AppTypography.subheadline.copyWith(
                    color: ext.textPrimary,
                  ),
                ),
                if (step.imageUrls.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Builder(
                    builder: (context) {
                      final screenClass = SleraBreakpoints.of(context);
                      final thumbWidth = screenClass.isMini
                          ? 200.0
                          : (screenClass.isCompact ? 240.0 : 280.0);
                      final thumbHeight = screenClass.isMini
                          ? 148.0
                          : (screenClass.isCompact ? 172.0 : 200.0);
                      return SizedBox(
                        height: thumbHeight,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          clipBehavior: Clip.hardEdge,
                          child: Row(
                            children: [
                              for (var i = 0; i < step.imageUrls.length; i++)
                                Padding(
                                  padding: EdgeInsets.only(
                                    right: i == step.imageUrls.length - 1
                                        ? 0
                                        : AppSpacing.sm,
                                  ),
                                  child: SizedBox(
                                    width: thumbWidth,
                                    height: thumbHeight,
                                    child: RecipeImage(
                                      key: ValueKey<String>(step.imageUrls[i]),
                                      url: step.imageUrls[i],
                                      width: thumbWidth,
                                      height: thumbHeight,
                                      borderRadius: AppRadius.lgRadius,
                                      enableFullscreen: true,
                                      galleryUrls: step.imageUrls,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
                if (showInlineDistinctVideo) ...[
                  const SizedBox(height: AppSpacing.md),
                  StepVideoSync(
                    imageUrls: const [],
                    videoUrls: distinctVideos,
                    videoTimestamp: step.videoTimestamp,
                    videoEndTimestamp: step.videoEndTimestamp,
                    fallbackSourceUrl: sharedVideoUrl,
                  ),
                ],
                if (showSharedTimestampJump) ...[
                  const SizedBox(height: AppSpacing.sm),
                  SleraButton.tonal(
                    size: SleraButtonSize.small,
                    backgroundColor: isCurrentSharedClip ? ext.tonalBg : null,
                    foregroundColor: isCurrentSharedClip
                        ? ext.primaryText
                        : null,
                    icon: const AppIcon(
                      AppIcons.play,
                      selected: true,
                      size: AppIconSize.inline,
                    ),
                    label: formatClipTimestampRange(
                      step.videoTimestamp,
                      step.videoEndTimestamp,
                    ),
                    onPressed: onSelectSharedTimestamp != null
                        ? () => onSelectSharedTimestamp!(step)
                        : null,
                  ),
                ],
                if (step.timers.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: step.timers.map((seconds) {
                      return SleraBadge(
                        icon: AppIcons.timer,
                        label: friendlyDurationLabel(
                          t,
                          Duration(seconds: seconds),
                        ),
                        tone: SleraBadgeTone.neutral,
                        compact: true,
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailTagChip extends StatelessWidget {
  const _DetailTagChip({required this.label, this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (onTap == null) {
      return SleraBadge(
        label: label,
        tone: SleraBadgeTone.neutral,
        compact: true,
      );
    }
    return SleraFilterChip(
      label: label,
      selected: false,
      onSelected: onTap!,
    );
  }
}

class _IngredientListItem extends ConsumerWidget {
  const _IngredientListItem({
    required this.ingredient,
    this.status,
    this.statusLabel,
    this.isSwitched = false,
    this.originalName,
    this.violations = const [],
    this.priceLabel,
    this.priceSourceLabel,
    this.onTogglePantry,
    this.onTap,
  });
  final Ingredient ingredient;
  final String? status;
  final String? statusLabel;
  final bool isSwitched;
  final String? originalName;
  final List<String> violations;
  final String? priceLabel;
  final String? priceSourceLabel;
  final VoidCallback? onTogglePantry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ext = AppThemeExtension.of(context);
    final personalization =
        ref.watch(personalizationProvider).value ?? UserPersonalization.empty();
    final isMetric = personalization.isMetric;
    final measurementSystem = ref.watch(measurementSystemProvider);
    final t = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;

    final Widget statusIcon;
    if (status == 'in_stock') {
      statusIcon = AppIcon(
        AppIcons.check,
        selected: true,
        color: ext.successText,
        size: AppIconSize.control,
      );
    } else if (status == 'unsure') {
      statusIcon = AppIcon.svg(
        SleraIcons.question_circle,
        color: ext.warningText,
        size: AppIconSize.control,
      );
    } else {
      statusIcon = AppIcon.svg(
        SleraIcons.circle,
        color: ext.textTertiary,
        size: AppIconSize.control,
      );
    }

    final screenClass = SleraBreakpoints.of(context);
    final isPhone = screenClass.isPhone;
    final isMini = screenClass.isMini;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: InkWell(
        onTap: (isSwitched || violations.isNotEmpty) ? onTap : null,
        borderRadius: AppRadius.mdRadius,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: [
              Tooltip(
                message: t.ingredientTogglePantryTooltip,
                child: InkWell(
                  onTap: onTogglePantry,
                  borderRadius: AppRadius.pillRadius,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    child: statusIcon,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            () {
                              if (measurementSystem == 'auto' ||
                                  ingredient.quantity <= 0 ||
                                  ingredient.unit.trim().isEmpty) {
                                return ingredient.localizedDisplayName(
                                  isMetric,
                                  region: personalization.region,
                                  languageCode: languageCode,
                                  style: personalization.quantityDisplayStyle,
                                );
                              }
                              final converted =
                                  UnitConverter.convertForMeasurementSystem(
                                    ingredient.quantity,
                                    ingredient.unit,
                                    measurementSystem: measurementSystem,
                                    fallbackIsMetric: isMetric,
                                  );
                              final qtyStr =
                                  CulinaryQuantityFormatter.formatNumber(
                                    converted.quantity,
                                    style: personalization.quantityDisplayStyle,
                                    unit: converted.unit,
                                  );
                              final targetRegion =
                                  measurementSystem == 'imperial'
                                  ? 'USA'
                                  : (languageCode == 'id'
                                        ? 'Indonesia'
                                        : 'Europe');
                              final unitStr =
                                  CulinaryQuantityFormatter.displayUnitForRegion(
                                    converted.unit,
                                    targetRegion,
                                    languageCode: languageCode,
                                  );
                              return [
                                qtyStr,
                                unitStr,
                                ingredient.name,
                              ].where((p) => p.trim().isNotEmpty).join(' ');
                            }(),
                            style: AppTypography.subheadline.copyWith(
                              color: ext.textPrimary,
                              fontWeight: status == 'in_stock'
                                  ? FontWeight.w600
                                  : null,
                            ),
                          ),
                        ),
                        if (!isPhone && isSwitched) ...[
                          const SizedBox(width: AppSpacing.xs),
                          SleraBadge(
                            label: t.switchedBadge,
                            tone: SleraBadgeTone.success,
                            compact: true,
                          ),
                        ] else if (!isPhone && violations.isNotEmpty) ...[
                          const SizedBox(width: AppSpacing.xs),
                          SleraBadge(
                            icon: AppIcons.info,
                            label: t.swappableBadge,
                            tone: SleraBadgeTone.warning,
                            compact: true,
                          ),
                        ],
                      ],
                    ),
                    if (isSwitched && originalName != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        t.originallyWithIngredient(originalName!),
                        style: AppTypography.labelSmall.copyWith(
                          color: ext.textSecondary,
                          decoration: TextDecoration.lineThrough,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                    if (ingredient.note != null)
                      Text(
                        ingredient.note!,
                        style: AppTypography.labelSmall.copyWith(
                          color: ext.textSecondary,
                        ),
                      ),
                    if (isPhone &&
                        (isSwitched ||
                            violations.isNotEmpty ||
                            statusLabel != null ||
                            (priceLabel != null && priceLabel!.isNotEmpty))) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xxs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (isSwitched)
                            SleraBadge(
                              label: t.switchedBadge,
                              tone: SleraBadgeTone.success,
                              compact: true,
                            )
                          else if (violations.isNotEmpty)
                            SleraBadge(
                              icon: AppIcons.info,
                              label: t.swappableBadge,
                              tone: SleraBadgeTone.warning,
                              compact: true,
                            ),
                          if (statusLabel != null)
                            SleraBadge(
                              label: statusLabel!,
                              tone: status == 'in_stock'
                                  ? SleraBadgeTone.success
                                  : (status == 'unsure'
                                        ? SleraBadgeTone.warning
                                        : SleraBadgeTone.neutral),
                              compact: true,
                            ),
                          if (priceLabel != null && priceLabel!.isNotEmpty)
                            Text(
                              priceSourceLabel != null &&
                                      priceSourceLabel!.isNotEmpty
                                  ? '${priceLabel!} · ${priceSourceLabel!}'
                                  : priceLabel!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption2Emphasized
                                  .copyWith(color: ext.primaryText)
                                  .tabularFigures(),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (!isPhone && priceLabel != null && priceLabel!.isNotEmpty) ...[
                const SizedBox(width: AppSpacing.xs),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      priceLabel!,
                      style: AppTypography.caption1Emphasized
                          .copyWith(color: ext.primaryText)
                          .tabularFigures(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (priceSourceLabel != null &&
                        priceSourceLabel!.isNotEmpty)
                      Text(
                        priceSourceLabel!,
                        style: AppTypography.caption2.copyWith(
                          color: ext.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              if (!isPhone && statusLabel != null) ...[
                SleraBadge(
                  label: statusLabel!,
                  tone: status == 'in_stock'
                      ? SleraBadgeTone.success
                      : (status == 'unsure'
                            ? SleraBadgeTone.warning
                            : SleraBadgeTone.neutral),
                  compact: true,
                ),
              ],
              SizedBox(width: isMini ? AppSpacing.xxs : AppSpacing.xs),
              SleraIconButton.ghost(
                appIcon: AppIcons.tag,
                tooltip: t.contributePriceTooltip,
                iconColor: ext.textTertiary,
                size: SleraIconButtonSize.small,
                onPressed: () {
                  if (!requireSignedInUser(context, ref)) return;
                  PriceContributionSheet.show(
                    context,
                    ingredient.name,
                    ingredient.unit.isNotEmpty ? ingredient.unit : 'pcs',
                  );
                },
              ),
              if (status != 'in_stock') ...[
                SizedBox(width: isMini ? AppSpacing.xxs : AppSpacing.sm),
                SleraIconButton.ghost(
                  appIcon: AppIcons.addToCart,
                  iconColor: ext.primaryText,
                  size: SleraIconButtonSize.small,
                  onPressed: () async {
                    if (!requireSignedInUser(context, ref)) return;
                    final t = AppLocalizations.of(context)!;
                    try {
                      await ref
                          .read(shoppingListControllerProvider)
                          .addItem(
                            name: ingredient.name,
                            quantity: ingredient.quantity > 0
                                ? '${ingredient.quantity == ingredient.quantity.toInt() ? ingredient.quantity.toInt() : ingredient.quantity}${ingredient.unit.isNotEmpty ? ' ${ingredient.unit}' : ''}'
                                : '',
                          );
                      if (!context.mounted) return;
                      SleraToast.success(
                        context,
                        t.shoppingRecipeIngredientsAdded(1),
                        actionLabel: t.tapToView,
                        openRoute: '${RouteNames.kitchen}?tab=shopping',
                      );
                    } on ShoppingListConflictException {
                      if (!context.mounted) return;
                      SleraToast.info(context, t.errorSomethingWentWrong);
                    } catch (e, st) {
                      debugPrint(
                        '[RecipeDetailPage] Error adding single item to shopping: $e\n$st',
                      );
                      if (!context.mounted) return;
                      SleraToast.error(context, t.errorSomethingWentWrong);
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RecipeMetricRow extends StatelessWidget {
  const _RecipeMetricRow({required this.iconPair, required this.label});
  final AppIconPair iconPair;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        AppIcon(iconPair, size: 16, color: theme.colorScheme.primary),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(label, style: AppTypography.subheadline)),
      ],
    );
  }
}

class _MeasurementSystemToggleRow extends ConsumerWidget {
  const _MeasurementSystemToggleRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final current = ref.watch(measurementSystemProvider);
    final notifier = ref.read(appSettingsProvider.notifier);

    final options = <(String id, String label)>[
      ('auto', t.measurementSystemAuto),
      ('metric', t.measurementSystemMetric),
      ('imperial', t.measurementSystemImperial),
    ];

    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final option in options)
          SleraFilterChip(
            label: option.$2,
            selected: current == option.$1,
            onSelected: () => notifier.setMeasurementSystem(option.$1),
          ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.svgAsset, required this.label});
  final String svgAsset;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon.svg(svgAsset, size: 12, color: theme.colorScheme.primary),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }
}

String friendlyServingsLabel(AppLocalizations t, int servings) {
  return servings == 1 ? t.servingCountOne : t.servingCountOther(servings);
}

String friendlyDurationLabel(AppLocalizations t, Duration duration) {
  if (duration.inSeconds < 60) {
    return duration.inSeconds == 1
        ? t.secondCountOne
        : t.secondCountOther(duration.inSeconds);
  } else if (duration.inMinutes < 60) {
    return duration.inMinutes == 1
        ? t.minuteCountOne
        : t.minuteCountOther(duration.inMinutes);
  } else {
    return duration.inHours == 1
        ? t.hourCountOne
        : t.hourCountOther(duration.inHours);
  }
}

class _SocialInteractionRow extends ConsumerStatefulWidget {
  const _SocialInteractionRow({required this.recipe});
  final Recipe recipe;

  @override
  ConsumerState<_SocialInteractionRow> createState() =>
      _SocialInteractionRowState();
}

class _SocialInteractionRowState extends ConsumerState<_SocialInteractionRow> {
  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    final t = AppLocalizations.of(context)!;
    final social = ref.read(socialActionsProvider.notifier);
    final parentId = RecipeSocialOverridesNotifier.parentId(recipe.id);
    final override = ref.watch(
      recipeSocialOverridesProvider.select((map) => map[parentId]),
    );
    final savedInSet = ref.watch(
      userSavedRecipeIdsProvider.select(
        (asyncIds) => asyncIds.value?.contains(parentId),
      ),
    );

    final isLiked = override?.isLiked ?? recipe.isLikedByMe;
    final likesCount = resolveDisplayedSocialCount(
      serverCount: recipe.likesCount,
      delta: override?.likesDelta ?? 0,
      isActive: isLiked,
    );
    final commentsCount = math.max(
      0,
      recipe.commentsCount + (override?.commentsDelta ?? 0),
    );
    final isSaved = override?.isSaved ?? savedInSet ?? recipe.isSavedByMe;
    final isPlanned = override?.isPlanned ?? recipe.isPlanned;
    final isReposted =
        override?.isReposted ??
        ref.watch(isItemRepostedProvider(recipe.id)).value ??
        false;
    final repostsCount = resolveDisplayedSocialCount(
      serverCount: recipe.repostsCount,
      delta: override?.repostsDelta ?? 0,
      isActive: isReposted,
    );

    final ext = AppThemeExtension.of(context);
    final isMini = SleraBreakpoints.of(context).isMini;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: _SocialButton(
            isMini: isMini,
            svgAsset: isLiked ? SleraIcons.heartFill : SleraIcons.heart,
            label: '$likesCount',
            color: isLiked ? ext.errorText : null,
            onTap: () {
              if (!requireSignedInUser(context, ref)) return;
              social.toggleLike(recipe.id, isLiked);
            },
          ),
        ),
        Flexible(
          child: _SocialButton(
            isMini: isMini,
            svgAsset: SleraIcons.chat_bubble,
            label: '$commentsCount',
            onTap: () => _showComments(context, recipe),
          ),
        ),
        Flexible(
          child: _SocialButton(
            isMini: isMini,
            svgAsset: isReposted ? SleraIcons.repostFill : SleraIcons.repost,
            label: '$repostsCount',
            color: isReposted ? ext.successText : null,
            onTap: () {
              if (!requireSignedInUser(context, ref)) return;
              AppBottomSheet.showActionMenu(
                context: context,
                title: t.repostRecipeAction,
                items: [
                  SleraActionSheetItem(
                    title: isReposted ? t.removeRepost : t.repostRecipeAction,
                    svgAsset: isReposted
                        ? SleraIcons.repostFill
                        : SleraIcons.repost,
                    iconColor: isReposted ? ext.successText : ext.primaryText,
                    onTap: () async {
                      final added = await ref
                          .read(repostControllerProvider)
                          .toggleRepost(
                            targetId: recipe.id,
                            targetType: 'recipe',
                            targetTitle: recipe.title,
                            targetImageUrl:
                                recipe.mainImageUrl ??
                                (recipe.imageUrls.isNotEmpty
                                    ? recipe.imageUrls.first
                                    : null),
                            originalAuthorId: recipe.authorId,
                            originalAuthorName:
                                recipe.authorName ?? recipe.sourceAuthor,
                          );
                      if (context.mounted) {
                        if (added) {
                          SleraToast.success(context, t.repostRecipeSuccess);
                        } else {
                          SleraToast.info(context, t.repostRemoved);
                        }
                      }
                    },
                  ),
                  SleraActionSheetItem(
                    title: t.quoteWithPlateAction,
                    appIcon: AppIcons.star,
                    iconColor: ext.starColor,
                    onTap: () => SharePlateSheet.show(
                      context,
                      recipeId: recipe.id,
                      recipeTitle: recipe.title,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        Flexible(
          child: _SocialButton(
            isMini: isMini,
            svgAsset: isSaved ? SleraIcons.bookmarkFill : SleraIcons.bookmark,
            label: '',
            color: isSaved ? ext.primaryText : null,
            onTap: () {
              if (!requireSignedInUser(context, ref)) return;
              AppBottomSheet.showActionMenu(
                context: context,
                title: t.saved,
                items: [
                  SleraActionSheetItem(
                    title: isSaved ? t.removedFromSaved : t.save,
                    svgAsset: isSaved
                        ? SleraIcons.bookmarkFill
                        : SleraIcons.bookmark,
                    iconColor: isSaved ? ext.primaryText : ext.textPrimary,
                    onTap: () {
                      social.toggleSave(recipe.id, isSaved);
                      if (isSaved) {
                        SleraToast.info(context, t.removedFromSaved);
                      } else {
                        SleraToast.success(
                          context,
                          t.recipeSaved,
                          actionLabel: t.tapToView,
                          openRoute: RouteNames.saved,
                        );
                      }
                    },
                  ),
                  SleraActionSheetItem(
                    title: Localizations.localeOf(context).languageCode == 'id'
                        ? 'Simpan ke daftar'
                        : 'Save to list',
                    appIcon: AppIcons.list,
                    onTap: () => SaveToListSheet.show(
                      context,
                      itemType: SleraListItemType.recipe,
                      refId: recipe.id,
                      title: recipe.title,
                      thumbnailUrl:
                          recipe.mainImageUrl ?? recipe.thumbnailUrl,
                      authorName: recipe.sourceAuthor ?? recipe.authorName,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        Flexible(
          child: _SocialButton(
            isMini: isMini,
            svgAsset: isPlanned
                ? SleraIcons.calendar_scheduleFill
                : SleraIcons.calendar_schedule,
            label: '',
            color: isPlanned ? ext.warningText : null,
            onTap: () => _showPlanOptions(context, ref, t),
          ),
        ),
        Flexible(
          child: _SocialButton(
            isMini: isMini,
            svgAsset: SleraIcons.share,
            label: '',
            onTap: () => _shareRecipe(context, ref),
          ),
        ),
      ],
    );
  }

  void _shareRecipe(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;

    AppBottomSheet.showActionMenu(
      context: context,
      title: t.share,
      items: [
        SleraActionSheetItem(
          svgAsset: SleraIcons.chat_bubble_2,
          title: t.chatShareToSlera,
          onTap: () {
            if (!requireSignedInUser(context, ref)) return;
            _showChatSelectionSheet(context, ref);
          },
        ),
        SleraActionSheetItem(
          svgAsset: SleraIcons.share,
          title: t.chatShareToOther,
          onTap: () {
            SharePlus.instance.share(
              ShareParams(
                text:
                    'Check out this recipe on Slera: ${widget.recipe.title}\n\nDownload Slera to see more!',
                subject: widget.recipe.title,
              ),
            );
          },
        ),
      ],
    );
  }

  void _showChatSelectionSheet(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final roomsAsync = ref.watch(chatRoomsProvider);
    final currentUser = ref.read(authStateProvider).value;

    AppBottomSheet.show(
      context: context,
      title: t.chatSendTo,
      useNavbarPadding: true,
      child: roomsAsync.when(
        data: (rooms) => SleraGroupedSection(
          dividerIndent: 68,
          children: [
            SleraListTile(
              leadingIcon: AppIcons.add,
              title: t.newMessage,
              showChevron: true,
              onTap: () {
                Navigator.pop(context);
                _showNewChatSearch(context);
              },
            ),
            ...rooms.map((room) {
              final otherParticipantId = room.participantIds.firstWhere(
                (id) => id != currentUser?.id,
                orElse: () => '',
              );
              final otherParticipantName =
                  room.participantNames[otherParticipantId] ?? 'Unknown';

              return SleraListTile(
                leading: const UserAvatar(radius: 20, url: null),
                title: otherParticipantName,
                trailing: const AppIcon(
                  AppIcons.send,
                  size: AppIconSize.inline + 2,
                ),
                onTap: () async {
                  Navigator.pop(context);
                  await ref
                      .read(chatControllerProvider)
                      .sendRecipe(roomId: room.id, recipe: widget.recipe);
                  if (context.mounted) {
                    SleraToast.success(
                      context,
                      t.chatSharedToChat,
                      actionLabel: t.openChat,
                      openRoute: RouteNames.chatRoom,
                      openExtra: {
                        'roomId': room.id,
                        'otherParticipantName': otherParticipantName,
                        'otherParticipantId': otherParticipantId,
                      },
                    );
                  }
                },
              );
            }),
          ],
        ),
        loading: () => const Center(child: AppleLoadingIndicator()),
        error: (e, _) => Text(e.toString()),
      ),
    );
  }

  void _showNewChatSearch(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    AppBottomSheet.show(
      context: context,
      title: t.newMessage,
      useNavbarPadding: true,
      child: const UserSearchSheet(),
    );
  }

  void _showComments(BuildContext context, Recipe recipe) {
    ThreadedCommentsSheet.showForRecipe(context, recipeId: recipe.id);
  }

  void _showPlanOptions(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations t,
  ) {
    final ext = AppThemeExtension.of(context);
    final social = ref.read(socialActionsProvider.notifier);
    final router = GoRouter.of(context);

    AppBottomSheet.showActionMenu(
      context: context,
      title: t.planToCook,
      items: [
        SleraActionSheetItem(
          appIcon: AppIcons.cook,
          title: t.activeCooking,
          onTap: () async {
            ref.read(cookingProvider.notifier).startCooking(widget.recipe);
            if (ref.read(authStateProvider).value != null) {
              await social.togglePlan(
                widget.recipe.id,
                false,
                type: 'cooking',
              );
            }
            if (mounted) {
              router.push(RouteNames.cooking, extra: widget.recipe);
            }
          },
        ),
        SleraActionSheetItem(
          svgAsset: SleraIcons.lightning_boltFill,
          iconColor: ext.warningText,
          title: t.cookAsap,
          onTap: () async {
            if (!requireSignedInUser(context, ref)) return;
            await social.togglePlan(widget.recipe.id, false, type: 'asap');
            if (context.mounted) {
              SleraToast.success(
                context,
                t.markedAsCookAsap,
                actionLabel: t.tapToView,
                openRoute: RouteNames.activity,
              );
            }
          },
        ),
        SleraActionSheetItem(
          appIcon: AppIcons.calendar,
          title: t.quickPlan,
          onTap: () async {
            if (!requireSignedInUser(context, ref)) return;
            await social.togglePlan(
              widget.recipe.id,
              false,
              type: 'planned',
            );
            if (context.mounted) {
              SleraToast.success(
                context,
                t.addedToMealPlan,
                actionLabel: t.tapToView,
                openRoute: RouteNames.activity,
              );
            }
          },
        ),
        SleraActionSheetItem(
          svgAsset: SleraIcons.calendar_schedule,
          title: t.scheduleMeal,
          onTap: () async {
            if (!requireSignedInUser(context, ref)) return;
            final result = await MealPlanSchedulingSheet.show(
              context: context,
              recipeId: widget.recipe.id,
              recipeTitle: widget.recipe.title,
              defaultServings: widget.recipe.servings,
            );
            if (result != null && context.mounted) {
              await social.togglePlan(
                widget.recipe.id,
                false,
                type: result.type,
                plannedFor: result.plannedFor,
                servings: result.servings,
                leftoversPlanned: result.leftoversPlanned,
                leftoverServings: result.leftoverServings,
              );
              if (context.mounted) {
                SleraToast.success(
                  context,
                  t.addedToMealPlan,
                  actionLabel: t.tapToView,
                  openRoute: RouteNames.activity,
                );
              }
            }
          },
        ),
        if (widget.recipe.isPlanned)
          SleraActionSheetItem(
            appIcon: AppIcons.delete,
            title: t.remove,
            destructive: true,
            onTap: () async {
              if (!requireSignedInUser(context, ref)) return;
              await social.togglePlan(widget.recipe.id, true);
              if (context.mounted) {
                SleraToast.info(context, t.removedFromPlan);
              }
            },
          ),
      ],
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({
    required this.svgAsset,
    required this.label,
    this.color,
    required this.onTap,
    this.isMini = false,
  });

  final String svgAsset;
  final String label;
  final Color? color;
  final VoidCallback onTap;
  final bool isMini;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.mdRadius,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: isMini ? 36 : 40,
          minHeight: 40,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isMini ? AppSpacing.xs : AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon.svg(
                svgAsset,
                size: AppIconSize.control,
                color: color ?? ext.textSecondary,
              ),
              if (label.isNotEmpty) ...[
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelMedium
                        .copyWith(
                          color: color ?? ext.textSecondary,
                          fontWeight: FontWeight.w600,
                        )
                        .tabularFigures(),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CollapsableDescription extends StatefulWidget {
  const _CollapsableDescription({required this.description});
  final String description;

  @override
  State<_CollapsableDescription> createState() =>
      _CollapsableDescriptionState();
}

class _CollapsableDescriptionState extends State<_CollapsableDescription> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);

    return InkWell(
      onTap: () => setState(() => _isExpanded = !_isExpanded),
      borderRadius: AppRadius.mdRadius,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  widget.description,
                  style: AppTypography.body.copyWith(
                    color: ext.textPrimary,
                    height: 1.5,
                  ),
                  maxLines: _isExpanded ? null : 3,
                  overflow: _isExpanded ? null : TextOverflow.ellipsis,
                ),
              ),
              AppIcon.svg(
                _isExpanded ? SleraIcons.chevron_up : SleraIcons.chevron_down,
                size: AppIconSize.inline,
                color: ext.textSecondary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

({int count, double average}) _mergeRatingAndPlateSummary(
  List<RecipeRating> ratings,
  List<PlatePost> plates,
) {
  final ratedPlates = plates.where((p) => p.hasRating).toList(growable: false);
  final values = <double>[
    for (final p in ratedPlates) p.rating!,
  ];
  for (final r in ratings) {
    final duplicated = ratedPlates.any((p) {
      if (p.userId != r.userId) return false;
      if (p.rating!.round() != r.rating.round()) return false;
      return p.createdAt.difference(r.createdAt).inMinutes.abs() <= 5 &&
          p.caption.trim() == r.comment.trim();
    });
    if (!duplicated) {
      values.add(r.rating);
    }
  }
  if (values.isEmpty) return (count: 0, average: 0.0);
  final total = values.fold<double>(0.0, (acc, v) => acc + v);
  return (count: values.length, average: total / values.length);
}

class _CookRatingsSection extends ConsumerWidget {
  const _CookRatingsSection({required this.recipe});
  final Recipe recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final ratings =
        ref.watch(recipeRatingsProvider(recipe.id)).asData?.value ??
        const <RecipeRating>[];
    final plates =
        ref.watch(recipePlatesProvider(recipe.id)).asData?.value ??
        const <PlatePost>[];

    final cards = <Widget>[];
    for (final plate in plates.take(5)) {
      cards.add(
        _CookRatingCard(
          userId: plate.userId,
          displayHandle: plate.authorName,
          avatarUrl: plate.authorAvatarUrl,
          rating: plate.rating,
          caption: plate.caption,
          tweakNote: plate.tweakNote,
          onTap: () => RatingListSheet.show(
            context,
            recipe.id,
            recipeTitle: recipe.title,
          ),
        ),
      );
    }
    for (final r in ratings) {
      if (cards.length >= 5) break;
      final duplicated = plates.any((p) {
        if (p.userId != r.userId || !p.hasRating) return false;
        if (p.rating!.round() != r.rating.round()) return false;
        return p.createdAt.difference(r.createdAt).inMinutes.abs() <= 5 &&
            p.caption.trim() == r.comment.trim();
      });
      if (duplicated) continue;
      cards.add(
        _CookRatingCard(
          userId: r.userId,
          displayHandle: r.username,
          avatarUrl: r.avatarUrl,
          rating: r.rating,
          caption: r.comment,
          tweakNote: r.notes,
          onTap: () => RatingListSheet.show(
            context,
            recipe.id,
            recipeTitle: recipe.title,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                t.plateRatingsAndPlates,
                style: AppTypography.headline.copyWith(color: ext.primaryText),
              ),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SleraButton.ghost(
                    size: SleraButtonSize.small,
                    onPressed: () {
                      if (!requireSignedInUser(context, ref)) return;
                      SharePlateSheet.show(
                        context,
                        recipeId: recipe.id,
                        recipeTitle: recipe.title,
                        startWithRating: true,
                      );
                    },
                    label: t.quoteWithPlateAction,
                  ),
                  if (cards.isNotEmpty)
                    SleraButton.ghost(
                      size: SleraButtonSize.small,
                      onPressed: () => RatingListSheet.show(
                        context,
                        recipe.id,
                        recipeTitle: recipe.title,
                      ),
                      label: t.viewAll,
                    ),
                ],
              ),
            ],
          ),
        ),
        if (cards.isNotEmpty)
          SizedBox(
            height: 124,
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              clipBehavior: Clip.none,
              padding: EdgeInsets.zero,
              children: cards,
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              t.beFirstToPostPlate,
              style: AppTypography.footnote.copyWith(color: ext.textSecondary),
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        Divider(color: ext.dividerColor),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

class _CookRatingCard extends ConsumerWidget {
  const _CookRatingCard({
    required this.userId,
    required this.displayHandle,
    this.avatarUrl,
    this.rating,
    required this.caption,
    this.tweakNote,
    required this.onTap,
  });

  final String userId;
  final String displayHandle;
  final String? avatarUrl;
  final double? rating;
  final String caption;
  final String? tweakNote;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final profileAsync = ref.watch(userProfileProvider(userId));
    final username = profileAsync.value?.username.isNotEmpty == true
        ? '@${profileAsync.value!.username}'
        : (displayHandle.startsWith('@') ? displayHandle : '@$displayHandle');

    return SizedBox(
      width: math.min(224.0, MediaQuery.sizeOf(context).width - 64.0),
      child: SleraCard.elevated(
        margin: const EdgeInsets.only(right: AppSpacing.md),
        padding: const EdgeInsets.all(AppSpacing.md),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                UserAvatar(
                  url: profileAsync.value?.avatarUrl ?? avatarUrl,
                  radius: 12,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    username,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.footnoteEmphasized.copyWith(
                      color: ext.primaryText,
                    ),
                  ),
                ),
                if (rating != null)
                  Row(
                    children: List.generate(5, (i) {
                      return AppIcon(
                        AppIcons.star,
                        selected: i < rating!,
                        size: AppIconSize.micro,
                        color: i < rating! ? ext.starColor : ext.textTertiary,
                      );
                    }),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (caption.isNotEmpty)
                    Text(
                      caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.footnote.copyWith(
                        color: ext.textPrimary,
                      ),
                    ),
                  if (tweakNote != null && tweakNote!.isNotEmpty) ...[
                    if (caption.isNotEmpty) const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${t.plateTweakPrefix}: ${tweakNote!}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption1.copyWith(
                        color: ext.primaryText,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonalizationWarning extends StatelessWidget {
  const _PersonalizationWarning({
    required this.iconPair,
    required this.color,
    required this.message,
  });

  final AppIconPair iconPair;
  final Color color;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = AppThemeExtension.of(context);
    final isError = color == theme.colorScheme.error;
    final bgColor = isError ? ext.errorBg : ext.warningBg;
    final fgColor = isError ? ext.errorText : ext.warningText;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppRadius.mdRadius,
        border: Border.all(color: fgColor.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          AppIcon(iconPair, color: fgColor, size: AppIconSize.control),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTypography.subheadline.copyWith(color: ext.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecipeCostSummary extends ConsumerWidget {
  const _RecipeCostSummary({
    required this.recipe,
    required this.scale,
    this.costState,
    this.personalization,
  });
  final Recipe recipe;
  final double scale;
  final RecipeCostState? costState;
  final UserPersonalization? personalization;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final resolvedPersonalization =
        personalization ??
        ref.watch(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    final RecipeCostState resolvedCostState =
        costState ??
        ref.watch(
          recipeCostProvider(
            RecipeCostRequest.forRecipe(
              recipe,
              region: resolvedPersonalization.region,
              currency: resolvedPersonalization.currency,
            ),
          ),
        );

    if (resolvedCostState.isLoading) {
      return const Center(child: AppleSmallLoadingIndicator());
    }

    if (resolvedCostState.error != null) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        decoration: BoxDecoration(
          color: ext.errorBg,
          borderRadius: AppRadius.mdRadius,
          border: Border.all(color: ext.errorText.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            AppIcon(
              AppIcons.warning,
              selected: true,
              color: ext.errorText,
              size: AppIconSize.control,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                t.recipeCostLoadError,
                style: AppTypography.caption1.copyWith(color: ext.errorText),
              ),
            ),
          ],
        ),
      );
    }

    if (resolvedCostState.priceCount == 0 &&
        resolvedCostState.missingPriceCount == 0) {
      return const SizedBox.shrink();
    }

    final hasPrices = resolvedCostState.priceCount > 0;
    final totalCost = resolvedCostState.totalCost * scale;
    final scaledServings = (recipe.servings * scale).round().clamp(1, 1000);
    final pricePerServing = totalCost / scaledServings;
    final sourceLabel = _recipeCostSummaryLabel(t, resolvedCostState);
    final trustSummary = PriceTrustSummary.fromRecipeResolutions(
      resolutions: resolvedCostState.ingredientResolutions.values,
      missingCount: resolvedCostState.missingPriceCount,
    );
    final pricedCount = trustSummary.pricedCount > 0
        ? trustSummary.pricedCount
        : resolvedCostState.priceCount;
    final trustLine = t.recipeCostTrustLine(
      trustSummary.confidencePercent,
      trustSummary.missingCount,
      pricedCount,
      _recipeCostTrustScope(resolvedPersonalization, resolvedCostState.currency),
    );
    final totalCostLabel = _formatRecipeCurrency(
      totalCost,
      resolvedCostState.currency,
      resolvedPersonalization,
    );
    final perServingLabel = _formatRecipeCurrency(
      pricePerServing,
      resolvedCostState.currency,
      resolvedPersonalization,
    );

    return SleraCard.tonal(
      onTap: () => RecipeCostTierBreakdownSheet.show(
        context,
        recipe: recipe,
        scale: scale,
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasPrices)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.totalEstimatedCost,
                        style: AppTypography.caption1Emphasized.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                      Text(
                        sourceLabel,
                        style: AppTypography.caption2.copyWith(
                          color: ext.textSecondary,
                        ),
                      ),
                      Text(
                        trustLine,
                        style: AppTypography.caption2.copyWith(
                          color: ext.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Flexible(
                  flex: 0,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 140),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          totalCostLabel,
                          style: AppTypography.title3Emphasized
                              .copyWith(color: ext.primaryText)
                              .tabularFigures(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          t.recipeCostPerServing(perServingLabel),
                          style: AppTypography.caption2
                              .copyWith(color: ext.textSecondary)
                              .tabularFigures(),
                          textAlign: TextAlign.right,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          if (resolvedCostState.missingPriceCount > 0) ...[
            if (hasPrices) ...[
              const SizedBox(height: AppSpacing.sm),
              Divider(height: AppSpacing.md, color: ext.dividerColor),
            ],
            _RecipeCostMissingPriceAction(
              recipe: recipe,
              state: resolvedCostState,
            ),
          ],
        ],
      ),
    );
  }
}

class _RecipeCostMissingPriceAction extends ConsumerWidget {
  const _RecipeCostMissingPriceAction({
    required this.recipe,
    required this.state,
  });

  final Recipe recipe;
  final RecipeCostState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final creditCost = AiCreditPolicy.costFor(
      AiCreditAction.recipePriceEstimate,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIcon.svg(
              SleraIcons.tag,
              size: AppIconSize.inline,
              color: ext.textSecondary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (!state.hasRegionalBaseline && state.priceCount == 0)
                        ? t.recipeCostPersonalPriceHint(state.currency)
                        : t.recipeCostMissingPrices(state.missingPriceCount),
                    style: AppTypography.caption1.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                  Text(
                    t.recipeCostGenerateCreditHint(creditCost),
                    style: AppTypography.caption2.copyWith(
                      color: ext.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SleraButton.ghost(
            size: SleraButtonSize.small,
            padding: EdgeInsets.zero,
            foregroundColor: ext.primaryText,
            onPressed: state.canGenerateNationalEstimate
                ? () => _generateMissingPrices(context, ref, t)
                : null,
            icon: state.isGeneratingNationalEstimate
                ? const AppleSmallLoadingIndicator()
                : const AppIcon.svg(
                    SleraIcons.sparkles,
                    size: AppIconSize.inline,
                  ),
            label: state.isGeneratingNationalEstimate
                ? t.recipeCostGeneratingMissing
                : t.recipeCostGenerateMissing,
          ),
        ),
      ],
    );
  }

  Future<void> _generateMissingPrices(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations t,
  ) async {
    if (!requireSignedInUser(context, ref)) return;
    final creditSnapshot = ref.read(aiCreditSnapshotProvider).asData?.value;
    final confirmed = await confirmAiCreditSpend(
      context,
      t: t,
      action: t.recipeCostGenerateMissing,
      cost: AiCreditPolicy.costFor(AiCreditAction.recipePriceEstimate),
      currentTier: creditSnapshot?.tier,
      remainingSparks: creditSnapshot?.totalAvailableCredits,
    );
    if (!confirmed || !context.mounted) return;

    final personalization =
        ref.read(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    final costRequest = RecipeCostRequest.forRecipe(
      recipe,
      region: personalization.region,
      currency: personalization.currency,
    );
    final generatedCount = await ref
        .read(recipeCostProvider(costRequest).notifier)
        .generateMissingNationalPrices();
    if (!context.mounted) return;

    final latest = ref.read(recipeCostProvider(costRequest));
    final msg = _recipeCostGenerationSnack(t, latest, generatedCount);
    if (generatedCount > 0) {
      SleraToast.success(context, msg);
    } else if (latest.generationDeniedReason != null) {
      SleraToast.warning(context, msg);
    } else {
      SleraToast.info(context, msg);
    }
  }
}

String _recipeCostGenerationSnack(
  AppLocalizations t,
  RecipeCostState state,
  int generatedCount,
) {
  if (generatedCount > 0) {
    return t.recipeCostGeneratedMissing(generatedCount);
  }

  if (state.generationRefunded) {
    return 'AI credit refunded because nothing usable was generated.';
  }

  return switch (state.generationDeniedReason) {
    AiCreditDenialReason.insufficientCredits => t.aiCreditsInsufficient,
    AiCreditDenialReason.dailyGuardrail => t.aiCreditsDailyGuardrail,
    AiCreditDenialReason.guestAiLimitReached => t.guestUpgradeBodyLimit,
    AiCreditDenialReason.guestAiDisabled => t.guestUpgradeBodyDisabled,
    AiCreditDenialReason.unauthenticated => t.notAuthenticated,
    AiCreditDenialReason.unavailable => t.aiCreditsUnavailable,
    AiCreditDenialReason.invalidAction => t.aiCreditsUnavailable,
    AiCreditDenialReason.unknown => t.recipeCostNoGeneratedPrices,
    null => t.recipeCostNoGeneratedPrices,
  };
}

String _recipeCostSummaryLabel(AppLocalizations t, RecipeCostState state) {
  final sources = state.ingredientResolutions.values
      .map((resolution) => resolution.source)
      .toSet();
  if (sources.length > 1) return t.recipeCostSourceMixed;
  if (sources.length == 1) {
    return _recipeCostSourceLabel(t, sources.single);
  }
  return state.isAiEstimated
      ? t.recipeCostSourceGeneratedNational
      : t.recipeCostBasedOnHistory(state.priceCount);
}

String _recipeCostSourceLabel(AppLocalizations t, IngredientCostSource source) {
  return switch (source) {
    IngredientCostSource.pantryLastPurchase => t.recipeCostSourcePantry,
    IngredientCostSource.manualShopping => t.recipeCostSourceManual,
    IngredientCostSource.localIndex => t.recipeCostSourceLocalIndex,
    IngredientCostSource.regionalIndex => t.recipeCostSourceRegionalIndex,
    IngredientCostSource.proxyCommodityIndex => t.recipeCostSourceRegionalIndex,
    IngredientCostSource.generatedNational =>
      t.recipeCostSourceGeneratedNational,
  };
}

String _recipeCostTrustScope(
  UserPersonalization personalization,
  String currency,
) {
  final city = personalization.city?.trim() ?? '';
  final region = personalization.region.trim();
  final resolvedCurrency = currency.trim().isNotEmpty
      ? currency.trim().toUpperCase()
      : personalization.currency.trim().toUpperCase();
  final parts = [
    if (city.isNotEmpty) city,
    if (region.isNotEmpty) region,
    if (resolvedCurrency.isNotEmpty) resolvedCurrency,
  ];
  return parts.isEmpty ? 'local kitchen' : parts.join(' · ');
}

final Map<String, NumberFormat> _recipeDetailCurrencyFormatCache = {};

String _formatRecipeCurrency(
  num amount,
  String currency,
  UserPersonalization personalization,
) {
  final resolvedCurrency = currency.trim().isNotEmpty
      ? currency.trim().toUpperCase()
      : personalization.currency.trim().toUpperCase();
  final userCurrency = personalization.currency.trim().toUpperCase();
  if (resolvedCurrency.isEmpty || resolvedCurrency == userCurrency) {
    return personalization.currencyFormat.format(amount);
  }
  final rawSymbol = resolvedCurrency == 'IDR'
      ? 'Rp'
      : (resolvedCurrency == 'USD' ? '\$' : resolvedCurrency);
  final symbol = rawSymbol == resolvedCurrency ? '$rawSymbol ' : rawSymbol;
  final zeroDecimal = const {'IDR', 'JPY', 'KRW', 'VND'}.contains(
    resolvedCurrency,
  );
  final decimalDigits = (zeroDecimal || amount % 1 == 0) ? 0 : 2;
  final locale = resolvedCurrency == 'IDR' ? 'id_ID' : 'en_US';
  final cacheKey = '$locale|$symbol|$decimalDigits';
  return _recipeDetailCurrencyFormatCache
      .putIfAbsent(
        cacheKey,
        () => NumberFormat.currency(
          symbol: symbol,
          decimalDigits: decimalDigits,
          locale: locale,
        ),
      )
      .format(amount);
}

final RegExp _ytImageIdRegex = RegExp(
  r'(?:youtube\.com|img\.youtube\.com|i\.ytimg\.com)\/(?:vi|shorts)\/([^/\?]+)',
);
final RegExp _croppedImageSuffixRegex = RegExp(
  r'[-_](?:cropped|crop)(?:\d+x\d+)?(?=\.[a-z]{3,4}$)',
);
final RegExp _dimensionSuffixRegex = RegExp(r'-\d+x\d+(?=\.[a-z]{3,4}$)');
final RegExp _dimensionInlineRegex = RegExp(r'\d+x\d+');

List<String> _deduplicateImageUrls(List<String> urls) {
  final result = <String>[];
  final seenNormalized = <String>{};

  for (final url in urls) {
    if (url.isEmpty) continue;

    var normalized = url.toLowerCase().trim();

    // 1. YouTube specific deduplication (extract video ID)
    final ytMatch = _ytImageIdRegex.firstMatch(normalized);
    if (ytMatch != null) {
      final videoId = ytMatch.group(1);
      if (seenNormalized.contains('yt_$videoId')) {
        if (url.contains('maxres') &&
            !result.any((r) => r.contains('maxres') && r.contains(videoId!))) {
          result.removeWhere((r) => r.contains(videoId!));
          result.add(url);
        }
        continue;
      }
      seenNormalized.add('yt_$videoId');
      result.add(url);
      continue;
    }

    // 2. Query param stripping & common crop suffix detection
    var baseUri = Uri.tryParse(normalized);
    if (baseUri != null) {
      var cleanPath = baseUri.replace(queryParameters: {}).toString();
      cleanPath = cleanPath
          .replaceAll(_croppedImageSuffixRegex, '')
          .replaceAll(_dimensionSuffixRegex, '');

      if (seenNormalized.contains(cleanPath)) {
        final isCropped =
            url.toLowerCase().contains('crop') ||
            _dimensionInlineRegex.hasMatch(url);
        if (!isCropped) {
          result.removeWhere(
            (r) =>
                r.toLowerCase().contains(cleanPath) ||
                r.toLowerCase().contains('crop') ||
                _dimensionInlineRegex.hasMatch(r),
          );
          result.add(url);
        }
        continue;
      }
      seenNormalized.add(cleanPath);
    }

    result.add(url);
  }
  return result;
}

class _HardwareSection extends StatelessWidget {
  const _HardwareSection({
    required this.requiredHardware,
    required this.userHardware,
  });

  final List<String> requiredHardware;
  final List<String> userHardware;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    final missingHardware = requiredHardware
        .where(
          (h) => !userHardware.any(
            (u) =>
                u.toLowerCase().contains(h.toLowerCase()) ||
                h.toLowerCase().contains(u.toLowerCase()),
          ),
        )
        .toList();

    final ext = AppThemeExtension.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.requiredHardware,
          style: AppTypography.title3Emphasized.copyWith(
            color: ext.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: requiredHardware.map((h) {
            final isMissing = missingHardware.contains(h);
            return Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.base,
                vertical: AppSpacing.xs6,
              ),
              decoration: BoxDecoration(
                color: isMissing ? ext.errorBg : ext.tonalBg,
                borderRadius: AppRadius.mdRadius,
                border: Border.all(
                  color: isMissing
                      ? ext.errorText.withValues(alpha: 0.3)
                      : ext.tonalBorder,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  isMissing
                      ? AppIcon(
                          AppIcons.warning,
                          size: AppIconSize.xs,
                          color: ext.errorText,
                        )
                      : AppIcon.svg(
                          SleraIcons.prep_cook_tools,
                          size: AppIconSize.xs,
                          color: ext.primaryText,
                        ),
                  const SizedBox(width: AppSpacing.xs6),
                  Text(
                    h,
                    style: AppTypography.subheadline.copyWith(
                      color: isMissing ? ext.errorText : ext.textPrimary,
                      fontWeight: isMissing ? FontWeight.bold : null,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
        if (missingHardware.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            t.missingHardwareWarning(missingHardware.join(', ')),
            style: AppTypography.caption1.copyWith(
              color: ext.errorText,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ],
    );
  }
}

List<Recipe> _mergedVariationList({
  required Iterable<Recipe> inlineVariations,
  required Iterable<Recipe> publicVariations,
}) {
  final byKey = <String, Recipe>{};

  for (final variation in inlineVariations) {
    final key = variation.goalKey?.isNotEmpty == true
        ? variation.goalKey!
        : variation.id;
    byKey[key] = variation;
  }

  for (final variation in publicVariations) {
    final key = variation.goalKey?.isNotEmpty == true
        ? variation.goalKey!
        : variation.id;
    byKey[key] = variation;
  }

  final result = byKey.values.toList();
  result.sort((a, b) {
    final aTemplate = a.variationKind == 'template' ? 0 : 1;
    final bTemplate = b.variationKind == 'template' ? 0 : 1;
    if (aTemplate != bTemplate) return aTemplate - bTemplate;
    return a.title.toLowerCase().compareTo(b.title.toLowerCase());
  });
  return result;
}

class _InspiredBySection extends ConsumerWidget {
  const _InspiredBySection({
    required this.inspiredByRecipeId,
    this.variationRequest,
  });

  final String inspiredByRecipeId;
  final String? variationRequest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final parentRecipeAsync = ref.watch(
      recipeStreamProvider(inspiredByRecipeId),
    );

    return parentRecipeAsync.when(
      data: (parentRecipe) {
        if (parentRecipe == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: SleraCard.outlined(
            onTap: () =>
                context.push(RouteNames.recipeDetailPath(inspiredByRecipeId)),
            padding: const EdgeInsets.all(AppSpacing.md),
            color: ext.surfaceAltColor,
            child: Row(
              children: [
                AppIcon.svg(
                  SleraIcons.arrow_turn_down_right,
                  color: ext.primaryText,
                  size: AppIconSize.control,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.inspiredBy(parentRecipe.title),
                        style: AppTypography.labelLarge.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                      if (variationRequest != null &&
                          variationRequest!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          variationRequest!,
                          style: AppTypography.footnote.copyWith(
                            color: ext.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                AppIcon(
                  AppIcons.forward,
                  color: ext.textTertiary,
                  size: AppIconSize.inline,
                ),
              ],
            ),
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (e, s) => const SizedBox.shrink(),
    );
  }
}

class _CommercialServingsDialogContent extends StatefulWidget {
  const _CommercialServingsDialogContent({
    required this.initialValue,
    required this.onChanged,
  });

  final String initialValue;
  final ValueChanged<String> onChanged;

  @override
  State<_CommercialServingsDialogContent> createState() =>
      _CommercialServingsDialogContentState();
}

class _CommercialServingsDialogContentState
    extends State<_CommercialServingsDialogContent> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);

    final presets = [
      (count: 4, label: t.scalingPresetFamily),
      (count: 10, label: t.scalingPresetGathering),
      (count: 25, label: t.scalingPresetEvent),
      (count: 50, label: t.scalingPresetCatering),
      (count: 100, label: t.scalingPresetBulk),
    ];

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            hintText: t.enterServings,
            autofocus: true,
            onChanged: (value) {
              widget.onChanged(value);
              setState(() {});
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            t.presetBatchScale,
            style: AppTypography.caption2Emphasized.copyWith(
              color: ext.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: presets.map((p) {
              final isSelected = _controller.text == p.count.toString();
              return SleraFilterChip(
                label: p.label,
                selected: isSelected,
                onSelected: () {
                  final next = p.count.toString();
                  setState(() {
                    _controller.text = next;
                  });
                  widget.onChanged(next);
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

Future<void> _showSingleRecipeExportSheet(
  BuildContext context,
  Recipe recipe,
) async {
  final t = AppLocalizations.of(context)!;
  await AppBottomSheet.show<void>(
    context: context,
    title: t.exportRecipeAction,
    child: Builder(
      builder: (sheetCtx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t.exportLibrarySubtitle,
            style: AppTypography.footnote.copyWith(
              color: AppThemeExtension.of(sheetCtx).textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SleraButton.filled(
            label: t.exportAsJsonAction,
            icon: const AppIcon(AppIcons.docText, size: AppIconSize.control),
            onPressed: () async {
              Navigator.pop(sheetCtx);
              await RecipeLibraryExportService.exportAndShare(
                recipes: [recipe],
                format: RecipeExportFormat.json,
                subject: recipe.title,
              );
              if (context.mounted) {
                SleraToast.success(context, t.exportSuccessToast(1));
              }
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          SleraButton.outlined(
            label: t.exportAsMarkdownAction,
            icon: const AppIcon(AppIcons.share, size: AppIconSize.control),
            onPressed: () async {
              Navigator.pop(sheetCtx);
              await RecipeLibraryExportService.exportAndShare(
                recipes: [recipe],
                format: RecipeExportFormat.markdown,
                subject: recipe.title,
              );
              if (context.mounted) {
                SleraToast.success(context, t.exportSuccessToast(1));
              }
            },
          ),
        ],
      ),
    ),
  );
}

class RepeatCookBanner extends ConsumerWidget {
  const RepeatCookBanner({required this.recipe, super.key});

  final Recipe recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final platesAsync = ref.watch(userRecipePlatesProvider(recipe.id));
    final plates = platesAsync.asData?.value ?? const <PlatePost>[];
    if (plates.isEmpty) {
      return const SizedBox.shrink();
    }

    final cookCount = plates.length;
    PlatePost? latestTweakPlate;
    PlatePost? latestRatingPlate;
    for (final plate in plates) {
      if (latestTweakPlate == null &&
          plate.tweakNote != null &&
          plate.tweakNote!.trim().isNotEmpty) {
        latestTweakPlate = plate;
      }
      if (latestRatingPlate == null && (plate.rating ?? 0) > 0) {
        latestRatingPlate = plate;
      }
      if (latestTweakPlate != null && latestRatingPlate != null) break;
    }

    final ratingValue = latestRatingPlate?.rating;
    final formattedRating = ratingValue == null
        ? null
        : (ratingValue == ratingValue.roundToDouble()
              ? ratingValue.toInt().toString()
              : ratingValue.toStringAsFixed(1));

    final isMini = SleraBreakpoints.of(context).isMini;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: SleraCard.tonal(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppIcon(
                  AppIcons.cook,
                  selected: true,
                  color: ext.primaryText,
                  size: AppIconSize.control,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    t.repeatCookBannerTitle(cookCount),
                    style: AppTypography.footnoteEmphasized.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                ),
                if (!isMini && formattedRating != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  SleraBadge(
                    icon: AppIcons.star,
                    label: t.repeatCookRatingLabel(formattedRating),
                    tone: SleraBadgeTone.primary,
                    compact: true,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
                SleraButton.tonal(
                  size: SleraButtonSize.small,
                  label: t.repeatCookLogAgainAction,
                  onPressed: () {
                    if (!requireSignedInUser(context, ref)) return;
                    SharePlateSheet.show(
                      context,
                      recipeId: recipe.id,
                      recipeTitle: recipe.title,
                    );
                  },
                ),
              ],
            ),
            if (isMini && formattedRating != null) ...[
              const SizedBox(height: AppSpacing.xs),
              SleraBadge(
                icon: AppIcons.star,
                label: t.repeatCookRatingLabel(formattedRating),
                tone: SleraBadgeTone.primary,
                compact: true,
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
            Text(
              latestTweakPlate != null
                  ? t.repeatCookLastTweakLabel(
                      latestTweakPlate.tweakNote!.trim(),
                    )
                  : t.repeatCookNoTweakNote,
              style: AppTypography.caption1.copyWith(color: ext.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
