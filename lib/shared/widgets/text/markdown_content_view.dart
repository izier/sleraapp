import 'package:flutter/material.dart';

import '../../../app/theme/tokens/app_colors.dart';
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final baseTextColor = theme.colorScheme.onSurface;

    final defaultBodyStyle = AppTypography.body.copyWith(
      height: 1.5,
      color: baseTextColor.withValues(alpha: 0.85),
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
      if (line.trim() == '---' || line.trim() == '***' || line.trim() == '___') {
        widgets.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Divider(
              height: 1,
              thickness: 0.5,
              color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.1),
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
                fontWeight: FontWeight.bold,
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
                fontWeight: FontWeight.bold,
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
              style: AppTypography.headline.copyWith(
                fontWeight: FontWeight.bold,
                color: baseTextColor,
              ),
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
                  padding: const EdgeInsets.only(top: 6.0, right: 8.0),
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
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
            text: _parseInlineMarkdown(
              line,
              defaultBodyStyle,
              baseTextColor,
            ),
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
      spans.add(
        TextSpan(
          text: rawText.substring(lastIndex),
          style: baseStyle,
        ),
      );
    }

    return TextSpan(children: spans);
  }
}
