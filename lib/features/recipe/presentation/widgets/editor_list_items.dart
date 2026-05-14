import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Step;

import '../../../../../app/theme/app_theme_extension.dart';
import '../../../../../app/theme/tokens/app_spacing.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../../../app/theme/tokens/app_colors.dart';
import '../../../home/presentation/widgets/recipe_card.dart';
import '../../domain/entities/ingredient.dart';
import '../../domain/entities/step.dart';

// ── Tile builders ────────────────────────────────────────────────────────────

List<Widget> buildIngredientTiles({
  required BuildContext context,
  required AppLocalizations t,
  required List<Ingredient> ingredients,
  required ValueChanged<int> onRemove,
  required ValueChanged<int> onEdit,
  bool showRemoveButton = true,
}) {
  if (ingredients.isEmpty) return [EditorEmptyState(label: t.noIngredients)];

  final tiles = <Widget>[];
  for (var i = 0; i < ingredients.length; i++) {
    if (i > 0) tiles.add(const SizedBox(height: AppSpacing.sm));
    tiles.add(
      EditorTile(
        title: ingredients[i].displayName,
        tooltip: t.removeIngredient,
        onRemove: () => onRemove(i),
        onTap: () => onEdit(i),
        showRemoveButton: showRemoveButton,
      ),
    );
  }
  return tiles;
}

List<Widget> buildStepTiles({
  required BuildContext context,
  required AppLocalizations t,
  required List<Step> steps,
  required ValueChanged<int> onRemove,
  required ValueChanged<int> onEdit,
  bool showRemoveButton = true,
}) {
  if (steps.isEmpty) return [EditorEmptyState(label: t.noSteps)];

  final tiles = <Widget>[];
  for (var i = 0; i < steps.length; i++) {
    final step = steps[i];
    if (i > 0) tiles.add(const SizedBox(height: AppSpacing.sm));
    tiles.add(
      EditorTile(
        title: '${step.index + 1}. ${step.instruction}',
        subtitle: step.duration == null
            ? null
            : friendlyDurationLabel(t, Duration(seconds: step.duration!)),
        tooltip: t.removeStep,
        onRemove: () => onRemove(i),
        onTap: () => onEdit(i),
        showRemoveButton: showRemoveButton,
      ),
    );
  }
  return tiles;
}

// ── EditorTile ───────────────────────────────────────────────────────────────

class EditorTile extends StatelessWidget {
  const EditorTile({
    super.key,
    required this.title,
    required this.tooltip,
    required this.onRemove,
    this.onTap,
    this.subtitle,
    this.showRemoveButton = true,
  });
  final String title;
  final String? subtitle;
  final String tooltip;
  final VoidCallback onRemove;
  final VoidCallback? onTap;
  final bool showRemoveButton;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: 0.1)),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
        subtitle: subtitle == null ? null : Text(subtitle!),
        trailing: showRemoveButton
            ? IconButton(
                tooltip: tooltip,
                onPressed: onRemove,
                icon: const Icon(CupertinoIcons.minus_circle, color: AppColors.primary),
              )
            : null,
      ),
    );
  }
}

// ── EditorEmptyState ─────────────────────────────────────────────────────────

class EditorEmptyState extends StatelessWidget {
  const EditorEmptyState({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appTheme = theme.extension<AppThemeExtension>()!;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: appTheme.cardColor,
        borderRadius: BorderRadius.circular(AppSpacing.md),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
