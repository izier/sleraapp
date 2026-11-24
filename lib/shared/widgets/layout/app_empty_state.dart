import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../../../l10n/app_localizations.dart';
import '../buttons/slera_button.dart';
import '../loading/loading_widgets.dart';
import 'slera_card.dart';

enum _EmptyStateVariant {
  standard,
  initial,
  searchEmpty,
  empty,
  loading,
  error,
}

/// Unified empty and initial state card for Slera.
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
  }) : _variant = _EmptyStateVariant.standard,
       query = null,
       onClear = null,
       assert(
         icon != null || svgAsset != null || iconPair != null,
         'Must provide an icon, svgAsset, or iconPair',
       );

  const AppEmptyState.initial({
    super.key,
    this.icon,
    this.svgAsset,
    this.iconPair = AppIcons.compass,
    required this.title,
    this.message,
    this.action,
    this.compact = false,
    this.isFullPage = false,
    this.useSliver = false,
  }) : _variant = _EmptyStateVariant.initial,
       query = null,
       onClear = null;

  const AppEmptyState.searchEmpty({
    super.key,
    this.query,
    this.title,
    this.message,
    this.icon,
    this.svgAsset,
    this.iconPair = AppIcons.docSearch,
    this.action,
    this.onClear,
    this.compact = false,
    this.isFullPage = false,
    this.useSliver = false,
  }) : _variant = _EmptyStateVariant.searchEmpty;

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
  }) : _variant = _EmptyStateVariant.empty,
       query = null,
       onClear = null;

  const AppEmptyState.loading({
    super.key,
    required this.title,
    this.message,
    this.compact = true,
    this.useSliver = false,
  }) : _variant = _EmptyStateVariant.loading,
       icon = null,
       svgAsset = null,
       iconPair = AppIcons.hourglass,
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
  }) : _variant = _EmptyStateVariant.error,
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
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context);

    final effectiveTitle = _resolveTitle(t);
    final effectiveMessage = _resolveMessage(t);
    final effectiveAction = _resolveAction(t);

    final Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _buildBadge(ext),
        SizedBox(height: isFullPage ? AppSpacing.base : AppSpacing.md),
        Text(
          effectiveTitle,
          textAlign: TextAlign.center,
          style: AppTypography.headline.copyWith(color: ext.textPrimary),
        ),
        if (effectiveMessage != null && effectiveMessage.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            effectiveMessage,
            textAlign: TextAlign.center,
            style: AppTypography.footnote.copyWith(color: ext.textSecondary),
          ),
        ],
        if (effectiveAction != null) ...[
          SizedBox(height: isFullPage ? AppSpacing.lg : AppSpacing.base),
          Center(child: effectiveAction),
        ],
      ],
    );

    final card = SleraCard.elevated(
      padding: EdgeInsets.all(
        isFullPage
            ? AppSpacing.xl
            : (compact ? AppSpacing.base : AppSpacing.xl),
      ),
      child: content,
    );

    final horizontalPadding = (isFullPage || useSliver)
        ? AppSpacing.screenPadding
        : (compact ? 0.0 : AppSpacing.base);
    final verticalPadding = (isFullPage || useSliver)
        ? AppSpacing.sm
        : (compact ? AppSpacing.xs : AppSpacing.sm);
    final bottomReserve = (isFullPage || useSliver)
        ? MediaQuery.paddingOf(context).bottom
        : 0.0;

    return Align(
      alignment: Alignment.center,
      heightFactor: 1.0,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          verticalPadding,
          horizontalPadding,
          verticalPadding + bottomReserve,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SizedBox(width: double.infinity, child: card),
        ),
      ),
    );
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
        icon: const AppIcon(AppIcons.close, size: AppIconSize.inline),
      );
    }
    return null;
  }

  Widget _buildBadge(AppThemeExtension ext) {
    if (_isLoading) {
      return const AppleLoadingIndicator.medium();
    }

    final double badgeSize = isFullPage
        ? AppSpacing.xxxl
        : (compact ? AppSpacing.xxl : 56);
    final double iconSize = isFullPage
        ? AppIconSize.feature
        : (compact ? AppIconSize.control : AppIconSize.nav);

    final Color badgeBg;
    final Color iconColor;
    final Color borderColor;

    switch (_variant) {
      case _EmptyStateVariant.initial:
      case _EmptyStateVariant.empty:
      case _EmptyStateVariant.standard:
        badgeBg = ext.tonalBg;
        iconColor = ext.primaryText;
        borderColor = ext.tonalBorder;
        break;
      case _EmptyStateVariant.searchEmpty:
        badgeBg = ext.surfaceAltColor;
        iconColor = ext.textSecondary;
        borderColor = ext.borderHairline;
        break;
      case _EmptyStateVariant.error:
        badgeBg = ext.errorBg;
        iconColor = ext.errorText;
        borderColor = ext.errorText.withValues(alpha: 0.25);
        break;
      case _EmptyStateVariant.loading:
        badgeBg = ext.surfaceAltColor;
        iconColor = ext.primaryText;
        borderColor = ext.borderHairline;
        break;
    }

    final Widget rawIcon;
    if (icon != null) {
      rawIcon = Icon(icon, size: iconSize, color: iconColor);
    } else if (iconPair != null) {
      rawIcon = AppIcon(iconPair!, size: iconSize, color: iconColor);
    } else if (svgAsset != null) {
      rawIcon = AppIcon.svg(svgAsset!, size: iconSize, color: iconColor);
    } else {
      rawIcon = AppIcon(AppIcons.info, size: iconSize, color: iconColor);
    }

    return Container(
      width: badgeSize,
      height: badgeSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: badgeBg,
        border: Border.all(color: borderColor, width: 0.5),
      ),
      child: Center(child: rawIcon),
    );
  }
}
