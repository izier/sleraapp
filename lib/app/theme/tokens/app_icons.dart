import 'package:flutter/cupertino.dart';

/// Semantic paired representation of a Cupertino icon with outline and filled states.
@immutable
class AppIconPair {
  const AppIconPair(this.outline, this.fill);

  final IconData outline;
  final IconData fill;

  /// Returns the corresponding IconData based on selection or active state.
  IconData resolve({bool selected = false}) => selected ? fill : outline;
}

/// Standard optical size tokens for Cupertino icons across Slera.
/// Compensates for hairline strokes when placed adjacent to text weights.
abstract final class AppIconSize {
  /// 16pt — Footnote, caption, dense table cells
  static const double inline = 16.0;

  /// 20pt — Form inputs, list tile trailing actions, action chips
  static const double control = 20.0;

  /// 24pt — Bottom navigation bar, app bar icons, tab bars
  static const double nav = 24.0;

  /// 28pt — Prominent card headers, floating buttons, modal headers
  static const double feature = 28.0;

  /// 40pt — Empty states, paywall features, recipe hero headers
  static const double hero = 40.0;
}

/// Central semantic icon registry strictly backed by CupertinoIcons.
/// Honors Slera Rule 1: "icon must use cupertino".
abstract final class AppIcons {
  // ── Navigation & Primary Destinations ──────────────────────────────────────
  static const pantry = AppIconPair(
    CupertinoIcons.cube_box,
    CupertinoIcons.cube_box_fill,
  );
  static const recipes = AppIconPair(
    CupertinoIcons.book,
    CupertinoIcons.book_fill,
  );
  static const shopping = AppIconPair(
    CupertinoIcons.cart,
    CupertinoIcons.cart_fill,
  );
  static const cook = AppIconPair(
    CupertinoIcons.flame,
    CupertinoIcons.flame_fill,
  );
  static const profile = AppIconPair(
    CupertinoIcons.person,
    CupertinoIcons.person_fill,
  );

  // ── Actions & Controls ─────────────────────────────────────────────────────
  static const search = AppIconPair(
    CupertinoIcons.search,
    CupertinoIcons.search,
  );
  static const timer = AppIconPair(
    CupertinoIcons.timer,
    CupertinoIcons.timer_fill,
  );
  static const camera = AppIconPair(
    CupertinoIcons.camera,
    CupertinoIcons.camera_fill,
  );
  static const gallery = AppIconPair(
    CupertinoIcons.photo_on_rectangle,
    CupertinoIcons.photo_fill_on_rectangle_fill,
  );
  static const edit = AppIconPair(
    CupertinoIcons.pencil,
    CupertinoIcons.pencil_ellipsis_rectangle,
  );
  static const delete = AppIconPair(
    CupertinoIcons.trash,
    CupertinoIcons.trash_fill,
  );
  static const close = AppIconPair(
    CupertinoIcons.xmark,
    CupertinoIcons.xmark_circle_fill,
  );
  static const back = AppIconPair(
    CupertinoIcons.chevron_back,
    CupertinoIcons.chevron_back,
  );
  static const forward = AppIconPair(
    CupertinoIcons.chevron_forward,
    CupertinoIcons.chevron_forward,
  );
  static const check = AppIconPair(
    CupertinoIcons.checkmark,
    CupertinoIcons.checkmark_circle_fill,
  );
  static const add = AppIconPair(
    CupertinoIcons.add,
    CupertinoIcons.add_circled_solid,
  );
  static const share = AppIconPair(
    CupertinoIcons.share,
    CupertinoIcons.share_solid,
  );
  static const filter = AppIconPair(
    CupertinoIcons.slider_horizontal_3,
    CupertinoIcons.slider_horizontal_3,
  );
  static const more = AppIconPair(
    CupertinoIcons.ellipsis,
    CupertinoIcons.ellipsis_circle_fill,
  );

  // ── Feedback & Semantic Status ─────────────────────────────────────────────
  static const star = AppIconPair(
    CupertinoIcons.star,
    CupertinoIcons.star_fill,
  );
  static const heart = AppIconPair(
    CupertinoIcons.heart,
    CupertinoIcons.heart_fill,
  );
  static const info = AppIconPair(
    CupertinoIcons.info_circle,
    CupertinoIcons.info_circle_fill,
  );
  static const warning = AppIconPair(
    CupertinoIcons.exclamationmark_triangle,
    CupertinoIcons.exclamationmark_triangle_fill,
  );
  static const error = AppIconPair(
    CupertinoIcons.exclamationmark_circle,
    CupertinoIcons.exclamationmark_circle_fill,
  );

  // ── AI & Intelligence Features ─────────────────────────────────────────────
  static const aiSparkles = AppIconPair(
    CupertinoIcons.sparkles,
    CupertinoIcons.sparkles,
  );
  static const barcode = AppIconPair(
    CupertinoIcons.barcode_viewfinder,
    CupertinoIcons.barcode_viewfinder,
  );
  static const mic = AppIconPair(
    CupertinoIcons.mic,
    CupertinoIcons.mic_fill,
  );
}

/// Standardized Slera icon widget rendering Cupertino icons with optical weights.
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.iconPair, {
    super.key,
    this.selected = false,
    this.size = AppIconSize.nav,
    this.color,
  });

  final AppIconPair iconPair;
  final bool selected;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Icon(
      iconPair.resolve(selected: selected),
      size: size,
      color: color,
    );
  }
}
