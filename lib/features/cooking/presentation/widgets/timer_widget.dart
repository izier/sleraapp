import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../providers/cooking_provider.dart';
import '../../../../l10n/app_localizations.dart';

class CookingTimer extends ConsumerStatefulWidget {
  const CookingTimer({super.key, required this.recipeId});
  final String recipeId;

  @override
  ConsumerState<CookingTimer> createState() => _CookingTimerState();
}

class _CookingTimerState extends ConsumerState<CookingTimer> {
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(cookingProvider);
    final session = state.sessions[widget.recipeId];
    final t = AppLocalizations.of(context)!;

    if (session == null) {
      return const SizedBox.shrink();
    }

    if (session.timers.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Align(
          alignment: Alignment.centerLeft,
          child: _AddTimerChip(recipeId: widget.recipeId, t: t, showLabel: true),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ...session.timers.map(
            (timer) => _IndividualTimer(
              recipeId: widget.recipeId,
              timer: timer,
              t: t,
              isAlarmActive: session.alarmActive,
              canRemove: session.timers.length > 1 || timer.id.startsWith('custom_'),
            ),
          ),
          _AddTimerChip(recipeId: widget.recipeId, t: t),
        ],
      ),
    );
  }
}

class _AddTimerChip extends ConsumerWidget {
  const _AddTimerChip({
    required this.recipeId,
    required this.t,
    this.showLabel = false,
  });
  final String recipeId;
  final AppLocalizations t;
  final bool showLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ext = AppThemeExtension.of(context);
    void openPicker() {
      int h = 0;
      int m = 5;
      int s = 0;
      AdaptiveDialog.show(
        context,
        title: t.customTimer,
        contentWidget: SizedBox(
          height: 150,
          child: Row(
            children: [
              _TimerColumn(
                initialItem: h,
                itemCount: 24,
                label: 'h',
                onSelectedItemChanged: (v) => h = v,
              ),
              _TimerColumn(
                initialItem: m,
                itemCount: 60,
                label: 'm',
                onSelectedItemChanged: (v) => m = v,
              ),
              _TimerColumn(
                initialItem: s,
                itemCount: 60,
                label: 's',
                onSelectedItemChanged: (v) => s = v,
              ),
            ],
          ),
        ),
        actions: [
          AdaptiveDialogAction(
            onPressed: () => Navigator.pop(context),
            child: Text(t.cancel),
          ),
          AdaptiveDialogAction(
            isDefault: true,
            onPressed: () {
              final totalSeconds = (h * 3600) + (m * 60) + s;
              if (totalSeconds > 0) {
                ref
                    .read(cookingProvider.notifier)
                    .addCustomTimer(recipeId, totalSeconds);
              }
              Navigator.pop(context);
            },
            child: Text(t.save),
          ),
        ],
      );
    }

    if (showLabel) {
      return SleraButton.tonal(
        size: SleraButtonSize.small,
        icon: const AppIcon(AppIcons.timer, size: AppIconSize.inline),
        label: t.customTimer,
        onPressed: openPicker,
      );
    }

    return SleraIconButton.tonal(
      size: SleraIconButtonSize.small,
      appIcon: AppIcons.add,
      tooltip: t.customTimer,
      color: ext.surfaceAltColor,
      onPressed: openPicker,
    );
  }
}

class _IndividualTimer extends ConsumerWidget {
  const _IndividualTimer({
    required this.recipeId,
    required this.timer,
    required this.t,
    required this.isAlarmActive,
    required this.canRemove,
  });
  final String recipeId;
  final StepTimer timer;
  final AppLocalizations t;
  final bool isAlarmActive;
  final bool canRemove;

  static final RegExp _stepIdRegex = RegExp(r'^step_(\d+)_timer_');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ext = AppThemeExtension.of(context);
    final remaining = timer.currentRemaining;
    final minutes = (remaining / 60).floor();
    final seconds = remaining % 60;
    final timeStr =
        '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';

    final isTriggered = isAlarmActive && remaining == 0;
    final stepMatch = _stepIdRegex.firstMatch(timer.id);
    final isId = Localizations.localeOf(context).languageCode.startsWith('id');
    final stepLabel = stepMatch != null
        ? '${isId ? 'Langkah' : 'Step'} ${int.parse(stepMatch.group(1)!) + 1}'
        : null;

    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.only(right: AppSpacing.sm),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: isTriggered ? AppColors.error : ext.tonalBg,
            borderRadius: AppRadius.lgRadius,
            border: Border.all(
              color: isTriggered ? AppColors.error : ext.tonalBorder,
              width: isTriggered ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(
                isTriggered ? AppIcons.bell : AppIcons.timer,
                selected: isTriggered,
                color: isTriggered ? AppColors.textOnPrimary : ext.primaryText,
                size: AppIconSize.control,
              ),
              const SizedBox(width: AppSpacing.sm),
              GestureDetector(
                onTap: () => _showCustomTimerDialog(context, ref),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (stepLabel != null)
                      Text(
                        stepLabel,
                        style: AppTypography.caption2.copyWith(
                          color: isTriggered
                              ? AppColors.textOnPrimary.withValues(alpha: 0.85)
                              : ext.textSecondary,
                        ),
                      ),
                    Text(
                      timeStr,
                      style: AppTypography.title3Emphasized
                          .tabularFigures()
                          .copyWith(
                            color: isTriggered
                                ? AppColors.textOnPrimary
                                : ext.primaryText,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (isTriggered)
                SleraButton.filled(
                  size: SleraButtonSize.small,
                  icon: const AppIcon(
                    AppIcons.bellSlash,
                    selected: true,
                    size: AppIconSize.inline,
                    color: AppColors.error,
                  ),
                  label: t.dismissAlarm,
                  backgroundColor: AppColors.textOnPrimary,
                  foregroundColor: AppColors.error,
                  onPressed: () =>
                      ref.read(cookingProvider.notifier).dismissAlarm(recipeId),
                )
              else ...[
                SleraIconButton.tonal(
                  size: SleraIconButtonSize.small,
                  appIcon: timer.isRunning ? AppIcons.pause : AppIcons.play,
                  selected: true,
                  onPressed: () => ref
                      .read(cookingProvider.notifier)
                      .toggleTimer(recipeId, timer.id),
                ),
                const SizedBox(width: AppSpacing.xs),
                SleraIconButton.ghost(
                  size: SleraIconButtonSize.small,
                  appIcon: AppIcons.refresh,
                  onPressed: () => ref
                      .read(cookingProvider.notifier)
                      .resetTimer(recipeId, timer.id),
                ),
                if (canRemove) ...[
                  const SizedBox(width: AppSpacing.xxs),
                  SleraIconButton.ghost(
                    size: SleraIconButtonSize.small,
                    appIcon: AppIcons.close,
                    onPressed: () => ref
                        .read(cookingProvider.notifier)
                        .removeTimer(recipeId, timer.id),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showCustomTimerDialog(BuildContext context, WidgetRef ref) {
    final remaining = timer.currentRemaining;
    int h = (remaining / 3600).floor();
    int m = (remaining % 3600 / 60).floor();
    int s = remaining % 60;

    AdaptiveDialog.show(
      context,
      title: t.customTimer,
      contentWidget: SizedBox(
        height: 150,
        child: Row(
          children: [
            _TimerColumn(
              initialItem: h,
              itemCount: 24,
              label: 'h',
              onSelectedItemChanged: (v) => h = v,
            ),
            _TimerColumn(
              initialItem: m,
              itemCount: 60,
              label: 'm',
              onSelectedItemChanged: (v) => m = v,
            ),
            _TimerColumn(
              initialItem: s,
              itemCount: 60,
              label: 's',
              onSelectedItemChanged: (v) => s = v,
            ),
          ],
        ),
      ),
      actions: [
        AdaptiveDialogAction(
          onPressed: () => Navigator.pop(context),
          child: Text(t.cancel),
        ),
        AdaptiveDialogAction(
          isDefault: true,
          onPressed: () {
            final totalSeconds = (h * 3600) + (m * 60) + s;
            ref
                .read(cookingProvider.notifier)
                .setTimer(recipeId, timer.id, totalSeconds);
            Navigator.pop(context);
          },
          child: Text(t.save),
        ),
      ],
    );
  }
}

class _TimerColumn extends StatefulWidget {
  const _TimerColumn({
    required this.initialItem,
    required this.itemCount,
    required this.label,
    required this.onSelectedItemChanged,
  });
  final int initialItem;
  final int itemCount;
  final String label;
  final ValueChanged<int> onSelectedItemChanged;

  @override
  State<_TimerColumn> createState() => _TimerColumnState();
}

class _TimerColumnState extends State<_TimerColumn> {
  late final FixedExtentScrollController _controller;

  @override
  void initState() {
    super.initState();
    _controller = FixedExtentScrollController(initialItem: widget.initialItem);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return Expanded(
      child: CupertinoPicker.builder(
        scrollController: _controller,
        itemExtent: 36,
        magnification: 1.08,
        useMagnifier: true,
        onSelectedItemChanged: widget.onSelectedItemChanged,
        childCount: widget.itemCount,
        itemBuilder: (context, index) {
          return Center(
            child: Text(
              '$index ${widget.label}',
              style: AppTypography.headline
                  .tabularFigures()
                  .copyWith(color: ext.textPrimary),
            ),
          );
        },
      ),
    );
  }
}
