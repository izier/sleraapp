import 'dart:ui';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_shadows.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../providers/cooking_provider.dart';
import 'package:slera/app/theme/tokens/app_colors.dart';

class CookingPipOverlay extends ConsumerStatefulWidget {
  const CookingPipOverlay({super.key});

  @override
  ConsumerState<CookingPipOverlay> createState() => _CookingPipOverlayState();
}

class _CookingPipOverlayState extends ConsumerState<CookingPipOverlay>
    with SingleTickerProviderStateMixin {
  static const double _cardWidthCollapsed = 184;
  static const double _cardWidthExpanded = 300;
  static const double _touchPadding = AppSpacing.sm;

  Offset? _offset;
  late final AnimationController _alarmController;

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
      return const SizedBox.shrink();
    }

    final session = state.activeSession ?? state.sessions.values.first;
    final recipe = session.recipe;
    final isAlarmActive = session.alarmActive;

    if (isAlarmActive) {
      HapticFeedback.vibrate();
    }

    final cardWidth = isExpanded ? _cardWidthExpanded : _cardWidthCollapsed;
    final estimatedHeight = isExpanded ? 270.0 : 140.0;

    final globalOffset = ref.watch(cookingPipOffsetProvider);
    final screenSize = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);

    final defaultOffset = Offset(
      screenSize.width - cardWidth - AppSpacing.lg,
      screenSize.height - estimatedHeight - 100,
    );

    final currentOffset = _offset ?? globalOffset ?? defaultOffset;

    final topBound = padding.top + AppSpacing.md;
    final bottomBound =
        (screenSize.height - padding.bottom - estimatedHeight - AppSpacing.md)
            .clamp(topBound, screenSize.height);
    const leftBound = AppSpacing.md;
    final rightBound = (screenSize.width - cardWidth - AppSpacing.md).clamp(
      leftBound,
      screenSize.width,
    );

    final clampedOffset = Offset(
      currentOffset.dx.clamp(leftBound, rightBound),
      currentOffset.dy.clamp(topBound, bottomBound),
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

    return Positioned(
      left: clampedOffset.dx,
      top: clampedOffset.dy,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onPanUpdate: (details) {
          final next = clampedOffset + details.delta;

          setState(() {
            _offset = Offset(
              next.dx.clamp(leftBound, rightBound),
              next.dy.clamp(topBound, bottomBound),
            );
          });
        },
        onPanEnd: (_) {
          if (_offset != null) {
            ref.read(cookingPipOffsetProvider.notifier).state = _offset;
          }
        },
        onPanCancel: () {
          if (_offset != null) {
            ref.read(cookingPipOffsetProvider.notifier).state = _offset;
          }
        },
        onHorizontalDragEnd: (details) {
          if (state.sessions.length <= 1) return;

          final ids = state.sessions.keys.toList();
          final currentIndex = ids.indexOf(recipe.id);

          String nextId;
          if (details.primaryVelocity! > 0) {
            nextId = ids[(currentIndex - 1 + ids.length) % ids.length];
          } else if (details.primaryVelocity! < 0) {
            nextId = ids[(currentIndex + 1) % ids.length];
          } else {
            return;
          }

          ref.read(cookingProvider.notifier).setActiveSession(nextId);
        },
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
                                  Icon(
                                    isAlarmActive
                                        ? CupertinoIcons.bell_fill
                                        : CupertinoIcons.flame_fill,
                                    size: 15,
                                    color: isAlarmActive
                                        ? theme.colorScheme.error
                                        : theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: 6),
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
                                    onPressed: () {
                                      _toggleExpand(
                                        screenSize,
                                        padding,
                                        isExpanded,
                                      );
                                    },
                                    icon: Icon(
                                      isExpanded
                                          ? CupertinoIcons
                                                .arrow_down_right_arrow_up_left
                                          : CupertinoIcons
                                                .arrow_up_left_arrow_down_right,
                                      size: 15,
                                      color: secondaryTextColor,
                                      semanticLabel:
                                          isExpanded ? 'Collapse' : 'Expand',
                                    ),
                                  ),
                                  // Fullscreen button
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    onPressed: () => _openCookingPage(recipe),
                                    icon: Icon(
                                      CupertinoIcons.fullscreen,
                                      size: 15,
                                      color: secondaryTextColor,
                                      semanticLabel: t.openCookingModeTooltip,
                                    ),
                                  ),
                                  // Close PiP button
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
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
                                    icon: Icon(
                                      CupertinoIcons.xmark_circle,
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
                                            horizontal: 4,
                                          ),
                                          child: Icon(
                                            CupertinoIcons.chevron_left,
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
                                            horizontal: 4,
                                          ),
                                          child: Icon(
                                            CupertinoIcons.chevron_right,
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
                icon: Icon(
                  displayTimer.isRunning
                      ? CupertinoIcons.pause_fill
                      : CupertinoIcons.play_fill,
                  size: 16,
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
                Icon(
                  CupertinoIcons.timer,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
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
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      displayTimer.isRunning
                          ? CupertinoIcons.pause_fill
                          : CupertinoIcons.play_fill,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                // +1 Min button
                InkWell(
                  onTap: () {
                    ref
                        .read(cookingProvider.notifier)
                        .addTimeToTimer(recipe.id, displayTimer.id, 60);
                    HapticFeedback.lightImpact();
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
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
                const SizedBox(width: 6),
                // Reset button
                InkWell(
                  onTap: () {
                    ref
                        .read(cookingProvider.notifier)
                        .resetTimer(recipe.id, displayTimer.id);
                    HapticFeedback.lightImpact();
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      CupertinoIcons.arrow_counterclockwise,
                      size: 15,
                      color: secondaryTextColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],

        // Navigation Controls Bar
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Previous Step Button
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                visualDensity: VisualDensity.compact,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: stepIndex > 0
                  ? () {
                      ref
                          .read(cookingProvider.notifier)
                          .previousStep(recipe.id);
                      HapticFeedback.lightImpact();
                    }
                  : null,
              icon: const Icon(CupertinoIcons.chevron_left, size: 12),
              label: Text(t.prevStepAction, style: AppTypography.caption2),
            ),

            // Open Full Mode
            TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                visualDensity: VisualDensity.compact,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => _openCookingPage(recipe),
              child: Text(t.fullViewAction, style: AppTypography.caption2),
            ),

            // Next Step Button
            FilledButton.icon(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                visualDensity: VisualDensity.compact,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: stepIndex < totalSteps - 1
                  ? () {
                      ref.read(cookingProvider.notifier).nextStep(recipe.id);
                      HapticFeedback.lightImpact();
                    }
                  : () => _openCookingPage(recipe),
              icon: Icon(
                stepIndex < totalSteps - 1
                    ? CupertinoIcons.chevron_right
                    : CupertinoIcons.check_mark,
                size: 12,
              ),
              label: Text(
                stepIndex < totalSteps - 1 ? t.nextStep : t.finish,
                style: AppTypography.caption2.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _toggleExpand(
    Size screenSize,
    EdgeInsets padding,
    bool currentlyExpanded,
  ) {
    final nextExpanded = !currentlyExpanded;
    ref.read(cookingPipExpandedProvider.notifier).state = nextExpanded;

    final nextWidth = nextExpanded ? _cardWidthExpanded : _cardWidthCollapsed;
    final estimatedHeight = nextExpanded ? 270.0 : 140.0;

    final globalOffset = ref.read(cookingPipOffsetProvider);
    final current =
        _offset ??
        globalOffset ??
        Offset(screenSize.width - 200, screenSize.height - 200);

    final topBound = padding.top + AppSpacing.md;
    final bottomBound =
        (screenSize.height - padding.bottom - estimatedHeight - AppSpacing.md)
            .clamp(topBound, screenSize.height);
    const leftBound = AppSpacing.md;
    final rightBound = (screenSize.width - nextWidth - AppSpacing.md).clamp(
      leftBound,
      screenSize.width,
    );

    final nextOffset = Offset(
      current.dx.clamp(leftBound, rightBound),
      current.dy.clamp(topBound, bottomBound),
    );

    setState(() {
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
