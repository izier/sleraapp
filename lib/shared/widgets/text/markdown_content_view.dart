import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';

/// A lightweight, clean Markdown renderer for documents, policies, and text notes.
class MarkdownContentView extends StatelessWidget {
  const MarkdownContentView({
    super.key,
    required this.data,
    this.textStyle,
    this.selectable = false,
  });

  final String data;
  final TextStyle? textStyle;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final baseTextColor = ext.textPrimary;

    final defaultBodyStyle = (textStyle ?? AppTypography.body).copyWith(
      height: textStyle?.height ?? 1.5,
      color: textStyle?.color ?? ext.textSecondary,
    );

    final lines = data.split('\n');
    final widgets = <Widget>[];

    var i = 0;
    while (i < lines.length) {
      final line = lines[i].trimRight();

      // Empty line -> small spacing
      if (line.trim().isEmpty) {
        widgets.add(const SizedBox(height: AppSpacing.sm));
        i++;
        continue;
      }

      // Horizontal Rule
      if (line.trim() == '---' ||
          line.trim() == '***' ||
          line.trim() == '___') {
        widgets.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Divider(
              height: 1,
              thickness: 0.5,
              color: ext.dividerColor,
            ),
          ),
        );
        i++;
        continue;
      }

      // H1: # Title
      if (line.startsWith('# ')) {
        final text = line.substring(2).trim();
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.sm,
              bottom: AppSpacing.xs,
            ),
            child: Text(
              text,
              style: AppTypography.title2Emphasized.copyWith(
                color: baseTextColor,
              ),
            ),
          ),
        );
        i++;
        continue;
      }

      // H2: ## Section
      if (line.startsWith('## ')) {
        final text = line.substring(3).trim();
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.md,
              bottom: AppSpacing.xs,
            ),
            child: Text(
              text,
              style: AppTypography.title3Emphasized.copyWith(
                color: baseTextColor,
              ),
            ),
          ),
        );
        i++;
        continue;
      }

      // H3: ### Subsection
      if (line.startsWith('### ')) {
        final text = line.substring(4).trim();
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.sm,
              bottom: AppSpacing.xs,
            ),
            child: Text(
              text,
              style: AppTypography.headline.copyWith(color: baseTextColor),
            ),
          ),
        );
        i++;
        continue;
      }

      // Bullet List Item: - text or * text
      if (line.startsWith('- ') || line.startsWith('* ')) {
        final text = line.substring(2).trim();
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.sm,
              bottom: AppSpacing.xs,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(
                    top: AppSpacing.sm,
                    right: AppSpacing.sm,
                  ),
                  child: Container(
                    width: AppSpacing.xs6,
                    height: AppSpacing.xs6,
                    decoration: BoxDecoration(
                      color: ext.primaryText,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Expanded(
                  child: RichText(
                    text: _parseInlineMarkdown(
                      text,
                      defaultBodyStyle,
                      baseTextColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        i++;
        continue;
      }

      // Standard Paragraph
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: RichText(
            text: _parseInlineMarkdown(line, defaultBodyStyle, baseTextColor),
          ),
        ),
      );
      i++;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: widgets,
    );
  }

  static TextSpan _parseInlineMarkdown(
    String rawText,
    TextStyle baseStyle,
    Color baseTextColor,
  ) {
    final spans = <InlineSpan>[];
    final regex = RegExp(r'\*\*(.*?)\*\*');
    var lastIndex = 0;

    for (final match in regex.allMatches(rawText)) {
      if (match.start > lastIndex) {
        spans.add(
          TextSpan(
            text: rawText.substring(lastIndex, match.start),
            style: baseStyle,
          ),
        );
      }
      final boldText = match.group(1) ?? '';
      spans.add(
        TextSpan(
          text: boldText,
          style: baseStyle.copyWith(
            fontWeight: FontWeight.bold,
            color: baseTextColor,
          ),
        ),
      );
      lastIndex = match.end;
    }

    if (lastIndex < rawText.length) {
      spans.add(TextSpan(text: rawText.substring(lastIndex), style: baseStyle));
    }

    return TextSpan(children: spans);
  }
}
