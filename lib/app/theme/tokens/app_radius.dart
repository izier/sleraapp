import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

//  4. BORDER RADIUS
// ─────────────────────────────────────────────────────────────────────────────

class AppRadius {
  AppRadius._();

  static const double xxs = 4.0;
  static const double xs = 6.0;
  static const double badge = 8.0;
  static const double sm = 10.0;
  static const double md = 14.0;
  static const double input = md;
  static const double media = 16.0;
  static const double lg = 18.0;
  static const double bubble = 18.0;
  static const double card = 20.0;
  static const double dialog = 22.0;
  static const double xl = 24.0;
  static const double sheet = 28.0;
  static const double xxl = 32.0;
  static const double chip = 999.0;
  static const double button = 999.0;
  static const double full = 999.0; // pill/circle

  static const BorderRadius xxsRadius = BorderRadius.all(Radius.circular(xxs));
  static const BorderRadius xsRadius = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius badgeRadius = BorderRadius.all(
    Radius.circular(badge),
  );
  static const BorderRadius smRadius = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdRadius = BorderRadius.all(Radius.circular(md));
  static const BorderRadius mediaRadius = BorderRadius.all(
    Radius.circular(media),
  );
  static const BorderRadius lgRadius = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius bubbleRadius = BorderRadius.all(
    Radius.circular(bubble),
  );
  static const BorderRadius cardRadius = BorderRadius.all(Radius.circular(card));
  static const BorderRadius dialogRadius = BorderRadius.all(
    Radius.circular(dialog),
  );
  static const BorderRadius xlRadius = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius xxlRadius = BorderRadius.all(Radius.circular(xxl));
  static const BorderRadius chipRadius = BorderRadius.all(Radius.circular(full));
  static const BorderRadius buttonRadius = BorderRadius.all(
    Radius.circular(full),
  );
  static const BorderRadius pillRadius = BorderRadius.all(Radius.circular(full));
  static const BorderRadius inputRadius = BorderRadius.all(Radius.circular(md));
  static const BorderRadius heroImageRadius = BorderRadius.all(
    Radius.circular(card),
  );
  static const BorderRadius sheetRadius = BorderRadius.vertical(
    top: Radius.circular(sheet),
  );
}

/// Continuous squircle shapes for cards, sheets, and dialogs.
/// Powered by Flutter's [RoundedSuperellipseBorder] for seamless curvature.
class SleraShapes {
  SleraShapes._();

  /// Squircle border for cards and containers.
  static OutlinedBorder card({
    double radius = AppRadius.card,
    BorderSide side = BorderSide.none,
  }) {
    final borderRadius = BorderRadius.all(Radius.circular(radius));
    if (kIsWeb) {
      return RoundedRectangleBorder(borderRadius: borderRadius, side: side);
    }
    return RoundedSuperellipseBorder(borderRadius: borderRadius, side: side);
  }

  /// Compact squircle border for badges, status tags, and thumbnails.
  static OutlinedBorder badge({
    double radius = AppRadius.badge,
    BorderSide side = BorderSide.none,
  }) {
    final borderRadius = BorderRadius.all(Radius.circular(radius));
    if (kIsWeb) {
      return RoundedRectangleBorder(borderRadius: borderRadius, side: side);
    }
    return RoundedSuperellipseBorder(borderRadius: borderRadius, side: side);
  }

  /// Squircle border for media containers and thumbnails.
  static OutlinedBorder media({
    double radius = AppRadius.media,
    BorderSide side = BorderSide.none,
  }) {
    final borderRadius = BorderRadius.all(Radius.circular(radius));
    if (kIsWeb) {
      return RoundedRectangleBorder(borderRadius: borderRadius, side: side);
    }
    return RoundedSuperellipseBorder(borderRadius: borderRadius, side: side);
  }

  /// Top squircle border for bottom sheets.
  static OutlinedBorder sheet({
    double radius = AppRadius.sheet,
    BorderSide side = BorderSide.none,
  }) {
    final borderRadius = BorderRadius.vertical(top: Radius.circular(radius));
    if (kIsWeb) {
      return RoundedRectangleBorder(borderRadius: borderRadius, side: side);
    }
    return RoundedSuperellipseBorder(borderRadius: borderRadius, side: side);
  }

  /// Full capsule stadium border for buttons and chips.
  static OutlinedBorder pill({
    BorderSide side = BorderSide.none,
  }) {
    return StadiumBorder(side: side);
  }
}
