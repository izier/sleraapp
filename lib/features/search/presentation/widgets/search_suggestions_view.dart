import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/layout/slera_section_header.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../domain/entities/search_history_entry.dart';
import '../providers/search_history_provider.dart';

/// Interactive suggestion and search history view.
///
/// Features:
/// - Recent search chips with individual deletion and "Clear All"
/// - Popular/Trending search recommendation chips when query is empty
/// - Real-time autocomplete list with highlighted matching text when typing
class SearchSuggestionsView extends ConsumerWidget {
  const SearchSuggestionsView({
    super.key,
    required this.scope,
    required this.query,
    required this.onSelect,
    this.region,
    this.onDeleteQuery,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.md),
    this.showRecommendations = true,
  });

  final SearchScope scope;
  final String query;
  final String? region;
  final ValueChanged<String> onSelect;
  final ValueChanged<String>? onDeleteQuery;
  final EdgeInsetsGeometry padding;
  final bool showRecommendations;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);

    final history = ref.watch(searchHistoryProvider(scope));
    final trimmedQuery = query.trim();
    final personalization = ref.watch(personalizationProvider).asData?.value;
    final effectiveRegion = region ?? personalization?.region ?? '';
    final cuisinePreferences = personalization?.cuisinePreferences;

    if (trimmedQuery.isEmpty) {
      return _buildEmptyState(
        context,
        ref,
        history,
        t,
        effectiveRegion,
        cuisinePreferences,
      );
    }

    // Active query autocomplete
    final suggestions = ref.watch(
      searchSuggestionsProvider(
        SearchSuggestionsParams(
          scope: scope,
          query: trimmedQuery,
          region: effectiveRegion,
          cuisinePreferences: cuisinePreferences,
          limit: 10,
        ),
      ),
    );

    if (suggestions.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: padding,
      child: SleraCard.elevated(
        padding: EdgeInsets.zero,
        borderRadius: AppRadius.lg,
        child: ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          itemCount: suggestions.length,
          separatorBuilder: (_, _) => Divider(
            height: 0.5,
            thickness: 0.5,
            indent: 44,
            color: ext.dividerColor,
          ),
          itemBuilder: (context, index) {
            final item = suggestions[index];
            return _AutocompleteTile(
              item: item,
              query: trimmedQuery,
              onTap: () => onSelect(item.query),
              onRemove: item.isHistory
                  ? () => ref
                      .read(searchHistoryProvider(scope).notifier)
                      .removeQuery(item.query)
                  : null,
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    WidgetRef ref,
    List<String> history,
    AppLocalizations t,
    String effectiveRegion,
    List<String>? cuisinePreferences,
  ) {
    final hasHistory = history.isNotEmpty;
    final suggestions = showRecommendations
        ? ref.watch(
            searchSuggestionsProvider(
              SearchSuggestionsParams(
                scope: scope,
                query: '',
                region: effectiveRegion,
                cuisinePreferences: cuisinePreferences,
                limit: 10,
              ),
            ),
          )
        : const <SearchSuggestion>[];

    final recommendations = suggestions.where((s) => !s.isHistory).toList();

    if (!hasHistory && recommendations.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: padding,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // --- Recent Searches Section ---
            if (hasHistory) ...[
              SleraSectionHeader(
                title: t.recentSearches,
                actionLabel: t.clearHistory,
                dense: true,
                onAction: () {
                  ref.read(searchHistoryProvider(scope).notifier).clearHistory();
                },
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                alignment: WrapAlignment.start,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: history.take(8).map((item) {
                  return _HistoryChip(
                    label: item,
                    onTap: () => onSelect(item),
                    onDelete: () {
                      ref
                          .read(searchHistoryProvider(scope).notifier)
                          .removeQuery(item);
                      onDeleteQuery?.call(item);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            // --- Popular Recommendations Section ---
            if (showRecommendations && recommendations.isNotEmpty) ...[
              SleraSectionHeader(
                title: t.popularSearches,
                dense: true,
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                alignment: WrapAlignment.start,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: recommendations.take(8).map((rec) {
                  return _RecommendationChip(
                    suggestion: rec,
                    onTap: () => onSelect(rec.query),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HistoryChip extends StatelessWidget {
  const _HistoryChip({
    required this.label,
    required this.onTap,
    required this.onDelete,
  });

  final String label;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);

    return Material(
      color: ext.surfaceAltColor,
      borderRadius: AppRadius.pillRadius,
      child: InkWell(
        borderRadius: AppRadius.pillRadius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.sm,
            right: AppSpacing.xs,
            top: AppSpacing.xs,
            bottom: AppSpacing.xs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(
                AppIcons.history,
                size: AppIconSize.xs,
                color: ext.textTertiary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.footnote.copyWith(
                    color: ext.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xxs),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onDelete,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs6),
                  child: AppIcon(
                    AppIcons.close,
                    size: AppIconSize.micro,
                    color: ext.textTertiary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecommendationChip extends StatelessWidget {
  const _RecommendationChip({
    required this.suggestion,
    required this.onTap,
  });

  final SearchSuggestion suggestion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);

    return Material(
      color: ext.tonalBg,
      borderRadius: AppRadius.pillRadius,
      child: InkWell(
        borderRadius: AppRadius.pillRadius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs6,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(
                suggestion.icon ?? AppIcons.aiSparkles,
                size: AppIconSize.micro,
                color: ext.primaryText,
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  suggestion.query,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.footnoteEmphasized.copyWith(
                    color: ext.primaryText,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AutocompleteTile extends StatelessWidget {
  const _AutocompleteTile({
    required this.item,
    required this.query,
    required this.onTap,
    this.onRemove,
  });

  final SearchSuggestion item;
  final String query;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            AppIcon(
              item.icon ??
                  (item.isHistory ? AppIcons.history : AppIcons.search),
              size: AppIconSize.inline,
              color: item.isHistory ? ext.textTertiary : ext.primaryText,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _buildHighlightedText(context, item.query, query, ext),
            ),
            if (item.category != null) ...[
              SleraBadge(
                label: item.category!,
                tone: SleraBadgeTone.neutral,
                compact: true,
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
            if (onRemove != null)
              SleraIconButton.ghost(
                appIcon: AppIcons.close,
                size: SleraIconButtonSize.small,
                iconColor: ext.textTertiary,
                onPressed: onRemove,
              )
            else
              AppIcon(
                AppIcons.search,
                size: AppIconSize.xs,
                color: ext.textTertiary,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHighlightedText(
    BuildContext context,
    String text,
    String matchQuery,
    AppThemeExtension ext,
  ) {
    final lowerText = text.toLowerCase();
    final lowerMatch = matchQuery.toLowerCase();
    final matchIndex = lowerText.indexOf(lowerMatch);

    if (matchIndex == -1 || lowerMatch.isEmpty) {
      return Text(
        text,
        style: AppTypography.body.copyWith(color: ext.textPrimary),
      );
    }

    final before = text.substring(0, matchIndex);
    final matched = text.substring(matchIndex, matchIndex + matchQuery.length);
    final after = text.substring(matchIndex + matchQuery.length);

    return Text.rich(
      TextSpan(
        style: AppTypography.body.copyWith(color: ext.textPrimary),
        children: [
          TextSpan(text: before),
          TextSpan(
            text: matched,
            style: AppTypography.bodyEmphasized.copyWith(
              color: ext.primaryText,
            ),
          ),
          TextSpan(text: after),
        ],
      ),
    );
  }
}
