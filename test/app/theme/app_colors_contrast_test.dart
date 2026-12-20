import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/tokens/app_colors.dart';

double _linearize(double channel) {
  return channel <= 0.03928
      ? channel / 12.92
      : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
}

double _relativeLuminance(Color color) {
  return 0.2126 * _linearize(color.r) +
      0.7152 * _linearize(color.g) +
      0.0722 * _linearize(color.b);
}

double _contrastRatio(Color foreground, Color background) {
  final l1 = _relativeLuminance(foreground);
  final l2 = _relativeLuminance(background);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('AppColors WCAG AA contrast (>= 4.5:1)', () {
    test('light theme text and semantic tokens pass on light surfaces', () {
      const surfaces = [
        AppColors.bgLight,
        AppColors.bgGroupedLight,
        AppColors.surfaceAlt,
      ];
      const foregrounds = {
        'textPrimary': AppColors.textPrimary,
        'textSecondary': AppColors.textSecondary,
        'textTertiary': AppColors.textTertiary,
        'primaryText': AppColors.primaryText,
        'successText': AppColors.successText,
        'warningText': AppColors.warningText,
        'errorText': AppColors.errorText,
        'infoText': AppColors.infoText,
        'aiText': AppColors.aiText,
        'navInactive': AppColors.navInactive,
      };

      for (final surface in surfaces) {
        for (final entry in foregrounds.entries) {
          final ratio = _contrastRatio(entry.value, surface);
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason: '${entry.key} on $surface contrast was ${ratio.toStringAsFixed(2)}:1',
          );
        }
      }
    });

    test('dark theme text and semantic tokens pass on dark surfaces', () {
      const surfaces = [
        AppColors.bgDark,
        AppColors.surfaceDark,
        AppColors.surfaceElevatedDark,
      ];
      const foregrounds = {
        'textPrimaryDark': AppColors.textPrimaryDark,
        'textSecondaryDark': AppColors.textSecondaryDark,
        'textTertiaryDark': AppColors.textTertiaryDark,
        'primaryTextDark': AppColors.primaryTextDark,
        'successTextDark': AppColors.successTextDark,
        'warningTextDark': AppColors.warningTextDark,
        'errorTextDark': AppColors.errorTextDark,
        'infoTextDark': AppColors.infoTextDark,
        'aiTextDark': AppColors.aiTextDark,
        'navInactiveDark': AppColors.navInactiveDark,
      };

      for (final surface in surfaces) {
        for (final entry in foregrounds.entries) {
          final ratio = _contrastRatio(entry.value, surface);
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason: '${entry.key} on $surface contrast was ${ratio.toStringAsFixed(2)}:1',
          );
        }
      }
    });
  });
}
