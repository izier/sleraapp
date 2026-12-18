import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

//  5. SHADOWS & ELEVATION
// ─────────────────────────────────────────────────────────────────────────────

class AppShadows {
  AppShadows._();

  static const List<BoxShadow> none = [];

  /// Whisper-quiet lift for hairline cards on warm chalk surfaces.
  static const List<BoxShadow> subtle = [
    BoxShadow(
      color: AppColors.cardShadowLight,
      blurRadius: 10,
      offset: Offset(0, 2),
      spreadRadius: -2,
    ),
  ];

  // Subtle card lift
  static const List<BoxShadow> card = [
    BoxShadow(
      color: AppColors.cardShadowLight,
      blurRadius: 16,
      offset: Offset(0, 4),
      spreadRadius: -2,
    ),
    BoxShadow(color: AppColors.overlayLight, blurRadius: 3, offset: Offset(0, 1)),
  ];

  // Floating action / CTA buttons (neutral elevation, zero colored glow)
  static const List<BoxShadow> ctaButton = [
    BoxShadow(
      color: AppColors.cardShadowLight,
      blurRadius: 12,
      offset: Offset(0, 3),
      spreadRadius: -2,
    ),
  ];

  // Bottom nav bar
  static const List<BoxShadow> navBar = [
    BoxShadow(
      color: AppColors.overlayLight,
      blurRadius: 20,
      offset: Offset(0, -2),
    ),
  ];

  // Floating capsule navigation bar & HUD toasts
  static const List<BoxShadow> floatingNav = [
    BoxShadow(
      color: AppColors.cardShadowLight,
      blurRadius: 20,
      offset: Offset(0, 6),
      spreadRadius: -2,
    ),
  ];

  // Subtle dark-mode depth for floating pills (nav bar, HUD toasts, PiP)
  static const List<BoxShadow> floatingNavDark = [
    BoxShadow(
      color: AppColors.floatingShadowDark,
      blurRadius: 18,
      offset: Offset(0, 6),
      spreadRadius: -2,
    ),
  ];

  // Segmented tab bar active thumb
  static const List<BoxShadow> tabThumbLight = [
    BoxShadow(
      color: AppColors.cardShadowLight,
      blurRadius: 4,
      offset: Offset(0, 1.5),
    ),
  ];

  static const List<BoxShadow> tabThumbDark = [
    BoxShadow(
      color: AppColors.cardShadowDark,
      blurRadius: 4,
      offset: Offset(0, 1.5),
    ),
  ];

  // Modal / sheet
  static const List<BoxShadow> modal = [
    BoxShadow(
      color: AppColors.cardShadowDark,
      blurRadius: 36,
      offset: Offset(0, -6),
    ),
  ];

  // Input focus
  static const List<BoxShadow> inputFocus = [
    BoxShadow(
      color: AppColors.inputFocusShadow,
      blurRadius: 0,
      spreadRadius: 2,
    ),
  ];

  // Image card overlay depth
  static const List<BoxShadow> imageCard = [
    BoxShadow(
      color: AppColors.cardShadowLight,
      blurRadius: 20,
      offset: Offset(0, 8),
      spreadRadius: -4,
    ),
  ];
}

// ─────────────────────────────────────────────────────────────────────────────
