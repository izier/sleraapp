import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'slera_icons.dart';

export 'slera_icons.dart';

/// Semantic paired representation of a vector icon with outline and filled states.
/// Backed by the custom Slera kitchen-native vector system with graceful Cupertino fallback.
@immutable
class AppIconPair {
  const AppIconPair(this.outline, this.fill, {this.svgOutline, this.svgFill});

  /// Const constructor creating a pair directly from SVG asset paths
  const AppIconPair.svg({
    required this.svgOutline,
    required this.svgFill,
    this.outline = CupertinoIcons.question,
    this.fill = CupertinoIcons.question_circle_fill,
  });

  final IconData outline;
  final IconData fill;
  final String? svgOutline;
  final String? svgFill;

  /// Returns the corresponding IconData based on selection or active state.
  IconData resolve({bool selected = false}) => selected ? fill : outline;

  /// Returns the corresponding SVG path based on selection or active state.
  String? resolveSvg({bool selected = false}) =>
      selected ? (svgFill ?? svgOutline) : svgOutline;
}

/// Standard optical size tokens for icons across Slera.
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

/// Central semantic icon registry strictly backed by the Slera Kitchen Vector System.
abstract final class AppIcons {
  // ── Navigation & Primary Destinations ──────────────────────────────────────
  static const home = AppIconPair(
    CupertinoIcons.house,
    CupertinoIcons.house_fill,
    svgOutline: SleraIcons.house,
    svgFill: SleraIcons.houseFill,
  );
  static const kitchen = AppIconPair(
    CupertinoIcons.archivebox,
    CupertinoIcons.archivebox_fill,
    svgOutline: SleraIcons.archivebox,
    svgFill: SleraIcons.archiveboxFill,
  );
  static const activity = AppIconPair(
    CupertinoIcons.rectangle_stack,
    CupertinoIcons.rectangle_stack_fill,
    svgOutline: SleraIcons.rectangle_stack,
    svgFill: SleraIcons.rectangle_stackFill,
  );
  static const chat = AppIconPair(
    CupertinoIcons.chat_bubble,
    CupertinoIcons.chat_bubble_fill,
    svgOutline: SleraIcons.chat_bubble,
    svgFill: SleraIcons.chat_bubbleFill,
  );
  static const pantry = AppIconPair(
    CupertinoIcons.cube_box,
    CupertinoIcons.cube_box_fill,
    svgOutline: SleraIcons.pantry_container,
    svgFill: SleraIcons.pantry_containerFill,
  );
  static const recipes = AppIconPair(
    CupertinoIcons.book,
    CupertinoIcons.book_fill,
    svgOutline: SleraIcons.book,
    svgFill: SleraIcons.bookFill,
  );
  static const shopping = AppIconPair(
    CupertinoIcons.cart,
    CupertinoIcons.cart_fill,
    svgOutline: SleraIcons.cart,
    svgFill: SleraIcons.cartFill,
  );
  static const cook = AppIconPair(
    CupertinoIcons.flame,
    CupertinoIcons.flame_fill,
    svgOutline: SleraIcons.flame,
    svgFill: SleraIcons.flameFill,
  );
  static const profile = AppIconPair(
    CupertinoIcons.person,
    CupertinoIcons.person_fill,
    svgOutline: SleraIcons.person,
    svgFill: SleraIcons.personFill,
  );

  // ── Actions & Controls ─────────────────────────────────────────────────────
  static const search = AppIconPair(
    CupertinoIcons.search,
    CupertinoIcons.search,
    svgOutline: SleraIcons.search,
    svgFill: SleraIcons.searchFill,
  );
  static const timer = AppIconPair(
    CupertinoIcons.timer,
    CupertinoIcons.timer_fill,
    svgOutline: SleraIcons.timer,
    svgFill: SleraIcons.timerFill,
  );
  static const camera = AppIconPair(
    CupertinoIcons.camera,
    CupertinoIcons.camera_fill,
    svgOutline: SleraIcons.camera,
    svgFill: SleraIcons.cameraFill,
  );
  static const gallery = AppIconPair(
    CupertinoIcons.photo_on_rectangle,
    CupertinoIcons.photo_fill_on_rectangle_fill,
    svgOutline: SleraIcons.photo_on_rectangle,
    svgFill: SleraIcons.photo_on_rectangleFill,
  );
  static const edit = AppIconPair(
    CupertinoIcons.pencil,
    CupertinoIcons.pencil_ellipsis_rectangle,
    svgOutline: SleraIcons.pencil,
    svgFill: SleraIcons.pencilFill,
  );
  static const delete = AppIconPair(
    CupertinoIcons.trash,
    CupertinoIcons.trash_fill,
    svgOutline: SleraIcons.trash,
    svgFill: SleraIcons.trashFill,
  );
  static const close = AppIconPair(
    CupertinoIcons.xmark,
    CupertinoIcons.xmark_circle_fill,
    svgOutline: SleraIcons.xmark,
    svgFill: SleraIcons.xmark_circleFill,
  );
  static const back = AppIconPair(
    CupertinoIcons.chevron_back,
    CupertinoIcons.chevron_back,
    svgOutline: SleraIcons.chevron_back,
    svgFill: SleraIcons.chevron_backFill,
  );
  static const forward = AppIconPair(
    CupertinoIcons.chevron_forward,
    CupertinoIcons.chevron_forward,
    svgOutline: SleraIcons.chevron_forward,
    svgFill: SleraIcons.chevron_forwardFill,
  );
  static const check = AppIconPair(
    CupertinoIcons.checkmark,
    CupertinoIcons.checkmark_circle_fill,
    svgOutline: SleraIcons.checkmark,
    svgFill: SleraIcons.checkmark_circleFill,
  );
  static const checkSquare = AppIconPair(
    CupertinoIcons.checkmark_square,
    CupertinoIcons.checkmark_square_fill,
    svgOutline: SleraIcons.checkmark_square,
    svgFill: SleraIcons.checkmark_squareFill,
  );
  static const add = AppIconPair(
    CupertinoIcons.add,
    CupertinoIcons.add_circled_solid,
    svgOutline: SleraIcons.plus,
    svgFill: SleraIcons.plus_circleFill,
  );
  static const share = AppIconPair(
    CupertinoIcons.share,
    CupertinoIcons.share_solid,
    svgOutline: SleraIcons.share,
    svgFill: SleraIcons.shareFill,
  );
  static const repost = AppIconPair(
    CupertinoIcons.arrow_2_squarepath,
    CupertinoIcons.arrow_2_squarepath,
    svgOutline: SleraIcons.repost,
    svgFill: SleraIcons.repostFill,
  );
  static const filter = AppIconPair(
    CupertinoIcons.slider_horizontal_3,
    CupertinoIcons.slider_horizontal_3,
    svgOutline: SleraIcons.slider_horizontal_3,
    svgFill: SleraIcons.slider_horizontal_3Fill,
  );
  static const more = AppIconPair(
    CupertinoIcons.ellipsis,
    CupertinoIcons.ellipsis_circle_fill,
    svgOutline: SleraIcons.ellipsis,
    svgFill: SleraIcons.ellipsis_circleFill,
  );
  static const refresh = AppIconPair(
    CupertinoIcons.arrow_clockwise,
    CupertinoIcons.arrow_clockwise_circle_fill,
    svgOutline: SleraIcons.arrow_clockwise,
    svgFill: SleraIcons.arrow_clockwiseFill,
  );
  static const bookmark = AppIconPair(
    CupertinoIcons.bookmark,
    CupertinoIcons.bookmark_fill,
    svgOutline: SleraIcons.bookmark,
    svgFill: SleraIcons.bookmarkFill,
  );
  static const play = AppIconPair(
    CupertinoIcons.play,
    CupertinoIcons.play_fill,
    svgOutline: SleraIcons.play,
    svgFill: SleraIcons.playFill,
  );
  static const pause = AppIconPair(
    CupertinoIcons.pause,
    CupertinoIcons.pause_fill,
    svgOutline: SleraIcons.pause,
    svgFill: SleraIcons.pauseFill,
  );
  static const fullscreen = AppIconPair(
    CupertinoIcons.fullscreen,
    CupertinoIcons.fullscreen,
    svgOutline: SleraIcons.fullscreen,
    svgFill: SleraIcons.fullscreenFill,
  );

  // ── Feedback & Semantic Status ─────────────────────────────────────────────
  static const star = AppIconPair(
    CupertinoIcons.star,
    CupertinoIcons.star_fill,
    svgOutline: SleraIcons.star,
    svgFill: SleraIcons.starFill,
  );
  static const heart = AppIconPair(
    CupertinoIcons.heart,
    CupertinoIcons.heart_fill,
    svgOutline: SleraIcons.heart,
    svgFill: SleraIcons.heartFill,
  );
  static const info = AppIconPair(
    CupertinoIcons.info_circle,
    CupertinoIcons.info_circle_fill,
    svgOutline: SleraIcons.info,
    svgFill: SleraIcons.infoFill,
  );
  static const warning = AppIconPair(
    CupertinoIcons.exclamationmark_triangle,
    CupertinoIcons.exclamationmark_triangle_fill,
    svgOutline: SleraIcons.exclamationmark_triangle,
    svgFill: SleraIcons.exclamationmark_triangleFill,
  );
  static const error = AppIconPair(
    CupertinoIcons.exclamationmark_circle,
    CupertinoIcons.exclamationmark_circle_fill,
    svgOutline: SleraIcons.exclamationmark_circle,
    svgFill: SleraIcons.exclamationmark_circleFill,
  );
  static const verifiedSeal = AppIconPair(
    CupertinoIcons.checkmark_seal_fill,
    CupertinoIcons.checkmark_seal_fill,
    svgOutline: SleraIcons.seal_check,
    svgFill: SleraIcons.seal_checkFill,
  );
  static const tasteRescue = AppIconPair(
    CupertinoIcons.bandage_fill,
    CupertinoIcons.bandage_fill,
    svgOutline: SleraIcons.taste_rescue,
    svgFill: SleraIcons.taste_rescueFill,
  );

  // ── AI & Intelligence Features ─────────────────────────────────────────────
  static const aiSparkles = AppIconPair(
    CupertinoIcons.sparkles,
    CupertinoIcons.sparkles,
    svgOutline: SleraIcons.sparkles,
    svgFill: SleraIcons.sparklesFill,
  );
  static const magicWand = AppIconPair(
    CupertinoIcons.wand_stars,
    CupertinoIcons.wand_stars,
    svgOutline: SleraIcons.magic_wand,
    svgFill: SleraIcons.magic_wandFill,
  );
  static const barcode = AppIconPair(
    CupertinoIcons.barcode_viewfinder,
    CupertinoIcons.barcode_viewfinder,
    svgOutline: SleraIcons.barcode_viewfinder,
    svgFill: SleraIcons.barcode_viewfinderFill,
  );
  static const mic = AppIconPair(
    CupertinoIcons.mic,
    CupertinoIcons.mic_fill,
    svgOutline: SleraIcons.mic,
    svgFill: SleraIcons.micFill,
  );
  static const micMuted = AppIconPair(
    CupertinoIcons.mic_slash,
    CupertinoIcons.mic_slash_fill,
    svgOutline: SleraIcons.mic_slash,
    svgFill: SleraIcons.mic_slashFill,
  );
  static const waveform = AppIconPair(
    CupertinoIcons.waveform,
    CupertinoIcons.waveform,
    svgOutline: SleraIcons.waveform,
    svgFill: SleraIcons.waveformFill,
  );

  // ── Cookware & Hardware Appliances ─────────────────────────────────────────
  static const oven = AppIconPair.svg(
    svgOutline: SleraIcons.appliance_oven,
    svgFill: SleraIcons.appliance_ovenFill,
  );
  static const airFryer = AppIconPair.svg(
    svgOutline: SleraIcons.appliance_air_fryer,
    svgFill: SleraIcons.appliance_air_fryerFill,
  );
  static const slowCooker = AppIconPair.svg(
    svgOutline: SleraIcons.appliance_slow_cooker,
    svgFill: SleraIcons.appliance_slow_cookerFill,
  );
  static const instantPot = AppIconPair.svg(
    svgOutline: SleraIcons.appliance_instant_pot,
    svgFill: SleraIcons.appliance_instant_potFill,
  );
  static const microwave = AppIconPair.svg(
    svgOutline: SleraIcons.appliance_microwave,
    svgFill: SleraIcons.appliance_microwaveFill,
  );
  static const blender = AppIconPair.svg(
    svgOutline: SleraIcons.appliance_blender,
    svgFill: SleraIcons.appliance_blenderFill,
  );
  static const foodProcessor = AppIconPair.svg(
    svgOutline: SleraIcons.appliance_food_processor,
    svgFill: SleraIcons.appliance_food_processorFill,
  );
  static const riceCooker = AppIconPair.svg(
    svgOutline: SleraIcons.appliance_rice_cooker,
    svgFill: SleraIcons.appliance_rice_cookerFill,
  );
  static const toaster = AppIconPair.svg(
    svgOutline: SleraIcons.appliance_toaster,
    svgFill: SleraIcons.appliance_toasterFill,
  );
  static const grill = AppIconPair.svg(
    svgOutline: SleraIcons.appliance_grill,
    svgFill: SleraIcons.appliance_grillFill,
  );
  static const steamer = AppIconPair.svg(
    svgOutline: SleraIcons.appliance_steamer,
    svgFill: SleraIcons.appliance_steamerFill,
  );
  static const kettle = AppIconPair.svg(
    svgOutline: SleraIcons.appliance_kettle,
    svgFill: SleraIcons.appliance_kettleFill,
  );
  static const immersionBlender = AppIconPair.svg(
    svgOutline: SleraIcons.appliance_immersion_blender,
    svgFill: SleraIcons.appliance_immersion_blenderFill,
  );
  static const pressureCooker = AppIconPair.svg(
    svgOutline: SleraIcons.appliance_pressure_cooker,
    svgFill: SleraIcons.appliance_pressure_cookerFill,
  );
  static const kitchenScale = AppIconPair.svg(
    svgOutline: SleraIcons.appliance_scale,
    svgFill: SleraIcons.appliance_scaleFill,
  );
  static const meatThermometer = AppIconPair.svg(
    svgOutline: SleraIcons.appliance_meat_thermometer,
    svgFill: SleraIcons.appliance_meat_thermometerFill,
  );
  static const wok = AppIconPair.svg(
    svgOutline: SleraIcons.appliance_wok,
    svgFill: SleraIcons.appliance_wokFill,
  );
  static const castIron = AppIconPair.svg(
    svgOutline: SleraIcons.appliance_cast_iron,
    svgFill: SleraIcons.appliance_cast_ironFill,
  );
  static const smiley = AppIconPair(
    CupertinoIcons.smiley,
    CupertinoIcons.smiley_fill,
    svgOutline: SleraIcons.smiley,
    svgFill: SleraIcons.smileyFill,
  );
  static const paperclip = AppIconPair(
    CupertinoIcons.paperclip,
    CupertinoIcons.paperclip,
    svgOutline: SleraIcons.paperclip,
    svgFill: SleraIcons.paperclipFill,
  );
  static const history = AppIconPair(
    CupertinoIcons.clock,
    CupertinoIcons.clock_fill,
    svgOutline: SleraIcons.clock_expiry,
    svgFill: SleraIcons.clock_expiryFill,
  );
  static const sticker = AppIconPair(
    CupertinoIcons.photo,
    CupertinoIcons.photo_fill,
    svgOutline: SleraIcons.photo,
    svgFill: SleraIcons.photoFill,
  );
  static const gif = AppIconPair(
    CupertinoIcons.play_circle,
    CupertinoIcons.play_circle_fill,
    svgOutline: SleraIcons.play_circle,
    svgFill: SleraIcons.play_circleFill,
  );
  static const send = AppIconPair(
    CupertinoIcons.paperplane,
    CupertinoIcons.paperplane_fill,
    svgOutline: SleraIcons.paperplane,
    svgFill: SleraIcons.paperplaneFill,
  );
  static const keyboard = AppIconPair(
    CupertinoIcons.keyboard,
    CupertinoIcons.keyboard,
    svgOutline: SleraIcons.textbox,
    svgFill: SleraIcons.textboxFill,
  );
}

/// Standardized Slera icon widget rendering kitchen-native vector icons
/// with optical weights, theme color inheritance, and state resolution.
class AppIcon extends StatelessWidget {
  const AppIcon(
    AppIconPair this.iconPair, {
    super.key,
    this.selected = false,
    this.size = AppIconSize.nav,
    this.color,
  }) : svgAssetPath = null;

  /// Const constructor for rendering an icon from an SVG asset path
  const AppIcon.svg(
    String this.svgAssetPath, {
    super.key,
    this.size = AppIconSize.nav,
    this.color,
  }) : iconPair = null,
       selected = false;

  final AppIconPair? iconPair;
  final String? svgAssetPath;
  final bool selected;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final asset = svgAssetPath ?? iconPair?.resolveSvg(selected: selected);
    if (asset != null) {
      final iconTheme = IconTheme.of(context);
      final effectiveColor =
          color ??
          iconTheme.color ??
          CupertinoColors.label.resolveFrom(context);
      return SvgPicture.asset(
        asset,
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(effectiveColor, BlendMode.srcIn),
      );
    }

    if (iconPair != null) {
      return Icon(
        iconPair!.resolve(selected: selected),
        size: size,
        color: color,
      );
    }

    return SizedBox(width: size, height: size);
  }
}
