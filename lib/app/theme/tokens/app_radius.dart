import 'package:material_ui/material_ui.dart';

//  4. BORDER RADIUS
// ─────────────────────────────────────────────────────────────────────────────

class AppRadius {
  AppRadius._();

  static const double xs = 6.0;
  static const double sm = 10.0;
  static const double md = 14.0;
  static const double lg = 18.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
  static const double chip = 999.0;
  static const double button = 999.0;
  static const double card = 20.0;
  static const double full = 999.0; // pill/circle

  static const BorderRadius cardRadius = BorderRadius.all(Radius.circular(20));
  static const BorderRadius chipRadius = BorderRadius.all(Radius.circular(999));
  static const BorderRadius buttonRadius = BorderRadius.all(
    Radius.circular(999),
  );
  static const BorderRadius pillRadius = BorderRadius.all(Radius.circular(999));
  static const BorderRadius inputRadius = BorderRadius.all(Radius.circular(14));
  static const BorderRadius heroImageRadius = BorderRadius.all(
    Radius.circular(20),
  );
  static const BorderRadius sheetRadius = BorderRadius.vertical(
    top: Radius.circular(28),
  );
}

/// Continuous squircle shapes for cards, sheets, and dialogs.
/// Powered by Flutter's [RoundedSuperellipseBorder] for seamless curvature.
class SleraShapes {
  SleraShapes._();

  /// Squircle border for cards and containers.
  static ShapeBorder card({
    double radius = AppRadius.card,
    BorderSide side = BorderSide.none,
  }) {
    return RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(radius)),
      side: side,
    );
  }

  /// Top squircle border for bottom sheets.
  static ShapeBorder sheet({
    double radius = 28.0,
    BorderSide side = BorderSide.none,
  }) {
    return RoundedSuperellipseBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
      side: side,
    );
  }

  /// Full capsule stadium border for buttons and chips.
  static ShapeBorder pill({
    BorderSide side = BorderSide.none,
  }) {
    return StadiumBorder(side: side);
  }
}
