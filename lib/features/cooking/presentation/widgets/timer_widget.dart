import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/cooking_provider.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_radius.dart';

class CookingTimer extends ConsumerStatefulWidget {
  const CookingTimer({super.key});

  @override
  ConsumerState<CookingTimer> createState() => _CookingTimerState();
}

class _CookingTimerState extends ConsumerState<CookingTimer> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        ref.read(cookingProvider.notifier).tick();
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(cookingProvider);
    
    if (state.timers.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: state.timers.map((timer) => _IndividualTimer(timer: timer)).toList(),
    );
  }
}

class _IndividualTimer extends ConsumerWidget {
  const _IndividualTimer({required this.timer});
  final StepTimer timer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final minutes = (timer.remaining / 60).floor();
    final seconds = timer.remaining % 60;
    final timeStr = '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(CupertinoIcons.timer, color: theme.colorScheme.primary, size: 20),
            const SizedBox(width: AppSpacing.md),
            Text(
              timeStr,
              style: theme.textTheme.titleLarge?.copyWith(
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            IconButton.filledTonal(
              visualDensity: VisualDensity.compact,
              onPressed: () => ref.read(cookingProvider.notifier).toggleTimer(timer.id),
              icon: Icon(
                timer.isRunning ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill,
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
