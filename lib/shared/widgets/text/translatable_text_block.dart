import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/ai/ai_providers.dart';
import '../../../services/ai/recipe_translation_service.dart';
import '../loading/loading_widgets.dart';

/// Displays social text (comment, review, or Plate note) with automatic line
/// truncation ("Show more" / "Show less") and an optional quiet inline
/// "See translation" / "See original" toggle powered by
/// [RecipeTranslationService].
class TranslatableTextBlock extends ConsumerStatefulWidget {
  const TranslatableTextBlock({
    super.key,
    required this.text,
    this.style,
    this.maxLines = 4,
    this.sourceLanguage,
    this.enableTranslation = true,
    this.compact = false,
    this.onTapLink,
  });

  final String text;
  final TextStyle? style;
  final int maxLines;
  final String? sourceLanguage;
  final bool enableTranslation;
  final bool compact;
  final VoidCallback? onTapLink;

  @override
  ConsumerState<TranslatableTextBlock> createState() =>
      _TranslatableTextBlockState();
}

class _TranslatableTextBlockState extends ConsumerState<TranslatableTextBlock> {
  bool _expanded = false;
  bool _showTranslated = false;
  bool _isTranslating = false;
  String? _translatedText;

  @override
  void didUpdateWidget(covariant TranslatableTextBlock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _translatedText = null;
      _showTranslated = false;
      _isTranslating = false;
    }
  }

  Future<void> _toggleTranslation() async {
    if (_isTranslating) return;
    if (_showTranslated) {
      setState(() => _showTranslated = false);
      return;
    }
    if (_translatedText != null) {
      setState(() => _showTranslated = true);
      return;
    }

    final targetLocale = Localizations.localeOf(context).languageCode;
    setState(() => _isTranslating = true);
    try {
      final result = await ref
          .read(recipeTranslationServiceProvider)
          .translateText(
            widget.text,
            targetLanguage: targetLocale,
            sourceLanguage: widget.sourceLanguage,
          );
      if (!mounted) return;
      setState(() {
        _translatedText = result;
        _showTranslated = true;
        _isTranslating = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isTranslating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final targetLocale = Localizations.localeOf(context).languageCode;
    final effectiveStyle =
        widget.style ??
        AppTypography.subheadline.copyWith(color: ext.textPrimary, height: 1.35);

    final activeText = _showTranslated && _translatedText != null
        ? _translatedText!
        : widget.text;

    final canTranslate =
        widget.enableTranslation &&
        (_showTranslated ||
            RecipeTranslationService.shouldOfferTextTranslation(
              text: widget.text,
              targetLanguage: targetLocale,
              declaredLanguage: widget.sourceLanguage,
            ));

    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: activeText, style: effectiveStyle),
          maxLines: widget.maxLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(
          maxWidth: constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : double.infinity,
        );
        final isOverflowing = painter.didExceedMaxLines;
        painter.dispose();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              activeText,
              style: effectiveStyle,
              maxLines: _expanded ? null : widget.maxLines,
              overflow: _expanded
                  ? TextOverflow.visible
                  : TextOverflow.ellipsis,
            ),
            if (isOverflowing || _expanded || canTranslate) ...[
              SizedBox(height: widget.compact ? AppSpacing.xxs : AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.xxs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (isOverflowing || _expanded)
                    GestureDetector(
                      onTap: () => setState(() => _expanded = !_expanded),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          _expanded ? t.showLess : t.showMore,
                          style: AppTypography.caption1Emphasized.copyWith(
                            color: ext.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  if (canTranslate)
                    GestureDetector(
                      onTap: _toggleTranslation,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: _isTranslating
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(
                                    width: 11,
                                    height: 11,
                                    child: AppleSmallLoadingIndicator(),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Text(
                                    t.translatingText,
                                    style: AppTypography.caption1.copyWith(
                                      color: ext.textSecondary,
                                    ),
                                  ),
                                ],
                              )
                            : Text(
                                _showTranslated
                                    ? t.seeOriginal
                                    : t.seeTranslation,
                                style: AppTypography.caption1Emphasized
                                    .copyWith(color: ext.primaryText),
                              ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}
