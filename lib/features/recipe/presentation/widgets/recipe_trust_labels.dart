import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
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
    final t = AppLocalizations.of(context)!;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: compact ? 132 : 200),
      child: SleraBadge(
        label: recipeTrustSignalLabel(t, signal),
        icon: _icon,
        tone: _tone,
        compact: compact,
        showBorder: true,
      ),
    );
  }

  AppIconPair get _icon {
    return switch (signal) {
      RecipeTrustSignal.creator => AppIcons.profile,
      RecipeTrustSignal.imported => AppIcons.downloadDoc,
      RecipeTrustSignal.aiVariation => AppIcons.aiSparkles,
      RecipeTrustSignal.sourceLinked => AppIcons.link,
      RecipeTrustSignal.publicRecipe => AppIcons.globe,
    };
  }

  SleraBadgeTone get _tone {
    return switch (signal) {
      RecipeTrustSignal.creator => SleraBadgeTone.primary,
      RecipeTrustSignal.imported => SleraBadgeTone.info,
      RecipeTrustSignal.aiVariation => SleraBadgeTone.ai,
      RecipeTrustSignal.sourceLinked => SleraBadgeTone.neutral,
      RecipeTrustSignal.publicRecipe => SleraBadgeTone.primary,
    };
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
