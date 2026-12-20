import 'dart:math' as math;

import 'package:flutter/widgets.dart';

enum SleraScreenClass {
  mini,
  compact,
  medium,
  expanded,
  large;

  bool get isMini => this == SleraScreenClass.mini;
  bool get isCompact => this == SleraScreenClass.compact;
  bool get isPhone => isMini || isCompact;
  bool get isMediumUp => index >= SleraScreenClass.medium.index;
  bool get isExpandedUp => index >= SleraScreenClass.expanded.index;
  bool get isLarge => this == SleraScreenClass.large;
}

enum SleraNavigationMode { bottom, rail, extendedRail }

class SleraBreakpoints {
  const SleraBreakpoints._();

  static const double miniMax = 359;
  static const double compactMax = 599;
  static const double mediumMax = 839;
  static const double expandedMax = 1199;

  static const double dialogMaxWidth = 440.0;
  static const double bottomSheetMaxWidth = 600.0;

  static const double pageMaxWidth = 1160.0;
  static const double feedColumnMaxWidth = 600.0;
  static const double rightSidebarWidth = 300.0;
  static const double homeContainerMaxWidth = pageMaxWidth;
  static const double searchExploreMaxWidth = pageMaxWidth;
  static const double profileMaxWidth = pageMaxWidth;
  static const double workspaceMaxWidth = pageMaxWidth;
  static const double searchBarMaxWidth = pageMaxWidth;
  static const double desktopModalMaxWidth = 540.0;

  static bool isDesktop(double width) => classifyWidth(width).isExpandedUp;

  static SleraScreenClass classifyWidth(double width) {
    final normalized = width.isFinite ? math.max(0, width) : 0.0;
    if (normalized <= miniMax) return SleraScreenClass.mini;
    if (normalized <= compactMax) return SleraScreenClass.compact;
    if (normalized <= mediumMax) return SleraScreenClass.medium;
    if (normalized <= expandedMax) return SleraScreenClass.expanded;
    return SleraScreenClass.large;
  }

  static SleraScreenClass of(BuildContext context) {
    return classifyWidth(MediaQuery.sizeOf(context).width);
  }

  static bool isMediumUp(double width) {
    return classifyWidth(width).isMediumUp;
  }

  static SleraNavigationMode navigationModeForWidth(double width) {
    final screenClass = classifyWidth(width);
    if (screenClass.isPhone) return SleraNavigationMode.bottom;
    if (screenClass.isLarge) return SleraNavigationMode.extendedRail;
    return SleraNavigationMode.rail;
  }

  static bool supportsTwoPane(double width) {
    return classifyWidth(width).isExpandedUp;
  }

  static double contentMaxWidthForWidth(double width) {
    return switch (classifyWidth(width)) {
      SleraScreenClass.mini => double.infinity,
      SleraScreenClass.compact => double.infinity,
      SleraScreenClass.medium => 760,
      SleraScreenClass.expanded => 1040,
      SleraScreenClass.large => pageMaxWidth,
    };
  }

  static double contentSidePaddingForWidth(
    double width, {
    double compactPadding = 16,
  }) {
    return switch (classifyWidth(width)) {
      SleraScreenClass.mini => compactPadding,
      SleraScreenClass.compact => compactPadding,
      SleraScreenClass.medium => 24,
      SleraScreenClass.expanded => 32,
      SleraScreenClass.large => 40,
    };
  }

  static int gridColumnsForWidth(
    double width, {
    double minTileWidth = 260,
    int maxColumns = 4,
  }) {
    final normalizedWidth = width.isFinite ? math.max(0, width) : 0.0;
    if (normalizedWidth <= compactMax) return 1;
    final safeMinTileWidth = math.max(160, minTileWidth);
    final raw = (normalizedWidth / safeMinTileWidth).floor();
    return raw.clamp(1, maxColumns);
  }
}
