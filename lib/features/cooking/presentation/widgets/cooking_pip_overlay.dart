import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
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

  Offset? _offset;
  bool _dockedLeft = false;
  bool _isDragging = false;
  double? _anchoredBottomY;
  late final AnimationController _alarmController;
  final _cardKey = GlobalKey();
  Rect? _lastReportedRect;

  void _syncReportedPipRect({required bool visible}) {
    if (!visible) {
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

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box = _cardKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return;
      final nextRect = box.localToGlobal(Offset.zero) & box.size;
      if (_anchoredBottomY != null && !_isDragging) {
        final mediaPadding = MediaQuery.paddingOf(context);
        final screenSize = MediaQuery.sizeOf(context);
        final actualTotalHeight = nextRect.height + (_touchPadding * 2);
        final topBound = mediaPadding.top + AppSpacing.md;
        final bottomBound =
            (screenSize.height -
                    mediaPadding.bottom -
                    actualTotalHeight -
                    AppSpacing.md)
                .clamp(topBound, screenSize.height);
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

  @override
  void initState() {
    super.initState();
    _alarmController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _alarmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final state = ref.watch(cookingProvider);
    final theme = Theme.of(context);
    final isVisible = ref.watch(cookingPipVisibleProvider);
    final isCookingPageActive = ref.watch(isCookingPageActiveProvider);
    final isExpanded = ref.watch(cookingPipExpandedProvider);

    if (state.sessions.isEmpty || !isVisible || isCookingPageActive) {
      _syncReportedPipRect(visible: false);
      return const SizedBox.shrink();
    }

    _syncReportedPipRect(visible: true);

    final session = state.activeSession ?? state.sessions.values.first;
    final recipe = session.recipe;
    final isAlarmActive = session.alarmActive;

    if (isAlarmActive) {
      HapticFeedback.vibrate();
    }

    final cardWidth = isExpanded ? _cardWidthExpanded : _cardWidthCollapsed;
    final estimatedHeight = isExpanded ? 270.0 : 96.0;

    final globalOffset = ref.watch(cookingPipOffsetProvider);
    final screenSize = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);

    final topBound = padding.top + AppSpacing.md;
    final bottomBound =
        (screenSize.height - padding.bottom - estimatedHeight - AppSpacing.md)
            .clamp(topBound, screenSize.height);
    const leftBound = AppSpacing.md;
    final rightBound = (screenSize.width - cardWidth - AppSpacing.md).clamp(
      leftBound,
      screenSize.width,
    );

    final defaultOffset = Offset(
      rightBound,
      (screenSize.height - padding.bottom - estimatedHeight - 102).clamp(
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

    final activeTimer = session.timers.cast<StepTimer?>().firstWhere(
      (t) => t?.isRunning == true,
      orElse: () => null,
    );
    final displayTimer =
        activeTimer ??
        (session.timers.isNotEmpty ? session.timers.first : null);

    final stepIndex = session.currentStepIndex;
    final totalSteps = recipe.steps.length;
    final currentInstruction = stepIndex < totalSteps
        ? recipe.steps[stepIndex].instruction
        : '';

    return AnimatedPositioned(
      duration: _isDragging
          ? Duration.zero
          : const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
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
                  ? theme.colorScheme.error.withValues(
                      alpha: _alarmController.value * 0.5,
                    )
                  : AppColors.transparent;

              final containerColor = isAlarmActive
                  ? theme.colorScheme.errorContainer.withValues(alpha: 0.94)
                  : (theme.brightness == Brightness.dark
                        ? theme.colorScheme.surfaceContainerHigh.withValues(
                            alpha: 0.93,
                          )
                        : theme.colorScheme.surface.withValues(alpha: 0.95));

              final primaryTextColor = isAlarmActive
                  ? theme.colorScheme.onErrorContainer
                  : theme.colorScheme.onSurface;
              final secondaryTextColor = isAlarmActive
                  ? theme.colorScheme.onErrorContainer
                  : theme.colorScheme.onSurfaceVariant;

              return ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: AnimatedContainer(
                    key: _cardKey,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.fastOutSlowIn,
                    width: cardWidth,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: containerColor,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      boxShadow: isAlarmActive
                          ? [
                              BoxShadow(
                                color: theme.colorScheme.error.withValues(
                                  alpha: 0.5,
                                ),
                                blurRadius: 12,
                                spreadRadius: 2,
                              ),
                            ]
                          : AppShadows.modal,
                      border: Border.all(
                        color: isAlarmActive
                            ? theme.colorScheme.error
                            : theme.colorScheme.outlineVariant,
                        width: isAlarmActive ? 2 : 1.2,
                      ),
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const NeverScrollableScrollPhysics(),
                      child: SizedBox(
                        width: cardWidth - (AppSpacing.md * 2),
                        child: Stack(
                          children: [
                        if (isAlarmActive)
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: flashColor,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.lg - 2,
                                ),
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
                                    size: 15,
                                    color: isAlarmActive
                                        ? theme.colorScheme.error
                                        : theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Expanded(
                                    child: Text(
                                      recipe.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: primaryTextColor,
                                          ),
                                    ),
                                  ),
                                  // Expand / Collapse Toggle
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints.tightFor(
                                      width: 26,
                                      height: 26,
                                    ),
                                    onPressed: () {
                                      _toggleExpand(
                                        screenSize,
                                        padding,
                                        isExpanded,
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
                                      size: 15,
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
                                            width: 26,
                                            height: 26,
                                          ),
                                      onPressed: () => _openCookingPage(recipe),
                                      icon: AppIcon(
                                        AppIcons.fullscreen,
                                        size: 15,
                                        color: secondaryTextColor,
                                      ),
                                    ),
                                  ),
                                  // Close PiP button
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints.tightFor(
                                      width: 26,
                                      height: 26,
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
                                      size: 16,
                                      color: secondaryTextColor,
                                    ),
                                  ),
                                ],
                              ),

                              // Multi-session indicator
                              if (state.sessions.length > 1)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: 6,
                                    top: 2,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () {
                                          final ids = state.sessions.keys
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
                                            size: 11,
                                            color: secondaryTextColor,
                                          ),
                                        ),
                                      ),
                                      ...List.generate(state.sessions.length, (
                                        index,
                                      ) {
                                        final isMe =
                                            state.sessions.keys.elementAt(
                                              index,
                                            ) ==
                                            recipe.id;
                                        return Container(
                                          width: isMe ? 8 : 4,
                                          height: 4,
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              2,
                                            ),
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
                                          final ids = state.sessions.keys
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
                                            size: 11,
                                            color: secondaryTextColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                              const SizedBox(height: 4),

                              // Content depending on Expanded vs Collapsed mode
                              if (isAlarmActive)
                                Center(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    child: Text(
                                      t.alarmFinishedBanner,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: theme.colorScheme.error,
                                          ),
                                    ),
                                  ),
                                )
                              else if (isExpanded)
                                _buildExpandedContent(
                                  context: context,
                                  theme: theme,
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
                                  theme: theme,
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
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCollapsedContent({
    required BuildContext context,
    required ThemeData theme,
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
                style: theme.textTheme.titleMedium?.copyWith(
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.bold,
                  color: primaryTextColor,
                ),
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
            style: theme.textTheme.labelSmall?.copyWith(
              color: secondaryTextColor,
            ),
          ),
      ],
    );
  }

  Widget _buildExpandedContent({
    required BuildContext context,
    required ThemeData theme,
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
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Text(
            t.stepCurrentOfTotal(stepIndex + 1, totalSteps),
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
        ),
        const SizedBox(height: 6),

        // Step Instruction text preview
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 70),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Text(
              currentInstruction.isEmpty
                  ? 'No instruction text'
                  : currentInstruction,
              style: theme.textTheme.bodySmall?.copyWith(
                color: primaryTextColor,
                height: 1.3,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),

        // Timer Section if present
        if (displayTimer != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainer.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              children: [
                AppIcon(
                  AppIcons.timer,
                  size: AppIconSize.inline,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  _formatTimer(displayTimer.currentRemaining),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.bold,
                    color: primaryTextColor,
                  ),
                ),
                const Spacer(),
                // Play / Pause button
                InkWell(
                  onTap: () {
                    ref
                        .read(cookingProvider.notifier)
                        .toggleTimer(recipe.id, displayTimer.id);
                    HapticFeedback.lightImpact();
                  },
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    child: AppIcon(
                      displayTimer.isRunning ? AppIcons.pause : AppIcons.play,
                      selected: true,
                      size: 18,
                      color: theme.colorScheme.primary,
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
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Text(
                      t.addOneMinuteAction,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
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
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    child: AppIcon(
                      AppIcons.undo,
                      size: 15,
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
                      const AppIcon(AppIcons.back, size: 12),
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
                        size: 12,
                        color: theme.colorScheme.onPrimary,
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
    bool currentlyExpanded,
  ) {
    final nextExpanded = !currentlyExpanded;
    ref.read(cookingPipExpandedProvider.notifier).state = nextExpanded;

    final nextWidth = nextExpanded ? _cardWidthExpanded : _cardWidthCollapsed;
    final prevEstimatedHeight = currentlyExpanded ? 235.0 : 120.0;
    final nextEstimatedHeight = nextExpanded ? 235.0 : 120.0;
    final renderedBox = _cardKey.currentContext?.findRenderObject() as RenderBox?;
    final currentHeight = (renderedBox != null && renderedBox.hasSize)
        ? renderedBox.size.height + (_touchPadding * 2)
        : prevEstimatedHeight;

    final topBound = padding.top + AppSpacing.md;
    final prevBottomBound =
        (screenSize.height - padding.bottom - currentHeight - AppSpacing.md)
            .clamp(topBound, screenSize.height);
    final nextBottomBound =
        (screenSize.height - padding.bottom - nextEstimatedHeight - AppSpacing.md)
            .clamp(topBound, screenSize.height);
    const leftBound = AppSpacing.md;
    final nextRightBound = (screenSize.width - nextWidth - AppSpacing.md).clamp(
      leftBound,
      screenSize.width,
    );

    final globalOffset = ref.read(cookingPipOffsetProvider);
    final current =
        _offset ??
        globalOffset ??
        Offset(
          nextRightBound,
          (screenSize.height - currentHeight - 100).clamp(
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
