import 'package:material_ui/material_ui.dart';

//  7. ANIMATIONS
//     Centralized durations, curves, and reusable animated widgets.
//     Strategy: snappy base (140-200 ms) + zero-slop calibrated springs.
// -----------------------------------------------------------------------------

class AppAnimations {
  AppAnimations._();

  // -- Durations -------------------------------------------------------------
  /// Instant feedback -- icon color swap, ripple start            (micro)
  static const Duration micro = Duration(milliseconds: 120);

  /// Tactile press animation duration
  static const Duration pressDuration = Duration(milliseconds: 140);

  /// Button press, chip select, switch toggle                    (snappy base)
  static const Duration fast = Duration(milliseconds: 160);

  /// Nav indicator slide, card lift, input border               (snappy base)
  static const Duration base = Duration(milliseconds: 240);

  /// Bottom sheet, dialog entrance, page hero                   (smooth)
  static const Duration medium = Duration(milliseconds: 280);

  /// Route transitions, theme switch                            (smooth)
  static const Duration slow = Duration(milliseconds: 350);

  /// Tooltip wait duration
  static const Duration tooltipWait = Duration(milliseconds: 500);

  /// Default toast auto-dismiss duration
  static const Duration toastDuration = Duration(seconds: 3);

  /// Skeleton shimmer cycle                                      (ambient)
  static const Duration shimmer = Duration(milliseconds: 1400);

  // -- Curves ----------------------------------------------------------------
  /// Standard ease -- most UI state changes
  static const Curve standard = Curves.easeInOut;

  /// Entrance -- elements appearing on screen
  static const Curve enter = Curves.easeOut;

  /// Exit -- elements leaving screen
  static const Curve exit = Curves.easeIn;

  /// Clean ease-out deceleration curve (zero cartoon overshoot)
  static const Curve spring = Cubic(0.22, 1.0, 0.36, 1.0);

  /// Dedicated curve for tap press / depress
  static const Curve springCurve = Cubic(0.22, 1.0, 0.36, 1.0);

  /// Decelerate -- bottom sheet / modal slide-up
  static const Curve decelerate = Curves.decelerate;

  /// Emphasised -- Material 3 expressive nav indicator
  static const Curve emphasized = Curves.easeInOutCubicEmphasized;

  // -- Calibrated Spring Physics (Liquid Native v3.0) ------------------------
  /// Snappy micro-interactions: button press, chips, segmented thumb, toggles.
  static const SpringDescription snappySpring = SpringDescription(
    mass: 1.0,
    stiffness: 420.0,
    damping: 32.0,
  );

  /// Fluid spatial transitions: tab slides, card morphs, sheets, HUD toasts.
  static const SpringDescription fluidSpring = SpringDescription(
    mass: 1.0,
    stiffness: 320.0,
    damping: 30.0,
  );

  /// Gentle ambient transitions: expanding panels and calm reveals.
  static const SpringDescription gentleSpring = SpringDescription(
    mass: 1.0,
    stiffness: 240.0,
    damping: 28.0,
  );

  /// Returns true when the platform requests reduced motion
  /// (`MediaQuery.disableAnimationsOf`).
  static bool isReducedMotion(BuildContext context) {
    return MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  /// Resolves [duration] to [Duration.zero] when the platform requests
  /// reduced motion (`MediaQuery.disableAnimationsOf`).
  ///
  /// Note: Avoid passing [Duration.zero] into Flutter's [AnimatedSize] or
  /// [AnimatedCrossFade], whose render object mutates listeners synchronously
  /// inside `performLayout`; guard those widgets with [isReducedMotion] instead.
  static Duration resolve(BuildContext context, Duration duration) {
    return isReducedMotion(context) ? Duration.zero : duration;
  }
}
