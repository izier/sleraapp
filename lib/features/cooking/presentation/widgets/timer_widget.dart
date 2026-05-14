import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/cooking_provider.dart';
import '../../../../app/theme/tokens/app_spacing.dart';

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
      ref.read(cookingProvider.notifier).tick();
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
    final theme = Theme.of(context);

    if (state.remainingSeconds <= 0 && !state.isTimerRunning) {
      return const SizedBox.shrink();
    }

    final minutes = (state.remainingSeconds / 60).floor();
    final seconds = state.remainingSeconds % 60;
    final timeStr = '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(CupertinoIcons.timer, color: theme.colorScheme.primary),
          const SizedBox(width: AppSpacing.md),
          Text(
            timeStr,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontFamily: 'monospace',
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          IconButton.filledTonal(
            onPressed: () => ref.read(cookingProvider.notifier).toggleTimer(),
            icon: Icon(state.isTimerRunning ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill),
          ),
        ],
      ),
    );
  }
}
