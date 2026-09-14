import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';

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
    return showDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        clipBehavior: Clip.antiAlias,
        child: ChatMuteModal(
          onMute: onMute,
          initialStepIndex: initialStepIndex,
        ),
      ),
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
    final theme = Theme.of(context);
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
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  CupertinoIcons.bell_slash_fill,
                  color: theme.colorScheme.primary,
                  size: 24,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              t.chatMuteNotifications,
              textAlign: TextAlign.center,
              style: AppTypography.title2.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              _formatExpirationText(currentStep.duration),
              textAlign: TextAlign.center,
              style: AppTypography.caption1.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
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
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.5,
                ),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    currentStep.duration == null
                        ? CupertinoIcons.infinite
                        : CupertinoIcons.timer,
                    color: theme.colorScheme.primary,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    currentStep.label,
                    style: AppTypography.headline.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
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
                      style: AppTypography.body.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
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
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.buttonRadius,
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(t.cancel),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                      backgroundColor: theme.colorScheme.primary,
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.buttonRadius,
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onMute(currentStep.duration);
                    },
                    child: Text(t.chatMute),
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
