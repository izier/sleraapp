import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_animations.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/providers/app_settings_provider.dart';
import '../../../../shared/widgets/ds/slera_ds.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';

bool landingUsesBoundedWalkthroughForWidth(double width) {
  return SleraBreakpoints.classifyWidth(width).isMediumUp;
}

class _StageDish {
  const _StageDish({
    required this.id,
    required this.nameId,
    required this.nameEn,
    required this.urlId,
    required this.urlEn,
    required this.sourceLabelId,
    required this.sourceLabelEn,
    required this.costPerServingIdr,
    required this.costPerServingUsdCents,
    required this.minutes,
    required this.baseServings,
    required this.pantryHave,
    required this.pantryNeed,
    required this.ingredientsId,
    required this.ingredientsEn,
    required this.stepsId,
    required this.stepsEn,
    required this.tweakNoteId,
    required this.tweakNoteEn,
  });

  final String id;
  final String nameId;
  final String nameEn;
  final String urlId;
  final String urlEn;
  final String sourceLabelId;
  final String sourceLabelEn;
  final int costPerServingIdr;
  final int costPerServingUsdCents;
  final int minutes;
  final int baseServings;
  final int pantryHave;
  final int pantryNeed;
  final List<String> ingredientsId;
  final List<String> ingredientsEn;
  final List<String> stepsId;
  final List<String> stepsEn;
  final String tweakNoteId;
  final String tweakNoteEn;
}

const _stageDishes = <_StageDish>[
  _StageDish(
    id: 'ayam',
    nameId: 'Ayam Bakar Madu',
    nameEn: 'Honey Grilled Chicken',
    urlId: 'https://cook-notes.id/ayam-bakar-madu',
    urlEn: 'https://cook-notes.com/honey-grilled-chicken',
    sourceLabelId: '0 Sparks · Schema.org',
    sourceLabelEn: '0 Sparks · Schema.org',
    costPerServingIdr: 19000,
    costPerServingUsdCents: 190,
    minutes: 25,
    baseServings: 2,
    pantryHave: 4,
    pantryNeed: 1,
    ingredientsId: [
      '400 g dada ayam fillet',
      '2 sdm madu murni',
      '3 siung bawang putih',
      '1 sdm kecap manis',
      '1 buah jeruk nipis',
    ],
    ingredientsEn: [
      '400 g chicken breast fillet',
      '2 tbsp pure honey',
      '3 cloves garlic',
      '1 tbsp sweet soy sauce',
      '1 fresh lime',
    ],
    stepsId: [
      'Marinasi ayam dengan bawang putih, madu, dan kecap selama 10 menit.',
      'Panggang di teflon atau air fryer 180°C selama 15 menit sambil dioles.',
    ],
    stepsEn: [
      'Marinate chicken with garlic, honey, and soy sauce for 10 minutes.',
      'Grill on skillet or air fryer at 180°C for 15 minutes, basting halfway.',
    ],
    tweakNoteId: 'Catatan masak lalu: kurangi kecap ½ sdm biar tidak cepat gosong.',
    tweakNoteEn: 'Last cook note: reduce sweet soy by ½ tbsp to prevent charring.',
  ),
  _StageDish(
    id: 'ramen',
    nameId: 'Ramen Bawang Pedas',
    nameEn: 'Spicy Garlic Ramen',
    urlId: 'https://recipe-blog.id/ramen-bawang',
    urlEn: 'https://recipe-blog.com/ramen-recipe',
    sourceLabelId: '0 Sparks · Schema.org',
    sourceLabelEn: '0 Sparks · Schema.org',
    costPerServingIdr: 22500,
    costPerServingUsdCents: 225,
    minutes: 15,
    baseServings: 2,
    pantryHave: 3,
    pantryNeed: 2,
    ingredientsId: [
      '2 bungkus mi ramen segar',
      '2 butir telur rebus',
      '4 siung bawang putih cincang',
      '1 batang daun bawang',
      '1 sdm minyak cabai',
    ],
    ingredientsEn: [
      '2 packs fresh ramen noodles',
      '2 soft-boiled eggs',
      '4 cloves minced garlic',
      '1 stalk scallion',
      '1 tbsp chili oil',
    ],
    stepsId: [
      'Tumis bawang putih hingga harum, tuang kaldu dan minyak cabai.',
      'Rebus mi 3 menit lalu sajikan hangat dengan telur rebus.',
    ],
    stepsEn: [
      'Saute minced garlic until fragrant, then simmer broth with chili oil.',
      'Boil noodles 3 minutes and top with soft-boiled eggs.',
    ],
    tweakNoteId: 'Catatan masak lalu: rebus telur 6 menit 30 detik untuk kuning lembut.',
    tweakNoteEn: 'Last cook note: boil eggs 6m 30s for jammy yolks.',
  ),
  _StageDish(
    id: 'nasgor',
    nameId: 'Nasi Goreng Kampung',
    nameEn: 'Village Fried Rice',
    urlId: 'https://dapur-harian.id/nasgor-kampung',
    urlEn: 'https://daily-kitchen.com/village-fried-rice',
    sourceLabelId: '0 Sparks · Schema.org',
    sourceLabelEn: '0 Sparks · Schema.org',
    costPerServingIdr: 13000,
    costPerServingUsdCents: 130,
    minutes: 12,
    baseServings: 2,
    pantryHave: 5,
    pantryNeed: 0,
    ingredientsId: [
      '2 piring nasi putih dingin',
      '2 butir telur ayam',
      '5 siung bawang merah',
      '3 buah cabai rawit merah',
      '100 g sawi hijau',
    ],
    ingredientsEn: [
      '2 bowls day-old white rice',
      '2 eggs',
      '5 shallots',
      '3 bird\'s eye chilies',
      '100 g choy sum greens',
    ],
    stepsId: [
      'Orak-arik telur, masukkan bumbu halus bawang dan cabai.',
      'Besarkan api, masukkan nasi dan sawi lalu aduk cepat 4 menit.',
    ],
    stepsEn: [
      'Scramble eggs, then sear crushed shallots and chilies.',
      'Turn heat high, toss in rice and greens, and stir-fry 4 minutes.',
    ],
    tweakNoteId: 'Semua bahan tersedia di dapur. Cocok untuk habiskan nasi kemarin.',
    tweakNoteEn: 'All ingredients on hand. Good way to use yesterday\'s rice.',
  ),
];

class LandingPage extends ConsumerStatefulWidget {
  const LandingPage({super.key});

  @override
  ConsumerState<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends ConsumerState<LandingPage> {
  final _scrollController = ScrollController();
  final _howKey = GlobalKey();
  final _kitchenKey = GlobalKey();

  final ValueNotifier<({int dishIndex, int stageMode, int servingMultiplier})>
  _stageState = ValueNotifier((
    dishIndex: 0,
    stageMode: 0,
    servingMultiplier: 1,
  ));
  final ValueNotifier<int?> _openFaqIndex = ValueNotifier<int?>(null);

  @override
  void dispose() {
    _scrollController.dispose();
    _stageState.dispose();
    _openFaqIndex.dispose();
    super.dispose();
  }

  void _enterGuestHome() {
    ref.read(guestModeProvider.notifier).enterGuestMode();
    context.go(RouteNames.home);
  }

  void _scrollToSection(GlobalKey key) {
    final targetContext = key.currentContext;
    if (targetContext == null) return;
    Scrollable.ensureVisible(
      targetContext,
      duration: AppAnimations.resolve(targetContext, AppAnimations.medium),
      curve: AppAnimations.spring,
    );
  }

  String _formatDishCost(_StageDish dish, bool isId, int servingMultiplier) {
    final servings = dish.baseServings * servingMultiplier;
    if (isId) {
      final total = dish.costPerServingIdr * servings;
      final thousands = total ~/ 1000;
      final rem = (total % 1000).toString().padLeft(3, '0');
      return 'Rp $thousands.$rem';
    }
    final totalCents = dish.costPerServingUsdCents * servings;
    final dollars = totalCents ~/ 100;
    final cents = (totalCents % 100).toString().padLeft(2, '0');
    return '\$$dollars.$cents';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final settings = ref.watch(appSettingsProvider);
    final settingsNotifier = ref.read(appSettingsProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localeCode = settings.locale.languageCode == 'id' ? 'id' : 'en';
    final isId = localeCode == 'id';
    final width = MediaQuery.sizeOf(context).width;
    final screenClass = SleraBreakpoints.classifyWidth(width);
    final isCompact = screenClass.isPhone;
    final isTwoColumnHero = width >= SleraBreakpoints.homeContainerMaxWidth;
    final isDesktopNav = screenClass.isExpandedUp;
    final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(width);

    final systemOverlay = SystemUiOverlayStyle(
      statusBarColor: AppColors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: ext.bgColor,
      systemNavigationBarIconBrightness: isDark
          ? Brightness.light
          : Brightness.dark,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: systemOverlay,
      child: Scaffold(
        backgroundColor: ext.bgColor,
        body: Column(
          children: [
            _buildStickyHeader(
              context: context,
              t: t,
              ext: ext,
              isDark: isDark,
              isDesktopNav: isDesktopNav,
              isCompact: isCompact,
              showWordmark: screenClass != SleraScreenClass.mini,
              sidePadding: sidePadding,
              localeCode: localeCode,
              onToggleTheme: () => settingsNotifier.setThemeMode(
                isDark ? ThemeMode.light : ThemeMode.dark,
              ),
              onChangeLocale: (next) =>
                  settingsNotifier.setLocale(Locale(next)),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                physics: kIsWeb
                    ? const ClampingScrollPhysics()
                    : const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    RepaintBoundary(
                      child: _buildContentBand(
                        sidePadding: sidePadding,
                        verticalPadding: isCompact
                            ? AppSpacing.lg
                            : AppSpacing.xxl,
                        child: _buildAsymmetricHero(
                          context: context,
                          t: t,
                          ext: ext,
                          isId: isId,
                          isCompact: isCompact,
                          isTwoColumn: isTwoColumnHero,
                        ),
                      ),
                    ),
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: ext.dividerColor,
                    ),
                    RepaintBoundary(
                      child: Container(
                        key: _howKey,
                        child: _buildContentBand(
                          sidePadding: sidePadding,
                          verticalPadding: isCompact
                              ? AppSpacing.xl
                              : AppSpacing.xxxl,
                          child: _buildKitchenLoopLedger(
                            t: t,
                            ext: ext,
                            isTwoColumn: isTwoColumnHero,
                            isCompact: isCompact,
                          ),
                        ),
                      ),
                    ),
                    RepaintBoundary(
                      child: Container(
                        key: _kitchenKey,
                        decoration: BoxDecoration(
                          color: ext.bgGrouped,
                          border: Border(
                            top: BorderSide(color: ext.dividerColor, width: 1),
                            bottom: BorderSide(
                              color: ext.dividerColor,
                              width: 1,
                            ),
                          ),
                        ),
                        child: _buildContentBand(
                          sidePadding: sidePadding,
                          verticalPadding: isCompact
                              ? AppSpacing.xl
                              : AppSpacing.xxxl,
                          child: _buildSparksAndTiersBand(
                            t: t,
                            ext: ext,
                            isTwoColumn: isTwoColumnHero,
                            isCompact: isCompact,
                          ),
                        ),
                      ),
                    ),
                    RepaintBoundary(
                      child: _buildContentBand(
                        sidePadding: sidePadding,
                        verticalPadding: isCompact
                            ? AppSpacing.xl
                            : AppSpacing.xxxl,
                        child: _buildTrustAndClosingBand(
                          context: context,
                          t: t,
                          ext: ext,
                          isTwoColumn: isTwoColumnHero,
                          isCompact: isCompact,
                        ),
                      ),
                    ),
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: ext.dividerColor,
                    ),
                    RepaintBoundary(
                      child: _buildContentBand(
                        sidePadding: sidePadding,
                        verticalPadding: isCompact
                            ? AppSpacing.xl
                            : AppSpacing.xxxl,
                        child: _buildFaqSection(
                          t: t,
                          ext: ext,
                          isTwoColumn: isTwoColumnHero,
                        ),
                      ),
                    ),
                    RepaintBoundary(
                      child: _buildFooter(
                        t: t,
                        ext: ext,
                        sidePadding: sidePadding,
                        isCompact: isCompact,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContentBand({
    required double sidePadding,
    required double verticalPadding,
    required Widget child,
  }) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: SleraBreakpoints.workspaceMaxWidth,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: sidePadding,
            vertical: verticalPadding,
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildStickyHeader({
    required BuildContext context,
    required AppLocalizations t,
    required AppThemeExtension ext,
    required bool isDark,
    required bool isDesktopNav,
    required bool isCompact,
    required bool showWordmark,
    required double sidePadding,
    required String localeCode,
    required VoidCallback onToggleTheme,
    required ValueChanged<String> onChangeLocale,
  }) {
    final gap = isCompact ? AppSpacing.xs : AppSpacing.sm;

    return Container(
      height: AppSpacing.xxxl + MediaQuery.paddingOf(context).top,
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top,
        left: sidePadding,
        right: sidePadding,
      ),
      decoration: BoxDecoration(
        color: ext.bgColor,
        border: Border(
          bottom: BorderSide(color: ext.dividerColor, width: 1),
        ),
      ),
      child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: SleraBreakpoints.workspaceMaxWidth,
              ),
              child: Row(
                children: [
                  SleraBrandMark(
                    size: SleraBrandSize.sm,
                    showWordmark: showWordmark,
                  ),
                  if (isDesktopNav) ...[
                    const SizedBox(width: AppSpacing.base),
                    Expanded(
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                onPressed: () => _scrollToSection(_howKey),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                  ),
                                ),
                                child: Text(
                                  t.landingNavHowItWorks,
                                  style: AppTypography.subheadlineEmphasized
                                      .copyWith(color: ext.textPrimary),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              TextButton(
                                onPressed: () => _scrollToSection(_kitchenKey),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                  ),
                                ),
                                child: Text(
                                  t.landingNavKitchen,
                                  style: AppTypography.subheadlineEmphasized
                                      .copyWith(color: ext.textPrimary),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              TextButton(
                                onPressed: () =>
                                    context.go(RouteNames.privacy),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                  ),
                                ),
                                child: Text(
                                  t.landingNavPrivacy,
                                  style: AppTypography.subheadlineEmphasized
                                      .copyWith(color: ext.textPrimary),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ] else
                    const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: isDesktopNav ? 0 : 1,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            KeyedSubtree(
                              key: const Key('landing_lang_toggle'),
                              child: SleraSegmentedControl<String>(
                                compact: true,
                                value: localeCode,
                                onChanged: onChangeLocale,
                                options: const [
                                  SleraSegmentedOption(
                                    value: 'id',
                                    label: 'ID',
                                  ),
                                  SleraSegmentedOption(
                                    value: 'en',
                                    label: 'EN',
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: gap),
                            Tooltip(
                              message: t.landingToggleTheme,
                              child: SleraIconButton.tonal(
                                appIcon: isDark ? AppIcons.sun : AppIcons.moon,
                                size: SleraIconButtonSize.small,
                                onPressed: onToggleTheme,
                              ),
                            ),
                            SizedBox(width: gap),
                            TextButton(
                              onPressed: () =>
                                  context.go('${RouteNames.auth}?mode=login'),
                              style: TextButton.styleFrom(
                                minimumSize: const Size(
                                  AppSpacing.hitTarget,
                                  AppSpacing.hitTarget,
                                ),
                                padding: EdgeInsets.symmetric(
                                  horizontal: isCompact
                                      ? AppSpacing.xs6
                                      : AppSpacing.sm,
                                ),
                              ),
                              child: Text(
                                t.login,
                                style: AppTypography.subheadlineEmphasized
                                    .copyWith(color: ext.textPrimary),
                              ),
                            ),
                            if (isDesktopNav) ...[
                              SizedBox(width: gap),
                              SleraButton.filled(
                                size: SleraButtonSize.small,
                                label: t.getStarted,
                                onPressed: () => context.go(
                                  '${RouteNames.auth}?mode=register',
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
  }

  Widget _buildAsymmetricHero({
    required BuildContext context,
    required AppLocalizations t,
    required AppThemeExtension ext,
    required bool isId,
    required bool isCompact,
    required bool isTwoColumn,
  }) {
    final copyColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          t.landingHeroLine1,
          style: AppTypography.largeTitleEmphasized.copyWith(
            color: ext.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          t.landingHeroSubtitle,
          style: AppTypography.callout.copyWith(
            color: ext.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            SleraButton.filled(
              size: SleraButtonSize.large,
              label: t.getStarted,
              onPressed: () =>
                  context.go('${RouteNames.auth}?mode=register'),
            ),
            SleraButton.tonal(
              size: SleraButtonSize.large,
              label: t.browseAsGuest,
              onPressed: _enterGuestHome,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: AppIcon(
                AppIcons.checkCircle,
                size: AppIconSize.xs,
                color: ext.primaryText,
              ),
            ),
            const SizedBox(width: AppSpacing.xs6),
            Expanded(
              child: Text(
                t.landingHeroTrust,
                style: AppTypography.caption1Emphasized.copyWith(
                  color: ext.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ],
    );

    final specimen = _buildInteractiveKitchenStage(
      t: t,
      ext: ext,
      isId: isId,
      isCompact: isCompact,
    );

    if (isTwoColumn) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 10,
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: copyColumn,
            ),
          ),
          const SizedBox(width: AppSpacing.xl),
          Expanded(flex: 11, child: specimen),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        copyColumn,
        const SizedBox(height: AppSpacing.lg),
        specimen,
      ],
    );
  }

  Widget _buildInteractiveKitchenStage({
    required AppLocalizations t,
    required AppThemeExtension ext,
    required bool isId,
    required bool isCompact,
  }) {
    return ValueListenableBuilder<
      ({int dishIndex, int stageMode, int servingMultiplier})
    >(
      valueListenable: _stageState,
      builder: (context, stage, _) {
        final dish = _stageDishes[stage.dishIndex];
        final dishName = isId ? dish.nameId : dish.nameEn;
        final ingredients = isId ? dish.ingredientsId : dish.ingredientsEn;
        final steps = isId ? dish.stepsId : dish.stepsEn;
        final cost = _formatDishCost(dish, isId, stage.servingMultiplier);
        final totalServings = dish.baseServings * stage.servingMultiplier;
        final reduceMotion = AppAnimations.isReducedMotion(context);

        return RepaintBoundary(
          child: SleraSurfaceCard(
            key: const Key('landing_capture_preview_card'),
            variant: SleraSurfaceVariant.stage,
            padding: EdgeInsets.all(isCompact ? AppSpacing.md : AppSpacing.lg),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: isCompact ? 0 : 640,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SleraFilterChipBar<int>(
                        value: stage.dishIndex,
                        onChanged: (idx) => _stageState.value = (
                          dishIndex: idx,
                          stageMode: stage.stageMode,
                          servingMultiplier: stage.servingMultiplier,
                        ),
                        options: [
                          for (var i = 0; i < _stageDishes.length; i++)
                            SleraFilterChipOption<int>(
                              value: i,
                              label: isId
                                  ? _stageDishes[i].nameId
                                  : _stageDishes[i].nameEn,
                            ),
                        ],
                      ),
                      SleraSegmentedControl<int>(
                        compact: true,
                        value: stage.stageMode,
                        onChanged: (m) => _stageState.value = (
                          dishIndex: stage.dishIndex,
                          stageMode: m,
                          servingMultiplier: stage.servingMultiplier,
                        ),
                        options: [
                          SleraSegmentedOption(
                            value: 0,
                            label: t.landingStageModeCapture,
                          ),
                          SleraSegmentedOption(
                            value: 1,
                            label: t.landingStageModePantry,
                          ),
                          SleraSegmentedOption(
                            value: 2,
                            label: t.landingStageModeCook,
                          ),
                        ],
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                    child: Divider(
                      height: 1,
                      thickness: 1,
                      color: ext.dividerColor,
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              dishName,
                              style: AppTypography.title3Emphasized.copyWith(
                                color: ext.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          _buildMultiplierRow(
                            context: context,
                            ext: ext,
                            servingMultiplier: stage.servingMultiplier,
                            onSelect: (mult) => _stageState.value = (
                              dishIndex: stage.dishIndex,
                              stageMode: stage.stageMode,
                              servingMultiplier: mult,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: AppSpacing.base),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final cols =
                            constraints.maxWidth >=
                                SleraBreakpoints.desktopModalMaxWidth
                            ? 4
                            : 2;
                        final tileWidth =
                            (constraints.maxWidth -
                                ((cols - 1) * AppSpacing.sm)) /
                            cols;
                        return Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            SizedBox(
                              width: tileWidth,
                              child: SleraMetricTile(
                                label: isId ? 'Waktu masak' : 'Cook time',
                                value:
                                    '${dish.minutes} ${isId ? 'mnt' : 'min'}',
                              ),
                            ),
                            SizedBox(
                              width: tileWidth,
                              child: SleraMetricTile(
                                label: t.servings,
                                value: '$totalServings ${t.perServingShort}',
                              ),
                            ),
                            SizedBox(
                              width: tileWidth,
                              child: SleraMetricTile(
                                label: isId ? 'Estimasi biaya' : 'Est. cost',
                                value: cost,
                              ),
                            ),
                            SizedBox(
                              width: tileWidth,
                              child: SleraMetricTile(
                                label: isId ? 'Stok dapur' : 'In stock',
                                value:
                                    '${dish.pantryHave}/${dish.pantryHave + dish.pantryNeed}',
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Builder(
                      builder: (context) {
                        final stageBody = Column(
                          key: ValueKey('${stage.dishIndex}_${stage.stageMode}'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (stage.stageMode == 0) ...[
                              Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.base,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: ext.surfaceElevatedColor,
                          borderRadius: AppRadius.mdRadius,
                          border: Border.all(color: ext.borderHairline),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                AppIcon(
                                  AppIcons.link,
                                  size: AppIconSize.inline,
                                  color: ext.primaryText,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    isId ? dish.urlId : dish.urlEn,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.footnote.copyWith(
                                      color: ext.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              isId ? dish.sourceLabelId : dish.sourceLabelEn,
                              style: AppTypography.caption2Emphasized
                                  .copyWith(color: ext.primaryText)
                                  .tabularFigures(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.base),
                      SleraGroupedList(
                        header: t.ingredients,
                        children: [
                          for (final item in ingredients)
                            SleraListRow(
                              leadingIcon: AppIcons.checkCircle,
                              leadingTone: AppColors.primary,
                              title: item,
                            ),
                        ],
                      ),
                    ] else if (stage.stageMode == 1) ...[
                      SleraGroupedList(
                        header: t.landingMockCabinetInventory,
                        footer: dish.pantryNeed == 0
                            ? (isId
                                  ? 'Semua bahan sudah tersedia di dapur.'
                                  : 'Everything for this dish is already in your pantry.')
                            : (isId
                                  ? '${dish.pantryHave} bahan ada di rumah · ${dish.pantryNeed} masuk daftar belanja.'
                                  : '${dish.pantryHave} on hand · ${dish.pantryNeed} added to shopping list.'),
                        children: [
                          for (var i = 0; i < ingredients.length; i++)
                            SleraListRow(
                              leadingIcon: i < dish.pantryHave
                                  ? AppIcons.checkCircle
                                  : AppIcons.shopping,
                              leadingTone: i < dish.pantryHave
                                  ? AppColors.success
                                  : AppColors.primary,
                              title: ingredients[i],
                              trailingText: i < dish.pantryHave
                                  ? (isId ? 'Di dapur' : 'In pantry')
                                  : (isId ? 'Beli' : 'To buy'),
                            ),
                        ],
                      ),
                    ] else ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.base,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: ext.surfaceElevatedColor,
                          borderRadius: AppRadius.mdRadius,
                          border: Border.all(color: ext.borderHairline),
                        ),
                        child: Row(
                          children: [
                            AppIcon(
                              AppIcons.timer,
                              size: AppIconSize.inline,
                              color: ext.primaryText,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                isId
                                    ? 'Mode Masak bebas genggam · Timer suara & layar tetap menyala'
                                    : 'Hands-free Cook Mode · Voice timers & keep-screen-on',
                                style: AppTypography.footnoteEmphasized
                                    .copyWith(color: ext.textPrimary),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.base),
                              SleraGroupedList(
                                header: t.steps,
                                dividerIndent: AppSpacing.md,
                                footer:
                                    isId ? dish.tweakNoteId : dish.tweakNoteEn,
                                children: [
                                  for (var i = 0; i < steps.length; i++)
                                    SleraListRow(title: '${i + 1}. ${steps[i]}'),
                                ],
                              ),
                            ],
                          ],
                        );
                        if (reduceMotion) return stageBody;
                        return AnimatedSize(
                          duration: AppAnimations.base,
                          curve: AppAnimations.spring,
                          alignment: Alignment.topCenter,
                          child: AnimatedSwitcher(
                            duration: AppAnimations.fast,
                            switchInCurve: AppAnimations.spring,
                            switchOutCurve: AppAnimations.exit,
                            layoutBuilder: (currentChild, previousChildren) =>
                                Stack(
                                  alignment: Alignment.topCenter,
                                  children: [
                                    ...previousChildren,
                                    ?currentChild,
                                  ],
                                ),
                            child: stageBody,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        );
      },
    );
  }

  Widget _buildMultiplierRow({
    required BuildContext context,
    required AppThemeExtension ext,
    required int servingMultiplier,
    required ValueChanged<int> onSelect,
  }) {
    final duration = AppAnimations.resolve(context, AppAnimations.fast);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxs),
      decoration: BoxDecoration(
        color: ext.surfaceElevatedColor,
        borderRadius: AppRadius.pillRadius,
        border: Border.all(color: ext.borderHairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final mult in const [1, 2, 4])
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelect(mult),
              child: AnimatedContainer(
                duration: duration,
                curve: AppAnimations.springCurve,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: servingMultiplier == mult
                      ? ext.textPrimary
                      : AppColors.transparent,
                  borderRadius: AppRadius.pillRadius,
                ),
                child: Text(
                  '$mult×',
                  style: AppTypography.caption2Emphasized
                      .copyWith(
                        color: servingMultiplier == mult
                            ? ext.bgColor
                            : ext.textSecondary,
                      )
                      .tabularFigures(),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildKitchenLoopLedger({
    required AppLocalizations t,
    required AppThemeExtension ext,
    required bool isTwoColumn,
    required bool isCompact,
  }) {
    final intro = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.landingLedgerKicker.toUpperCase(),
          style: AppTypography.caption2Emphasized.copyWith(
            color: ext.primaryText,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          t.landingLedgerTitle,
          style: AppTypography.title1Emphasized.copyWith(
            color: ext.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          t.landingLedgerSubtitle,
          style: AppTypography.subheadline.copyWith(
            color: ext.textSecondary,
          ),
        ),
      ],
    );

    final steps = [
      ('01', t.landingLedger1Title, t.landingLedger1Body),
      ('02', t.landingLedger2Title, t.landingLedger2Body),
      ('03', t.landingLedger3Title, t.landingLedger3Body),
      ('04', t.landingLedger4Title, t.landingLedger4Body),
    ];

    final ledger = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(height: 1, thickness: 1, color: ext.dividerColor),
        for (final item in steps) ...[
          Padding(
            padding: EdgeInsets.symmetric(
              vertical: isCompact ? AppSpacing.md : AppSpacing.md20,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: AppSpacing.xl,
                  child: Text(
                    item.$1,
                    style: AppTypography.footnoteEmphasized
                        .copyWith(color: ext.textTertiary)
                        .tabularFigures(),
                  ),
                ),
                const SizedBox(width: AppSpacing.base),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.$2,
                        style: AppTypography.headline.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        item.$3,
                        style: AppTypography.subheadline.copyWith(
                          color: ext.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: ext.dividerColor),
        ],
      ],
    );

    if (isTwoColumn) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 4, child: intro),
          const SizedBox(width: AppSpacing.xxl),
          Expanded(flex: 7, child: ledger),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        intro,
        const SizedBox(height: AppSpacing.lg),
        ledger,
      ],
    );
  }

  Widget _buildSparksAndTiersBand({
    required AppLocalizations t,
    required AppThemeExtension ext,
    required bool isTwoColumn,
    required bool isCompact,
  }) {
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.landingSparksKicker.toUpperCase(),
          style: AppTypography.caption2Emphasized.copyWith(
            color: ext.primaryText,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          t.landingSparksTitle,
          style: AppTypography.title1Emphasized.copyWith(
            color: ext.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: SleraBreakpoints.feedColumnMaxWidth,
          ),
          child: Text(
            t.landingSparksSubtitle,
            style: AppTypography.subheadline.copyWith(
              color: ext.textSecondary,
            ),
          ),
        ),
      ],
    );

    final sparksCard = SleraSurfaceCard(
      padding: EdgeInsets.all(isCompact ? AppSpacing.md : AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.landingSparksFreeHeader,
            style: AppTypography.headline.copyWith(color: ext.successText),
          ),
          const SizedBox(height: AppSpacing.xs6),
          Text(
            t.landingSparksFreeItems,
            style: AppTypography.subheadline.copyWith(color: ext.textSecondary),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Divider(height: 1, thickness: 1, color: ext.dividerColor),
          ),
          Text(
            t.landingSparksPaidHeader,
            style: AppTypography.headline.copyWith(color: ext.primaryText),
          ),
          const SizedBox(height: AppSpacing.xs6),
          Text(
            t.landingSparksPaidItems,
            style: AppTypography.subheadline.copyWith(color: ext.textSecondary),
          ),
        ],
      ),
    );

    final tiersCard = SleraSurfaceCard(
      padding: EdgeInsets.all(isCompact ? AppSpacing.md : AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTierRow(
            ext: ext,
            title: t.landingTierFreeTitle,
            body: t.landingTierFreeBody,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Divider(height: 1, thickness: 1, color: ext.dividerColor),
          ),
          _buildTierRow(
            ext: ext,
            title: t.landingTierPlusTitle,
            body: t.landingTierPlusBody,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Divider(height: 1, thickness: 1, color: ext.dividerColor),
          ),
          _buildTierRow(
            ext: ext,
            title: t.landingTierProTitle,
            body: t.landingTierProBody,
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        const SizedBox(height: AppSpacing.lg),
        if (isTwoColumn)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: sparksCard),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: tiersCard),
              ],
            ),
          )
        else ...[
          sparksCard,
          const SizedBox(height: AppSpacing.md),
          tiersCard,
        ],
      ],
    );
  }

  Widget _buildTierRow({
    required AppThemeExtension ext,
    required String title,
    required String body,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.headline.copyWith(color: ext.textPrimary),
        ),
        const SizedBox(height: AppSpacing.xs6),
        Text(
          body,
          style: AppTypography.subheadline.copyWith(color: ext.textSecondary),
        ),
      ],
    );
  }

  Widget _buildTrustAndClosingBand({
    required BuildContext context,
    required AppLocalizations t,
    required AppThemeExtension ext,
    required bool isTwoColumn,
    required bool isCompact,
  }) {
    final trustCol = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.landingTrustKicker.toUpperCase(),
          style: AppTypography.caption2Emphasized.copyWith(
            color: ext.primaryText,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          t.landingTrustTitle,
          style: AppTypography.title2Emphasized.copyWith(
            color: ext.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final point in [
          t.landingTrustPoint1,
          t.landingTrustPoint2,
          t.landingTrustPoint3,
          t.landingTrustPoint4,
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.base),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xxs),
                  child: AppIcon(
                    AppIcons.checkCircle,
                    size: AppIconSize.inline,
                    color: ext.primaryText,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    point,
                    style: AppTypography.subheadline.copyWith(
                      color: ext.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );

    final closingCard = SleraSurfaceCard(
      variant: SleraSurfaceVariant.muted,
      padding: EdgeInsets.all(isCompact ? AppSpacing.md : AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.landingClosingKicker.toUpperCase(),
            style: AppTypography.caption2Emphasized.copyWith(
              color: ext.primaryText,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            t.landingClosingTitle,
            style: AppTypography.title3Emphasized.copyWith(
              color: ext.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            t.landingClosingBody,
            style: AppTypography.subheadline.copyWith(
              color: ext.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SleraButton.filled(
            size: SleraButtonSize.large,
            label: t.landingClosingCta,
            onPressed: () => context.go('${RouteNames.auth}?mode=register'),
          ),
        ],
      ),
    );

    if (isTwoColumn) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: trustCol),
          const SizedBox(width: AppSpacing.xl),
          Expanded(child: closingCard),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        trustCol,
        const SizedBox(height: AppSpacing.lg),
        closingCard,
      ],
    );
  }

  Widget _buildFaqSection({
    required AppLocalizations t,
    required AppThemeExtension ext,
    required bool isTwoColumn,
  }) {
    final intro = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.landingFaqKicker.toUpperCase(),
          style: AppTypography.caption2Emphasized.copyWith(
            color: ext.primaryText,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          t.landingFaqTitle,
          style: AppTypography.title2Emphasized.copyWith(
            color: ext.textPrimary,
          ),
        ),
      ],
    );

    final faqs = [
      (t.landingFaq1Q, t.landingFaq1A),
      (t.landingFaq2Q, t.landingFaq2A),
      (t.landingFaq3Q, t.landingFaq3A),
      (t.landingFaq4Q, t.landingFaq4A),
    ];

    final list = ValueListenableBuilder<int?>(
      valueListenable: _openFaqIndex,
      builder: (context, openIndex, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Divider(height: 1, thickness: 1, color: ext.dividerColor),
            for (var i = 0; i < faqs.length; i++) ...[
              _buildFaqRow(
                context: context,
                index: i,
                isOpen: openIndex == i,
                question: faqs[i].$1,
                answer: faqs[i].$2,
                ext: ext,
              ),
              Divider(height: 1, thickness: 1, color: ext.dividerColor),
            ],
          ],
        );
      },
    );

    if (isTwoColumn) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 4, child: intro),
          const SizedBox(width: AppSpacing.xxl),
          Expanded(flex: 7, child: list),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        intro,
        const SizedBox(height: AppSpacing.lg),
        list,
      ],
    );
  }

  Widget _buildFaqRow({
    required BuildContext context,
    required int index,
    required bool isOpen,
    required String question,
    required String answer,
    required AppThemeExtension ext,
  }) {
    final reduceMotion = AppAnimations.isReducedMotion(context);
    final duration = AppAnimations.resolve(context, AppAnimations.fast);
    final answerBlock = Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        answer,
        style: AppTypography.subheadline.copyWith(
          color: ext.textSecondary,
        ),
      ),
    );
    return Semantics(
      button: true,
      toggled: isOpen,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _openFaqIndex.value = isOpen ? null : index,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.base),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.hitTarget,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        question,
                        style: AppTypography.headline.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.base),
                    AnimatedRotation(
                      turns: isOpen ? 0.5 : 0.0,
                      duration: duration,
                      curve: AppAnimations.spring,
                      child: AppIcon(
                        AppIcons.chevronDown,
                        size: AppIconSize.inline,
                        color: ext.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (reduceMotion) ...[
                if (isOpen) answerBlock,
              ] else
                AnimatedCrossFade(
                  duration: AppAnimations.fast,
                  sizeCurve: AppAnimations.spring,
                  crossFadeState: isOpen
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  firstChild: const SizedBox.shrink(),
                  secondChild: answerBlock,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFooter({
    required AppLocalizations t,
    required AppThemeExtension ext,
    required double sidePadding,
    required bool isCompact,
  }) {
    final brandBlock = Column(
      crossAxisAlignment: isCompact
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SleraBrandMark(size: SleraBrandSize.sm),
        const SizedBox(height: AppSpacing.xs6),
        Text(
          t.cookCardFooterTagline,
          textAlign: isCompact ? TextAlign.center : TextAlign.start,
          style: AppTypography.footnote.copyWith(
            color: ext.textSecondary,
          ),
        ),
      ],
    );

    final legalLinks = Wrap(
      spacing: AppSpacing.md,
      alignment: WrapAlignment.center,
      children: [
        TextButton(
          onPressed: () => context.go(RouteNames.terms),
          child: Text(
            t.termsOfService,
            style: AppTypography.footnoteEmphasized.copyWith(
              color: ext.textPrimary,
            ),
          ),
        ),
        TextButton(
          onPressed: () => context.go(RouteNames.privacy),
          child: Text(
            t.privacyPolicy,
            style: AppTypography.footnoteEmphasized.copyWith(
              color: ext.textPrimary,
            ),
          ),
        ),
      ],
    );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: sidePadding,
        vertical: AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: ext.borderHairline),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: SleraBreakpoints.workspaceMaxWidth,
          ),
          child: SizedBox(
            width: double.infinity,
            child: isCompact
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      brandBlock,
                      const SizedBox(height: AppSpacing.md),
                      legalLinks,
                    ],
                  )
                : Wrap(
                    spacing: AppSpacing.lg,
                    runSpacing: AppSpacing.md,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      brandBlock,
                      legalLinks,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
