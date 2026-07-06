import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_shadows.dart';
import '../providers/cooking_provider.dart';

class CookingPipOverlay extends ConsumerStatefulWidget {
  const CookingPipOverlay({super.key});

  @override
  ConsumerState<CookingPipOverlay> createState() => _CookingPipOverlayState();
}

class _CookingPipOverlayState extends ConsumerState<CookingPipOverlay>
    with SingleTickerProviderStateMixin {
  static const double _cardWidth = 178;
  static const double _cardEstimatedHeight = 136;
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
    final state = ref.watch(cookingProvider);
    final theme = Theme.of(context);
    final isVisible = ref.watch(cookingPipVisibleProvider);
    final isCookingPageActive = ref.watch(isCookingPageActiveProvider);

    if (state.sessions.isEmpty || !isVisible || isCookingPageActive) {
      return const SizedBox.shrink();
    }

    final session = state.activeSession ?? state.sessions.values.first;
    final recipe = session.recipe;
    final isAlarmActive = session.alarmActive;

    if (isAlarmActive) {
      HapticFeedback.vibrate();
    }

    // Use global offset if set, otherwise default to bottom right
    final globalOffset = ref.watch(cookingPipOffsetProvider);
    final screenSize = MediaQuery.of(context).size;

    // Default position: above the bottom nav, with a larger drag-safe target.
    final defaultOffset = Offset(
      screenSize.width - _cardWidth - AppSpacing.lg,
      screenSize.height - 200, // Sit above floating nav bar
    );

    final currentOffset = _offset ?? globalOffset ?? defaultOffset;
    final padding = MediaQuery.of(context).padding;
    final topBound = padding.top + AppSpacing.md;
    final bottomBound =
        screenSize.height -
        padding.bottom -
        _cardEstimatedHeight -
        AppSpacing.md;
    const leftBound = AppSpacing.md;
    final rightBound = screenSize.width - _cardWidth - AppSpacing.md;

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

    return Positioned(
      left: clampedOffset.dx,
      top: clampedOffset.dy,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onPanUpdate: (details) {
          final sensitivity = isAlarmActive ? 2.85 : 2.5;
          final next = clampedOffset + (details.delta * sensitivity);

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
            // Swipe right -> previous
            nextId = ids[(currentIndex - 1 + ids.length) % ids.length];
          } else if (details.primaryVelocity! < 0) {
            // Swipe left -> next
            nextId = ids[(currentIndex + 1) % ids.length];
          } else {
            return;
          }

          ref.read(cookingProvider.notifier).setActiveSession(nextId);
        },
        onTap: () {
          if (isAlarmActive) {
            ref.read(cookingProvider.notifier).dismissAlarm(recipe.id);
          }
          // Use root router to avoid "No GoRouter found in context" when PiP is in builder stack
          ref.read(appRouterProvider).push(RouteNames.cooking, extra: recipe);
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
                  : Colors.transparent;

              final containerColor = isAlarmActive
                  ? theme.colorScheme.errorContainer.withValues(alpha: 0.94)
                  : (theme.brightness == Brightness.dark
                        ? theme.colorScheme.surfaceContainerHigh.withValues(
                            alpha: 0.92,
                          )
                        : theme.colorScheme.surface.withValues(alpha: 0.94));
              final primaryTextColor = isAlarmActive
                  ? theme.colorScheme.onErrorContainer
                  : theme.colorScheme.onSurface;
              final secondaryTextColor = isAlarmActive
                  ? theme.colorScheme.onErrorContainer
                  : theme.colorScheme.onSurfaceVariant;

              return ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    width: _cardWidth,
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
                                blurRadius: 10,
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
                          color: Colors.transparent,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    isAlarmActive
                                        ? CupertinoIcons.bell_fill
                                        : CupertinoIcons.flame_fill,
                                    size: 14,
                                    color: isAlarmActive
                                        ? theme.colorScheme.error
                                        : theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      recipe.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: primaryTextColor,
                                          ),
                                    ),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    onPressed: () {
                                      _cyclePosition(screenSize, padding);
                                    },
                                    icon: Icon(
                                      CupertinoIcons.fullscreen,
                                      size: 14,
                                      color: secondaryTextColor.withValues(
                                        alpha: 0.85,
                                      ),
                                    ),
                                  ),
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
                                      color: secondaryTextColor.withValues(
                                        alpha: 0.85,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (state.sessions.length > 1)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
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
                                            size: 10,
                                            color: secondaryTextColor
                                                .withValues(alpha: 0.8),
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
                                        final dotColor = primaryTextColor;
                                        return Container(
                                          width: 4,
                                          height: 4,
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: isMe
                                                ? dotColor
                                                : dotColor.withValues(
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
                                            size: 10,
                                            color: secondaryTextColor
                                                .withValues(alpha: 0.8),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              const SizedBox(height: 2),
                              if (isAlarmActive)
                                Center(
                                  child: Text(
                                    'ALARM!',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: theme.colorScheme.error,
                                    ),
                                  ),
                                )
                              else if (displayTimer != null) ...[
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _formatTimer(
                                        displayTimer.currentRemaining,
                                      ),
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontFamily: 'monospace',
                                            fontWeight: FontWeight.bold,
                                            color: primaryTextColor,
                                          ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => ref
                                          .read(cookingProvider.notifier)
                                          .toggleTimer(
                                            recipe.id,
                                            displayTimer.id,
                                          ),
                                      icon: Icon(
                                        displayTimer.isRunning
                                            ? CupertinoIcons.pause_fill
                                            : CupertinoIcons.play_fill,
                                        size: 16,
                                        color: primaryTextColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ] else ...[
                                Text(
                                  'Step ${session.currentStepIndex + 1}/${recipe.steps.length}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: secondaryTextColor,
                                  ),
                                ),
                              ],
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

  void _cyclePosition(Size screenSize, EdgeInsets padding) {
    final br = Offset(
      screenSize.width - _cardWidth - AppSpacing.lg,
      screenSize.height - padding.bottom - _cardEstimatedHeight - AppSpacing.lg,
    );
    final bl = Offset(
      AppSpacing.lg,
      screenSize.height - padding.bottom - _cardEstimatedHeight - AppSpacing.lg,
    );
    final tl = Offset(AppSpacing.lg, padding.top + AppSpacing.lg);
    final tr = Offset(
      screenSize.width - _cardWidth - AppSpacing.lg,
      padding.top + AppSpacing.lg,
    );

    final globalOffset = ref.read(cookingPipOffsetProvider);
    final defaultOffset = Offset(
      screenSize.width - _cardWidth - AppSpacing.lg,
      screenSize.height - 200,
    );
    final current = _offset ?? globalOffset ?? defaultOffset;

    final distBR = (current - br).distance;
    final distBL = (current - bl).distance;
    final distTL = (current - tl).distance;
    final distTR = (current - tr).distance;

    Offset nextOffset;
    if (distBR <= distBL && distBR <= distTL && distBR <= distTR) {
      nextOffset = bl;
    } else if (distBL <= distBR && distBL <= distTL && distBL <= distTR) {
      nextOffset = tl;
    } else if (distTL <= distBR && distTL <= distBL && distTL <= distTR) {
      nextOffset = tr;
    } else {
      nextOffset = br;
    }

    setState(() {
      _offset = nextOffset;
    });
    ref.read(cookingPipOffsetProvider.notifier).state = nextOffset;
    HapticFeedback.mediumImpact();
  }

  String _formatTimer(int totalSeconds) {
    final minutes = (totalSeconds / 60).floor();
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
}
