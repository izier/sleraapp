import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../../../l10n/app_localizations.dart';
import '../buttons/slera_button.dart';
import '../loading/loading_widgets.dart';

enum _EmptyStateVariant {
  standard,
  initial,
  searchEmpty,
  empty,
  loading,
  error,
}

/// Unified, Apple HIG-compliant empty and initial state card for Slera.
///
/// Features distinct semantic states:
/// - [AppEmptyState.initial]: For welcoming, pre-search discovery, and onboarding.
/// - [AppEmptyState.searchEmpty]: For zero results after a search query or filter.
/// - [AppEmptyState.empty]: For empty user collections (pantry, shopping, saved items).
/// - [AppEmptyState.loading]: For Apple loading state.
/// - [AppEmptyState.error]: For network or service error states.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    this.icon,
    this.svgAsset,
    this.iconPair,
    required this.title,
    this.message,
    this.action,
    this.compact = false,
    this.isFullPage = false,
    this.useSliver = false,
  })  : _variant = _EmptyStateVariant.standard,
        query = null,
        onClear = null,
        assert(
          icon != null || svgAsset != null || iconPair != null,
          'Must provide an icon, svgAsset, or iconPair',
        );

  /// Welcoming discovery state when no query has been entered or user hasn't started yet.
  const AppEmptyState.initial({
    super.key,
    this.icon = CupertinoIcons.compass,
    this.svgAsset,
    this.iconPair,
    required this.title,
    this.message,
    this.action,
    this.compact = false,
    this.isFullPage = false,
    this.useSliver = false,
  })  : _variant = _EmptyStateVariant.initial,
        query = null,
        onClear = null;

  /// Dedicated search/filter empty state when an active query yields zero matches.
  const AppEmptyState.searchEmpty({
    super.key,
    this.query,
    this.title,
    this.message,
    this.icon = CupertinoIcons.doc_text_search,
    this.svgAsset,
    this.iconPair,
    this.action,
    this.onClear,
    this.compact = false,
    this.isFullPage = false,
    this.useSliver = false,
  })  : _variant = _EmptyStateVariant.searchEmpty;

  /// Dedicated collection empty state when a pantry, shopping list, or bookmark collection is empty.
  const AppEmptyState.empty({
    super.key,
    this.icon,
    this.svgAsset,
    this.iconPair,
    required this.title,
    this.message,
    this.action,
    this.compact = false,
    this.isFullPage = false,
    this.useSliver = false,
  })  : _variant = _EmptyStateVariant.empty,
        query = null,
        onClear = null;

  const AppEmptyState.loading({
    super.key,
    required this.title,
    this.message,
    this.compact = true,
    this.useSliver = false,
  })  : _variant = _EmptyStateVariant.loading,
        icon = CupertinoIcons.hourglass,
        svgAsset = null,
        iconPair = null,
        action = null,
        query = null,
        onClear = null,
        isFullPage = false;

  const AppEmptyState.error({
    super.key,
    required this.title,
    this.message,
    this.action,
    this.compact = true,
    this.useSliver = false,
  })  : _variant = _EmptyStateVariant.error,
        icon = null,
        svgAsset = null,
        iconPair = AppIcons.error,
        query = null,
        onClear = null,
        isFullPage = false;

  final IconData? icon;
  final String? svgAsset;
  final AppIconPair? iconPair;
  final String? title;
  final String? message;
  final Widget? action;
  final bool compact;
  final bool isFullPage;
  final bool useSliver;

  final _EmptyStateVariant _variant;
  final String? query;
  final VoidCallback? onClear;

  bool get _isLoading => _variant == _EmptyStateVariant.loading;

  @override
  Widget build(BuildContext context) {
    if (useSliver) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: _buildBody(context),
      );
    }
    return _buildBody(context);
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;
    final t = AppLocalizations.of(context);

    // Resolve dynamic title and message for searchEmpty
    final effectiveTitle = _resolveTitle(t);
    final effectiveMessage = _resolveMessage(t);
    final effectiveAction = _resolveAction(t);

    Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: compact && !_isLoading && !isFullPage
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        _buildBadge(context, theme, isDark),
        SizedBox(height: isFullPage ? AppSpacing.base : AppSpacing.md),
        Text(
          effectiveTitle,
          textAlign: compact && !_isLoading && !isFullPage
              ? TextAlign.start
              : TextAlign.center,
          style: AppTypography.headline.copyWith(
            color: theme.colorScheme.onSurface,
          ),
        ),
        if (effectiveMessage != null && effectiveMessage.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            effectiveMessage,
            textAlign: compact && !_isLoading && !isFullPage
                ? TextAlign.start
                : TextAlign.center,
            style: AppTypography.footnote.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.35,
            ),
          ),
        ],
        if (effectiveAction != null) ...[
          SizedBox(height: isFullPage ? AppSpacing.lg : AppSpacing.base),
          if (compact) effectiveAction else Center(child: effectiveAction),
        ],
      ],
    );

    final card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadius.cardRadius,
        color: appTheme.cardColor,
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(
            alpha: isDark ? 0.2 : 0.4,
          ),
          width: 0.5,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(
          isFullPage
              ? AppSpacing.xl
              : (compact ? AppSpacing.base : AppSpacing.xl),
        ),
        child: content,
      ),
    );

    if (isFullPage || useSliver) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenPadding,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: card,
          ),
        ),
      );
    }

    return card;
  }

  String _resolveTitle(AppLocalizations? t) {
    if (title != null && title!.isNotEmpty) {
      return title!;
    }
    if (_variant == _EmptyStateVariant.searchEmpty) {
      if (query != null && query!.trim().isNotEmpty && t != null) {
        return t.noSearchResultsForQuery(query!.trim());
      }
      return t?.noSearchResults ?? 'No results found';
    }
    return '';
  }

  String? _resolveMessage(AppLocalizations? t) {
    if (message != null) {
      return message;
    }
    if (_variant == _EmptyStateVariant.searchEmpty) {
      return t?.noSearchResultsHint ??
          'Check spelling or try searching with simpler keywords.';
    }
    return null;
  }

  Widget? _resolveAction(AppLocalizations? t) {
    if (action != null) {
      return action;
    }
    if (_variant == _EmptyStateVariant.searchEmpty && onClear != null) {
      return SleraButton.tonal(
        size: SleraButtonSize.small,
        onPressed: onClear!,
        label: t?.clearSearch ?? 'Clear search',
        icon: const Icon(CupertinoIcons.clear, size: 16),
      );
    }
    return null;
  }

  Widget _buildBadge(BuildContext context, ThemeData theme, bool isDark) {
    if (_isLoading) {
      return const AppleLoadingIndicator();
    }

    final double badgeSize = isFullPage ? 64 : (compact ? 44 : 56);
    final double iconSize = isFullPage ? 28 : (compact ? 20 : 24);

    Color badgeBg;
    Color iconColor;
    BorderSide borderSide;

    switch (_variant) {
      case _EmptyStateVariant.initial:
        badgeBg = isDark
            ? theme.colorScheme.primary.withValues(alpha: 0.15)
            : AppColors.primarySurface;
        iconColor = theme.colorScheme.primary;
        borderSide = BorderSide(
          color: theme.colorScheme.primary.withValues(alpha: 0.2),
          width: 0.5,
        );
        break;
      case _EmptyStateVariant.searchEmpty:
        badgeBg = isDark ? AppColors.surfaceAltDark : AppColors.surfaceAlt;
        iconColor = theme.colorScheme.onSurfaceVariant;
        borderSide = BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(
            alpha: isDark ? 0.2 : 0.35,
          ),
          width: 0.5,
        );
        break;
      case _EmptyStateVariant.empty:
        badgeBg = isDark
            ? theme.colorScheme.primary.withValues(alpha: 0.12)
            : AppColors.primarySurface;
        iconColor = theme.colorScheme.primary;
        borderSide = BorderSide(
          color: theme.colorScheme.primary.withValues(alpha: 0.18),
          width: 0.5,
        );
        break;
      case _EmptyStateVariant.error:
        badgeBg = isDark ? AppColors.errorSurfaceDark : AppColors.errorSurface;
        iconColor = AppColors.error;
        borderSide = BorderSide(
          color: AppColors.error.withValues(alpha: 0.25),
          width: 0.5,
        );
        break;
      case _EmptyStateVariant.loading:
      case _EmptyStateVariant.standard:
        badgeBg = isDark ? AppColors.surfaceAltDark : AppColors.surfaceAlt;
        iconColor = theme.colorScheme.primary;
        borderSide = BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(
            alpha: isDark ? 0.2 : 0.35,
          ),
          width: 0.5,
        );
        break;
    }

    Widget rawIcon;
    if (iconPair != null) {
      rawIcon = AppIcon(iconPair!, size: iconSize, color: iconColor);
    } else if (svgAsset != null) {
      rawIcon = AppIcon.svg(svgAsset!, size: iconSize, color: iconColor);
    } else {
      rawIcon = Icon(
        icon ?? CupertinoIcons.info,
        size: iconSize,
        color: iconColor,
      );
    }

    return Container(
      width: badgeSize,
      height: badgeSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: badgeBg,
        border: Border.fromBorderSide(borderSide),
      ),
      child: Center(child: rawIcon),
    );
  }
}
