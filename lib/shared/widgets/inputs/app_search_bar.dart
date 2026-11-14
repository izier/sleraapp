import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../l10n/app_localizations.dart';

/// Standardized SearchBar widget across all pages, tabs, and bottom sheets.
class AppSearchBar extends StatefulWidget {
  const AppSearchBar({
    super.key,
    this.controller,
    this.hintText,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.autofocus = false,
    this.focusNode,
    this.leading,
    this.trailing,
    this.padding,
    this.backgroundColor,
    this.elevation,
    this.constraints,
  });

  final TextEditingController? controller;
  final String? hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final bool autofocus;
  final FocusNode? focusNode;
  final Widget? leading;
  final Iterable<Widget>? trailing;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;
  final double? elevation;
  final BoxConstraints? constraints;

  @override
  State<AppSearchBar> createState() => _AppSearchBarState();
}

class _AppSearchBarState extends State<AppSearchBar> {
  TextEditingController? _internalController;
  TextEditingController get _effectiveController =>
      widget.controller ?? (_internalController ??= TextEditingController());

  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _hasText = _effectiveController.text.isNotEmpty;
    _effectiveController.addListener(_handleTextChange);
  }

  @override
  void didUpdateWidget(covariant AppSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_handleTextChange);
      _effectiveController.addListener(_handleTextChange);
      _hasText = _effectiveController.text.isNotEmpty;
    }
  }

  @override
  void dispose() {
    _effectiveController.removeListener(_handleTextChange);
    _internalController?.dispose();
    super.dispose();
  }

  void _handleTextChange() {
    final hasText = _effectiveController.text.isNotEmpty;
    if (hasText != _hasText) {
      setState(() => _hasText = hasText);
    }
  }

  void _handleClear() {
    _effectiveController.clear();
    widget.onChanged?.call('');
    widget.onClear?.call();
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);

    final leadingIcon =
        widget.leading ??
        AppIcon(
          AppIcons.search,
          size: AppIconSize.control,
          color: ext.textTertiary,
        );

    final List<Widget> trailingWidgets = [];
    if (widget.trailing != null) {
      trailingWidgets.addAll(widget.trailing!);
    }

    if (_hasText) {
      trailingWidgets.add(
        IconButton(
          icon: AppIcon(
            AppIcons.close,
            selected: true,
            size: AppIconSize.inline,
            color: ext.textTertiary,
          ),
          onPressed: _handleClear,
          tooltip: AppLocalizations.of(context)?.clearAction ?? 'Clear',
        ),
      );
    }

    return SearchBar(
      controller: _effectiveController,
      focusNode: widget.focusNode,
      autoFocus: widget.autofocus,
      hintText: widget.hintText,
      leading: leadingIcon,
      trailing: trailingWidgets.isNotEmpty ? trailingWidgets : null,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      elevation: WidgetStatePropertyAll(widget.elevation ?? 0),
      backgroundColor: widget.backgroundColor != null
          ? WidgetStatePropertyAll(widget.backgroundColor)
          : null,
      padding: WidgetStatePropertyAll(
        widget.padding ??
            const EdgeInsets.symmetric(horizontal: AppSpacing.base),
      ),
      constraints:
          widget.constraints ??
          const BoxConstraints(
            minHeight: AppSpacing.xxl,
            maxHeight: AppSpacing.xxl,
          ),
    );
  }
}
