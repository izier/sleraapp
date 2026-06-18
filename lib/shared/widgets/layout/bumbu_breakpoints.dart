import 'dart:math' as math;

import 'package:flutter/widgets.dart';

enum BumbuScreenClass {
  mini,
  compact,
  medium,
  expanded,
  large;

  bool get isMini => this == BumbuScreenClass.mini;
  bool get isCompact => this == BumbuScreenClass.compact;
  bool get isPhone => isMini || isCompact;
  bool get isMediumUp => index >= BumbuScreenClass.medium.index;
  bool get isExpandedUp => index >= BumbuScreenClass.expanded.index;
  bool get isLarge => this == BumbuScreenClass.large;
}

enum BumbuNavigationMode { bottom, rail, extendedRail }

class BumbuBreakpoints {
  const BumbuBreakpoints._();

  static const double miniMax = 319;
  static const double compactMax = 599;
  static const double mediumMax = 839;
  static const double expandedMax = 1199;

  static BumbuScreenClass classifyWidth(double width) {
    final normalized = width.isFinite ? math.max(0, width) : 0.0;
    if (normalized <= miniMax) return BumbuScreenClass.mini;
    if (normalized <= compactMax) return BumbuScreenClass.compact;
    if (normalized <= mediumMax) return BumbuScreenClass.medium;
    if (normalized <= expandedMax) return BumbuScreenClass.expanded;
    return BumbuScreenClass.large;
  }

  static BumbuScreenClass of(BuildContext context) {
    return classifyWidth(MediaQuery.sizeOf(context).width);
  }

  static BumbuNavigationMode navigationModeForWidth(double width) {
    final screenClass = classifyWidth(width);
    if (screenClass.isPhone) return BumbuNavigationMode.bottom;
    if (screenClass.isLarge) return BumbuNavigationMode.extendedRail;
    return BumbuNavigationMode.rail;
  }

  static bool supportsTwoPane(double width) {
    return classifyWidth(width).isExpandedUp;
  }

  static double contentMaxWidthForWidth(double width) {
    return switch (classifyWidth(width)) {
      BumbuScreenClass.mini => double.infinity,
      BumbuScreenClass.compact => double.infinity,
      BumbuScreenClass.medium => 760,
      BumbuScreenClass.expanded => 1040,
      BumbuScreenClass.large => 1280,
    };
  }

  static double contentSidePaddingForWidth(
    double width, {
    double compactPadding = 16,
  }) {
    return switch (classifyWidth(width)) {
      BumbuScreenClass.mini => compactPadding,
      BumbuScreenClass.compact => compactPadding,
      BumbuScreenClass.medium => 24,
      BumbuScreenClass.expanded => 32,
      BumbuScreenClass.large => 40,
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
