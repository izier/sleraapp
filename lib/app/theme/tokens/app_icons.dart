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
  /// 12pt — Compact badges, status dots, micro chevrons
  static const double micro = 12.0;

  /// 14pt — Dense metadata indicators, chip icons, compact inline controls
  static const double xs = 14.0;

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

  // ── Navigation, Settings & Profile ────────────────────────────────────────
  static const bell = AppIconPair(
    CupertinoIcons.bell,
    CupertinoIcons.bell_fill,
    svgOutline: SleraIcons.bell,
    svgFill: SleraIcons.bellFill,
  );
  static const calendar = AppIconPair(
    CupertinoIcons.calendar,
    CupertinoIcons.calendar,
    svgOutline: SleraIcons.calendar,
    svgFill: SleraIcons.calendarFill,
  );
  static const settings = AppIconPair(
    CupertinoIcons.gear,
    CupertinoIcons.gear_solid,
    svgOutline: SleraIcons.gear,
    svgFill: SleraIcons.gearFill,
  );
  static const people = AppIconPair(
    CupertinoIcons.person_2,
    CupertinoIcons.person_2_fill,
    svgOutline: SleraIcons.person_2,
    svgFill: SleraIcons.person_2Fill,
  );
  static const personAdd = AppIconPair(
    CupertinoIcons.person_badge_plus,
    CupertinoIcons.person_badge_plus_fill,
    svgOutline: SleraIcons.person_badge_plus,
    svgFill: SleraIcons.person_badge_plusFill,
  );
  static const personRemove = AppIconPair(
    CupertinoIcons.person_badge_minus,
    CupertinoIcons.person_badge_minus_fill,
    svgOutline: SleraIcons.person_badge_minus,
    svgFill: SleraIcons.person_badge_minusFill,
  );
  static const lock = AppIconPair(
    CupertinoIcons.lock,
    CupertinoIcons.lock_fill,
    svgOutline: SleraIcons.lock,
    svgFill: SleraIcons.lockFill,
  );
  static const lockShield = AppIconPair(
    CupertinoIcons.lock_shield,
    CupertinoIcons.lock_shield_fill,
    svgOutline: SleraIcons.lock_shield,
    svgFill: SleraIcons.lock_shieldFill,
  );
  static const shieldCheck = AppIconPair(
    CupertinoIcons.checkmark_shield,
    CupertinoIcons.checkmark_shield_fill,
    svgOutline: SleraIcons.shield_check,
    svgFill: SleraIcons.shield_checkFill,
  );
  static const globe = AppIconPair(
    CupertinoIcons.globe,
    CupertinoIcons.globe,
    svgOutline: SleraIcons.globe,
    svgFill: SleraIcons.globeFill,
  );
  static const eye = AppIconPair(
    CupertinoIcons.eye,
    CupertinoIcons.eye_fill,
    svgOutline: SleraIcons.eye,
    svgFill: SleraIcons.eyeFill,
  );
  static const eyeSlash = AppIconPair(
    CupertinoIcons.eye_slash,
    CupertinoIcons.eye_slash_fill,
    svgOutline: SleraIcons.eye_slash,
    svgFill: SleraIcons.eye_slashFill,
  );
  static const location = AppIconPair(
    CupertinoIcons.location,
    CupertinoIcons.location_fill,
    svgOutline: SleraIcons.location,
    svgFill: SleraIcons.locationFill,
  );
  static const pin = AppIconPair(
    CupertinoIcons.pin,
    CupertinoIcons.pin_fill,
    svgOutline: SleraIcons.pin,
    svgFill: SleraIcons.pinFill,
  );
  static const pinSlash = AppIconPair(
    CupertinoIcons.pin_slash,
    CupertinoIcons.pin_slash_fill,
    svgOutline: SleraIcons.pin_slash,
    svgFill: SleraIcons.pin_slashFill,
  );
  static const logout = AppIconPair(
    CupertinoIcons.square_arrow_right,
    CupertinoIcons.square_arrow_right_fill,
    svgOutline: SleraIcons.square_arrow_right,
    svgFill: SleraIcons.square_arrow_rightFill,
  );

  // ── Appearance & Media ────────────────────────────────────────────────────
  static const sun = AppIconPair(
    CupertinoIcons.sun_max,
    CupertinoIcons.sun_max_fill,
    svgOutline: SleraIcons.sun_max,
    svgFill: SleraIcons.sun_maxFill,
  );
  static const moon = AppIconPair(
    CupertinoIcons.moon,
    CupertinoIcons.moon_fill,
    svgOutline: SleraIcons.moon,
    svgFill: SleraIcons.moonFill,
  );
  static const palette = AppIconPair.svg(
    svgOutline: SleraIcons.theme_palette,
    svgFill: SleraIcons.theme_paletteFill,
  );
  static const video = AppIconPair(
    CupertinoIcons.play_rectangle,
    CupertinoIcons.play_rectangle_fill,
    svgOutline: SleraIcons.play_rectangle,
    svgFill: SleraIcons.play_rectangleFill,
  );
  static const videocam = AppIconPair(
    CupertinoIcons.videocam,
    CupertinoIcons.videocam_fill,
    svgOutline: SleraIcons.videocam,
    svgFill: SleraIcons.videocamFill,
  );
  static const phone = AppIconPair(
    CupertinoIcons.phone,
    CupertinoIcons.phone_fill,
    svgOutline: SleraIcons.phone,
    svgFill: SleraIcons.phoneFill,
  );
  static const volumeOn = AppIconPair(
    CupertinoIcons.speaker_2,
    CupertinoIcons.speaker_2_fill,
    svgOutline: SleraIcons.speaker_2,
    svgFill: SleraIcons.speaker_2Fill,
  );
  static const volumeOff = AppIconPair(
    CupertinoIcons.speaker_slash,
    CupertinoIcons.speaker_slash_fill,
    svgOutline: SleraIcons.speaker_slash,
    svgFill: SleraIcons.speaker_slashFill,
  );

  // ── Chevrons, Directional & Steppers ──────────────────────────────────────
  static const remove = AppIconPair(
    CupertinoIcons.minus,
    CupertinoIcons.minus_circle_fill,
    svgOutline: SleraIcons.minus,
    svgFill: SleraIcons.minus_circleFill,
  );
  static const removeCircle = AppIconPair(
    CupertinoIcons.minus_circle,
    CupertinoIcons.minus_circle_fill,
    svgOutline: SleraIcons.minus_circle,
    svgFill: SleraIcons.minus_circleFill,
  );
  static const addCircle = AppIconPair(
    CupertinoIcons.plus_circle,
    CupertinoIcons.plus_circle_fill,
    svgOutline: SleraIcons.plus_circle,
    svgFill: SleraIcons.plus_circleFill,
  );
  static const chevronDown = AppIconPair(
    CupertinoIcons.chevron_down,
    CupertinoIcons.chevron_down,
    svgOutline: SleraIcons.chevron_down,
    svgFill: SleraIcons.chevron_downFill,
  );
  static const chevronUp = AppIconPair(
    CupertinoIcons.chevron_up,
    CupertinoIcons.chevron_up,
    svgOutline: SleraIcons.chevron_up,
    svgFill: SleraIcons.chevron_upFill,
  );
  static const arrowUp = AppIconPair(
    CupertinoIcons.arrow_up,
    CupertinoIcons.arrow_up,
    svgOutline: SleraIcons.arrow_up,
    svgFill: SleraIcons.arrow_upFill,
  );
  static const arrowDown = AppIconPair(
    CupertinoIcons.arrow_down,
    CupertinoIcons.arrow_down,
    svgOutline: SleraIcons.arrow_down,
    svgFill: SleraIcons.arrow_downFill,
  );
  static const arrowLeft = AppIconPair(
    CupertinoIcons.arrow_left,
    CupertinoIcons.arrow_left,
    svgOutline: SleraIcons.arrow_left,
    svgFill: SleraIcons.arrow_leftFill,
  );
  static const arrowRight = AppIconPair(
    CupertinoIcons.arrow_right,
    CupertinoIcons.arrow_right,
    svgOutline: SleraIcons.arrow_right,
    svgFill: SleraIcons.arrow_rightFill,
  );
  static const undo = AppIconPair(
    CupertinoIcons.arrow_counterclockwise,
    CupertinoIcons.arrow_counterclockwise,
    svgOutline: SleraIcons.arrow_counterclockwise,
    svgFill: SleraIcons.arrow_counterclockwiseFill,
  );

  // ── Lists, Documents, Commerce & Actions ──────────────────────────────────
  static const list = AppIconPair(
    CupertinoIcons.list_bullet,
    CupertinoIcons.list_bullet,
    svgOutline: SleraIcons.list_bullet,
    svgFill: SleraIcons.list_bulletFill,
  );
  static const grid = AppIconPair(
    CupertinoIcons.square_grid_2x2,
    CupertinoIcons.square_grid_2x2_fill,
    svgOutline: SleraIcons.square_grid_2x2,
    svgFill: SleraIcons.square_grid_2x2Fill,
  );
  static const squareList = AppIconPair(
    CupertinoIcons.square_list,
    CupertinoIcons.square_list_fill,
    svgOutline: SleraIcons.square_list,
    svgFill: SleraIcons.square_listFill,
  );
  static const docText = AppIconPair(
    CupertinoIcons.doc_text,
    CupertinoIcons.doc_text_fill,
    svgOutline: SleraIcons.doc_text,
    svgFill: SleraIcons.doc_textFill,
  );
  static const docSearch = AppIconPair(
    CupertinoIcons.doc_text_search,
    CupertinoIcons.doc_text_search,
    svgOutline: SleraIcons.doc_text_search,
    svgFill: SleraIcons.doc_text_searchFill,
  );
  static const copy = AppIconPair(
    CupertinoIcons.doc_on_doc,
    CupertinoIcons.doc_on_doc_fill,
    svgOutline: SleraIcons.doc_on_doc,
    svgFill: SleraIcons.doc_on_docFill,
  );
  static const downloadDoc = AppIconPair(
    CupertinoIcons.arrow_down_doc,
    CupertinoIcons.arrow_down_doc_fill,
    svgOutline: SleraIcons.arrow_down_doc,
    svgFill: SleraIcons.arrow_down_docFill,
  );
  static const cloudDownload = AppIconPair(
    CupertinoIcons.cloud_download,
    CupertinoIcons.cloud_download_fill,
    svgOutline: SleraIcons.cloud_download,
    svgFill: SleraIcons.cloud_downloadFill,
  );
  static const externalLink = AppIconPair(
    CupertinoIcons.arrow_up_right_square,
    CupertinoIcons.arrow_up_right_square_fill,
    svgOutline: SleraIcons.arrow_up_right_square,
    svgFill: SleraIcons.arrow_up_right_squareFill,
  );
  static const reply = AppIconPair(
    CupertinoIcons.reply,
    CupertinoIcons.reply,
    svgOutline: SleraIcons.reply,
    svgFill: SleraIcons.replyFill,
  );
  static const link = AppIconPair(
    CupertinoIcons.link,
    CupertinoIcons.link,
    svgOutline: SleraIcons.link,
    svgFill: SleraIcons.linkFill,
  );
  static const tag = AppIconPair(
    CupertinoIcons.tag,
    CupertinoIcons.tag_fill,
    svgOutline: SleraIcons.tag,
    svgFill: SleraIcons.tagFill,
  );
  static const flag = AppIconPair(
    CupertinoIcons.flag,
    CupertinoIcons.flag_fill,
    svgOutline: SleraIcons.flag,
    svgFill: SleraIcons.flagFill,
  );
  static const gift = AppIconPair(
    CupertinoIcons.gift,
    CupertinoIcons.gift_fill,
    svgOutline: SleraIcons.gift,
    svgFill: SleraIcons.giftFill,
  );
  static const receipt = AppIconPair.svg(
    svgOutline: SleraIcons.receipt_scanner,
    svgFill: SleraIcons.receipt_scannerFill,
  );
  static const store = AppIconPair.svg(
    svgOutline: SleraIcons.storefront,
    svgFill: SleraIcons.storefrontFill,
  );
  static const chartBar = AppIconPair.svg(
    svgOutline: SleraIcons.chart_bar_poll,
    svgFill: SleraIcons.chart_bar_pollFill,
  );
  static const chartPie = AppIconPair(
    CupertinoIcons.chart_pie,
    CupertinoIcons.chart_pie_fill,
    svgOutline: SleraIcons.chart_pie,
    svgFill: SleraIcons.chart_pieFill,
  );
  static const bag = AppIconPair(
    CupertinoIcons.bag,
    CupertinoIcons.bag_fill,
    svgOutline: SleraIcons.bag,
    svgFill: SleraIcons.bagFill,
  );
  static const addToCart = AppIconPair(
    CupertinoIcons.cart_badge_plus,
    CupertinoIcons.cart_badge_plus,
    svgOutline: SleraIcons.cart_badge_plus,
    svgFill: SleraIcons.cart_badge_plusFill,
  );
  static const creditCard = AppIconPair(
    CupertinoIcons.creditcard,
    CupertinoIcons.creditcard_fill,
    svgOutline: SleraIcons.creditcard,
    svgFill: SleraIcons.creditcardFill,
  );
  static const rocket = AppIconPair(
    CupertinoIcons.rocket,
    CupertinoIcons.rocket_fill,
    svgOutline: SleraIcons.rocket,
    svgFill: SleraIcons.rocketFill,
  );
  static const compass = AppIconPair(
    CupertinoIcons.compass,
    CupertinoIcons.compass_fill,
    svgOutline: SleraIcons.compass,
    svgFill: SleraIcons.compassFill,
  );
  static const ellipsisVertical = AppIconPair(
    CupertinoIcons.ellipsis_vertical,
    CupertinoIcons.ellipsis_vertical_circle_fill,
    svgOutline: SleraIcons.ellipsis_vertical,
    svgFill: SleraIcons.ellipsis_verticalFill,
  );
  static const reorder = AppIconPair(
    CupertinoIcons.line_horizontal_3,
    CupertinoIcons.line_horizontal_3,
    svgOutline: SleraIcons.reorder,
    svgFill: SleraIcons.reorderFill,
  );
  static const hourglass = AppIconPair(
    CupertinoIcons.hourglass,
    CupertinoIcons.hourglass,
    svgOutline: SleraIcons.hourglass,
    svgFill: SleraIcons.hourglassFill,
  );
  static const mail = AppIconPair(
    CupertinoIcons.mail,
    CupertinoIcons.mail_solid,
    svgOutline: SleraIcons.mail,
    svgFill: SleraIcons.mailFill,
  );
  static const help = AppIconPair(
    CupertinoIcons.question_circle,
    CupertinoIcons.question_circle_fill,
    svgOutline: SleraIcons.question_circle,
    svgFill: SleraIcons.question_circleFill,
  );
  static const thumbsUp = AppIconPair(
    CupertinoIcons.hand_thumbsup,
    CupertinoIcons.hand_thumbsup_fill,
    svgOutline: SleraIcons.hand_thumbsup,
    svgFill: SleraIcons.hand_thumbsupFill,
  );
  static const at = AppIconPair(
    CupertinoIcons.at,
    CupertinoIcons.at,
    svgOutline: SleraIcons.at,
    svgFill: SleraIcons.atFill,
  );
  static const checkCircle = AppIconPair(
    CupertinoIcons.checkmark_circle,
    CupertinoIcons.checkmark_circle_fill,
    svgOutline: SleraIcons.checkmark_circle,
    svgFill: SleraIcons.checkmark_circleFill,
  );
  static const circle = AppIconPair(
    CupertinoIcons.circle,
    CupertinoIcons.circle_fill,
    svgOutline: SleraIcons.circle,
    svgFill: SleraIcons.circleFill,
  );
  static const radioButton = AppIconPair(
    CupertinoIcons.circle,
    CupertinoIcons.smallcircle_fill_circle,
    svgOutline: SleraIcons.radio_button,
    svgFill: SleraIcons.radio_buttonFill,
  );
  static const bellSlash = AppIconPair(
    CupertinoIcons.bell_slash,
    CupertinoIcons.bell_slash_fill,
    svgOutline: SleraIcons.bell_slash,
    svgFill: SleraIcons.bell_slashFill,
  );
  static const callEnd = AppIconPair(
    CupertinoIcons.phone_down,
    CupertinoIcons.phone_down_fill,
    svgOutline: SleraIcons.phone_down_fill,
    svgFill: SleraIcons.phone_down_fillFill,
  );
  static const switchCamera = AppIconPair(
    CupertinoIcons.camera_rotate,
    CupertinoIcons.camera_rotate_fill,
    svgOutline: SleraIcons.switch_camera,
    svgFill: SleraIcons.switch_cameraFill,
  );
  static const block = AppIconPair(
    CupertinoIcons.nosign,
    CupertinoIcons.nosign,
    svgOutline: SleraIcons.slash_circle,
    svgFill: SleraIcons.slash_circleFill,
  );
  static const personCircle = AppIconPair(
    CupertinoIcons.person_crop_circle,
    CupertinoIcons.person_crop_circle_fill,
    svgOutline: SleraIcons.person_circle,
    svgFill: SleraIcons.person_circleFill,
  );
  static const redo = AppIconPair(
    CupertinoIcons.arrow_uturn_right,
    CupertinoIcons.arrow_uturn_right,
    svgOutline: SleraIcons.arrow_uturn_right,
    svgFill: SleraIcons.arrow_uturn_rightFill,
  );
  static const crop = AppIconPair(
    CupertinoIcons.crop,
    CupertinoIcons.crop,
    svgOutline: SleraIcons.crop,
    svgFill: SleraIcons.cropFill,
  );
  static const rotateLeft = AppIconPair(
    CupertinoIcons.rotate_left,
    CupertinoIcons.rotate_left_fill,
    svgOutline: SleraIcons.rotate_left,
    svgFill: SleraIcons.rotate_leftFill,
  );
  static const rotateRight = AppIconPair(
    CupertinoIcons.rotate_right,
    CupertinoIcons.rotate_right_fill,
    svgOutline: SleraIcons.rotate_right,
    svgFill: SleraIcons.rotate_rightFill,
  );
  static const flipHorizontal = AppIconPair(
    CupertinoIcons.arrow_right_arrow_left,
    CupertinoIcons.arrow_right_arrow_left,
    svgOutline: SleraIcons.arrow_right_arrow_left,
    svgFill: SleraIcons.arrow_right_arrow_leftFill,
  );
  static const flipVertical = AppIconPair(
    CupertinoIcons.arrow_up_arrow_down,
    CupertinoIcons.arrow_up_arrow_down,
    svgOutline: SleraIcons.arrow_up_arrow_down,
    svgFill: SleraIcons.arrow_up_arrow_downFill,
  );
  static const textFormatSize = AppIconPair(
    CupertinoIcons.textformat_size,
    CupertinoIcons.textformat_size,
    svgOutline: SleraIcons.textformat_size,
    svgFill: SleraIcons.textformat_sizeFill,
  );
  static const viewfinder = AppIconPair(
    CupertinoIcons.viewfinder_circle,
    CupertinoIcons.viewfinder_circle_fill,
    svgOutline: SleraIcons.viewfinder_circle_fill,
    svgFill: SleraIcons.viewfinder_circle_fillFill,
  );
  static const socialForward = AppIconPair(
    CupertinoIcons.arrowshape_turn_up_right,
    CupertinoIcons.arrowshape_turn_up_right_fill,
    svgOutline: SleraIcons.arrowshape_turn_up_right,
    svgFill: SleraIcons.arrowshape_turn_up_rightFill,
  );
  static const videoClip = AppIconPair(
    CupertinoIcons.scissors,
    CupertinoIcons.scissors,
    svgOutline: SleraIcons.bite_video_card,
    svgFill: SleraIcons.bite_video_cardFill,
  );
  static const folder = AppIconPair(
    CupertinoIcons.folder,
    CupertinoIcons.folder_fill,
    svgOutline: SleraIcons.folder,
    svgFill: SleraIcons.folderFill,
  );
  static const folderAdd = AppIconPair(
    CupertinoIcons.folder_badge_plus,
    CupertinoIcons.folder_fill_badge_plus,
    svgOutline: SleraIcons.folder_badge_plus,
    svgFill: SleraIcons.folder_badge_plusFill,
  );
  static const musicNote = AppIconPair(
    CupertinoIcons.music_note_2,
    CupertinoIcons.music_note_2,
    svgOutline: SleraIcons.music_note_2,
    svgFill: SleraIcons.music_note_2Fill,
  );
  static const infinite = AppIconPair(
    CupertinoIcons.infinite,
    CupertinoIcons.infinite,
    svgOutline: SleraIcons.infinite,
    svgFill: SleraIcons.infiniteFill,
  );
  static const chilledRest = AppIconPair(
    CupertinoIcons.snow,
    CupertinoIcons.snow,
    svgOutline: SleraIcons.chilled_rest,
    svgFill: SleraIcons.chilled_restFill,
  );
  static const flashOn = AppIconPair(
    CupertinoIcons.bolt,
    CupertinoIcons.bolt_fill,
    svgOutline: SleraIcons.lightning_bolt,
    svgFill: SleraIcons.lightning_boltFill,
  );
  static const flashOff = AppIconPair(
    CupertinoIcons.bolt_slash,
    CupertinoIcons.bolt_slash_fill,
    svgOutline: SleraIcons.bolt_slash_fill,
    svgFill: SleraIcons.bolt_slash_fillFill,
  );
  static const laptop = AppIconPair(
    CupertinoIcons.device_laptop,
    CupertinoIcons.device_laptop,
    svgOutline: SleraIcons.device_laptop,
    svgFill: SleraIcons.device_laptopFill,
  );
  static const trayInbox = AppIconPair(
    CupertinoIcons.tray,
    CupertinoIcons.tray_fill,
    svgOutline: SleraIcons.tray_inbox,
    svgFill: SleraIcons.tray_inboxFill,
  );
  static const hashtag = AppIconPair(
    CupertinoIcons.number,
    CupertinoIcons.number,
    svgOutline: SleraIcons.number,
    svgFill: SleraIcons.numberFill,
  );
  static const notes = AppIconPair(
    CupertinoIcons.text_alignleft,
    CupertinoIcons.text_alignleft,
    svgOutline: SleraIcons.text_alignleft,
    svgFill: SleraIcons.text_alignleftFill,
  );
  static const textbox = AppIconPair(
    CupertinoIcons.textbox,
    CupertinoIcons.textbox,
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
    this.size,
    this.color,
    this.semanticLabel,
  }) : svgAssetPath = null;

  /// Const constructor for rendering an icon from an SVG asset path.
  /// Automatically resolves outline paths to filled variants when [selected] is true.
  const AppIcon.svg(
    String this.svgAssetPath, {
    super.key,
    this.selected = false,
    this.size,
    this.color,
    this.semanticLabel,
  }) : iconPair = null;

  final AppIconPair? iconPair;
  final String? svgAssetPath;
  final bool selected;
  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final effectiveSize = size ?? iconTheme.size ?? AppIconSize.nav;
    final asset = svgAssetPath != null
        ? SleraIcons.resolve(svgAssetPath!, selected: selected)
        : iconPair?.resolveSvg(selected: selected);

    if (asset != null) {
      final baseColor =
          color ??
          iconTheme.color ??
          CupertinoColors.label.resolveFrom(context);
      final opacity = iconTheme.opacity ?? 1.0;
      final effectiveColor = opacity < 1.0
          ? baseColor.withValues(alpha: baseColor.a * opacity)
          : baseColor;

      // Preserve exact `effectiveSize` inside min-constrained slots such as InputDecoration.prefixIcon.
      // All SleraIcons SVGs use `currentColor`, avoiding offscreen `saveLayer` overhead per icon.
      final usesCurrentColor = asset.startsWith(SleraIcons.basePath);
      return Center(
        widthFactor: 1,
        heightFactor: 1,
        child: SizedBox.square(
          dimension: effectiveSize,
          child: SvgPicture.asset(
            asset,
            width: effectiveSize,
            height: effectiveSize,
            fit: BoxFit.contain,
            semanticsLabel: semanticLabel,
            theme: usesCurrentColor
                ? SvgTheme(currentColor: effectiveColor)
                : const SvgTheme(),
            colorFilter: usesCurrentColor
                ? null
                : ColorFilter.mode(effectiveColor, BlendMode.srcIn),
          ),
        ),
      );
    }

    if (iconPair != null) {
      return Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Icon(
          iconPair!.resolve(selected: selected),
          size: effectiveSize,
          color: color,
          semanticLabel: semanticLabel,
        ),
      );
    }

    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: SizedBox.square(dimension: effectiveSize),
    );
  }
}
