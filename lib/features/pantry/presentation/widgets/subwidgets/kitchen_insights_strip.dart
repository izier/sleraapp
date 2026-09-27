import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../domain/entities/pantry_line.dart';
import 'household_food_economy_card.dart';
import 'pantry_leftovers_shelf.dart';
import 'pantry_pulse_card.dart';
import 'pantry_ready_to_cook_shelf.dart';
import 'receipt_inbox_banner.dart';

class KitchenInsightsStrip extends StatefulWidget {
  const KitchenInsightsStrip({
    super.key,
    required this.leftovers,
    required this.onEatOneServing,
    required this.onFinishAll,
    required this.onDiscardLeftovers,
    this.pulseCandidate,
    this.pulseCandidatesCount = 0,
    this.onStillHave,
    this.onRunningLow,
    this.onAllGone,
    this.onDismissPulse,
  });

  final List<PantryLine> leftovers;
  final ValueChanged<PantryLine> onEatOneServing;
  final ValueChanged<PantryLine> onFinishAll;
  final ValueChanged<PantryLine> onDiscardLeftovers;

  final PantryLine? pulseCandidate;
  final int pulseCandidatesCount;
  final VoidCallback? onStillHave;
  final VoidCallback? onRunningLow;
  final VoidCallback? onAllGone;
  final VoidCallback? onDismissPulse;

  @override
  State<KitchenInsightsStrip> createState() => _KitchenInsightsStripState();
}

class _KitchenInsightsStripState extends State<KitchenInsightsStrip> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final hasLeftovers = widget.leftovers.isNotEmpty;
    final hasPulse = widget.pulseCandidate != null;

    // Total insight signals
    int insightCount = 0;
    if (hasLeftovers) insightCount++;
    if (hasPulse) insightCount++;
    // Economy and ready to cook are standing insights
    insightCount += 2;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header summary bar
            InkWell(
              onTap: () => setState(() => _isExpanded = !_isExpanded),
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      decoration: BoxDecoration(
                        color: AppColors.secondary.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        CupertinoIcons.sparkles,
                        color: AppColors.secondary,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                t.kitchenInsightsTitle,
                                style: AppTypography.subheadline.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(AppRadius.full),
                                ),
                                child: Text(
                                  '$insightCount',
                                  style: AppTypography.caption2.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                if (hasLeftovers)
                                  _MiniPill(
                                    label: '${widget.leftovers.length} ${t.categoryOther}',
                                    icon: CupertinoIcons.tray_full,
                                    color: AppColors.warning,
                                  ),
                                if (hasPulse)
                                  _MiniPill(
                                    label: widget.pulseCandidate!.displayName,
                                    icon: CupertinoIcons.hourglass,
                                    color: AppColors.info,
                                  ),
                                _MiniPill(
                                  label: t.pantryEconomyTitle,
                                  icon: CupertinoIcons.money_dollar_circle,
                                  color: AppColors.success,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      _isExpanded
                          ? CupertinoIcons.chevron_up
                          : CupertinoIcons.chevron_down,
                      size: 16,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
            // Expanded content with smooth animation
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 250),
              crossFadeState: _isExpanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              firstChild: const SizedBox.shrink(),
              secondChild: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.sm,
                  0,
                  AppSpacing.sm,
                  AppSpacing.sm,
                ),
                child: Column(
                  children: [
                    const Divider(height: 1),
                    const SizedBox(height: AppSpacing.sm),
                    if (hasLeftovers)
                      PantryLeftoversShelf(
                        leftovers: widget.leftovers,
                        onEatOneServing: widget.onEatOneServing,
                        onFinishAll: widget.onFinishAll,
                        onDiscard: widget.onDiscardLeftovers,
                      ),
                    if (hasPulse)
                      PantryPulseCard(
                        item: widget.pulseCandidate!,
                        currentIndex: 1,
                        totalCount: widget.pulseCandidatesCount,
                        onStillHave: widget.onStillHave ?? () {},
                        onRunningLow: widget.onRunningLow ?? () {},
                        onAllGone: widget.onAllGone ?? () {},
                        onDismiss: widget.onDismissPulse ?? () {},
                      ),
                    const ReceiptInboxBanner(),
                    const HouseholdFoodEconomyCard(),
                    const PantryReadyToCookShelf(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: AppSpacing.xs),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: AppTypography.caption2.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
