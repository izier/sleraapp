import 'package:bumbu/app/theme/tokens/app_colors.dart';
import 'package:bumbu/app/theme/tokens/app_typography.dart';
import 'package:bumbu/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../app/theme/tokens/app_spacing.dart';
import '../../../../../app/theme/tokens/app_radius.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../domain/entities/recipe.dart';

class VariationSelectionSheet extends ConsumerStatefulWidget {
  const VariationSelectionSheet({
    super.key,
    required this.originalRecipe,
    required this.variations,
    required this.onSelected,
    this.onGenerate,
  });

  final Recipe originalRecipe;
  final List<Recipe> variations;
  final ValueChanged<Recipe?> onSelected;
  final ValueChanged<String>? onGenerate;

  static Future<void> show({
    required BuildContext context,
    required Recipe originalRecipe,
    required List<Recipe> variations,
    required ValueChanged<Recipe?> onSelected,
    ValueChanged<String>? onGenerate,
  }) {
    return AppBottomSheet.show(
      context: context,
      title: AppLocalizations.of(context)!.variations,
      useNavbarPadding: true,
      child: VariationSelectionSheet(
        originalRecipe: originalRecipe,
        variations: variations,
        onSelected: onSelected,
        onGenerate: onGenerate,
      ),
    );
  }

  @override
  ConsumerState<VariationSelectionSheet> createState() =>
      _VariationSelectionSheetState();
}

class _VariationSelectionSheetState
    extends ConsumerState<VariationSelectionSheet> {
  final _searchController = TextEditingController();
  final _customGoalController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    _customGoalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final filtered = widget.variations.where((v) {
      return v.title.toLowerCase().contains(_query.toLowerCase()) ||
          v.description.toLowerCase().contains(_query.toLowerCase());
    }).toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SearchBar(
          controller: _searchController,
          hintText: t.searchForRecipe,
          leading: const Icon(CupertinoIcons.search, size: 18),
          onChanged: (v) => setState(() => _query = v),
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: WidgetStatePropertyAll(
            theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _VariationTile(
          title: '${t.original}: ${widget.originalRecipe.title}',
          description: t.backToOriginalRecipeContent,
          isOriginal: true,
          onTap: () {
            widget.onSelected(null);
            Navigator.pop(context);
          },
        ),
        const Divider(height: 32),

        // AI Generation Section
        Text(
          t.generateNewWithAi,
          style: AppTypography.headline.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _AiQuickAction(
              label: t.halalVersion,
              icon: CupertinoIcons.sparkles,
              color: AppColors.success,
              onTap: () => widget.onGenerate?.call('Halal'),
            ),
            _AiQuickAction(
              label: t.veganVersion,
              icon: CupertinoIcons.leaf_arrow_circlepath,
              color: AppColors.success,
              onTap: () => widget.onGenerate?.call('Vegan'),
            ),
            _AiQuickAction(
              label: t.lowerCalorie,
              icon: CupertinoIcons.heart_circle,
              color: AppColors.error,
              onTap: () => widget.onGenerate?.call('Low calorie'),
            ),
            _AiQuickAction(
              label: t.budgetFriendly,
              icon: CupertinoIcons.money_dollar_circle,
              color: AppColors.secondary,
              onTap: () => widget.onGenerate?.call('Budget'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _customGoalController,
          style: AppTypography.subheadline,
          decoration: InputDecoration(
            hintText: t.enterCustomGoal,
            hintStyle: AppTypography.subheadline.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            suffixIcon: IconButton(
              onPressed: () {
                if (_customGoalController.text.isNotEmpty) {
                  widget.onGenerate?.call(_customGoalController.text);
                }
              },
              icon: const Icon(CupertinoIcons.arrow_right),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const Divider(height: 1),
        const SizedBox(height: AppSpacing.md),

        if (filtered.isEmpty && _query.isNotEmpty)
          Center(
            child: Text(t.noRecipesFound, style: AppTypography.subheadline),
          )
        else if (filtered.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            t.cachedVariations,
            style: AppTypography.headline.copyWith(
              color: theme.colorScheme.secondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ...filtered.map(
            (v) => _VariationTile(
              title: v.title,
              description: v.description,
              onTap: () {
                widget.onSelected(v);
                Navigator.pop(context);
              },
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.huge),
      ],
    );
  }
}

class _AiQuickAction extends StatelessWidget {
  const _AiQuickAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 14, color: color),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.only(right: AppSpacing.sm),
    );
  }
}

class _VariationTile extends StatelessWidget {
  const _VariationTile({
    required this.title,
    required this.description,
    required this.onTap,
    this.isOriginal = false,
  });

  final String title;
  final String description;
  final VoidCallback onTap;
  final bool isOriginal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      color: isOriginal
          ? theme.colorScheme.primaryContainer.withValues(alpha: 0.1)
          : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(
          color: isOriginal
              ? theme.colorScheme.primary.withValues(alpha: 0.2)
              : theme.colorScheme.outlineVariant,
        ),
      ),
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          leading: Icon(
            isOriginal
                ? CupertinoIcons.arrow_left_circle
                : CupertinoIcons.sparkles,
            color: isOriginal
                ? theme.colorScheme.primary
                : theme.colorScheme.secondary,
          ),
          title: Text(title, style: AppTypography.subheadlineEmphasized),
          subtitle: Text(
            description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.footnote.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}
