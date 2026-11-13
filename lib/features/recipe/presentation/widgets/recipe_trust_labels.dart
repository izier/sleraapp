import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/recipe.dart';
import '../../domain/services/recipe_trust_signals.dart';

class RecipeTrustLabels extends StatelessWidget {
  const RecipeTrustLabels({
    super.key,
    required this.recipe,
    this.maxLabels,
    this.compact = false,
  });

  final Recipe recipe;
  final int? maxLabels;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final signals = RecipeTrustSignals.forRecipe(recipe);
    final visibleSignals = maxLabels == null
        ? signals
        : signals.take(maxLabels!).toList();
    if (visibleSignals.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: visibleSignals.map((signal) {
        return _RecipeTrustChip(signal: signal, compact: compact);
      }).toList(),
    );
  }
}

class _RecipeTrustChip extends StatelessWidget {
  const _RecipeTrustChip({required this.signal, required this.compact});

  final RecipeTrustSignal signal;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final color = _color(theme);

    return Container(
      constraints: BoxConstraints(maxWidth: compact ? 116 : 180),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.xs),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon, size: compact ? 11 : 13, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              _label(t),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption2Emphasized.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }

  IconData get _icon {
    return switch (signal) {
      RecipeTrustSignal.creator => CupertinoIcons.person_crop_circle,
      RecipeTrustSignal.imported => CupertinoIcons.square_arrow_down,
      RecipeTrustSignal.aiVariation => CupertinoIcons.sparkles,
      RecipeTrustSignal.sourceLinked => CupertinoIcons.link,
      RecipeTrustSignal.publicRecipe => CupertinoIcons.globe,
    };
  }

  Color _color(ThemeData theme) {
    return switch (signal) {
      RecipeTrustSignal.creator => theme.colorScheme.primary,
      RecipeTrustSignal.imported => theme.colorScheme.tertiary,
      RecipeTrustSignal.aiVariation => theme.colorScheme.secondary,
      RecipeTrustSignal.sourceLinked => theme.colorScheme.onSurfaceVariant,
      RecipeTrustSignal.publicRecipe => theme.colorScheme.primary,
    };
  }

  String _label(AppLocalizations t) {
    return recipeTrustSignalLabel(t, signal);
  }
}

String recipeTrustSignalLabel(AppLocalizations t, RecipeTrustSignal signal) {
  return switch (signal) {
    RecipeTrustSignal.creator => t.recipeTrustCreator,
    RecipeTrustSignal.imported => t.recipeTrustImported,
    RecipeTrustSignal.aiVariation => t.recipeTrustAiVariation,
    RecipeTrustSignal.sourceLinked => t.recipeTrustSourceLinked,
    RecipeTrustSignal.publicRecipe => t.recipeTrustPublic,
  };
}
