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

    // Default position: 100px from bottom, AppSpacing.lg from right
    final defaultOffset = Offset(
      screenSize.width - 170 - AppSpacing.lg,
      screenSize.height - 200, // Sit above floating nav bar
    );

    final currentOffset = _offset ?? globalOffset ?? defaultOffset;

    final activeTimer = session.timers.cast<StepTimer?>().firstWhere(
      (t) => t?.isRunning == true,
      orElse: () => null,
    );
    final displayTimer =
        activeTimer ??
        (session.timers.isNotEmpty ? session.timers.first : null);

    return Positioned(
      left: currentOffset.dx,
      top: currentOffset.dy,
      child: GestureDetector(
        onPanUpdate: (details) {
          final padding = MediaQuery.of(context).padding;
          // Increased sensitivity (1.5x) for smoother release build feel
          final next = currentOffset + (details.delta * 1.5);

          // Enforce strict boundaries based on screen size and system padding
          final topBound = padding.top + AppSpacing.md;
          final bottomBound =
              screenSize.height -
              padding.bottom -
              160; // sits comfortably above navigation
          const leftBound = AppSpacing.md;
          final rightBound =
              screenSize.width -
              170 -
              AppSpacing.md; // 170 is width of the PiP container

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
        child: AnimatedBuilder(
          animation: _alarmController,
          builder: (context, child) {
            final flashColor = isAlarmActive
                ? theme.colorScheme.error.withValues(
                    alpha: _alarmController.value * 0.5,
                  )
                : Colors.transparent;

            final containerColor = isAlarmActive
                ? theme.colorScheme.errorContainer.withValues(alpha: 0.9)
                : (theme.brightness == Brightness.dark
                      ? theme.colorScheme.surfaceContainerHigh.withValues(
                          alpha: 0.7,
                        )
                      : theme.colorScheme.primaryContainer.withValues(
                          alpha: 0.8,
                        ));

            return ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  width: 170,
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
                          : theme.colorScheme.primary.withValues(alpha: 0.2),
                      width: isAlarmActive ? 2 : 1,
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
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: isAlarmActive
                                          ? theme.colorScheme.onErrorContainer
                                          : (theme.brightness == Brightness.dark
                                                ? theme.colorScheme.onSurface
                                                : theme
                                                      .colorScheme
                                                      .onPrimaryContainer),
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
                                    color:
                                        (isAlarmActive
                                                ? theme
                                                      .colorScheme
                                                      .onErrorContainer
                                                : (theme.brightness ==
                                                          Brightness.dark
                                                      ? theme
                                                            .colorScheme
                                                            .onSurfaceVariant
                                                      : theme
                                                            .colorScheme
                                                            .onPrimaryContainer))
                                            .withValues(alpha: 0.7),
                                  ),
                                ),
                              ],
                            ),
                            if (state.sessions.length > 1)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(
                                    state.sessions.length,
                                    (index) {
                                      final isMe =
                                          state.sessions.keys.elementAt(
                                            index,
                                          ) ==
                                          recipe.id;
                                      final dotColor = isAlarmActive
                                          ? theme.colorScheme.onErrorContainer
                                          : (theme.brightness == Brightness.dark
                                                ? theme.colorScheme.onSurface
                                                : theme
                                                      .colorScheme
                                                      .onPrimaryContainer);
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
                                              : dotColor.withValues(alpha: 0.3),
                                        ),
                                      );
                                    },
                                  ),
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
                                    _formatTimer(displayTimer.remaining),
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          fontFamily: 'monospace',
                                          fontWeight: FontWeight.bold,
                                          color:
                                              theme.brightness ==
                                                  Brightness.dark
                                              ? theme.colorScheme.onSurface
                                              : theme
                                                    .colorScheme
                                                    .onPrimaryContainer,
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
                                      color: theme.brightness == Brightness.dark
                                          ? theme.colorScheme.onSurface
                                          : theme
                                                .colorScheme
                                                .onPrimaryContainer,
                                    ),
                                  ),
                                ],
                              ),
                            ] else ...[
                              Text(
                                'Step ${session.currentStepIndex + 1}/${recipe.steps.length}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.brightness == Brightness.dark
                                      ? theme.colorScheme.onSurfaceVariant
                                      : theme.colorScheme.onPrimaryContainer,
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
    );
  }

  String _formatTimer(int totalSeconds) {
    final minutes = (totalSeconds / 60).floor();
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
}
