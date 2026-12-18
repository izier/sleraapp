import 'package:material_ui/material_ui.dart';

//  2. TYPOGRAPHY (Apple HIG Dynamic Type Scale — Plus Jakarta Sans)
// ─────────────────────────────────────────────────────────────────────────────
//
// Implements Apple's 11 canonical Dynamic Type text styles mapped to the
// bundled `Plus Jakarta Sans` typeface cleanly for Tactile Swiss Minimalism.
//
// Values follow Apple's published default-size specs:
//   • fontSize   — points at default accessibility size
//   • fontWeight — Regular (w400) for display/reading styles;
//                  Semibold (w600) for interactive/emphasis styles
//   • letterSpacing — Apple tracking converted to Flutter (same pt value)
//   • height     — Flutter line-height multiplier = leading ÷ fontSize
//
// ┌─────────────────┬──────┬────────┬──────────┬─────────┐
// │ Style           │  pt  │ Weight │ Tracking │ Leading │
// ├─────────────────┼──────┼────────┼──────────┼─────────┤
// │ Large Title     │  34  │  400   │  +0.37   │   41    │
// │ Title 1         │  28  │  400   │  +0.36   │   34    │
// │ Title 2         │  22  │  400   │  +0.35   │   28    │
// │ Title 3         │  20  │  400   │  +0.45   │   25    │
// │ Headline        │  17  │  600   │  -0.43   │   22    │
// │ Body            │  17  │  400   │  -0.43   │   22    │
// │ Callout         │  16  │  400   │  -0.32   │   21    │
// │ Subheadline     │  15  │  400   │  -0.23   │   20    │
// │ Footnote        │  13  │  400   │  -0.08   │   18    │
// │ Caption 1       │  12  │  400   │   0.00   │   16    │
// │ Caption 2       │  11  │  400   │  +0.07   │   13    │
// └─────────────────┴──────┴────────┴──────────┴─────────┘

class AppTypography {
  AppTypography._();

  // ── Font Family ──────────────────────────────────────────────────────────
  static const String fontFamily = 'Plus Jakarta Sans';
  static const String _font = fontFamily;
  static const List<FontFeature> _tabularFeatures = [
    FontFeature.tabularFigures(),
  ];

  // ── Large Title ──────────────────────────────────────────────────────────
  // Navigation bars, page heroes. Leading 41pt → height 41/34 ≈ 1.206.
  static const TextStyle largeTitle = TextStyle(
    fontFamily: _font,
    fontSize: 34,
    fontWeight: FontWeight.w400,
    letterSpacing: -1.53,
    height: 1.206, // 41 / 34
    fontFeatures: _tabularFeatures,
  );

  // Emphasis variant (e.g. bold hero headings outside navigation context).
  static const TextStyle largeTitleEmphasized = TextStyle(
    fontFamily: _font,
    fontSize: 34,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.53,
    height: 1.206,
    fontFeatures: _tabularFeatures,
  );

  // ── Title 1 ───────────────────────────────────────────────────────────────
  // Primary modal or sheet titles. Leading 34pt → height 34/28 ≈ 1.214.
  static const TextStyle title1 = TextStyle(
    fontFamily: _font,
    fontSize: 28,
    fontWeight: FontWeight.w400,
    letterSpacing: -1.12,
    height: 1.214, // 34 / 28
    fontFeatures: _tabularFeatures,
  );

  static const TextStyle title1Emphasized = TextStyle(
    fontFamily: _font,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -1.12,
    height: 1.214,
    fontFeatures: _tabularFeatures,
  );

  // ── Title 2 ───────────────────────────────────────────────────────────────
  // Section headings in lists/cards. Leading 28pt → height 28/22 ≈ 1.273.
  static const TextStyle title2 = TextStyle(
    fontFamily: _font,
    fontSize: 22,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.88,
    height: 1.273, // 28 / 22
    fontFeatures: _tabularFeatures,
  );

  static const TextStyle title2Emphasized = TextStyle(
    fontFamily: _font,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.88,
    height: 1.273,
    fontFeatures: _tabularFeatures,
  );

  // ── Title 3 ───────────────────────────────────────────────────────────────
  // Sub-section headings. Leading 25pt → height 25/20 = 1.25.
  static const TextStyle title3 = TextStyle(
    fontFamily: _font,
    fontSize: 20,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.60,
    height: 1.25, // 25 / 20
    fontFeatures: _tabularFeatures,
  );

  static const TextStyle title3Emphasized = TextStyle(
    fontFamily: _font,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.60,
    height: 1.25,
    fontFeatures: _tabularFeatures,
  );

  // ── Headline ─────────────────────────────────────────────────────────────
  // List row labels, grouped-table section headers. The only body-size style
  // Apple ships as Semibold by default. Leading 22pt → height 22/17 ≈ 1.294.
  static const TextStyle headline = TextStyle(
    fontFamily: _font,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.43,
    height: 1.294, // 22 / 17
  );

  // ── Body ──────────────────────────────────────────────────────────────────
  // Default reading text. Same metrics as Headline, Regular weight.
  static const TextStyle body = TextStyle(
    fontFamily: _font,
    fontSize: 17,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.43,
    height: 1.294, // 22 / 17
  );

  static const TextStyle bodyEmphasized = TextStyle(
    fontFamily: _font,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.43,
    height: 1.294,
  );

  // ── Callout ───────────────────────────────────────────────────────────────
  // Secondary body copy, annotation text. Leading 21pt → height 21/16 = 1.313.
  static const TextStyle callout = TextStyle(
    fontFamily: _font,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.32,
    height: 1.313, // 21 / 16
  );

  static const TextStyle calloutEmphasized = TextStyle(
    fontFamily: _font,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.32,
    height: 1.313,
  );

  // ── Subheadline ───────────────────────────────────────────────────────────
  // Supplementary labels beneath a headline. Leading 20pt → height 20/15 ≈ 1.333.
  static const TextStyle subheadline = TextStyle(
    fontFamily: _font,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.23,
    height: 1.333, // 20 / 15
  );

  static const TextStyle subheadlineEmphasized = TextStyle(
    fontFamily: _font,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.23,
    height: 1.333,
  );

  // ── Footnote ──────────────────────────────────────────────────────────────
  // Disclaimers, table footers, timestamps. Leading 18pt → height 18/13 ≈ 1.385.
  static const TextStyle footnote = TextStyle(
    fontFamily: _font,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.08,
    height: 1.385, // 18 / 13
    fontFeatures: _tabularFeatures,
  );

  static const TextStyle footnoteEmphasized = TextStyle(
    fontFamily: _font,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.08,
    height: 1.385,
    fontFeatures: _tabularFeatures,
  );

  // ── Caption 1 ─────────────────────────────────────────────────────────────
  // Image captions, secondary metadata. Leading 16pt → height 16/12 ≈ 1.333.
  static const TextStyle caption1 = TextStyle(
    fontFamily: _font,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.0,
    height: 1.333, // 16 / 12
    fontFeatures: _tabularFeatures,
  );

  static const TextStyle caption1Emphasized = TextStyle(
    fontFamily: _font,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.0,
    height: 1.333,
    fontFeatures: _tabularFeatures,
  );

  // ── Caption 2 ─────────────────────────────────────────────────────────────
  // Smallest readable text: badges, tags, fine print.
  // Leading 13pt → height 13/11 ≈ 1.182.
  static const TextStyle caption2 = TextStyle(
    fontFamily: _font,
    fontSize: 11,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.06,
    height: 1.182, // 13 / 11
    fontFeatures: _tabularFeatures,
  );

  static const TextStyle caption2Emphasized = TextStyle(
    fontFamily: _font,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.06,
    height: 1.182,
    fontFeatures: _tabularFeatures,
  );

  // ── Semantic UI Aliases ───────────────────────────────────────────────────
  // Convenience names mapped to the HIG scale so call-sites stay readable
  // without importing HIG terminology into product-layer code.

  /// Primary CTA button label — Headline weight at body size.
  static const TextStyle buttonLarge = headline;

  /// Secondary / compact button label — Subheadline emphasized.
  static const TextStyle buttonMedium = subheadlineEmphasized;

  /// Small button or chip label — Footnote emphasized.
  static const TextStyle buttonSmall = footnoteEmphasized;

  /// Prominent row or card label — Headline.
  static const TextStyle labelLarge = headline;

  /// Standard row secondary label — Subheadline.
  static const TextStyle labelMedium = subheadline;

  /// Dense list metadata — Footnote.
  static const TextStyle labelSmall = footnote;
}

/// Design-system text-style helpers for numeric alignment and formatting.
extension SleraTextStyleX on TextStyle {
  /// Enables proportional-height, fixed-width tabular numerals (`tnum`) so
  /// counters, timers, prices, and timestamps never jitter horizontally.
  TextStyle tabularFigures() =>
      copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}
