import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart' show Drag;

import 'package:slera/features/chat/presentation/providers/chat_provider.dart';
import 'package:slera/features/cooking/presentation/widgets/step_video_sync.dart';
import 'package:slera/features/cooking/presentation/widgets/step_youtube_embed.dart';
import 'package:share_plus/share_plus.dart';
import 'package:slera/app/theme/tokens/app_typography.dart';
import 'package:slera/shared/widgets/modals/adaptive_dialog.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:slera/shared/utils/allergen_dictionary.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/profile/domain/entities/user_profile.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart' hide Step;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/route_names.dart';
import '../../../../services/sharing/share_card_service.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/tokens/app_animations.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_shadows.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../core/monetization/ai_credit_confirmation.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_service.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/gates/feature_gate.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../providers/creator_claim_provider.dart';
import '../widgets/creator_claim_sheet.dart';
import '../../../../shared/utils/tag_translator.dart';
import '../../../lists/domain/entities/slera_list_item.dart';
import '../../../lists/presentation/widgets/save_to_list_sheet.dart';
import '../../../nutrition/presentation/widgets/nutrition_facts_card.dart';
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
import '../../../../shared/widgets/layout/slera_bottom_action_bar.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../../cooking/presentation/providers/cooking_provider.dart';
import '../../../cooking/presentation/widgets/meal_prep_scheduler_sheet.dart';
import '../../../social/presentation/widgets/report_sheet.dart';
import '../../../meal_planning/presentation/widgets/meal_plan_scheduling_sheet.dart';
import '../../domain/entities/ingredient.dart';
import '../../domain/entities/recipe.dart';
import '../../domain/entities/recipe_rating.dart';
import '../../domain/entities/step.dart';
import '../../domain/services/recipe_pantry_matcher.dart';
import '../../domain/services/variation_goal_catalog.dart';
import '../../data/services/public_variation_service.dart';
import '../providers/recipe_provider.dart';
import '../widgets/rating_list_sheet.dart';
import '../providers/recipe_translation_provider.dart';
import '../providers/recipe_adaptation_provider.dart';
import '../providers/recipe_cost_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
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
  int? _activeStepVideoTimestamp;
  int? _activeStepVideoEndTimestamp;
  var _autoActivateSharedVideo = false;
  var _videoEngaged = false;
  var _isVideoPipExpanded = false;
  var _pipDismissedWhileObstructed = false;
  var _pipDockedLeft = false;
  double? _pipCustomTop;
  Offset? _pipDragOffset;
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
    final trimmed = url.trim();
    if (trimmed.isEmpty || _probedHeroUrls.contains(trimmed)) return;
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      return;
    }
    _probedHeroUrls.add(trimmed);
    final provider = NetworkImage(trimmed);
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
            AnimatedOpacity(
              duration: AppAnimations.medium,
              opacity: isEngaged ? (isDark ? 0.72 : 0.62) : 0.45,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 38, sigmaY: 38),
                child: Transform.scale(
                  scale: 1.25,
                  child: RecipeImage(
                    url: thumbnailUrl,
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                    borderRadius: BorderRadius.zero,
                  ),
                ),
              ),
            ),
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: AnimatedContainer(
              duration: AppAnimations.medium,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    theme.scaffoldBackgroundColor.withValues(
                      alpha: isEngaged
                          ? (isDark ? 0.34 : 0.28)
                          : (isDark ? 0.45 : 0.40),
                    ),
                    theme.scaffoldBackgroundColor.withValues(
                      alpha: isDark ? 0.56 : 0.52,
                    ),
                  ],
                ),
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
        return isTwoPane
            ? (screenHeight * 0.62).clamp(440.0, 580.0)
            : (containerWidth * (16 / 9)).clamp(460.0, screenHeight * 0.68) +
                  _toolbarHeight;
      }
      final videoHeight = (containerWidth * (9 / 16)).clamp(230.0, 340.0);
      return isTwoPane ? videoHeight : (videoHeight + _toolbarHeight);
    }

    if (sharedVideoUrl != null) {
      if (isPortraitHeroVideo) {
        return isTwoPane
            ? 440.0
            : (containerWidth / 0.70)
                  .clamp(380.0, math.min(screenHeight * 0.60, 520.0));
      }
      return (containerWidth * (9 / 16)).clamp(220.0, 340.0);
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
    final maxH = isTwoPane
        ? 440.0
        : math.min(screenHeight * 0.58, 480.0).toDouble();
    return (containerWidth / clampedRatio).clamp(220.0, maxH).toDouble();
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
    if (notification is ScrollUpdateNotification &&
        notification.metrics.axis == Axis.vertical &&
        notification.scrollDelta != null &&
        notification.scrollDelta != 0.0) {
      final delta = notification.scrollDelta!;
      final prev = _videoGeometryNotifier.value;
      Rect? nextHero = prev.heroRect;

      if (adjustHero && notification.depth == 0 && prev.heroRect != null) {
        final h = prev.heroRect!;
        nextHero = Rect.fromLTRB(
          h.left,
          h.top,
          h.right,
          math.max(h.top, h.bottom - delta),
        );
      }

      if (nextHero != prev.heroRect) {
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
    _scheduleVideoGeometrySync();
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
      _pipDragOffset = null;
      _pipDismissedWhileObstructed = false;
      _currentPlacement = _SharedVideoPlacement.hidden;
      _flightFromRect = null;
      _lastPaintedRect = null;
      _videoFlightController.value = 1.0;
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
        body: Center(
          child: AppEmptyState.error(
            title: t.couldNotLoadRecipes,
            message: e.toString(),
          ),
        ),
      ),
      data: (recipe) {
        if (recipe == null) {
          return Scaffold(
            body: Center(
              child: AppEmptyState(
                iconPair: AppIcons.search,
                title: t.errorSomethingWentWrong,
                message: t.recipeNotFound,
              ),
            ),
          );
        }

        final isOwner = currentUser?.id == recipe.authorId;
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

        final List<String> matchedAllergens = [];
        final List<String> matchedProhibitions = [];

        final haystack =
            '${recipe.title} ${recipe.description} ${recipe.ingredients.map((e) => e.name).join(' ')}'
                .toLowerCase();
        for (final allergy in personalization.allergies) {
          if (AllergenDictionary.matchesAllergy(allergy, haystack)) {
            matchedAllergens.add(allergy);
          }
        }
        for (final prohibition in personalization.foodProhibitions) {
          if (AllergenDictionary.matchesProhibition(prohibition, haystack)) {
            matchedProhibitions.add(prohibition);
          }
        }

        final locale = Localizations.localeOf(context).languageCode;
        final canTranslate = !isOwner && recipe.originalLanguage != locale;

        var activeRecipe = recipe;
        if (_showAdapted && adaptationState.adaptedRecipe != null) {
          activeRecipe = adaptationState.adaptedRecipe!;
        } else if (_showTranslated &&
            translationState.translatedRecipe != null) {
          activeRecipe = translationState.translatedRecipe!;
        }

        // Item 2 Fix: Stable serving scaling
        // Calculate scale properly to avoid halving when same as original
        final displayServings = (recipe.servings * _servingScale).round();
        final effectiveScale = displayServings == recipe.servings
            ? 1.0
            : _servingScale;

        // Apply default household size if scale is exactly 1.0 (meaning not yet changed)
        var finalScale = effectiveScale;
        var finalServings = displayServings;
        if (effectiveScale == 1.0 &&
            personalization.householdSize > 0 &&
            recipe.servings != personalization.householdSize) {
          finalScale = personalization.householdSize / recipe.servings;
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

        final cookingPipRect = ref.watch(cookingPipRectProvider);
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
                  child: NestedScrollView(
                    headerSliverBuilder: (context, innerBoxIsScrolled) => [
                      SliverLayoutBuilder(
                        builder: (context, sliverConstraints) {
                          final collapseThreshold =
                              (mobileHeroExpandedHeight -
                                      _toolbarHeight -
                                      AppSpacing.base)
                                  .clamp(0.0, double.infinity);
                          final showCollapsedTitle =
                              allImages.isEmpty ||
                              innerBoxIsScrolled ||
                              sliverConstraints.scrollOffset >=
                                  collapseThreshold;
                          return SliverAppBar(
                            pinned: true,
                            backgroundColor: theme.scaffoldBackgroundColor,
                            surfaceTintColor: theme.colorScheme.surface,
                            scrolledUnderElevation: 3.0,
                            toolbarHeight: _toolbarHeight,
                            collapsedHeight: _toolbarHeight,
                            expandedHeight: mobileHeroExpandedHeight,
                            leadingWidth: AppSpacing.xxl + AppSpacing.md,
                            title: AnimatedOpacity(
                              duration: AppAnimations.fast,
                              opacity: showCollapsedTitle ? 1.0 : 0.0,
                              child: IgnorePointer(
                                ignoring: !showCollapsedTitle,
                                child: Text(
                                  displayRecipe.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            leading: Padding(
                              padding: const EdgeInsets.only(
                                left: AppSpacing.md,
                              ),
                              child: Center(
                                child: SleraIconButton.tonal(
                                  appIcon: AppIcons.back,
                                  color: theme.scaffoldBackgroundColor
                                      .withValues(alpha: 0.75),
                                  onPressed: () => context.pop(),
                                ),
                              ),
                            ),
                            flexibleSpace: Stack(
                              fit: StackFit.expand,
                              children: [
                                FlexibleSpaceBar(
                                  background:
                                      (sharedVideoUrl != null && _videoEngaged)
                                      ? _buildAmbientHeroBackdrop(
                                          theme: theme,
                                          allImages: allImages,
                                          sharedVideoUrl: sharedVideoUrl,
                                          fallbackSourceUrl:
                                              displayRecipe.sourceUrl,
                                          isEngaged: true,
                                        )
                                      : (allImages.isNotEmpty
                                            ? Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            PageView.builder(
                                              controller: _headerController,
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
                                                return RecipeImage(
                                                  url: url,
                                                  fit: BoxFit.cover,
                                                  borderRadius:
                                                      BorderRadius.zero,
                                                  enableFullscreen: true,
                                                  galleryUrls: allImages,
                                                );
                                              },
                                            ),
                                            const Positioned.fill(
                                              child: IgnorePointer(
                                                child: DecoratedBox(
                                                  decoration: BoxDecoration(
                                                    gradient: LinearGradient(
                                                      begin:
                                                          Alignment.topCenter,
                                                      end: Alignment
                                                          .bottomCenter,
                                                      colors: [
                                                        AppColors.overlayLight,
                                                        AppColors.transparent,
                                                        AppColors.transparent,
                                                        AppColors.overlayMid,
                                                      ],
                                                      stops: [
                                                        0.0,
                                                        0.25,
                                                        0.72,
                                                        1.0,
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            if (sharedVideoUrl != null)
                                              Center(
                                                child: SleraIconButton.filled(
                                                  size: SleraIconButtonSize
                                                      .large,
                                                  appIcon: AppIcons.play,
                                                  selected: true,
                                                  color: AppColors.overlayMid,
                                                  iconColor:
                                                      AppColors.textOnDark,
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
                                          (_headerController.hasClients &&
                                              _headerController.page != null)
                                          ? _headerController.page!.round()
                                          : 0;
                                      return Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          SleraIconButton.ghost(
                                            size: SleraIconButtonSize.small,
                                            appIcon: AppIcons.back,
                                            iconColor: AppColors.textOnPrimary,
                                            onPressed: currentPage > 0
                                                ? () {
                                                    _headerController
                                                        .previousPage(
                                                          duration:
                                                              AppAnimations
                                                                  .medium,
                                                          curve:
                                                              Curves.easeInOut,
                                                        );
                                                  }
                                                : null,
                                          ),
                                          const SizedBox(width: AppSpacing.xs),
                                          ...List.generate(allImages.length, (
                                            i,
                                          ) {
                                            final isActive = currentPage == i;
                                            return GestureDetector(
                                              onTap: () {
                                                _headerController.animateToPage(
                                                  i,
                                                  duration:
                                                      AppAnimations.medium,
                                                  curve: Curves.easeInOut,
                                                );
                                              },
                                              child: Container(
                                                width: AppSpacing.sm,
                                                height: AppSpacing.sm,
                                                margin:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: AppSpacing.xs,
                                                    ),
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: isActive
                                                      ? AppColors.textOnPrimary
                                                      : AppColors.textOnPrimary
                                                            .withValues(
                                                              alpha: 0.5,
                                                            ),
                                                ),
                                              ),
                                            );
                                          }),
                                          const SizedBox(width: AppSpacing.xs),
                                          SleraIconButton.ghost(
                                            size: SleraIconButtonSize.small,
                                            appIcon: AppIcons.forward,
                                            iconColor: AppColors.textOnPrimary,
                                            onPressed:
                                                currentPage <
                                                    allImages.length - 1
                                                ? () {
                                                    _headerController.nextPage(
                                                      duration:
                                                          AppAnimations.medium,
                                                      curve: Curves.easeInOut,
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
                        )
                      : null),
                                ),
                                if (allImages.isNotEmpty ||
                                    (sharedVideoUrl != null && _videoEngaged))
                                  Positioned.fill(
                                    child: IgnorePointer(
                                      child: SizedBox.expand(
                                        key: _heroViewportKey,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            actions: _buildAppBarActions(
                              recipe: recipe,
                              displayRecipe: displayRecipe,
                              isOwner: isOwner,
                              canTranslate: canTranslate,
                              locale: locale,
                            ),
                          );
                        },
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
                      if (recipe.sourceAuthor != null) ...[
                        Text(
                          t.byAuthor(recipe.sourceAuthor!),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ] else if (recipe.authorId != 'external_source') ...[
                        isOwner && currentUser != null
                            ? InkWell(
                                onTap: () => context.push(
                                  RouteNames.userProfilePath(currentUser.id),
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.sm,
                                ),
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
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              color: theme.colorScheme.primary,
                                              fontWeight: FontWeight.w600,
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
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.sm,
                                        ),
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
                                                style: theme
                                                    .textTheme
                                                    .titleSmall
                                                    ?.copyWith(
                                                      color: theme
                                                          .colorScheme
                                                          .primary,
                                                      fontWeight:
                                                          FontWeight.w600,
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
                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: FirebaseFirestore.instance
                            .collection('recipe_ratings')
                            .where('recipeId', isEqualTo: recipe.id)
                            .snapshots(),
                        builder: (context, snapshot) {
                          final docs = snapshot.data?.docs ?? [];
                          final count = docs.length;
                          final total = docs.fold<double>(
                            0,
                            (double sum, doc) =>
                                sum + (doc.data()['rating'] ?? 0.0),
                          );
                          final avg = count > 0 ? total / count : 0.0;

                          return InkWell(
                            onTap: () =>
                                RatingListSheet.show(context, recipe.id),
                            borderRadius: BorderRadius.circular(AppRadius.md),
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
                                        ? AppColors.star
                                        : theme.colorScheme.outline,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    avg > 0 ? avg.toStringAsFixed(1) : '—',
                                    style: AppTypography.title3Emphasized
                                        .copyWith(
                                          color: count > 0
                                              ? theme.colorScheme.onSurface
                                              : theme.colorScheme.outline,
                                        ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '($count ${count == 1 ? t.review : t.reviews})',
                                    style: AppTypography.caption1.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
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
                          foregroundColor: theme.colorScheme.primary,
                          onPressed: () =>
                              launchUrl(Uri.parse(recipe.sourceUrl!)),
                          icon: const AppIcon.svg(SleraIcons.link, size: 14),
                          label: t.viewOriginalOn(
                            _getSourceName(recipe.sourceUrl!),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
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
                      if (displayRecipe.tags.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: displayRecipe.tags.map((tag) {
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
                      ],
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
                cookingPipRect: cookingPipRect,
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
    required Rect? cookingPipRect,
    required ThemeData theme,
    required AppLocalizations t,
  }) {
    final screenSize = MediaQuery.sizeOf(context);
    final safePadding = MediaQuery.paddingOf(context);
    final bottomReserve = FloatingNavBar.totalHeight(context) + AppSpacing.lg;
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
      child: ValueListenableBuilder<
          ({
            Rect? heroRect,
            double heroFullHeight,
            Rect? viewport,
            double? tabBarBottom,
            int tabIndex,
          })>(
        valueListenable: _videoGeometryNotifier,
        builder: (context, geo, _) {
          return AnimatedBuilder(
            animation: _videoFlightController,
            builder: (context, _) {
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
                  final dockedLeftX = _pipDockedLeft ? minPipLeft : maxPipLeft;
                  final overlapsCookingPipHorizontally =
                      cookingPipRect != null &&
                      cookingPipRect.right > dockedLeftX &&
                      cookingPipRect.left < (dockedLeftX + pipWidth);
                  final defaultTop = overlapsCookingPipHorizontally
                      ? math.max(
                          minPipTop,
                          cookingPipRect.top - AppSpacing.sm - pipTotalHeight,
                        )
                      : maxPipTop;
                  final desiredOffset =
                      _pipDragOffset ??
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
                    final topHeaderOffset = safePadding.top + _toolbarHeight;
                    final videoBoxHeight = math.max(
                      180.0,
                      heroFullH - topHeaderOffset,
                    );
                    targetRect = Rect.fromLTWH(
                      heroRect.left,
                      heroRect.bottom - videoBoxHeight,
                      heroRect.width > 0 ? heroRect.width : screenSize.width,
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

              final flightT = Curves.easeOutCubic.transform(
                _videoFlightController.value,
              );
              final isFlying =
                  flightT < 1.0 && _flightFromRect != null && targetVisible;
              final paintRect = isFlying
                  ? Rect.lerp(_flightFromRect!, targetRect, flightT)!
                  : targetRect;
              final paintRadius = isFlying
                  ? (_flightFromRadius +
                        (targetRadius - _flightFromRadius) * flightT)
                  : targetRadius;
              final effectiveClipTop = isFlying ? 0.0 : targetClipTop;
              final effectiveClipBottom = isFlying ? 0.0 : targetClipBottom;

              if (targetVisible) {
                _lastPaintedRect = paintRect;
                _lastPaintedRadius = paintRadius;
              }

              final showFloatingHeroToolbar = !useTwoPane && isHero;
              final heroTopBarBottom = (geo.heroRect != null && isHero)
                  ? math.min(
                      geo.heroRect!.bottom,
                      geo.heroRect!.top + safePadding.top + _toolbarHeight,
                    )
                  : 0.0;
              final playerHeight = paintRect.height
                  .clamp(80.0, screenSize.height)
                  .toDouble();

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
                borderRadius: (isHero && !useTwoPane)
                    ? BorderRadius.zero
                    : BorderRadius.circular(AppRadius.xl),
                showTimestampBadge: false,
                height: playerHeight,
                onActivated: () {
                  if (!_videoEngaged && mounted) {
                    setState(() => _videoEngaged = true);
                    _triggerPlacementUpdateAfterState();
                  }
                },
              );

              return Stack(
                children: [
                  if (showFloatingHeroToolbar &&
                      geo.heroRect != null &&
                      heroTopBarBottom > geo.heroRect!.top)
                    Positioned(
                      left: geo.heroRect!.left,
                      top: math.max(0.0, geo.heroRect!.top),
                      width: geo.heroRect!.width,
                      height: math.max(
                        0.0,
                        heroTopBarBottom - math.max(0.0, geo.heroRect!.top),
                      ),
                      child: _buildAmbientHeroBackdrop(
                        theme: theme,
                        allImages: displayRecipe.imageUrls,
                        sharedVideoUrl: sharedVideoUrl,
                        fallbackSourceUrl: fallbackSourceUrl,
                        isEngaged: _videoEngaged,
                      ),
                    ),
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
                            width: paintRect.width,
                            height: paintRect.height,
                            child: ClipRRect(
                              borderRadius: paintRadius > 0
                                  ? BorderRadius.circular(paintRadius)
                                  : BorderRadius.zero,
                              child: Offstage(
                                offstage: !targetVisible,
                                child: isPip
                                    ? DecoratedBox(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            AppRadius.xl,
                                          ),
                                          border: Border.all(
                                            color: theme
                                                .colorScheme
                                                .outlineVariant
                                                .withValues(alpha: 0.75),
                                            width: 1,
                                          ),
                                          boxShadow: AppShadows.floatingNav,
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            AppRadius.xl,
                                          ),
                                          child: Stack(
                                            fit: StackFit.expand,
                                            children: [
                                              playerWidget,
                                              Positioned(
                                                top: AppSpacing.xs,
                                                left: AppSpacing.xs,
                                                child: WebPointerBarrier(
                                                  child: GestureDetector(
                                                    behavior: HitTestBehavior
                                                        .translucent,
                                                    onPanUpdate: (details) {
                                                      setState(() {
                                                        final current =
                                                            _pipDragOffset ??
                                                            paintRect.topLeft;
                                                        _pipDragOffset =
                                                            current +
                                                            details.delta;
                                                      });
                                                    },
                                                    onPanEnd: (_) {
                                                      final drag = _pipDragOffset;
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
                                                      final centerX =
                                                          drag.dx +
                                                          pipWidth / 2;
                                                      setState(() {
                                                        _pipDockedLeft =
                                                            centerX <
                                                            screenSize.width /
                                                                2;
                                                        _pipCustomTop = drag.dy
                                                            .clamp(
                                                              minTop,
                                                              maxTop,
                                                            );
                                                        _pipDragOffset = null;
                                                      });
                                                    },
                                                    onPanCancel: () {
                                                      final drag = _pipDragOffset;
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
                                                      final centerX =
                                                          drag.dx +
                                                          pipWidth / 2;
                                                      setState(() {
                                                        _pipDockedLeft =
                                                            centerX <
                                                            screenSize.width /
                                                                2;
                                                        _pipCustomTop = drag.dy
                                                            .clamp(
                                                              minTop,
                                                              maxTop,
                                                            );
                                                        _pipDragOffset = null;
                                                      });
                                                    },
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        SleraIconButton.tonal(
                                                          size:
                                                              SleraIconButtonSize
                                                                  .small,
                                                          color: theme
                                                              .scaffoldBackgroundColor
                                                              .withValues(
                                                                alpha: 0.75,
                                                              ),
                                                          appIcon:
                                                              AppIconPair.svg(
                                                                svgOutline:
                                                                    _isVideoPipExpanded
                                                                    ? SleraIcons
                                                                          .arrow_down_right
                                                                    : SleraIcons
                                                                          .arrow_up_left,
                                                                svgFill:
                                                                    _isVideoPipExpanded
                                                                    ? SleraIcons
                                                                          .arrow_down_rightFill
                                                                    : SleraIcons
                                                                          .arrow_up_leftFill,
                                                              ),
                                                          tooltip:
                                                              _isVideoPipExpanded
                                                              ? t.pipCollapseTooltip
                                                              : t.pipExpandTooltip,
                                                          onPressed: () {
                                                            final nextExpanded =
                                                                !_isVideoPipExpanded;
                                                            final nextSize =
                                                                _resolveVideoPipSize(
                                                                  screenSize:
                                                                      screenSize,
                                                                  safePadding:
                                                                      safePadding,
                                                                  bottomReserve:
                                                                      bottomReserve,
                                                                  isPortrait:
                                                                      isPortrait,
                                                                  isExpanded:
                                                                      nextExpanded,
                                                                );
                                                            final minTop =
                                                                safePadding.top +
                                                                _toolbarHeight +
                                                                AppSpacing.sm;
                                                            final nextMaxTop =
                                                                math.max(
                                                                  minTop,
                                                                  screenSize.height -
                                                                      bottomReserve -
                                                                      nextSize
                                                                          .height,
                                                                );
                                                            final bottomAnchor =
                                                                targetRect.top +
                                                                targetRect.height;
                                                            setState(() {
                                                              _isVideoPipExpanded =
                                                                  nextExpanded;
                                                              _pipDragOffset =
                                                                  null;
                                                              _pipCustomTop =
                                                                  (bottomAnchor -
                                                                          nextSize
                                                                              .height)
                                                                      .clamp(
                                                                        minTop,
                                                                        nextMaxTop,
                                                                      );
                                                            });
                                                          },
                                                        ),
                                                        const SizedBox(
                                                          width: AppSpacing.xs,
                                                        ),
                                                        SleraIconButton.tonal(
                                                          size:
                                                              SleraIconButtonSize
                                                                  .small,
                                                          color: theme
                                                              .scaffoldBackgroundColor
                                                              .withValues(
                                                                alpha: 0.75,
                                                              ),
                                                          appIcon:
                                                              AppIcons.close,
                                                          tooltip:
                                                              MaterialLocalizations.of(
                                                                context,
                                                              ).closeButtonTooltip,
                                                          onPressed: () {
                                                            _sharedStepsVideoPlayerKey
                                                                .currentState
                                                                ?.pauseVideo();
                                                            if (mounted) {
                                                              setState(() {
                                                                _pipDismissedWhileObstructed =
                                                                    true;
                                                                _isVideoPipExpanded =
                                                                    false;
                                                                if (geo.heroRect ==
                                                                    null) {
                                                                  _videoEngaged =
                                                                      false;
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
                                        ),
                                      )
                                    : GestureDetector(
                                        behavior: HitTestBehavior.translucent,
                                        onVerticalDragStart:
                                            (!kIsWeb && isHero)
                                            ? _handleInlineVideoDragStart
                                            : null,
                                        onVerticalDragUpdate:
                                            (!kIsWeb && isHero)
                                            ? _handleInlineVideoDragUpdate
                                            : null,
                                        onVerticalDragEnd: (!kIsWeb && isHero)
                                            ? _handleInlineVideoDragEnd
                                            : null,
                                        onVerticalDragCancel:
                                            (!kIsWeb && isHero)
                                            ? _handleInlineVideoDragCancel
                                            : null,
                                        child: playerWidget,
                                      ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (showFloatingHeroToolbar) ...[
                    Positioned(
                      top: safePadding.top,
                      left: AppSpacing.md,
                      height: _toolbarHeight,
                      child: Center(
                        child: SleraIconButton.tonal(
                          appIcon: AppIcons.back,
                          color: theme.scaffoldBackgroundColor.withValues(
                            alpha: 0.85,
                          ),
                          onPressed: () => context.pop(),
                        ),
                      ),
                    ),
                    Positioned(
                      top: safePadding.top,
                      right: 0,
                      height: _toolbarHeight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: _buildAppBarActions(
                          recipe: recipe,
                          displayRecipe: displayRecipe,
                          isOwner: isOwner,
                          canTranslate: canTranslate,
                          locale: locale,
                        ),
                      ),
                    ),
                  ],
                ],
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
    final missingIngredientCount = ref
        .watch(pantryLinesProvider)
        .maybeWhen<int>(
          data: (lines) => const RecipePantryMatcher().countMissing(
            displayRecipe,
            lines,
            assumeImplicitStaples: true,
          ),
          orElse: () => displayRecipe.ingredients.length,
        );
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.15),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const AppIcon.svg(
                    SleraIcons.cart_badge_plus,
                    color: AppColors.primary,
                    size: 20,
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
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        missingIngredientCount == 0
                            ? t.shoppingRecipeAlreadyCovered
                            : t.shoppingAddMissingIngredientsPrompt(
                                missingIngredientCount,
                              ),
                        style: AppTypography.caption1.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                SleraButton.tonal(
                  onPressed: () => _addMissingIngredients(displayRecipe),
                  size: SleraButtonSize.small,
                  label: t.add,
                ),
              ],
            ),
          ),
          _RecipeCostSummary(recipe: activeRecipe, scale: finalScale),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(t.ingredients, style: AppTypography.title3Emphasized),
              _Metric(
                svgAsset: SleraIcons.person_2,
                label: (recipe.servings * finalScale).round() != recipe.servings
                    ? '${friendlyServingsLabel(t, (recipe.servings * finalScale).round())} · ${t.servingsScaledFrom(recipe.servings)}'
                    : friendlyServingsLabel(
                        t,
                        (recipe.servings * finalScale).round(),
                      ),
              ),
            ],
          ),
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
          SizedBox(height: FloatingNavBar.totalHeight(context) + 70),
        ],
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
          _CookRatingsSection(recipeId: recipe.id),
          SizedBox(height: FloatingNavBar.totalHeight(context) + 70),
        ],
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
                    onGenerate: (goal, {goalKey}) {
                      Navigator.pop(context);
                      _adaptRecipe(recipe, goal, goalKey: goalKey);
                    },
                  );
                },
              )
            else
              InkWell(
                onTap: () => _showAdaptationMenu(
                  recipe,
                  variations,
                  variationSuggestions,
                ),
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.3,
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: theme.colorScheme.outlineVariant,
                      style: BorderStyle.solid,
                    ),
                  ),
                  child: Row(
                    children: [
                      AppIcon.svg(
                        SleraIcons.sparkles,
                        color: theme.colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.noVariationsYet,
                              style: AppTypography.labelLarge,
                            ),
                            Text(
                              t.noVariationsYetSubtitle,
                              style: AppTypography.footnote.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AppIcon(AppIcons.add, color: theme.colorScheme.primary),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (!isVariationDerived &&
              (matchedProhibitions.isNotEmpty ||
                  matchedAllergens.isNotEmpty)) ...[
            ActionChip(
              label: Text(t.personalizeWithAi),
              onPressed: () =>
                  _adaptRecipe(recipe, t.variationGoalPersonalizedProfile),
              avatar: const AppIcon.svg(
                SleraIcons.sparkles,
                size: 14,
                color: AppColors.aiProcessing,
              ),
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
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.3,
                ),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.notes, style: AppTypography.headline),
                  const SizedBox(height: 4),
                  Text(displayRecipe.notes!, style: AppTypography.subheadline),
                ],
              ),
            ),
          ],
          SizedBox(height: FloatingNavBar.totalHeight(context) + 70),
        ],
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
    return Scaffold(
      bottomNavigationBar: _buildBottomCtaBar(
        context: context,
        activeDisplay: displayRecipe,
        t: t,
        theme: theme,
      ),
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        surfaceTintColor: theme.colorScheme.surface,
        elevation: 0,
        leading: SleraIconButton.ghost(
          appIcon: AppIcons.back,
          onPressed: () => context.pop(),
        ),
        title: Text(
          displayRecipe.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.title3Emphasized,
        ),
        actions: _buildAppBarActions(
          recipe: recipe,
          displayRecipe: displayRecipe,
          isOwner: isOwner,
          canTranslate: canTranslate,
          locale: locale,
        ),
      ),
      body: SafeArea(
        child: AdaptiveContentWidth(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
              vertical: AppSpacing.md,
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
                          if (recipe.sourceAuthor != null) ...[
                            Text(
                              t.byAuthor(recipe.sourceAuthor!),
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ] else if (recipe.authorId != 'external_source') ...[
                            isOwner && currentUser != null
                                ? InkWell(
                                    onTap: () => context.push(
                                      RouteNames.userProfilePath(
                                        currentUser.id,
                                      ),
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.sm,
                                    ),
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
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                                  color:
                                                      theme.colorScheme.primary,
                                                  fontWeight: FontWeight.w600,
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
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.sm,
                                            ),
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
                                                    style: theme
                                                        .textTheme
                                                        .titleSmall
                                                        ?.copyWith(
                                                          color: theme
                                                              .colorScheme
                                                              .primary,
                                                          fontWeight:
                                                              FontWeight.w600,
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
                          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                            stream: FirebaseFirestore.instance
                                .collection('recipe_ratings')
                                .where('recipeId', isEqualTo: recipe.id)
                                .snapshots(),
                            builder: (context, snapshot) {
                              final docs = snapshot.data?.docs ?? [];
                              final count = docs.length;
                              final total = docs.fold<double>(
                                0,
                                (double sum, doc) =>
                                    sum + (doc.data()['rating'] ?? 0.0),
                              );
                              final avg = count > 0 ? total / count : 0.0;

                              return InkWell(
                                onTap: () =>
                                    RatingListSheet.show(context, recipe.id),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AppIcon(
                                      AppIcons.star,
                                      selected: count > 0,
                                      color: count > 0
                                          ? AppColors.star
                                          : theme.colorScheme.outline,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      avg > 0 ? avg.toStringAsFixed(1) : '—',
                                      style: AppTypography.title3Emphasized
                                          .copyWith(
                                            color: count > 0
                                                ? theme.colorScheme.onSurface
                                                : theme.colorScheme.outline,
                                          ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '($count ${count == 1 ? t.review : t.reviews})',
                                      style: AppTypography.caption1.copyWith(
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),
                          RecipeTrustLabels(recipe: recipe),
                          const SizedBox(height: AppSpacing.md),
                          if (displayRecipe.tags.isNotEmpty) ...[
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xs,
                              children: displayRecipe.tags.map((tag) {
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
                            const SizedBox(height: AppSpacing.md),
                          ],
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
                          _SocialInteractionRow(recipe: recipe),
                          const SizedBox(height: AppSpacing.md),
                          _CookRatingsSection(recipeId: recipe.id),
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
                                    onGenerate: (goal, {goalKey}) {
                                      Navigator.pop(context);
                                      _adaptRecipe(
                                        recipe,
                                        goal,
                                        goalKey: goalKey,
                                      );
                                    },
                                  );
                                },
                              )
                            else
                              InkWell(
                                onTap: () => _showAdaptationMenu(
                                  recipe,
                                  variations,
                                  variationSuggestions,
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  decoration: BoxDecoration(
                                    color: theme
                                        .colorScheme
                                        .surfaceContainerHighest
                                        .withValues(alpha: 0.3),
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.md,
                                    ),
                                    border: Border.all(
                                      color: theme.colorScheme.outlineVariant,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      AppIcon.svg(
                                        SleraIcons.sparkles,
                                        color: theme.colorScheme.primary,
                                        size: 20,
                                      ),
                                      const SizedBox(width: AppSpacing.md),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              t.noVariationsYet,
                                              style: AppTypography.labelLarge,
                                            ),
                                            Text(
                                              t.noVariationsYetSubtitle,
                                              style: AppTypography.footnote
                                                  .copyWith(
                                                    color: theme
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      AppIcon(
                                        AppIcons.add,
                                        color: theme.colorScheme.primary,
                                      ),
                                    ],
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
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surfaceContainerHighest
                                    .withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                                border: Border.all(
                                  color: theme.colorScheme.outlineVariant,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(t.notes, style: AppTypography.headline),
                                  const SizedBox(height: 4),
                                  Text(
                                    displayRecipe.notes!,
                                    style: AppTypography.subheadline,
                                  ),
                                ],
                              ),
                            ),
                          ],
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
                                  PopupMenuButton<double>(
                                    initialValue: _servingScale,
                                    onSelected: (v) {
                                      if (v == -1) {
                                        _showCustomServingsDialog(
                                          recipe.servings,
                                        );
                                      } else {
                                        setState(() => _servingScale = v);
                                      }
                                    },
                                    itemBuilder: (context) {
                                      final scales = [
                                        0.25,
                                        0.5,
                                        1.0,
                                        2.0,
                                        3.0,
                                        4.0,
                                      ];
                                      final List<PopupMenuEntry<double>> items =
                                          [];
                                      final seenServings = <int>{};
                                      for (final s in scales) {
                                        final count = (recipe.servings * s)
                                            .round();
                                        if (count < 1) continue;
                                        if (seenServings.contains(count)) {
                                          continue;
                                        }
                                        seenServings.add(count);
                                        items.add(
                                          PopupMenuItem(
                                            value: s,
                                            child: Text(
                                              friendlyServingsLabel(t, count),
                                            ),
                                          ),
                                        );
                                      }
                                      items.add(const PopupMenuDivider());
                                      items.add(
                                        PopupMenuItem(
                                          value: -1,
                                          child: Text(t.customServings),
                                        ),
                                      );
                                      return items;
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: theme
                                            .colorScheme
                                            .surfaceContainerHighest
                                            .withValues(alpha: 0.3),
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.md,
                                        ),
                                        border: Border.all(
                                          color:
                                              theme.colorScheme.outlineVariant,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text('${displayRecipe.servings}'),
                                          const SizedBox(width: 8),
                                          const AppIcon.svg(
                                            SleraIcons.chevron_down,
                                            size: 14,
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
                                    matchedAllergens.isNotEmpty))
                              ActionChip(
                                label: Text(t.personalizeWithAi),
                                onPressed: () => _adaptRecipe(
                                  recipe,
                                  t.variationGoalPersonalizedProfile,
                                ),
                                avatar: const AppIcon.svg(
                                  SleraIcons.sparkles,
                                  size: 14,
                                  color: AppColors.aiProcessing,
                                ),
                              ),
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
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          t.ingredients,
                          style: AppTypography.title3Emphasized,
                        ),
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
    final controller = TextEditingController();
    AdaptiveDialog.show(
      context,
      title: t.customServings,
      contentWidget: _CommercialServingsDialogContent(
        controller: controller,
        originalServings: originalServings,
        currentScale: _servingScale,
      ),
      actions: [
        AdaptiveDialogAction(
          onPressed: () => Navigator.pop(context),
          child: Text(t.cancel),
        ),
        AdaptiveDialogAction(
          isDefault: true,
          onPressed: () {
            final val = double.tryParse(controller.text);
            if (val != null && val > 0) {
              setState(() => _servingScale = val / originalServings);
            }
            Navigator.pop(context);
          },
          child: Text(t.save),
        ),
      ],
    );
  }

  List<Widget> _buildAppBarActions({
    required Recipe recipe,
    required Recipe displayRecipe,
    required bool isOwner,
    bool canTranslate = false,
    String? locale,
  }) {
    final t = AppLocalizations.of(context)!;
    return [
      Padding(
        padding: const EdgeInsets.only(left: AppSpacing.md),
        child: SleraIconButton.tonal(
          appIcon: AppIcons.more,
          tooltip: t.menu,
          color: Theme.of(
            context,
          ).scaffoldBackgroundColor.withValues(alpha: 0.75),
          onPressed: () {
            if (isOwner) {
              _showEditMenu(recipe, displayRecipe);
            } else {
              _showSocialMenu(
                recipe,
                displayRecipe: displayRecipe,
                canTranslate: canTranslate,
                locale: locale,
              );
            }
          },
        ),
      ),
      const SizedBox(width: AppSpacing.md),
    ];
  }

  void _showEditMenu(Recipe recipe, [Recipe? displayRecipe]) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final user = ref.read(authStateProvider).value;
    final isAuthor = user?.id == recipe.authorId;
    final activeDisplay = displayRecipe ?? recipe;

    if (!isAuthor) return;

    AppBottomSheet.show(
      context: context,
      title: t.menu,
      child: Builder(
        builder: (menuContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SleraListTile(
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon.svg(
                SleraIcons.folder_badge_plus,
                color: AppColors.secondary,
                size: AppIconSize.nav,
              ),
              title: t.saveToCollectionEllipsis,
              onTap: () {
                Navigator.pop(menuContext);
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
            SleraListTile(
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon.svg(
                SleraIcons.calendar_schedule,
                color: AppColors.primary,
                size: AppIconSize.nav,
              ),
              title: t.scheduleMealPrepEllipsis,
              onTap: () {
                Navigator.pop(menuContext);
                MealPrepSchedulerSheet.show(
                  context,
                  initialRecipes: [activeDisplay],
                );
              },
            ),
            SleraListTile(
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon(AppIcons.share, size: AppIconSize.nav),
              title: t.share,
              onTap: () {
                Navigator.pop(menuContext);
                ShareCardService.shareRecipe(
                  context,
                  recipeId: recipe.id,
                  recipeTitle: recipe.title,
                );
              },
            ),
            SleraListTile(
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon(AppIcons.edit, size: AppIconSize.nav),
              title: t.editRecipe,
              onTap: () {
                Navigator.pop(menuContext);
                context.push(RouteNames.recipeEditor, extra: recipe);
              },
            ),
            SleraListTile(
              contentPadding: EdgeInsets.zero,
              leading: AppIcon(
                AppIcons.delete,
                color: theme.colorScheme.error,
                size: AppIconSize.nav,
              ),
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
                if (confirmed == true) {
                  if (!mounted || !menuContext.mounted) return;
                  final goRouter = GoRouter.of(context);
                  Navigator.pop(menuContext);
                  await ref
                      .read(recipeControllerProvider.notifier)
                      .delete(recipe.id);
                  if (goRouter.canPop()) {
                    goRouter.pop();
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showSocialMenu(
    Recipe recipe, {
    Recipe? displayRecipe,
    bool canTranslate = false,
    String? locale,
  }) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final social = ref.read(socialActionsProvider.notifier);
    final blockedUsers = ref.watch(blockedUsersProvider).value ?? const {};
    final isBlocked = blockedUsers.contains(recipe.authorId);
    final claimService = ref.read(creatorClaimServiceProvider);
    final user = ref.read(authStateProvider).value;
    final canClaim = claimService.canUserClaimRecipe(recipe, user);
    final activeDisplay = displayRecipe ?? recipe;

    AppBottomSheet.show(
      context: context,
      title: t.menu,
      child: Builder(
        builder: (menuContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (canTranslate && locale != null)
              SleraListTile(
                contentPadding: EdgeInsets.zero,
                leading: AppIcon.svg(
                  SleraIcons.globe,
                  color: _showTranslated ? AppColors.primary : null,
                  size: AppIconSize.nav,
                ),
                title: _showTranslated
                    ? t.showOriginalRecipe
                    : t.translateRecipe,
                onTap: () {
                  Navigator.pop(menuContext);
                  _toggleTranslation(recipe, locale);
                },
              ),
            SleraListTile(
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon.svg(
                SleraIcons.folder_badge_plus,
                color: AppColors.secondary,
                size: AppIconSize.nav,
              ),
              title: t.saveToCollectionEllipsis,
              onTap: () {
                Navigator.pop(menuContext);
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
            SleraListTile(
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon.svg(
                SleraIcons.calendar_schedule,
                color: AppColors.primary,
                size: AppIconSize.nav,
              ),
              title: t.scheduleMealPrepEllipsis,
              onTap: () {
                Navigator.pop(menuContext);
                MealPrepSchedulerSheet.show(
                  context,
                  initialRecipes: [activeDisplay],
                );
              },
            ),
            SleraListTile(
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon(AppIcons.share, size: AppIconSize.nav),
              title: t.share,
              onTap: () {
                Navigator.pop(menuContext);
                ShareCardService.shareRecipe(
                  context,
                  recipeId: recipe.id,
                  recipeTitle: recipe.title,
                );
              },
            ),
            if (canClaim)
              SleraListTile(
                contentPadding: EdgeInsets.zero,
                leading: const AppIcon(
                  AppIcons.verifiedSeal,
                  color: AppColors.star,
                  size: AppIconSize.nav,
                ),
                title: t.claimAsCreator,
                onTap: () {
                  Navigator.pop(menuContext);
                  CreatorClaimSheet.show(context, recipe);
                },
              ),
            SleraListTile(
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon.svg(
                SleraIcons.flag,
                size: AppIconSize.nav,
              ),
              title: t.reportRecipe,
              onTap: () {
                Navigator.pop(menuContext);
                ReportSheet.show(
                  context: context,
                  contentId: recipe.id,
                  contentType: 'recipe',
                );
              },
            ),
            SleraListTile(
              contentPadding: EdgeInsets.zero,
              leading: AppIcon.svg(
                isBlocked
                    ? SleraIcons.person_crop_circle_badge_checkmark
                    : SleraIcons.person_badge_minus,
                color: isBlocked ? null : theme.colorScheme.error,
                size: AppIconSize.nav,
              ),
              title: isBlocked ? t.unblockUser : t.blockUser,
              destructive: !isBlocked,
              onTap: () async {
                Navigator.pop(menuContext);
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
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }

  Future<void> _addMissingIngredients(Recipe recipe) async {
    if (!mounted) return;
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
      onGenerate: (goal, {goalKey}) {
        Navigator.pop(context);
        _adaptRecipe(recipe, goal, goalKey: goalKey);
      },
    );
  }

  Future<void> _adaptRecipe(
    Recipe recipe,
    String goal, {
    String? goalKey,
  }) async {
    final t = AppLocalizations.of(context)!;
    final normalizedKey = goalKey ?? normalizedVariationGoalKey(goal);

    if (recipe.variations.containsKey(normalizedKey)) {
      setState(() => _showAdapted = true);
      return;
    }

    if (!FeatureGate.checkOrPrompt(
      context,
      ref,
      AppFeature.aiRecipeAdaptation,
    )) {
      return;
    }

    final confirmed = await confirmAiCreditSpend(
      context,
      t: t,
      action: t.generateNewWithAi,
      cost: AiCreditPolicy.costFor(AiCreditAction.recipeAdaptation),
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
    await adaptationController.adapt(recipe, goal, goalKey: goalKey);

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
            ...alternatives.map(
              (alt) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    AppIcon.svg(
                      SleraIcons.arrow_right,
                      size: 14,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(alt, style: AppTypography.subheadline),
                  ],
                ),
              ),
            ),
          ] else ...[
            Text(
              t.noIngredientAlternativesFound,
              style: AppTypography.footnote.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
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
    return SleraBottomActionBar(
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
    return ref
        .watch(pantryLinesProvider)
        .when(
          data: (pantry) {
            final Map<String, ({String status, String label})> statusMap = {};
            for (final line in pantry) {
              final name = line.displayName.toLowerCase();
              final conf = line.effectiveConfidence;
              String status = 'empty';
              String label = t.pantryStatusOut;
              if (conf >= 0.5) {
                status = 'in_stock';
                label = t.inStock;
              } else if (conf > 0) {
                status = 'unsure';
                label = t.pantryStatusUnsure;
              }
              statusMap[name] = (status: status, label: label);
            }

            return Column(
              children: displayRecipe.ingredients.map((ing) {
                final name = ing.name.toLowerCase();
                String? itemStatus;
                String? statusLabel;

                for (final entry in statusMap.entries) {
                  if (entry.key.contains(name) || name.contains(entry.key)) {
                    if (itemStatus == null ||
                        (entry.value.status == 'in_stock') ||
                        (entry.value.status == 'unsure' &&
                            itemStatus == 'empty')) {
                      itemStatus = entry.value.status;
                      statusLabel = entry.value.label;
                    }
                  }
                }

                bool isSwitched = false;
                String? originalName;
                final originalIng = recipe.ingredients
                    .cast<Ingredient>()
                    .firstWhere(
                      (x) => x.id == ing.id,
                      orElse: () {
                        final idx = displayRecipe.ingredients.indexOf(ing);
                        if (idx >= 0 && idx < recipe.ingredients.length) {
                          return recipe.ingredients[idx];
                        }
                        return ing;
                      },
                    );

                if (originalIng.name.toLowerCase() != ing.name.toLowerCase()) {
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
                final scaledCost = rawCost != null
                    ? rawCost * finalScale
                    : null;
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
                  onTap: () =>
                      _showIngredientAlternatives(ing, ingViolations, recipe),
                );
              }).toList(),
            );
          },
          loading: () => const AppleSmallLoadingIndicator(),
          error: (e, s) => const SizedBox.shrink(),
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
    final theme = Theme.of(context);
    final child = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon.svg(svgAsset, size: 14, color: theme.colorScheme.primary),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: AppTypography.footnote.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 2),
            AppIcon.svg(
              SleraIcons.chevron_down,
              size: 10,
              color: theme.colorScheme.outline,
            ),
          ],
        ],
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.full),
        child: child,
      );
    }
    return child;
  }
}

class _StepItem extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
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
            backgroundColor: theme.colorScheme.primary,
            child: Text(
              '${index + 1}',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onPrimary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(step.instruction, style: AppTypography.subheadline),
                if (step.imageUrls.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    height: 200,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      itemCount: step.imageUrls.length,
                      itemBuilder: (context, i) {
                        return Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: SizedBox(
                            width: 280,
                            height: 200,
                            child: RecipeImage(
                              url: step.imageUrls[i],
                              width: 280,
                              height: 200,
                              borderRadius: BorderRadius.circular(
                                AppRadius.lg,
                              ),
                              enableFullscreen: true,
                              galleryUrls: step.imageUrls,
                            ),
                          ),
                        );
                      },
                    ),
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
                    backgroundColor: isCurrentSharedClip
                        ? theme.colorScheme.primary.withValues(alpha: 0.16)
                        : null,
                    foregroundColor: isCurrentSharedClip
                        ? theme.colorScheme.primary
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
                    children: step.timers.map((seconds) {
                      return Chip(
                        avatar: const AppIcon(AppIcons.timer, size: 14),
                        label: Text(
                          friendlyDurationLabel(t, Duration(seconds: seconds)),
                        ),
                        visualDensity: VisualDensity.compact,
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
    return ActionChip(
      label: Text(label, style: AppTypography.caption2Emphasized),
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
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
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final personalization =
        ref.watch(personalizationProvider).value ?? UserPersonalization.empty();
    final isMetric = personalization.isMetric;
    final t = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;

    final color = status == 'in_stock'
        ? AppColors.success
        : (status == 'unsure' ? AppColors.warning : theme.colorScheme.outline);

    final Widget statusIcon;
    if (status == 'in_stock') {
      statusIcon = const AppIcon(
        AppIcons.check,
        selected: true,
        color: AppColors.success,
        size: 20,
      );
    } else if (status == 'unsure') {
      statusIcon = const AppIcon.svg(
        SleraIcons.question_circle,
        color: AppColors.warning,
        size: 20,
      );
    } else {
      statusIcon = AppIcon.svg(
        SleraIcons.circle,
        color: theme.colorScheme.outline,
        size: 20,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: InkWell(
        onTap: (isSwitched || violations.isNotEmpty) ? onTap : null,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              statusIcon,
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            ingredient.localizedDisplayName(
                              isMetric,
                              region: personalization.region,
                              languageCode: languageCode,
                              style: personalization.quantityDisplayStyle,
                            ),
                            style: AppTypography.subheadline.copyWith(
                              fontWeight: status == 'in_stock'
                                  ? FontWeight.w600
                                  : null,
                            ),
                          ),
                        ),
                        if (isSwitched) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(AppRadius.xs),
                              border: Border.all(
                                color: AppColors.success.withValues(alpha: 0.3),
                                width: 0.5,
                              ),
                            ),
                            child: Text(
                              t.switchedBadge,
                              style: AppTypography.caption2Emphasized.copyWith(
                                color: AppColors.success,
                                fontSize: 9,
                              ),
                            ),
                          ),
                        ] else if (violations.isNotEmpty) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.warning.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(AppRadius.xs),
                              border: Border.all(
                                color: AppColors.warning.withValues(alpha: 0.3),
                                width: 0.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const AppIcon(
                                  AppIcons.info,
                                  size: 8,
                                  color: AppColors.warning,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  t.swappableBadge,
                                  style: AppTypography.caption2Emphasized
                                      .copyWith(
                                        color: AppColors.secondaryDark,
                                        fontSize: 9,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (isSwitched && originalName != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        t.originallyWithIngredient(originalName!),
                        style: AppTypography.labelSmall.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          decoration: TextDecoration.lineThrough,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                    if (ingredient.note != null)
                      Text(
                        ingredient.note!,
                        style: AppTypography.labelSmall.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (priceLabel != null && priceLabel!.isNotEmpty) ...[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      priceLabel!,
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (priceSourceLabel != null &&
                        priceSourceLabel!.isNotEmpty)
                      Text(
                        priceSourceLabel!,
                        style: AppTypography.caption2.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              if (statusLabel != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: Text(
                    statusLabel!,
                    style: AppTypography.caption2Emphasized.copyWith(
                      color: color,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: AppSpacing.xs),
              SleraIconButton.ghost(
                appIcon: AppIcons.tag,
                tooltip: t.contributePriceTooltip,
                iconColor: theme.colorScheme.onSurfaceVariant.withValues(
                  alpha: 0.6,
                ),
                size: SleraIconButtonSize.small,
                onPressed: () {
                  PriceContributionSheet.show(
                    context,
                    ingredient.name,
                    ingredient.unit.isNotEmpty ? ingredient.unit : 'pcs',
                  );
                },
              ),
              if (status != 'in_stock') ...[
                const SizedBox(width: AppSpacing.sm),
                SleraIconButton.ghost(
                  appIcon: AppIcons.addToCart,
                  iconColor: theme.colorScheme.primary,
                  size: SleraIconButtonSize.small,
                  onPressed: () async {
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
        Text(label, style: AppTypography.subheadline),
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
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 11,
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
  bool? _isLikedOptimistic;
  int? _likesCountOptimistic;
  bool? _isRepostedOptimistic;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final social = ref.read(socialActionsProvider.notifier);

    final isLiked = _isLikedOptimistic ?? widget.recipe.isLikedByMe;
    final likesCount = _likesCountOptimistic ?? widget.recipe.likesCount;
    final isRepostedAsync = ref.watch(isItemRepostedProvider(widget.recipe.id));
    final isReposted =
        _isRepostedOptimistic ?? (isRepostedAsync.value ?? false);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _SocialButton(
          svgAsset: isLiked ? SleraIcons.heartFill : SleraIcons.heart,
          label: '$likesCount',
          color: isLiked ? AppColors.error : null,
          onTap: () {
            setState(() {
              _isLikedOptimistic = !isLiked;
              _likesCountOptimistic = likesCount + (isLiked ? -1 : 1);
            });
            social.toggleLike(widget.recipe.id, widget.recipe.isLikedByMe);
          },
        ),
        _SocialButton(
          svgAsset: SleraIcons.chat_bubble,
          label: '${widget.recipe.commentsCount}',
          onTap: () => _showComments(context, widget.recipe),
        ),
        _SocialButton(
          svgAsset: isReposted ? SleraIcons.repostFill : SleraIcons.repost,
          label: '',
          color: isReposted ? AppColors.success : null,
          onTap: () async {
            final previous = isReposted;
            setState(() => _isRepostedOptimistic = !previous);
            final added = await ref
                .read(repostControllerProvider)
                .toggleRepost(
                  targetId: widget.recipe.id,
                  targetType: 'recipe',
                  targetTitle: widget.recipe.title,
                  targetImageUrl:
                      widget.recipe.mainImageUrl ??
                      (widget.recipe.imageUrls.isNotEmpty
                          ? widget.recipe.imageUrls.first
                          : null),
                  originalAuthorId: widget.recipe.authorId,
                  originalAuthorName:
                      widget.recipe.authorName ?? widget.recipe.sourceAuthor,
                );
            if (mounted && context.mounted) {
              setState(() => _isRepostedOptimistic = added);
              if (added) {
                SleraToast.success(context, t.repostRecipeSuccess);
              } else {
                SleraToast.info(context, t.repostRemoved);
              }
            }
          },
        ),
        _SocialButton(
          svgAsset: widget.recipe.isSavedByMe
              ? SleraIcons.bookmarkFill
              : SleraIcons.bookmark,
          label: '',
          color: widget.recipe.isSavedByMe ? theme.colorScheme.primary : null,
          onTap: () async {
            final wasSaved = widget.recipe.isSavedByMe;
            await social.toggleSave(widget.recipe.id, wasSaved);
            if (context.mounted) {
              if (wasSaved) {
                SleraToast.info(context, t.removedFromSaved);
              } else {
                SleraToast.success(
                  context,
                  t.savedToCollection,
                  actionLabel: t.tapToView,
                  openRoute: RouteNames.saved,
                );
              }
            }
          },
        ),
        _SocialButton(
          svgAsset: widget.recipe.isPlanned
              ? SleraIcons.calendar_scheduleFill
              : SleraIcons.calendar_schedule,
          label: '',
          color: widget.recipe.isPlanned ? AppColors.secondary : null,
          onTap: () => _showPlanOptions(context, ref, t),
        ),
        _SocialButton(
          svgAsset: SleraIcons.share,
          label: '',
          onTap: () => _shareRecipe(context, ref),
        ),
      ],
    );
  }

  void _shareRecipe(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    AppBottomSheet.show(
      context: context,
      title: t.share,
      scrollable: false,
      child: Builder(
        builder: (menuContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SleraListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.primary.withValues(
                  alpha: 0.1,
                ),
                child: AppIcon.svg(
                  SleraIcons.chat_bubble_2,
                  color: theme.colorScheme.primary,
                  size: AppIconSize.control,
                ),
              ),
              title: t.chatShareToSlera,
              onTap: () {
                Navigator.pop(menuContext);
                _showChatSelectionSheet(context, ref);
              },
            ),
            SleraListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.secondary.withValues(
                  alpha: 0.1,
                ),
                child: AppIcon.svg(
                  SleraIcons.share,
                  color: theme.colorScheme.secondary,
                  size: AppIconSize.control,
                ),
              ),
              title: t.chatShareToOther,
              onTap: () {
                Navigator.pop(menuContext);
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
        ),
      ),
    );
  }

  void _showChatSelectionSheet(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final roomsAsync = ref.watch(chatRoomsProvider);
    final currentUser = ref.read(authStateProvider).value;

    AppBottomSheet.show(
      context: context,
      title: t.chatSendTo,
      useNavbarPadding: true,
      child: roomsAsync.when(
        data: (rooms) => Column(
          children: [
            SleraListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.primary.withValues(
                  alpha: 0.1,
                ),
                child: AppIcon(
                  AppIcons.add,
                  color: theme.colorScheme.primary,
                  size: AppIconSize.control,
                ),
              ),
              title: t.newMessage,
              onTap: () {
                Navigator.pop(context);
                _showNewChatSearch(context);
              },
            ),
            const Divider(),
            ...rooms.map((room) {
              final otherParticipantId = room.participantIds.firstWhere(
                (id) => id != currentUser?.id,
                orElse: () => '',
              );
              final otherParticipantName =
                  room.participantNames[otherParticipantId] ?? 'Unknown';

              return SleraListTile(
                contentPadding: EdgeInsets.zero,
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
    AppBottomSheet.show(
      context: context,
      title: AppLocalizations.of(context)!.comments,
      scrollable: false,
      useNavbarPadding:
          false, // Recipe Detail usually doesn't have floating navbar
      child: _CommentSheetBody(recipe: recipe),
    );
  }

  void _showPlanOptions(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations t,
  ) {
    final social = ref.read(socialActionsProvider.notifier);
    final router = GoRouter.of(context);

    AppBottomSheet.show(
      context: context,
      title: t.planToCook,
      child: Builder(
        builder: (menuContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SleraListTile(
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon(AppIcons.cook, color: AppColors.error),
              title: t.activeCooking,
              onTap: () async {
                ref.read(cookingProvider.notifier).startCooking(widget.recipe);
                await social.togglePlan(
                  widget.recipe.id,
                  false,
                  type: 'cooking',
                );
                if (context.mounted) {
                  Navigator.pop(menuContext);
                  router.push(RouteNames.cooking, extra: widget.recipe);
                }
              },
            ),
            SleraListTile(
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon.svg(
                SleraIcons.lightning_boltFill,
                color: AppColors.secondary,
                size: AppIconSize.nav,
              ),
              title: t.cookAsap,
              onTap: () async {
                await social.togglePlan(widget.recipe.id, false, type: 'asap');
                if (context.mounted) {
                  Navigator.pop(menuContext);
                  SleraToast.success(
                    context,
                    t.markedAsCookAsap,
                    actionLabel: t.tapToView,
                    openRoute: RouteNames.activity,
                  );
                }
              },
            ),
            SleraListTile(
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon(AppIcons.calendar, size: AppIconSize.nav),
              title: t.quickPlan,
              onTap: () async {
                await social.togglePlan(
                  widget.recipe.id,
                  false,
                  type: 'planned',
                );
                if (context.mounted) {
                  Navigator.pop(menuContext);
                  SleraToast.success(
                    context,
                    t.addedToMealPlan,
                    actionLabel: t.tapToView,
                    openRoute: RouteNames.activity,
                  );
                }
              },
            ),
            SleraListTile(
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon.svg(
                SleraIcons.calendar_schedule,
                size: AppIconSize.nav,
              ),
              title: t.scheduleMeal,
              onTap: () async {
                Navigator.pop(menuContext);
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
              SleraListTile(
                contentPadding: EdgeInsets.zero,
                leading: const AppIcon(
                  AppIcons.delete,
                  color: AppColors.aiProcessing,
                ),
                title: t.remove,
                destructive: true,
                onTap: () async {
                  await social.togglePlan(widget.recipe.id, true);
                  if (context.mounted) {
                    Navigator.pop(menuContext);
                    SleraToast.info(context, t.removedFromPlan);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _CommentSheetBody extends StatefulWidget {
  const _CommentSheetBody({required this.recipe});
  final Recipe recipe;

  @override
  State<_CommentSheetBody> createState() => _CommentSheetBodyState();
}

class _CommentSheetBodyState extends State<_CommentSheetBody> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  String? replyingToId;
  String? replyingToName;
  String? replyingToUserId;

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Consumer(
      builder: (context, ref, _) {
        final commentsAsync = ref.watch(
          recipeCommentsProvider(widget.recipe.id),
        );

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: commentsAsync.when(
                data: (comments) => comments.isEmpty
                    ? Center(
                        child: AppEmptyState(
                          svgAsset: SleraIcons.chat_bubble,
                          title: t.noCommentsYet,
                          message: t.startConversationAboutRecipe,
                          compact: true,
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: comments.length,
                        itemBuilder: (context, index) {
                          final c = comments[index];
                          return _CommentItem(
                            comment: c,
                            recipeId: widget.recipe.id,
                            onReply: (id, name, userId) {
                              setState(() {
                                replyingToId = id;
                                replyingToName = name;
                                replyingToUserId = userId;
                              });
                              _focusNode.requestFocus();
                            },
                          );
                        },
                      ),
                loading: () => const Center(child: AppleLoadingIndicator()),
                error: (e, _) => Center(
                  child: Text(e.toString(), style: AppTypography.subheadline),
                ),
              ),
            ),
            if (replyingToName != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.5,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        t.replyingTo(replyingToName!),
                        style: AppTypography.footnote,
                      ),
                    ),
                    SleraIconButton.ghost(
                      appIcon: AppIcons.close,
                      size: SleraIconButtonSize.small,
                      onPressed: () => setState(() {
                        replyingToId = null;
                        replyingToName = null;
                        replyingToUserId = null;
                      }),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      hintText: t.addAComment,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  SleraIconButton.ghost(
                    appIcon: AppIcons.send,
                    onPressed: () async {
                      if (_controller.text.isNotEmpty) {
                        var text = _controller.text;
                        if (replyingToUserId != null) {
                          text = '@$replyingToName $text';
                        }
                        final pId = replyingToId;
                        _controller.clear();
                        setState(() {
                          replyingToId = null;
                          replyingToName = null;
                          replyingToUserId = null;
                        });
                        await ref
                            .read(socialActionsProvider.notifier)
                            .postComment(widget.recipe.id, text, parentId: pId);
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CommentItem extends ConsumerStatefulWidget {
  const _CommentItem({
    required this.comment,
    required this.recipeId,
    required this.onReply,
    this.indentation = 0,
  });

  final RecipeComment comment;
  final String recipeId;
  final void Function(String id, String name, String userId) onReply;
  final int indentation;

  @override
  ConsumerState<_CommentItem> createState() => _CommentItemState();
}

class _CommentItemState extends ConsumerState<_CommentItem> {
  bool _showReplies = false;
  bool? _isLikedOptimistic;
  int? _likesCountOptimistic;
  bool _isEditing = false;
  late final TextEditingController _editController;

  @override
  void initState() {
    super.initState();
    _editController = TextEditingController(text: widget.comment.text);
  }

  @override
  void dispose() {
    _editController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final social = ref.read(socialActionsProvider.notifier);
    final profileAsync = ref.watch(userProfileProvider(widget.comment.userId));

    final isLiked = _isLikedOptimistic ?? widget.comment.isLikedByMe;
    final likesCount = _likesCountOptimistic ?? widget.comment.likesCount;

    final repliesAsync = _showReplies
        ? ref.watch(
            commentRepliesProvider((
              recipeId: widget.recipeId,
              commentId: widget.comment.id,
            )),
          )
        : const AsyncValue<List<RecipeComment>>.data([]);

    final isReply = widget.comment.parentId != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.md + (widget.indentation * 12),
            right: AppSpacing.md,
            top: AppSpacing.xs,
            bottom: AppSpacing.xs,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.indentation > 0)
                Container(
                  width: 1.5,
                  height: 38, // Increased height to connect
                  margin: const EdgeInsets.only(right: 12, top: 0),
                  color: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.7,
                  ),
                ),
              InkWell(
                onTap: () {
                  Navigator.pop(context);
                  context.push(
                    RouteNames.userProfilePath(widget.comment.userId),
                  );
                },
                child: UserAvatar(
                  url:
                      profileAsync.value?.avatarUrl ?? widget.comment.avatarUrl,
                  radius: isReply ? 12 : 16,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              Navigator.pop(context);
                              context.push(
                                RouteNames.userProfilePath(
                                  widget.comment.userId,
                                ),
                              );
                            },
                            child: Text(
                              profileAsync.value != null
                                  ? '@${profileAsync.value!.username}'
                                  : (widget.comment.username.isNotEmpty
                                        ? '@${widget.comment.username}'
                                        : widget.comment.displayName),
                              style: AppTypography.labelLarge.copyWith(
                                color: theme.colorScheme.primary,
                                fontSize: isReply ? 12 : 13,
                                height: 1.1,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatCommentTime(widget.comment.createdAt),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(width: 4),
                        _CommentMenuButton(
                          comment: widget.comment,
                          recipeId: widget.recipeId,
                          onEdit: () => setState(() => _isEditing = true),
                        ),
                      ],
                    ),
                    const SizedBox(height: 1),
                    if (_isEditing)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _editController,
                            style: AppTypography.subheadline,
                            maxLines: null,
                            autofocus: true,
                            decoration: const InputDecoration(
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(vertical: 8),
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              SleraButton.ghost(
                                size: SleraButtonSize.small,
                                onPressed: () => setState(() {
                                  _isEditing = false;
                                  _editController.text = widget.comment.text;
                                }),
                                label: t.cancel,
                              ),
                              SleraButton.ghost(
                                size: SleraButtonSize.small,
                                onPressed: () async {
                                  final newText = _editController.text.trim();
                                  if (newText.isNotEmpty &&
                                      newText != widget.comment.text) {
                                    await social.editComment(
                                      widget.recipeId,
                                      widget.comment.id,
                                      newText,
                                      parentId: widget.comment.parentId,
                                    );
                                  }
                                  setState(() => _isEditing = false);
                                },
                                label: t.save,
                              ),
                            ],
                          ),
                        ],
                      )
                    else
                      Text(
                        widget.comment.text,
                        style: AppTypography.subheadline.copyWith(
                          fontSize: isReply ? 13 : 14,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _CommentActionButton(
                          svgAsset: isLiked
                              ? SleraIcons.heartFill
                              : SleraIcons.heart,
                          label: likesCount > 0 ? '$likesCount' : t.likes,
                          color: isLiked ? AppColors.error : null,
                          onTap: () {
                            setState(() {
                              _isLikedOptimistic = !isLiked;
                              _likesCountOptimistic =
                                  likesCount + (isLiked ? -1 : 1);
                            });
                            social.toggleCommentLike(
                              widget.recipeId,
                              widget.comment.id,
                              widget.comment.isLikedByMe,
                              parentId: widget.comment.parentId,
                            );
                          },
                        ),
                        const SizedBox(width: AppSpacing.lg),
                        _CommentActionButton(
                          svgAsset: SleraIcons.reply,
                          label: 'Reply',
                          onTap: () => widget.onReply(
                            widget.comment.parentId ?? widget.comment.id,
                            widget.comment.displayName,
                            widget.comment.userId,
                          ),
                        ),
                      ],
                    ),
                    if (widget.comment.replyCount > 0 && !isReply)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: InkWell(
                          onTap: () =>
                              setState(() => _showReplies = !_showReplies),
                          child: Row(
                            children: [
                              Container(
                                width: 24,
                                height: 1,
                                color: theme.colorScheme.outlineVariant,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _showReplies
                                    ? 'Hide replies'
                                    : 'View ${widget.comment.replyCount} ${widget.comment.replyCount == 1 ? 'reply' : 'replies'}',
                                style: AppTypography.labelSmall.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_showReplies && !isReply)
          repliesAsync.when(
            data: (replies) => Column(
              children: replies
                  .map(
                    (r) => _CommentItem(
                      comment: r,
                      recipeId: widget.recipeId,
                      onReply: widget.onReply,
                      indentation: widget.indentation + 1,
                    ),
                  )
                  .toList(),
            ),
            loading: () => const Padding(
              padding: EdgeInsets.only(left: 56, bottom: 8),
              child: AppleSmallLoadingIndicator(),
            ),
            error: (_, _) => const SizedBox.shrink(),
          ),
      ],
    );
  }

  String _formatCommentTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inSeconds < 30) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${time.day}/${time.month}/${time.year.toString().substring(2)}';
  }
}

class _CommentMenuButton extends ConsumerWidget {
  const _CommentMenuButton({
    required this.comment,
    required this.recipeId,
    required this.onEdit,
  });
  final RecipeComment comment;
  final String recipeId;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final currentUser = ref.watch(authStateProvider).value;
    final isOwner = currentUser?.id == comment.userId;
    final social = ref.read(socialActionsProvider.notifier);

    return PopupMenuButton<String>(
      icon: AppIcon(
        AppIcons.more,
        size: 14,
        color: theme.colorScheme.onSurfaceVariant,
      ),
      onSelected: (value) async {
        final t = AppLocalizations.of(context)!;
        if (value == 'edit') {
          onEdit();
        } else if (value == 'delete') {
          final confirmed = await AdaptiveDialog.showConfirmation(
            context: context,
            title: t.deleteComment,
            message: t.deleteCommentConfirmation,
            confirmText: t.delete,
            isDestructive: true,
          );
          if (confirmed == true) {
            await social.deleteComment(
              recipeId,
              comment.id,
              parentId: comment.parentId,
            );
          }
        } else if (value == 'report') {
          ReportSheet.show(
            context: context,
            contentId: comment.id,
            contentType: 'comment',
          );
        } else if (value == 'block') {
          await social.blockUser(comment.userId);
          if (context.mounted) {
            SleraToast.info(
              context,
              t.userBlocked,
              actionLabel: t.blockedUsers,
              openRoute: RouteNames.blockedUsers,
            );
          }
        }
      },
      itemBuilder: (context) {
        final t = AppLocalizations.of(context)!;
        return [
          if (isOwner) ...[
            PopupMenuItem(value: 'edit', child: Text(t.edit)),
            PopupMenuItem(
              value: 'delete',
              child: Text(
                t.delete,
                style: AppTypography.body.copyWith(color: AppColors.error),
              ),
            ),
          ] else ...[
            PopupMenuItem(value: 'report', child: Text(t.reportContent)),
            PopupMenuItem(value: 'block', child: Text(t.blockUser)),
          ],
        ];
      },
    );
  }
}

class _CommentActionButton extends StatelessWidget {
  const _CommentActionButton({
    required this.svgAsset,
    required this.label,
    this.color,
    required this.onTap,
  });

  final String svgAsset;
  final String label;
  final Color? color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon.svg(
            svgAsset,
            size: 14,
            color: color ?? theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color ?? theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({
    required this.svgAsset,
    required this.label,
    this.color,
    required this.onTap,
  });

  final String svgAsset;
  final String label;
  final Color? color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon.svg(
              svgAsset,
              size: 20,
              color: color ?? theme.colorScheme.onSurfaceVariant,
            ),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 4),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: color ?? theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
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
    final theme = Theme.of(context);

    return InkWell(
      onTap: () => setState(() => _isExpanded = !_isExpanded),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  widget.description,
                  style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
                  maxLines: _isExpanded ? null : 3,
                  overflow: _isExpanded ? null : TextOverflow.ellipsis,
                ),
              ),
              AppIcon.svg(
                _isExpanded ? SleraIcons.chevron_up : SleraIcons.chevron_down,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CookRatingsSection extends ConsumerWidget {
  const _CookRatingsSection({required this.recipeId});
  final String recipeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('recipe_ratings')
          .where('recipeId', isEqualTo: recipeId)
          .orderBy('createdAt', descending: true)
          .limit(3)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final docs = snapshot.data!.docs;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  t.cookRatings,
                  style: AppTypography.headline.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                SleraButton.ghost(
                  size: SleraButtonSize.small,
                  onPressed: () => RatingListSheet.show(context, recipeId),
                  label: t.viewAll,
                ),
              ],
            ),
            SizedBox(
              height: 120,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final rating = RecipeRating.fromMap(
                    docs[index].id,
                    docs[index].data(),
                  );
                  return _CookRatingCard(rating: rating);
                },
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Divider(),
            const SizedBox(height: AppSpacing.lg),
          ],
        );
      },
    );
  }
}

class _CookRatingCard extends ConsumerWidget {
  const _CookRatingCard({required this.rating});
  final RecipeRating rating;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final profileAsync = ref.watch(userProfileProvider(rating.userId));

    return Container(
      width: 200,
      margin: const EdgeInsets.only(right: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UserAvatar(
                url: profileAsync.value?.avatarUrl ?? rating.avatarUrl,
                radius: 10,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  profileAsync.value?.username != null
                      ? profileAsync.value!.username
                      : rating.username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.footnoteEmphasized,
                ),
              ),
              Row(
                children: List.generate(5, (i) {
                  return AppIcon(
                    AppIcons.star,
                    selected: i < rating.rating,
                    size: 10,
                    color: i < rating.rating
                        ? AppColors.star
                        : theme.colorScheme.outline,
                  );
                }),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (rating.comment.isNotEmpty)
                    Text(rating.comment, style: AppTypography.footnote),
                  if (rating.notes != null && rating.notes!.isNotEmpty) ...[
                    if (rating.comment.isNotEmpty) const SizedBox(height: 4),
                    Text(
                      '${t.notes}: ${rating.notes!}',
                      style: AppTypography.footnote.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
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
    final isError = color == theme.colorScheme.error;
    final bgColor = isError
        ? theme.colorScheme.errorContainer
        : theme.colorScheme.tertiaryContainer;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: bgColor.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          AppIcon(iconPair, color: color, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecipeCostSummary extends ConsumerWidget {
  const _RecipeCostSummary({required this.recipe, required this.scale});
  final Recipe recipe;
  final double scale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final personalization =
        ref.watch(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    final costRequest = RecipeCostRequest.forRecipe(
      recipe,
      region: personalization.region,
      currency: personalization.currency,
    );
    final costState = ref.watch(recipeCostProvider(costRequest));

    if (costState.isLoading) {
      return const Center(child: AppleSmallLoadingIndicator());
    }

    if (costState.error != null) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: theme.colorScheme.error.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          children: [
            AppIcon(
              AppIcons.warning,
              selected: true,
              color: theme.colorScheme.error,
              size: 20,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                t.recipeCostLoadError,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onErrorContainer,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (costState.priceCount == 0 && costState.missingPriceCount == 0) {
      return const SizedBox.shrink();
    }

    final hasPrices = costState.priceCount > 0;
    final totalCost = costState.totalCost * scale;
    final scaledServings = (recipe.servings * scale).round().clamp(1, 1000);
    final pricePerServing = totalCost / scaledServings;
    final sourceLabel = _recipeCostSummaryLabel(t, costState);
    final trustSummary = PriceTrustSummary.fromRecipeResolutions(
      resolutions: costState.ingredientResolutions.values,
      missingCount: costState.missingPriceCount,
    );
    final pricedCount = trustSummary.pricedCount > 0
        ? trustSummary.pricedCount
        : costState.priceCount;
    final trustLine = t.recipeCostTrustLine(
      trustSummary.confidencePercent,
      trustSummary.missingCount,
      pricedCount,
      _recipeCostTrustScope(personalization, costState.currency),
    );
    final totalCostLabel = _formatRecipeCurrency(
      totalCost,
      costState.currency,
      personalization,
    );
    final perServingLabel = _formatRecipeCurrency(
      pricePerServing,
      costState.currency,
      personalization,
    );

    return InkWell(
      onTap: () => RecipeCostTierBreakdownSheet.show(
        context,
        recipe: recipe,
        scale: scale,
      ),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: theme.colorScheme.primary.withValues(alpha: 0.2),
          ),
        ),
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
                          style: AppTypography.caption1,
                        ),
                        Text(
                          sourceLabel,
                          style: AppTypography.caption1.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 10,
                          ),
                        ),
                        Text(
                          trustLine,
                          style: AppTypography.caption2.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        totalCostLabel,
                        style: AppTypography.title3Emphasized.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        t.recipeCostPerServing(perServingLabel),
                        style: AppTypography.caption2.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ],
              ),
            if (costState.missingPriceCount > 0) ...[
              if (hasPrices) ...[
                const SizedBox(height: AppSpacing.sm),
                Divider(
                  height: AppSpacing.md,
                  color: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.6,
                  ),
                ),
              ],
              _RecipeCostMissingPriceAction(recipe: recipe, state: costState),
            ],
          ],
        ),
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
    final theme = Theme.of(context);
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
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.recipeCostMissingPrices(state.missingPriceCount),
                    style: AppTypography.caption1.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    t.recipeCostGenerateCreditHint(creditCost),
                    style: AppTypography.caption2.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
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
            foregroundColor: Theme.of(context).colorScheme.primary,
            onPressed: state.canGenerateNationalEstimate
                ? () => _generateMissingPrices(context, ref, t)
                : null,
            icon: state.isGeneratingNationalEstimate
                ? const AppleSmallLoadingIndicator()
                : const AppIcon.svg(SleraIcons.sparkles, size: 16),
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
    final confirmed = await confirmAiCreditSpend(
      context,
      t: t,
      action: t.recipeCostGenerateMissing,
      cost: AiCreditPolicy.costFor(AiCreditAction.recipePriceEstimate),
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
  final symbol = resolvedCurrency == 'IDR'
      ? 'Rp'
      : (resolvedCurrency == 'USD' ? '\$' : resolvedCurrency);
  final zeroDecimal = const {'IDR', 'JPY', 'KRW', 'VND'}.contains(
    resolvedCurrency,
  );
  return NumberFormat.currency(
    symbol: symbol == resolvedCurrency ? '$symbol ' : symbol,
    decimalDigits: (zeroDecimal || amount % 1 == 0) ? 0 : 2,
    locale: resolvedCurrency == 'IDR' ? 'id_ID' : 'en_US',
  ).format(amount);
}

List<String> _deduplicateImageUrls(List<String> urls) {
  final result = <String>[];
  final seenNormalized = <String>{};

  for (final url in urls) {
    if (url.isEmpty) continue;

    var normalized = url.toLowerCase().trim();

    // 1. YouTube specific deduplication (extract video ID)
    final ytMatch = RegExp(
      r'(?:youtube\.com|img\.youtube\.com|i\.ytimg\.com)\/(?:vi|shorts)\/([^/\?]+)',
    ).firstMatch(normalized);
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
          .replaceAll(
            RegExp(r'[-_](?:cropped|crop)(?:\d+x\d+)?(?=\.[a-z]{3,4}$)'),
            '',
          )
          .replaceAll(RegExp(r'-\d+x\d+(?=\.[a-z]{3,4}$)'), '');

      if (seenNormalized.contains(cleanPath)) {
        final isCropped =
            url.toLowerCase().contains('crop') ||
            RegExp(r'\d+x\d+').hasMatch(url);
        if (!isCropped) {
          result.removeWhere(
            (r) =>
                r.toLowerCase().contains(cleanPath) ||
                r.toLowerCase().contains('crop') ||
                RegExp(r'\d+x\d+').hasMatch(r),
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
    final theme = Theme.of(context);

    final missingHardware = requiredHardware
        .where(
          (h) => !userHardware.any(
            (u) =>
                u.toLowerCase().contains(h.toLowerCase()) ||
                h.toLowerCase().contains(u.toLowerCase()),
          ),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.requiredHardware, style: AppTypography.title3Emphasized),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: requiredHardware.map((h) {
            final isMissing = missingHardware.contains(h);
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isMissing
                    ? theme.colorScheme.errorContainer.withValues(alpha: 0.1)
                    : theme.colorScheme.primaryContainer.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: isMissing
                      ? theme.colorScheme.error.withValues(alpha: 0.3)
                      : theme.colorScheme.primary.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  isMissing
                      ? AppIcon(
                          AppIcons.warning,
                          size: 14,
                          color: theme.colorScheme.error,
                        )
                      : AppIcon.svg(
                          SleraIcons.prep_cook_tools,
                          size: 14,
                          color: theme.colorScheme.primary,
                        ),
                  const SizedBox(width: 6),
                  Text(
                    h,
                    style: AppTypography.subheadline.copyWith(
                      color: isMissing
                          ? theme.colorScheme.error
                          : theme.colorScheme.onSurface,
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
              color: theme.colorScheme.error,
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
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final parentRecipeAsync = ref.watch(
      recipeStreamProvider(inspiredByRecipeId),
    );

    return parentRecipeAsync.when(
      data: (parentRecipe) {
        if (parentRecipe == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: InkWell(
            onTap: () =>
                context.push(RouteNames.recipeDetailPath(inspiredByRecipeId)),
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.3,
                ),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Row(
                children: [
                  AppIcon.svg(
                    SleraIcons.arrow_turn_down_right,
                    color: theme.colorScheme.primary,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.inspiredBy(parentRecipe.title),
                          style: AppTypography.labelLarge,
                        ),
                        if (variationRequest != null &&
                            variationRequest!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            variationRequest!,
                            style: AppTypography.footnote.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  AppIcon(
                    AppIcons.forward,
                    color: theme.colorScheme.outline,
                    size: 16,
                  ),
                ],
              ),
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
    required this.controller,
    required this.originalServings,
    required this.currentScale,
  });

  final TextEditingController controller;
  final int originalServings;
  final double currentScale;

  @override
  State<_CommercialServingsDialogContent> createState() =>
      _CommercialServingsDialogContentState();
}

class _CommercialServingsDialogContentState
    extends State<_CommercialServingsDialogContent> {
  @override
  void initState() {
    super.initState();
    final currentServings = (widget.originalServings * widget.currentScale)
        .round();
    if (widget.controller.text.isEmpty && currentServings > 0) {
      widget.controller.text = currentServings.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final presets = [
      (count: 4, label: t.scalingPresetFamily),
      (count: 10, label: t.scalingPresetGathering),
      (count: 25, label: t.scalingPresetEvent),
      (count: 50, label: t.scalingPresetCatering),
      (count: 100, label: t.scalingPresetBulk),
    ];

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: widget.controller,
            keyboardType: TextInputType.number,
            style: AppTypography.subheadline.copyWith(
              fontWeight: FontWeight.bold,
            ),
            decoration: InputDecoration(
              hintText: t.enterServings,
              hintStyle: AppTypography.subheadline.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              suffixText: 'porsi',
              suffixStyle: AppTypography.caption1.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            autofocus: true,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            t.presetBatchScale,
            style: AppTypography.caption2.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: presets.map((p) {
              final isSelected = widget.controller.text == p.count.toString();
              return InkWell(
                onTap: () {
                  setState(() {
                    widget.controller.text = p.count.toString();
                  });
                },
                borderRadius: AppRadius.pillRadius,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? theme.colorScheme.primary.withValues(alpha: 0.15)
                        : theme.colorScheme.surfaceContainerHighest.withValues(
                            alpha: 0.5,
                          ),
                    borderRadius: AppRadius.pillRadius,
                    border: Border.all(
                      color: isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outlineVariant.withValues(
                              alpha: 0.4,
                            ),
                    ),
                  ),
                  child: Text(
                    p.label,
                    style: AppTypography.caption2.copyWith(
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.w500,
                      color: isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
