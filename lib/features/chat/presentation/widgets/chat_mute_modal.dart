import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/ds/slera_liquid_glass.dart';

class MuteStep {
  const MuteStep({
    required this.label,
    required this.duration,
    required this.description,
  });

  final String label;
  final Duration? duration;
  final String description;
}

const List<MuteStep> kMuteSteps = [
  MuteStep(
    label: '15 Minutes',
    duration: Duration(minutes: 15),
    description: 'Mute for 15 minutes',
  ),
  MuteStep(
    label: '30 Minutes',
    duration: Duration(minutes: 30),
    description: 'Mute for 30 minutes',
  ),
  MuteStep(
    label: '1 Hour',
    duration: Duration(hours: 1),
    description: 'Mute for 1 hour',
  ),
  MuteStep(
    label: '2 Hours',
    duration: Duration(hours: 2),
    description: 'Mute for 2 hours',
  ),
  MuteStep(
    label: '3 Hours',
    duration: Duration(hours: 3),
    description: 'Mute for 3 hours',
  ),
  MuteStep(
    label: '4 Hours',
    duration: Duration(hours: 4),
    description: 'Mute for 4 hours',
  ),
  MuteStep(
    label: '8 Hours',
    duration: Duration(hours: 8),
    description: 'Mute for 8 hours',
  ),
  MuteStep(
    label: '12 Hours',
    duration: Duration(hours: 12),
    description: 'Mute for 12 hours',
  ),
  MuteStep(
    label: '1 Day',
    duration: Duration(days: 1),
    description: 'Mute for 24 hours',
  ),
  MuteStep(
    label: '2 Days',
    duration: Duration(days: 2),
    description: 'Mute for 2 days',
  ),
  MuteStep(
    label: '3 Days',
    duration: Duration(days: 3),
    description: 'Mute for 3 days',
  ),
  MuteStep(
    label: '1 Week',
    duration: Duration(days: 7),
    description: 'Mute for 7 days',
  ),
  MuteStep(
    label: '2 Weeks',
    duration: Duration(days: 14),
    description: 'Mute for 14 days',
  ),
  MuteStep(
    label: '1 Month',
    duration: Duration(days: 30),
    description: 'Mute for 1 month',
  ),
  MuteStep(
    label: '2 Months',
    duration: Duration(days: 60),
    description: 'Mute for 2 months',
  ),
  MuteStep(
    label: '3 Months',
    duration: Duration(days: 90),
    description: 'Mute for 3 months',
  ),
  MuteStep(
    label: 'Forever',
    duration: null,
    description: 'Until you turn it back on',
  ),
];

/// Centered modal dialog with a discrete slider and wheel picker for muting notifications.
class ChatMuteModal extends StatefulWidget {
  const ChatMuteModal({
    super.key,
    required this.onMute,
    this.initialStepIndex = 6, // 8 Hours by default
  });

  final void Function(Duration? duration) onMute;
  final int initialStepIndex;

  static Future<void> show(
    BuildContext context, {
    required void Function(Duration? duration) onMute,
    int initialStepIndex = 6,
  }) {
    final reduceMotion = AppAnimations.isReducedMotion(context);
    return showGeneralDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: AppColors.black.withValues(alpha: 0.40),
      transitionDuration: reduceMotion ? Duration.zero : AppAnimations.medium,
      pageBuilder: (ctx, _, _) {
        return Dialog(
          backgroundColor: AppColors.transparent,
          surfaceTintColor: AppColors.transparent,
          elevation: 0,
          child: SleraLiquidGlass(
            borderRadius: BorderRadius.circular(AppRadius.sheet),
            child: ChatMuteModal(
              onMute: onMute,
              initialStepIndex: initialStepIndex,
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, _, dialogChild) {
        if (reduceMotion) return dialogChild;
        final curved = CurvedAnimation(
          parent: animation,
          curve: AppAnimations.springCurve,
          reverseCurve: AppAnimations.exit,
        );
        return ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          child: dialogChild,
        );
      },
    );
  }

  @override
  State<ChatMuteModal> createState() => _ChatMuteModalState();
}

class _ChatMuteModalState extends State<ChatMuteModal> {
  late int _currentIndex;
  late final FixedExtentScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialStepIndex.clamp(0, kMuteSteps.length - 1);
    _scrollController = FixedExtentScrollController(initialItem: _currentIndex);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onStepChanged(int newIndex) {
    if (newIndex != _currentIndex &&
        newIndex >= 0 &&
        newIndex < kMuteSteps.length) {
      HapticFeedback.selectionClick();
      setState(() {
        _currentIndex = newIndex;
      });
    }
  }

  String _formatExpirationText(Duration? duration) {
    if (duration == null) {
      return 'Muted until you turn it back on';
    }
    final until = DateTime.now().add(duration);
    final isToday =
        until.day == DateTime.now().day &&
        until.month == DateTime.now().month &&
        until.year == DateTime.now().year;

    if (isToday) {
      return 'Muted until today at ${DateFormat.jm().format(until)}';
    } else if (duration.inDays <= 7) {
      return 'Muted until ${DateFormat.E().format(until)} at ${DateFormat.jm().format(until)}';
    } else {
      return 'Muted until ${DateFormat.MMMd().format(until)}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final currentStep = kMuteSteps[_currentIndex];

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Icon & Header
            Center(
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: ext.tonalBg,
                  shape: BoxShape.circle,
                ),
                child: AppIcon(
                  AppIcons.bellSlash,
                  selected: true,
                  color: ext.primaryText,
                  size: AppIconSize.nav,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              t.chatMuteNotifications,
              textAlign: TextAlign.center,
              style: AppTypography.title3Emphasized.copyWith(
                color: ext.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              _formatExpirationText(currentStep.duration),
              textAlign: TextAlign.center,
              style: AppTypography.caption1.copyWith(
                color: ext.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Active Duration Banner
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: ext.tonalBg,
                borderRadius: AppRadius.mdRadius,
                border: Border.all(
                  color: ext.tonalBorder,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  currentStep.duration == null
                      ? AppIcon(
                          AppIcons.infinite,
                          color: ext.primaryText,
                          size: AppIconSize.control,
                        )
                      : AppIcon(
                          AppIcons.timer,
                          color: ext.primaryText,
                          size: AppIconSize.control,
                        ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    currentStep.label,
                    style: AppTypography.headline.copyWith(
                      color: ext.primaryText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Wheel duration picker (matching recipe step timer)
            SizedBox(
              height: 140,
              child: CupertinoPicker(
                scrollController: _scrollController,
                itemExtent: 36,
                magnification: 1.15,
                useMagnifier: true,
                onSelectedItemChanged: (index) => _onStepChanged(index),
                children: kMuteSteps.map((step) {
                  return Center(
                    child: Text(
                      step.label,
                      style: AppTypography.bodyEmphasized.copyWith(
                        color: ext.textPrimary,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: AppSpacing.lg),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: SleraButton.outlined(
                    width: double.infinity,
                    label: t.cancel,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: SleraButton.filled(
                    width: double.infinity,
                    label: t.chatMute,
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onMute(currentStep.duration);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
