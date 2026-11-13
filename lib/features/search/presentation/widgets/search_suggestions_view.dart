import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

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
        isDark,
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
      child: Material(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        elevation: 2,
        clipBehavior: Clip.antiAlias,
        child: ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          itemCount: suggestions.length,
          separatorBuilder: (_, _) => Divider(
            height: 1,
            indent: 44,
            color: isDark
                ? AppColors.borderDark
                : AppColors.dividerLight,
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
    bool isDark,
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    t.recentSearches,
                    style: AppTypography.caption2Emphasized.copyWith(
                      color: isDark
                          ? AppColors.textTertiaryDark
                          : AppColors.textTertiary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: () {
                      ref.read(searchHistoryProvider(scope).notifier).clearHistory();
                    },
                    child: Text(
                      t.clearHistory,
                      style: AppTypography.caption2Emphasized.copyWith(
                        color: isDark
                            ? AppColors.primaryLight
                            : AppColors.primary,
                      ),
                    ),
                  ),
                ],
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
              Text(
                t.popularSearches,
                style: AppTypography.caption2Emphasized.copyWith(
                  color: isDark
                      ? AppColors.textTertiaryDark
                      : AppColors.textTertiary,
                  letterSpacing: 0.5,
                ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: isDark ? AppColors.surfaceAltDark : AppColors.surfaceAlt,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.sm,
            right: 4,
            top: 4,
            bottom: 4,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                CupertinoIcons.clock,
                size: 13,
                color: isDark
                    ? AppColors.textTertiaryDark
                    : AppColors.textTertiary,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.footnote.copyWith(
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onDelete,
                child: Padding(
                  padding: const EdgeInsets.all(4.0),
                  child: Icon(
                    CupertinoIcons.clear,
                    size: 12,
                    color: isDark
                        ? AppColors.textTertiaryDark
                        : AppColors.textTertiary,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: isDark
          ? AppColors.primaryDark.withValues(alpha: 0.2)
          : AppColors.primarySurface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 6,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                suggestion.icon ?? CupertinoIcons.sparkles,
                size: 12,
                color: isDark
                    ? AppColors.primaryLight
                    : AppColors.primary,
              ),
              const SizedBox(width: 4),
              Text(
                suggestion.query,
                style: AppTypography.footnote.copyWith(
                  color: isDark
                      ? AppColors.primaryLight
                      : AppColors.primary,
                  fontWeight: FontWeight.w500,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            Icon(
              item.icon ??
                  (item.isHistory
                      ? CupertinoIcons.clock
                      : CupertinoIcons.search),
              size: 16,
              color: item.isHistory
                  ? (isDark
                      ? AppColors.textTertiaryDark
                      : AppColors.textTertiary)
                  : (isDark
                      ? AppColors.primaryLight
                      : AppColors.primary),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _buildHighlightedText(context, item.query, query, isDark),
            ),
            if (item.category != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.surfaceAltDark
                      : AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  item.category!,
                  style: AppTypography.caption2Emphasized.copyWith(
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
            if (onRemove != null)
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                icon: Icon(
                  CupertinoIcons.clear,
                  size: 14,
                  color: isDark
                      ? AppColors.textTertiaryDark
                      : AppColors.textTertiary,
                ),
                onPressed: onRemove,
              )
            else
              Icon(
                CupertinoIcons.arrow_up_left,
                size: 14,
                color: isDark
                    ? AppColors.textTertiaryDark
                    : AppColors.textTertiary,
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
    bool isDark,
  ) {
    final lowerText = text.toLowerCase();
    final lowerMatch = matchQuery.toLowerCase();
    final matchIndex = lowerText.indexOf(lowerMatch);

    if (matchIndex == -1 || lowerMatch.isEmpty) {
      return Text(
        text,
        style: AppTypography.body.copyWith(
          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
        ),
      );
    }

    final before = text.substring(0, matchIndex);
    final matched = text.substring(matchIndex, matchIndex + matchQuery.length);
    final after = text.substring(matchIndex + matchQuery.length);

    return Text.rich(
      TextSpan(
        style: AppTypography.body.copyWith(
          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
        ),
        children: [
          TextSpan(text: before),
          TextSpan(
            text: matched,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.primaryLight : AppColors.primary,
            ),
          ),
          TextSpan(text: after),
        ],
      ),
    );
  }
}
