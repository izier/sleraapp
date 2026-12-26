import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/media/web_embed_pointer_guard.dart';
import '../providers/cooking_provider.dart';

class CookingPipOverlay extends ConsumerStatefulWidget {
  const CookingPipOverlay({super.key});

  @override
  ConsumerState<CookingPipOverlay> createState() => _CookingPipOverlayState();
}

class _CookingPipOverlayState extends ConsumerState<CookingPipOverlay>
    with SingleTickerProviderStateMixin {
  static const double _cardWidthCollapsed = 196;
  static const double _cardWidthExpanded = 328;
  static const double _touchPadding = AppSpacing.sm;

  double _estimateCardHeight(bool expanded, {required bool hasTimer}) {
    if (expanded) return hasTimer ? 280.0 : 240.0;
    return hasTimer ? 110.0 : 88.0;
  }

  Offset? _offset;
  bool _dockedLeft = false;
  bool _isDragging = false;
  double? _anchoredBottomY;
  late final AnimationController _alarmController;
  final _cardKey = GlobalKey();
  Rect? _lastReportedRect;
  String? _lastPipGeometrySignature;

  double _bottomClearance(BuildContext context, EdgeInsets padding) {
    final navHeight = FloatingNavBar.totalHeight(context);
    // Subtract touch padding from clearance so the visible card edge rests
    // cleanly ~10px above the floating bottom nav bar.
    return navHeight > 0
        ? math.max(0.0, navHeight + AppSpacing.sm - _touchPadding)
        : math.max(0.0, padding.bottom + AppSpacing.md - _touchPadding);
  }

  void _syncReportedPipRect({
    required bool visible,
    String? geometrySignature,
  }) {
    if (!visible) {
      _lastPipGeometrySignature = null;
      if (_lastReportedRect != null) {
        _lastReportedRect = null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            ref.read(cookingPipRectProvider.notifier).state = null;
          }
        });
      }
      return;
    }

    if (geometrySignature != null &&
        _lastReportedRect != null &&
        _lastPipGeometrySignature == geometrySignature) {
      return;
    }
    _lastPipGeometrySignature = geometrySignature;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box = _cardKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return;
      final nextRect = box.localToGlobal(Offset.zero) & box.size;
      if (_anchoredBottomY != null && !_isDragging) {
        final mediaPadding = MediaQuery.paddingOf(context);
        final screenSize = MediaQuery.sizeOf(context);
        if (screenSize.isEmpty) return;
        final actualTotalHeight = nextRect.height + (_touchPadding * 2);
        final topBound = mediaPadding.top + AppSpacing.md;
        final bottomClearance = _bottomClearance(context, mediaPadding);
        final bottomBound = math.max(
          topBound,
          screenSize.height - actualTotalHeight - bottomClearance,
        );
        final alignedTop = (_anchoredBottomY! - actualTotalHeight).clamp(
          topBound,
          bottomBound,
        );
        final currentDy = _offset?.dy;
        if (currentDy != null && (currentDy - alignedTop).abs() > 1.0) {
          final alignedOffset = Offset(_offset!.dx, alignedTop);
          setState(() {
            _offset = alignedOffset;
          });
          ref.read(cookingPipOffsetProvider.notifier).state = alignedOffset;
        }
      }
      final prev = _lastReportedRect;
      final changed =
          prev == null ||
          (prev.left - nextRect.left).abs() > 0.5 ||
          (prev.top - nextRect.top).abs() > 0.5 ||
          (prev.width - nextRect.width).abs() > 0.5 ||
          (prev.height - nextRect.height).abs() > 0.5;
      if (!changed) return;
      _lastReportedRect = nextRect;
      ref.read(cookingPipRectProvider.notifier).state = nextRect;
    });
  }

  bool _isAlarmActive = false;

  @override
  void initState() {
    super.initState();
    _alarmController = AnimationController(
      vsync: this,
      duration: AppAnimations.slow,
    )..addStatusListener((status) {
        if (_isAlarmActive &&
            (status == AnimationStatus.forward ||
                status == AnimationStatus.reverse)) {
          HapticFeedback.vibrate();
        }
      });
  }

  @override
  void dispose() {
    _alarmController.dispose();
    super.dispose();
  }

  void _syncAlarmState(bool active) {
    if (_isAlarmActive == active) return;
    _isAlarmActive = active;
    if (active) {
      HapticFeedback.vibrate();
      if (!_alarmController.isAnimating) {
        _alarmController.repeat(reverse: true);
      }
    } else {
      _alarmController.stop();
      _alarmController.value = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: WebEmbedPointerGuard.modalOpen,
      builder: (context, isModalOpen, _) {
        final t = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        final ext = AppThemeExtension.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final isVisible = ref.watch(cookingPipVisibleProvider);
        final isCookingPageActive = ref.watch(isCookingPageActiveProvider);
        final hasSessions = ref.watch(
          cookingProvider.select((s) => s.sessions.isNotEmpty),
        );

        if (!hasSessions || !isVisible || isCookingPageActive || isModalOpen) {
          _syncAlarmState(false);
          _syncReportedPipRect(visible: false);
          return const SizedBox.shrink();
        }

    final isExpanded = ref.watch(cookingPipExpandedProvider);
    final session = ref.watch(
      cookingProvider.select(
        (s) => s.activeSession ?? s.sessions.values.first,
      ),
    );
    final sessionIds = ref.watch(
      cookingProvider.select((s) => s.sessions.keys.toList(growable: false)),
    );
    final recipe = session.recipe;
    final isAlarmActive = session.alarmActive;
    _syncAlarmState(isAlarmActive);

    final globalOffset = ref.watch(cookingPipOffsetProvider);
    final screenSize = MediaQuery.sizeOf(context);
    if (screenSize.isEmpty) {
      _syncReportedPipRect(visible: false);
      return const SizedBox.shrink();
    }
    final activeTimer = session.timers.cast<StepTimer?>().firstWhere(
      (t) => t?.isRunning == true,
      orElse: () => null,
    );
    final displayTimer =
        activeTimer ??
        (session.timers.isNotEmpty ? session.timers.first : null);
    final hasTimer = displayTimer != null;

    final padding = MediaQuery.paddingOf(context);
    final isMini = SleraBreakpoints.classifyWidth(screenSize.width).isMini;
    final baseWidth = isExpanded ? _cardWidthExpanded : _cardWidthCollapsed;
    final cardWidth = math.max(
      0.0,
      math.min(baseWidth, screenSize.width - 24.0),
    );
    final estimatedHeight = _lastReportedRect != null && !isExpanded
        ? _lastReportedRect!.height + (_touchPadding * 2)
        : _estimateCardHeight(isExpanded, hasTimer: hasTimer);

    final topBound = padding.top + AppSpacing.md;
    final bottomClearance = _bottomClearance(context, padding);
    final bottomBound = math.max(
      topBound,
      screenSize.height - estimatedHeight - bottomClearance,
    );
    final horizontalMargin = isMini ? AppSpacing.xs : AppSpacing.md;
    final leftBound = padding.left + horizontalMargin;
    final rightBound = math.max(
      leftBound,
      screenSize.width -
          padding.right -
          cardWidth -
          ((_touchPadding * 2) + horizontalMargin),
    );

    final defaultOffset = Offset(
      rightBound,
      (screenSize.height - estimatedHeight - bottomClearance).clamp(
        topBound,
        bottomBound,
      ),
    );

    final rawOffset = _offset ?? globalOffset ?? defaultOffset;
    final effectiveDockedLeft = (_offset == null && globalOffset != null)
        ? (globalOffset.dx + cardWidth / 2) < (screenSize.width / 2)
        : _dockedLeft;
    final snappedDx = _isDragging
        ? rawOffset.dx.clamp(leftBound, rightBound)
        : (effectiveDockedLeft ? leftBound : rightBound);

    final clampedOffset = Offset(
      snappedDx,
      rawOffset.dy.clamp(topBound, bottomBound),
    );

    final stepIndex = session.currentStepIndex;
    final geometrySignature =
        '${isExpanded}_${clampedOffset.dx.toStringAsFixed(1)}_'
        '${clampedOffset.dy.toStringAsFixed(1)}_${recipe.id}_$stepIndex'
        '_${displayTimer != null}_${screenSize.width.toStringAsFixed(1)}_'
        '${screenSize.height.toStringAsFixed(1)}';
    _syncReportedPipRect(visible: true, geometrySignature: geometrySignature);

    final totalSteps = recipe.steps.length;
    final currentInstruction = stepIndex < totalSteps
        ? recipe.steps[stepIndex].instruction
        : '';

    return AnimatedPositioned(
      duration: _isDragging ? Duration.zero : AppAnimations.fast,
      curve: AppAnimations.standard,
      left: clampedOffset.dx,
      top: clampedOffset.dy,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onPanStart: (_) {
          setState(() {
            _isDragging = true;
            _anchoredBottomY = null;
            _offset = clampedOffset;
          });
        },
        onPanUpdate: (details) {
          final base = _offset ?? clampedOffset;
          final next = base + details.delta;

          setState(() {
            _isDragging = true;
            _offset = Offset(
              next.dx.clamp(leftBound, rightBound),
              next.dy.clamp(topBound, bottomBound),
            );
          });
        },
        onPanEnd: (_) => _snapToNearestEdge(
          clampedOffset: _offset ?? clampedOffset,
          cardWidth: cardWidth,
          screenWidth: screenSize.width,
          leftBound: leftBound,
          rightBound: rightBound,
        ),
        onPanCancel: () => _snapToNearestEdge(
          clampedOffset: _offset ?? clampedOffset,
          cardWidth: cardWidth,
          screenWidth: screenSize.width,
          leftBound: leftBound,
          rightBound: rightBound,
        ),
        child: Padding(
          padding: const EdgeInsets.all(_touchPadding),
          child: AnimatedBuilder(
            animation: _alarmController,
            builder: (context, child) {
              final flashColor = isAlarmActive
                  ? ext.errorText.withValues(
                      alpha: _alarmController.value * 0.14,
                    )
                  : AppColors.transparent;

              final containerColor = isAlarmActive
                  ? ext.errorBg
                  : (isDark ? ext.surfaceElevatedColor : ext.cardColor);

              final primaryTextColor = isAlarmActive
                  ? ext.errorText
                  : ext.textPrimary;
              final secondaryTextColor = isAlarmActive
                  ? ext.errorText
                  : ext.textSecondary;

              return AnimatedContainer(
                key: _cardKey,
                duration: AppAnimations.medium,
                curve: AppAnimations.standard,
                width: cardWidth,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: containerColor,
                  borderRadius: AppRadius.lgRadius,
                  boxShadow: isDark
                      ? AppShadows.floatingNavDark
                      : AppShadows.modal,
                  border: Border.all(
                    color: isAlarmActive ? ext.errorText : ext.borderHairline,
                    width: isAlarmActive ? 2 : 1,
                  ),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const NeverScrollableScrollPhysics(),
                  child: SizedBox(
                    width: math.max(0.0, cardWidth - (AppSpacing.md * 2)),
                    child: Stack(
                      children: [
                        if (isAlarmActive)
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: flashColor,
                                borderRadius: AppRadius.mdRadius,
                              ),
                            ),
                          ),
                        Material(
                          color: AppColors.transparent,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Header Row
                              Row(
                                children: [
                                  AppIcon(
                                    isAlarmActive
                                        ? AppIcons.bell
                                        : AppIcons.cook,
                                    selected: true,
                                    size: AppIconSize.inline,
                                    color: isAlarmActive
                                        ? ext.errorText
                                        : ext.primaryText,
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Expanded(
                                    child: Text(
                                      recipe.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.footnoteEmphasized
                                          .copyWith(color: primaryTextColor),
                                    ),
                                  ),
                                  // Expand / Collapse Toggle
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints.tightFor(
                                      width: 32,
                                      height: 32,
                                    ),
                                    onPressed: () {
                                      _toggleExpand(
                                        screenSize,
                                        padding,
                                        isExpanded,
                                        hasTimer: hasTimer,
                                      );
                                    },
                                    icon: AppIcon(
                                      AppIconPair.svg(
                                        svgOutline: isExpanded
                                            ? SleraIcons.arrow_down_right
                                            : SleraIcons.arrow_up_left,
                                        svgFill: isExpanded
                                            ? SleraIcons.arrow_down_rightFill
                                            : SleraIcons.arrow_up_leftFill,
                                      ),
                                      selected: isExpanded,
                                      size: AppIconSize.inline,
                                      color: secondaryTextColor,
                                      semanticLabel: isExpanded
                                          ? 'Collapse'
                                          : 'Expand',
                                    ),
                                  ),
                                  // Fullscreen button (Semantics instead of Tooltip because PiP mounts above Navigator's Overlay)
                                  Semantics(
                                    label: t.openCookingModeTooltip,
                                    button: true,
                                    child: IconButton(
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                      constraints:
                                          const BoxConstraints.tightFor(
                                            width: 32,
                                            height: 32,
                                          ),
                                      onPressed: () => _openCookingPage(recipe),
                                      icon: AppIcon(
                                        AppIcons.fullscreen,
                                        size: AppIconSize.inline,
                                        color: secondaryTextColor,
                                      ),
                                    ),
                                  ),
                                  // Close PiP button
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints.tightFor(
                                      width: 32,
                                      height: 32,
                                    ),
                                    onPressed: () {
                                      if (isAlarmActive) {
                                        ref
                                            .read(cookingProvider.notifier)
                                            .dismissAlarm(recipe.id);
                                      }
                                      ref
                                              .read(
                                                cookingPipVisibleProvider
                                                    .notifier,
                                              )
                                              .state =
                                          false;
                                    },
                                    icon: AppIcon(
                                      AppIcons.close,
                                      size: AppIconSize.inline,
                                      color: secondaryTextColor,
                                    ),
                                  ),
                                ],
                              ),

                              // Multi-session indicator
                              if (sessionIds.length > 1)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.xs6,
                                    top: AppSpacing.xxs,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () {
                                          final ids = ref
                                              .read(cookingProvider)
                                              .sessions
                                              .keys
                                              .toList();
                                          final currentIndex = ids.indexOf(
                                            recipe.id,
                                          );
                                          final prevIndex =
                                              (currentIndex - 1 + ids.length) %
                                              ids.length;
                                          ref
                                              .read(cookingProvider.notifier)
                                              .setActiveSession(ids[prevIndex]);
                                          HapticFeedback.lightImpact();
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: AppSpacing.xs,
                                          ),
                                          child: AppIcon(
                                            AppIcons.back,
                                            size: AppIconSize.micro,
                                            color: secondaryTextColor,
                                          ),
                                        ),
                                      ),
                                      ...List.generate(sessionIds.length, (
                                        index,
                                      ) {
                                        final isMe =
                                            sessionIds[index] == recipe.id;
                                        return Container(
                                          width: isMe ? 8 : 4,
                                          height: 4,
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: AppSpacing.xxs,
                                          ),
                                          decoration: BoxDecoration(
                                            borderRadius: AppRadius.pillRadius,
                                            color: isMe
                                                ? primaryTextColor
                                                : primaryTextColor.withValues(
                                                    alpha: 0.3,
                                                  ),
                                          ),
                                        );
                                      }),
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () {
                                          final ids = ref
                                              .read(cookingProvider)
                                              .sessions
                                              .keys
                                              .toList();
                                          final currentIndex = ids.indexOf(
                                            recipe.id,
                                          );
                                          final nextIndex =
                                              (currentIndex + 1) % ids.length;
                                          ref
                                              .read(cookingProvider.notifier)
                                              .setActiveSession(ids[nextIndex]);
                                          HapticFeedback.lightImpact();
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: AppSpacing.xs,
                                          ),
                                          child: AppIcon(
                                            AppIcons.forward,
                                            size: AppIconSize.micro,
                                            color: secondaryTextColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                              const SizedBox(height: AppSpacing.xs),

                              // Content depending on Expanded vs Collapsed mode
                              if (isAlarmActive)
                                Center(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: AppSpacing.sm,
                                    ),
                                    child: Text(
                                      t.alarmFinishedBanner,
                                      style: AppTypography.subheadlineEmphasized
                                          .copyWith(color: ext.errorText),
                                    ),
                                  ),
                                )
                              else if (isExpanded)
                                _buildExpandedContent(
                                  context: context,
                                  ext: ext,
                                  session: session,
                                  recipe: recipe,
                                  stepIndex: stepIndex,
                                  totalSteps: totalSteps,
                                  currentInstruction: currentInstruction,
                                  displayTimer: displayTimer,
                                  primaryTextColor: primaryTextColor,
                                  secondaryTextColor: secondaryTextColor,
                                )
                              else
                                _buildCollapsedContent(
                                  context: context,
                                  recipe: recipe,
                                  stepIndex: stepIndex,
                                  totalSteps: totalSteps,
                                  displayTimer: displayTimer,
                                  primaryTextColor: primaryTextColor,
                                  secondaryTextColor: secondaryTextColor,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
      },
    );
  }

  Widget _buildCollapsedContent({
    required BuildContext context,
    required dynamic recipe,
    required int stepIndex,
    required int totalSteps,
    required StepTimer? displayTimer,
    required Color primaryTextColor,
    required Color secondaryTextColor,
  }) {
    final t = AppLocalizations.of(context)!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (displayTimer != null)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatTimer(displayTimer.currentRemaining),
                style: AppTypography.headline
                    .tabularFigures()
                    .copyWith(color: primaryTextColor),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => ref
                    .read(cookingProvider.notifier)
                    .toggleTimer(recipe.id, displayTimer.id),
                icon: AppIcon(
                  displayTimer.isRunning ? AppIcons.pause : AppIcons.play,
                  selected: true,
                  size: AppIconSize.inline,
                  color: primaryTextColor,
                ),
              ),
            ],
          )
        else
          Text(
            t.stepCurrentOfTotal(stepIndex + 1, totalSteps),
            style: AppTypography.caption1.copyWith(color: secondaryTextColor),
          ),
      ],
    );
  }

  Widget _buildExpandedContent({
    required BuildContext context,
    required AppThemeExtension ext,
    required dynamic session,
    required dynamic recipe,
    required int stepIndex,
    required int totalSteps,
    required String currentInstruction,
    required StepTimer? displayTimer,
    required Color primaryTextColor,
    required Color secondaryTextColor,
  }) {
    final t = AppLocalizations.of(context)!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Step header pill
        SleraBadge(
          label: t.stepCurrentOfTotal(stepIndex + 1, totalSteps),
          tone: SleraBadgeTone.primary,
          compact: true,
        ),
        const SizedBox(height: AppSpacing.xs6),

        // Step Instruction text preview
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 70),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Text(
              currentInstruction.isEmpty
                  ? 'No instruction text'
                  : currentInstruction,
              style: AppTypography.footnote.copyWith(
                color: primaryTextColor,
                height: 1.35,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),

        // Timer Section if present
        if (displayTimer != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs6,
            ),
            decoration: BoxDecoration(
              color: ext.surfaceAltColor,
              borderRadius: AppRadius.mdRadius,
              border: Border.all(color: ext.borderHairline),
            ),
            child: Row(
              children: [
                AppIcon(
                  AppIcons.timer,
                  size: AppIconSize.inline,
                  color: ext.primaryText,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    _formatTimer(displayTimer.currentRemaining),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.subheadlineEmphasized
                        .tabularFigures()
                        .copyWith(color: primaryTextColor),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                // Play / Pause button
                InkWell(
                  onTap: () {
                    ref
                        .read(cookingProvider.notifier)
                        .toggleTimer(recipe.id, displayTimer.id);
                    HapticFeedback.lightImpact();
                  },
                  borderRadius: AppRadius.mdRadius,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xs6),
                    child: AppIcon(
                      displayTimer.isRunning ? AppIcons.pause : AppIcons.play,
                      selected: true,
                      size: AppIconSize.inline,
                      color: ext.primaryText,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                // +1 Min button
                InkWell(
                  onTap: () {
                    ref
                        .read(cookingProvider.notifier)
                        .addTimeToTimer(recipe.id, displayTimer.id, 60);
                    HapticFeedback.lightImpact();
                  },
                  borderRadius: AppRadius.mdRadius,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs6,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: ext.tonalBg,
                      borderRadius: AppRadius.smRadius,
                    ),
                    child: Text(
                      t.addOneMinuteAction,
                      style: AppTypography.caption2Emphasized.copyWith(
                        color: ext.primaryText,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                // Reset button
                InkWell(
                  onTap: () {
                    ref
                        .read(cookingProvider.notifier)
                        .resetTimer(recipe.id, displayTimer.id);
                    HapticFeedback.lightImpact();
                  },
                  borderRadius: AppRadius.mdRadius,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xs6),
                    child: AppIcon(
                      AppIcons.undo,
                      size: AppIconSize.inline,
                      color: secondaryTextColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],

        // Navigation Controls Bar (previous + primary next/finish without truncation)
        Row(
          children: [
            Expanded(
              flex: 2,
              child: SleraButton.outlined(
                size: SleraButtonSize.small,
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                onPressed: stepIndex > 0
                    ? () {
                        ref
                            .read(cookingProvider.notifier)
                            .previousStep(recipe.id);
                        HapticFeedback.lightImpact();
                      }
                    : null,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppIcon(AppIcons.back, size: AppIconSize.micro),
                      const SizedBox(width: AppSpacing.xs),
                      Text(t.prevStepAction, maxLines: 1, softWrap: false),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 3,
              child: SleraButton.filled(
                size: SleraButtonSize.small,
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                onPressed: stepIndex < totalSteps - 1
                    ? () {
                        ref.read(cookingProvider.notifier).nextStep(recipe.id);
                        HapticFeedback.lightImpact();
                      }
                    : () => _openCookingPage(recipe),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        stepIndex < totalSteps - 1 ? t.nextStep : t.finish,
                        maxLines: 1,
                        softWrap: false,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      AppIcon(
                        stepIndex < totalSteps - 1
                            ? AppIcons.forward
                            : AppIcons.check,
                        size: AppIconSize.micro,
                        color: AppColors.textOnPrimary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _snapToNearestEdge({
    required Offset clampedOffset,
    required double cardWidth,
    required double screenWidth,
    required double leftBound,
    required double rightBound,
  }) {
    final centerX = clampedOffset.dx + (cardWidth / 2);
    final dockLeft = centerX < (screenWidth / 2);
    final snappedOffset = Offset(
      dockLeft ? leftBound : rightBound,
      clampedOffset.dy,
    );
    setState(() {
      _dockedLeft = dockLeft;
      _isDragging = false;
      _anchoredBottomY = null;
      _offset = snappedOffset;
    });
    ref.read(cookingPipOffsetProvider.notifier).state = snappedOffset;
  }

  void _toggleExpand(
    Size screenSize,
    EdgeInsets padding,
    bool currentlyExpanded, {
    required bool hasTimer,
  }) {
    final nextExpanded = !currentlyExpanded;
    ref.read(cookingPipExpandedProvider.notifier).state = nextExpanded;

    final isMini = SleraBreakpoints.classifyWidth(screenSize.width).isMini;
    final nextBaseWidth = nextExpanded
        ? _cardWidthExpanded
        : _cardWidthCollapsed;
    final nextWidth = math.max(
      0.0,
      math.min(nextBaseWidth, screenSize.width - 24.0),
    );
    final prevEstimatedHeight = _estimateCardHeight(
      currentlyExpanded,
      hasTimer: hasTimer,
    );
    final nextEstimatedHeight = _estimateCardHeight(
      nextExpanded,
      hasTimer: hasTimer,
    );
    final renderedBox = _cardKey.currentContext?.findRenderObject() as RenderBox?;
    final currentHeight = (renderedBox != null && renderedBox.hasSize)
        ? renderedBox.size.height + (_touchPadding * 2)
        : prevEstimatedHeight;

    final topBound = padding.top + AppSpacing.md;
    final bottomClearance = _bottomClearance(context, padding);
    final prevBottomBound = math.max(
      topBound,
      screenSize.height - currentHeight - bottomClearance,
    );
    final nextBottomBound = math.max(
      topBound,
      screenSize.height - nextEstimatedHeight - bottomClearance,
    );
    final horizontalMargin = isMini ? AppSpacing.xs : AppSpacing.md;
    final leftBound = padding.left + horizontalMargin;
    final nextRightBound = math.max(
      leftBound,
      screenSize.width -
          padding.right -
          nextWidth -
          ((_touchPadding * 2) + horizontalMargin),
    );

    final globalOffset = ref.read(cookingPipOffsetProvider);
    final current =
        _offset ??
        globalOffset ??
        Offset(
          nextRightBound,
          (screenSize.height - currentHeight - bottomClearance).clamp(
            topBound,
            prevBottomBound,
          ),
        );

    // Keep the bottom-most edge anchored so expanding grows upward and leftward
    // toward top-left, while collapsing shrinks from top-left toward its dock.
    final bottomAnchor = _anchoredBottomY ?? (current.dy + currentHeight);
    _anchoredBottomY = bottomAnchor;
    final anchoredTop = (bottomAnchor - nextEstimatedHeight).clamp(
      topBound,
      nextBottomBound,
    );
    final anchoredLeft = _dockedLeft ? leftBound : nextRightBound;

    final nextOffset = Offset(anchoredLeft, anchoredTop);

    setState(() {
      _isDragging = false;
      _offset = nextOffset;
    });
    ref.read(cookingPipOffsetProvider.notifier).state = nextOffset;
    HapticFeedback.mediumImpact();
  }

  void _openCookingPage(dynamic recipe) {
    ref.read(appRouterProvider).push(RouteNames.cooking, extra: recipe);
  }

  String _formatTimer(int totalSeconds) {
    final minutes = (totalSeconds / 60).floor();
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
}
