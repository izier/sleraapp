import 'package:slera/app/theme/tokens/app_typography.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../loading/loading_widgets.dart';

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
  }) : assert(
         icon != null || svgAsset != null || iconPair != null,
         'Must provide an icon, svgAsset, or iconPair',
       );

  const AppEmptyState.loading({
    super.key,
    required this.title,
    this.message,
    this.compact = true,
    this.useSliver = false,
  }) : icon = CupertinoIcons.hourglass,
       svgAsset = null,
       iconPair = null,
       action = null,
       isFullPage = false;

  const AppEmptyState.error({
    super.key,
    required this.title,
    this.message,
    this.action,
    this.compact = true,
    this.useSliver = false,
  }) : icon = null,
       svgAsset = null,
       iconPair = AppIcons.error,
       isFullPage = false;

  final IconData? icon;
  final String? svgAsset;
  final AppIconPair? iconPair;
  final String title;
  final String? message;
  final Widget? action;
  final bool compact;
  final bool isFullPage;
  final bool useSliver;

  bool get _isLoading => icon == CupertinoIcons.hourglass;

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
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;

    Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: compact && !_isLoading && !isFullPage
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        if (_isLoading)
          const AppleLoadingIndicator()
        else if (iconPair != null)
          AppIcon(
            iconPair!,
            size: isFullPage ? 36 : 48,
            color: theme.colorScheme.primary,
          )
        else if (svgAsset != null)
          AppIcon.svg(
            svgAsset!,
            size: isFullPage ? 36 : 48,
            color: theme.colorScheme.primary,
          )
        else if (icon != null)
          Icon(
            icon!,
            size: isFullPage ? 36 : 48,
            color: theme.colorScheme.primary,
          ),
        SizedBox(height: isFullPage ? AppSpacing.base : AppSpacing.md),
        Text(
          title,
          textAlign: compact && !_isLoading && !isFullPage
              ? TextAlign.start
              : TextAlign.center,
          style: AppTypography.headline,
        ),
        if (message != null && message!.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            message!,
            textAlign: compact && !_isLoading && !isFullPage
                ? TextAlign.start
                : TextAlign.center,
            style: AppTypography.footnote.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        if (action != null) ...[
          SizedBox(height: isFullPage ? AppSpacing.lg : AppSpacing.base),
          if (compact) action! else Center(child: action!),
        ],
      ],
    );

    final card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadius.cardRadius,
        color: appTheme.cardColor,
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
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
}
