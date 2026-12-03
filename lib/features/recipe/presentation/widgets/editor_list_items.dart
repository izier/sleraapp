import 'package:slera/app/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart' hide Step;

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../../shared/utils/culinary_quantity_formatter.dart';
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
  VoidCallback? onNote,
  bool showRemoveButton = true,
  bool isMetric = true,
  String region = '',
  String? languageCode,
  QuantityDisplayStyle style = QuantityDisplayStyle.fraction,
}) {
  if (ingredients.isEmpty) {
    return [
      AppEmptyState(
        iconPair: AppIcons.info,
        title: t.noIngredients,
        action: onNote != null
            ? SleraButton.outlined(
                onPressed: onNote,
                icon: const AppIcon(
                  AppIcons.docText,
                  size: AppIconSize.inline,
                ),
                label: t.pasteNoteAction,
                size: SleraButtonSize.small,
              )
            : null,
        compact: true,
      ),
    ];
  }

  final tiles = <Widget>[];
  for (var i = 0; i < ingredients.length; i++) {
    if (i > 0) tiles.add(const SizedBox(height: AppSpacing.sm));
    tiles.add(
      EditorTile(
        title: ingredients[i].localizedDisplayName(
          isMetric,
          region: region,
          languageCode: languageCode,
          style: style,
        ),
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
  VoidCallback? onNote,
  bool showRemoveButton = true,
}) {
  if (steps.isEmpty) {
    return [
      AppEmptyState(
        iconPair: AppIcons.info,
        title: t.noSteps,
        action: onNote != null
            ? SleraButton.outlined(
                onPressed: onNote,
                icon: const AppIcon(
                  AppIcons.docText,
                  size: AppIconSize.inline,
                ),
                label: t.pasteNoteAction,
                size: SleraButtonSize.small,
              )
            : null,
        compact: true,
      ),
    ];
  }

  final tiles = <Widget>[];
  for (var i = 0; i < steps.length; i++) {
    final step = steps[i];
    if (i > 0) tiles.add(const SizedBox(height: AppSpacing.sm));

    final totalDuration = step.timers.fold(0, (sum, val) => sum + val);
    final durationLabel = totalDuration == 0
        ? null
        : friendlyDurationLabel(t, Duration(seconds: totalDuration));
    final clipLabel = _stepClipSubtitleLabel(step);
    final subtitleParts = [
      ?durationLabel,
      ?clipLabel,
    ];

    tiles.add(
      EditorTile(
        title: '${step.index + 1}. ${step.instruction}',
        subtitle: subtitleParts.isEmpty ? null : subtitleParts.join(' • '),
        imageUrls: step.imageUrls,
        tooltip: t.removeStep,
        onRemove: () => onRemove(i),
        onTap: () => onEdit(i),
        showRemoveButton: showRemoveButton,
      ),
    );
  }
  return tiles;
}

String? _stepClipSubtitleLabel(Step step) {
  final start = step.videoTimestamp;
  final end = step.videoEndTimestamp;
  final hasTimedClip =
      start != null && (start > 0 || (end != null && end > start));
  if (hasTimedClip) {
    final startStr = _formatClipSeconds(start);
    if (end != null && end > start) {
      return 'Clip $startStr–${_formatClipSeconds(end)}';
    }
    return 'Clip $startStr';
  }
  if (step.videoUrls.isNotEmpty) return 'Video clip';
  return null;
}

String _formatClipSeconds(int seconds) {
  final m = (seconds ~/ 60).toString().padLeft(2, '0');
  final s = (seconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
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
    this.leading,
    this.imageUrls = const [],
    this.showRemoveButton = true,
  });
  final String title;
  final String? subtitle;
  final String tooltip;
  final VoidCallback onRemove;
  final VoidCallback? onTap;
  final Widget? leading;
  final List<String> imageUrls;
  final bool showRemoveButton;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    // Ingredients keep the small leading thumbnail if only 1 image exists.
    // Steps always show images in the bottom strip for maximum visibility.
    final bool isStep = title.contains(RegExp(r'^\d+\.'));

    final singleLeading =
        leading ??
        (!isStep && imageUrls.length == 1
            ? RecipeImage(
                url: imageUrls.first,
                width: 48,
                height: 48,
                borderRadius: AppRadius.smRadius,
              )
            : null);

    return SleraCard.elevated(
      padding: EdgeInsets.zero,
      borderRadius: AppRadius.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            onTap: onTap,
            contentPadding: const EdgeInsets.only(
              left: AppSpacing.md,
              right: AppSpacing.xs,
              top: 0,
              bottom: 0,
            ),
            visualDensity: VisualDensity.compact,
            minVerticalPadding: AppSpacing.xs,
            leading: singleLeading,
            title: Text(
              title,
              style: AppTypography.subheadlineEmphasized.copyWith(
                color: ext.textPrimary,
              ),
            ),
            subtitle: subtitle == null
                ? null
                : Text(
                    subtitle!,
                    style: AppTypography.footnote.copyWith(
                      color: ext.textSecondary,
                    ),
                  ),
            trailing: showRemoveButton
                ? SleraIconButton.ghost(
                    tooltip: tooltip,
                    onPressed: onRemove,
                    appIcon: AppIcons.removeCircle,
                    iconColor: ext.errorText,
                    size: SleraIconButtonSize.small,
                  )
                : null,
          ),
          if (imageUrls.isNotEmpty && (isStep || imageUrls.length > 1)) ...[
            Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.md,
                right: AppSpacing.md,
                bottom: AppSpacing.sm,
              ),
              child: SizedBox(
                height: 120,
                child: ListView.separated(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  itemCount: imageUrls.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.xs),
                  itemBuilder: (context, i) => RecipeImage(
                    url: imageUrls[i],
                    width: 160,
                    height: 120,
                    borderRadius: AppRadius.mediaRadius,
                    enableFullscreen: true,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
