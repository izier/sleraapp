import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_shadows.dart';
import '../providers/cooking_provider.dart';

class CookingPipOverlay extends ConsumerStatefulWidget {
  const CookingPipOverlay({super.key});

  @override
  ConsumerState<CookingPipOverlay> createState() => _CookingPipOverlayState();
}

class _CookingPipOverlayState extends ConsumerState<CookingPipOverlay> {
  Offset? _offset;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(cookingProvider);
    final theme = Theme.of(context);
    final isVisible = ref.watch(cookingPipVisibleProvider);
    final isCookingPageActive = ref.watch(isCookingPageActiveProvider);

    if (state.recipe == null || !isVisible || isCookingPageActive) return const SizedBox.shrink();

    // Use global offset if set, otherwise default to bottom right
    final globalOffset = ref.watch(cookingPipOffsetProvider);
    final screenSize = MediaQuery.of(context).size;
    
    // Default position: 100px from bottom, AppSpacing.lg from right
    final defaultOffset = Offset(
      screenSize.width - 160 - AppSpacing.lg,
      screenSize.height - 180, // Sit above floating nav bar
    );

    final currentOffset = _offset ?? globalOffset ?? defaultOffset;

    final activeTimer = state.timers.cast<StepTimer?>().firstWhere((t) => t?.isRunning == true, orElse: () => null);
    final displayTimer = activeTimer ?? (state.timers.isNotEmpty ? state.timers.first : null);

    return Positioned(
      left: currentOffset.dx,
      top: currentOffset.dy,
      child: GestureDetector(
        onPanUpdate: (details) {
          _offset = currentOffset + details.delta;
          ref.read(cookingPipOffsetProvider.notifier).state = _offset;
        },
        onTap: () => context.push(RouteNames.cooking, extra: state.recipe),
        child: Container(
          width: 170,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            boxShadow: AppShadows.modal,
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
          ),
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(CupertinoIcons.flame_fill, size: 14, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        state.recipe!.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      onPressed: () => ref.read(cookingPipVisibleProvider.notifier).state = false,
                      icon: const Icon(CupertinoIcons.xmark_circle, size: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                if (displayTimer != null) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatTimer(displayTimer.remaining),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => ref.read(cookingProvider.notifier).toggleTimer(displayTimer.id),
                        icon: Icon(
                          displayTimer.isRunning ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill,
                          size: 16,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  Text(
                    'Step ${state.currentStepIndex + 1}/${state.recipe!.steps.length}',
                    style: theme.textTheme.labelSmall,
                  ),
                ],
              ],
            ),
          ),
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
