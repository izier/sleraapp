import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_animations.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/providers/app_settings_provider.dart';
import '../../../../shared/widgets/ds/slera_ds.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../providers/auth_provider.dart';

bool landingUsesBoundedWalkthroughForWidth(double width) {
  return SleraBreakpoints.classifyWidth(width).isMediumUp;
}

class _LandingMockPricing {
  const _LandingMockPricing({
    required this.ramenPrice,
    required this.eggPrice,
    required this.onionPrice,
    required this.locale,
    required this.symbol,
    required this.decimalDigits,
  });

  factory _LandingMockPricing.forLocale(Locale locale) {
    if (locale.languageCode.toLowerCase() == 'id') {
      return const _LandingMockPricing(
        ramenPrice: 45000,
        eggPrice: 3000,
        onionPrice: 2000,
        locale: 'id_ID',
        symbol: 'Rp ',
        decimalDigits: 0,
      );
    }
    return const _LandingMockPricing(
      ramenPrice: 4.50,
      eggPrice: 0.60,
      onionPrice: 0.40,
      locale: 'en_US',
      symbol: '\$',
      decimalDigits: 2,
    );
  }

  final double ramenPrice;
  final double eggPrice;
  final double onionPrice;
  final String locale;
  final String symbol;
  final int decimalDigits;

  String format(double amount) {
    return NumberFormat.currency(
      locale: locale,
      symbol: symbol,
      decimalDigits: decimalDigits,
    ).format(amount);
  }
}

class _WalkthroughStep {
  const _WalkthroughStep({
    required this.shortLabel,
    required this.title,
    required this.description,
    required this.icon,
    required this.builder,
  });

  final String shortLabel;
  final String title;
  final String description;
  final AppIconPair icon;
  final WidgetBuilder builder;
}

/// Non-scrolling, full-viewport Liquid Native v3.0 interactive app walkthrough
/// inspired by Slera's original `eedcf4d` walkthrough architecture.
class LandingPage extends ConsumerStatefulWidget {
  const LandingPage({super.key});

  @override
  ConsumerState<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends ConsumerState<LandingPage> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  bool? _wasDesktop;

  // Step 1: Capture mock state (finite tap transition — zero background timers)
  bool _captured = true;
  double _servingScale = 1.0;

  // Step 2: Pantry mock state
  final Map<String, int> _pantryStock = {
    'garlic': 3,
    'egg': 0,
    'noodles': 2,
  };

  // Step 3: Shopping checklist mock state
  final Map<String, bool> _shoppingChecked = {
    'egg': false,
    'onion': false,
  };

  // Step 4: Guided cooking mock state
  int _cookStepIndex = 1;
  bool _timerRunning = false;
  bool _isGuestLoading = false;

  Future<void> _continueAsGuest(AppLocalizations t) async {
    if (_isGuestLoading) return;
    HapticFeedback.selectionClick();
    setState(() => _isGuestLoading = true);
    try {
      final ok = await ref.read(authStateProvider.notifier).continueAsGuest();
      if (!mounted) return;
      if (ok) {
        context.go(RouteNames.home);
      } else {
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
    } finally {
      if (mounted) {
        setState(() => _isGuestLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToStep(int index) {
    if (index == _currentStep) return;
    HapticFeedback.selectionClick();
    setState(() => _currentStep = index);
    if (_pageController.hasClients) {
      final reduceMotion = AppAnimations.isReducedMotion(context);
      if (reduceMotion) {
        _pageController.jumpToPage(index);
      } else {
        _pageController.animateToPage(
          index,
          duration: AppAnimations.medium,
          curve: AppAnimations.springCurve,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final (locale, themeMode) = ref.watch(
      appSettingsProvider.select((s) => (s.locale, s.themeMode)),
    );
    final settingsNotifier = ref.read(appSettingsProvider.notifier);
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isId = locale.languageCode == 'id';
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 1024;
    if (_wasDesktop == true && !isDesktop) {
      final targetStep = _currentStep;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(targetStep);
        }
      });
    }
    _wasDesktop = isDesktop;
    final isMini = SleraBreakpoints.classifyWidth(width).isMini;
    final pricing = _LandingMockPricing.forLocale(locale);
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    final steps = <_WalkthroughStep>[
      _WalkthroughStep(
        shortLabel: t.landingStageModeCapture,
        title: t.landingStepCaptureTitle,
        description: t.landingStepCaptureDesc,
        icon: AppIcons.link,
        builder: (ctx) => _buildCaptureStage(ctx, t, pricing, isId),
      ),
      _WalkthroughStep(
        shortLabel: t.landingStageModePantry,
        title: t.landingStepPantryTitle,
        description: t.landingStepPantryDesc,
        icon: AppIcons.pantry,
        builder: (ctx) => _buildPantryStage(ctx, t, isId),
      ),
      _WalkthroughStep(
        shortLabel: t.shopping,
        title: t.landingStepShoppingTitle,
        description: t.landingStepShoppingDesc,
        icon: AppIcons.shopping,
        builder: (ctx) => _buildShoppingStage(ctx, t, pricing, isId),
      ),
      _WalkthroughStep(
        shortLabel: t.landingStageModeCook,
        title: t.landingStepCookingTitle,
        description: t.landingStepCookingDesc,
        icon: AppIcons.cook,
        builder: (ctx) => _buildCookingStage(ctx, t, isId),
      ),
    ];

    return Scaffold(
      backgroundColor: ext.bgGrouped,
      body: SleraBrandBackdropSlot(
        child: Stack(
          children: [
            // Main non-scrolling viewport content
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  isDesktop ? 32 : (isMini ? 12 : 16),
                  topInset + 74,
                  isDesktop ? 32 : (isMini ? 12 : 16),
                  bottomInset + (isDesktop ? 24 : 14),
                ),
                child: isDesktop
                    ? _buildDesktopWalkthrough(
                        context: context,
                        t: t,
                        ext: ext,
                        isId: isId,
                        steps: steps,
                      )
                    : _buildCompactWalkthrough(
                        context: context,
                        t: t,
                        ext: ext,
                        isId: isId,
                        isMini: isMini,
                        steps: steps,
                      ),
              ),
            ),

            // Unified floating frosted top appbar
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SleraLiquidAppBar(
                maxWidth: isDesktop ? 1160 : double.infinity,
                outerHorizontalPadding: isDesktop ? 32 : (isMini ? 12 : 16),
                innerHorizontalPadding: 10,
                height: 56,
                leading: const SleraBrandMark(size: SleraBrandSize.sm),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SleraSegmentedControl<String>(
                      compact: true,
                      value: isId ? 'id' : 'en',
                      onChanged: (next) =>
                          settingsNotifier.setLocale(Locale(next)),
                      options: const [
                        SleraSegmentedOption(value: 'id', label: 'ID'),
                        SleraSegmentedOption(value: 'en', label: 'EN'),
                      ],
                    ),
                    const SizedBox(width: 6),
                    SleraIconButton.tonal(
                      appIcon: isDark ? AppIcons.sun : AppIcons.moon,
                      size: SleraIconButtonSize.small,
                      tooltip: t.landingToggleTheme,
                      onPressed: () {
                        final nextDark = themeMode == ThemeMode.dark
                            ? ThemeMode.light
                            : (themeMode == ThemeMode.light
                                  ? ThemeMode.dark
                                  : (isDark
                                        ? ThemeMode.light
                                        : ThemeMode.dark));
                        settingsNotifier.setThemeMode(nextDark);
                      },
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

  Widget _buildDesktopWalkthrough({
    required BuildContext context,
    required AppLocalizations t,
    required AppThemeExtension ext,
    required bool isId,
    required List<_WalkthroughStep> steps,
  }) {
    final active = steps[_currentStep];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1120),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Left: calm editorial headline, 4-step selector, CTAs
            Expanded(
              flex: 5,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isId ? 'Lihat. Masak.' : 'See it. Cook it.',
                      style: AppTypography.largeTitle.copyWith(
                        fontSize: 48,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.8,
                        height: 1.04,
                        color: ext.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      active.description,
                      style: AppTypography.body.copyWith(
                        color: ext.textSecondary,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 22),
                    SleraGroupedSection(
                      dividerIndent: 60,
                      children: [
                        for (var i = 0; i < steps.length; i++)
                          _DesktopStepRow(
                            step: steps[i],
                            selected: i == _currentStep,
                            ext: ext,
                            onTap: () => _goToStep(i),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SleraButton.filled(
                          label: t.getStarted,
                          onPressed: _isGuestLoading
                              ? null
                              : () {
                                  HapticFeedback.mediumImpact();
                                  context.push(
                                    '${RouteNames.auth}?mode=register',
                                  );
                                },
                        ),
                        SleraButton.tonal(
                          label: t.continueAsGuest,
                          isLoading: _isGuestLoading,
                          onPressed: _isGuestLoading
                              ? null
                              : () => _continueAsGuest(t),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 48),
            // Right: elevated interactive app stage
            Expanded(
              flex: 5,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 440,
                    maxHeight: 540,
                  ),
                  child: SleraSurfaceCard(
                    key: const Key('landing_capture_preview_card'),
                    variant: SleraSurfaceVariant.stage,
                    padding: EdgeInsets.zero,
                    child: PageView.builder(
                      controller: _pageController,
                      physics: const BouncingScrollPhysics(),
                      itemCount: steps.length,
                      onPageChanged: (index) {
                        setState(() => _currentStep = index);
                      },
                      itemBuilder: (ctx, index) => SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.all(24),
                        child: steps[index].builder(ctx),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactWalkthrough({
    required BuildContext context,
    required AppLocalizations t,
    required AppThemeExtension ext,
    required bool isId,
    required bool isMini,
    required List<_WalkthroughStep> steps,
  }) {
    final active = steps[_currentStep];
    final reduceMotion = AppAnimations.isReducedMotion(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Step switcher capsule
        SleraSegmentedControl<int>(
          compact: true,
          expand: true,
          value: _currentStep,
          onChanged: _goToStep,
          options: [
            for (var i = 0; i < steps.length; i++)
              SleraSegmentedOption(
                value: i,
                label: steps[i].shortLabel,
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Interactive swipeable app stage
        Expanded(
          child: SleraSurfaceCard(
            key: const Key('landing_capture_preview_card'),
            variant: SleraSurfaceVariant.stage,
            padding: EdgeInsets.zero,
            child: PageView.builder(
              controller: _pageController,
              physics: const BouncingScrollPhysics(),
              itemCount: steps.length,
              onPageChanged: (index) => setState(() => _currentStep = index),
              itemBuilder: (ctx, index) => SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.all(isMini ? 16 : 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    steps[index].builder(ctx),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Concise step caption + animated dots
        AnimatedSwitcher(
          duration: AppAnimations.resolve(context, AppAnimations.fast),
          child: Text(
            active.title,
            key: ValueKey('title_$_currentStep'),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.headline.copyWith(color: ext.textPrimary),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < steps.length; i++)
              GestureDetector(
                onTap: () => _goToStep(i),
                child: AnimatedContainer(
                  duration: reduceMotion ? Duration.zero : AppAnimations.fast,
                  curve: AppAnimations.springCurve,
                  width: i == _currentStep ? 22 : 7,
                  height: 7,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: i == _currentStep
                        ? AppColors.primary
                        : ext.textTertiary.withValues(alpha: 0.28),
                    borderRadius: AppRadius.pillRadius,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Balanced non-truncating CTAs (single t.getStarted occurrence)
        SleraButton.filled(
          width: double.infinity,
          label: t.getStarted,
          onPressed: _isGuestLoading
              ? null
              : () {
                  HapticFeedback.mediumImpact();
                  context.push('${RouteNames.auth}?mode=register');
                },
        ),
        const SizedBox(height: 8),
        SleraButton.tonal(
          width: double.infinity,
          label: t.continueAsGuest,
          isLoading: _isGuestLoading,
          onPressed: _isGuestLoading ? null : () => _continueAsGuest(t),
        ),
      ],
    );
  }

  Widget _buildCaptureStage(
    BuildContext context,
    AppLocalizations t,
    _LandingMockPricing pricing,
    bool isId,
  ) {
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaledPrice = pricing.format(pricing.ramenPrice * _servingScale);
    final servings = (2 * _servingScale).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Link bar preview
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
          decoration: BoxDecoration(
            color: ext.surfaceAltColor,
            borderRadius: AppRadius.pillRadius,
            border: Border.all(color: ext.borderHairline),
          ),
          child: Row(
            children: [
              AppIcon(
                AppIcons.link,
                size: AppIconSize.inline,
                color: ext.textTertiary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t.landingMockUrlPlaceholder,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption1.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SleraButton.filled(
                size: SleraButtonSize.small,
                label: _captured ? (isId ? 'Ulang' : 'Reset') : (isId ? 'Simpan' : 'Save'),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  setState(() => _captured = !_captured);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

            // Editorial recipe plate card (warm culinary aesthetic, zero dev jargon)
        Container(
          constraints: const BoxConstraints(minHeight: 112),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [
                      AppColors.primary.withValues(alpha: 0.28),
                      AppColors.secondary.withValues(alpha: 0.14),
                      ext.surfaceElevatedColor,
                    ]
                  : [
                      AppColors.primary.withValues(alpha: 0.14),
                      AppColors.secondary.withValues(alpha: 0.10),
                      ext.surfaceAltColor,
                    ],
            ),
            border: Border.all(color: ext.borderHairline),
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.landingParsedResultTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title2Emphasized.copyWith(
                        color: ext.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$servings ${t.perServingShort} · 20 ${isId ? 'mnt' : 'min'}',
                      style: AppTypography.caption1.copyWith(
                        color: ext.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(
                    alpha: isDark ? 0.22 : 0.14,
                  ),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: AppIcon(
                    AppIcons.cook,
                    selected: true,
                    size: 24,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Serving multiplier
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                isId ? 'Skala porsi' : 'Scale servings',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.footnoteEmphasized.copyWith(
                  color: ext.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            SleraSegmentedControl<double>(
              compact: true,
              value: _servingScale,
              onChanged: (next) => setState(() => _servingScale = next),
              options: const [
                SleraSegmentedOption(value: 0.5, label: '½×'),
                SleraSegmentedOption(value: 1.0, label: '1×'),
                SleraSegmentedOption(value: 2.0, label: '2×'),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Estimated cost grouped row
        SleraGroupedSection(
          children: [
            SleraListTile(
              title: isId ? 'Estimasi bahan' : 'Ingredient estimate',
              trailingText: scaledPrice,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
            SleraListTile(
              title: isId ? 'Status impor' : 'Capture status',
              trailingText: _captured
                  ? (isId ? 'Tersimpan' : 'Ready')
                  : (isId ? 'Menunggu' : 'Tap Save'),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPantryStage(
    BuildContext context,
    AppLocalizations t,
    bool isId,
  ) {
    final ext = AppThemeExtension.of(context);
    final entries = [
      ('garlic', t.landingPantryGarlic),
      ('egg', t.landingPantryEgg),
      ('noodles', t.landingPantryNoodles),
    ];
    final stockedCount = _pantryStock.values.where((v) => v > 0).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                t.landingMockCabinetInventory,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.headline.copyWith(color: ext.textPrimary),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: stockedCount == 3 ? ext.successBg : ext.tonalBg,
                borderRadius: AppRadius.pillRadius,
              ),
              child: Text(
                '$stockedCount/3 ${isId ? 'siap' : 'ready'}',
                style: AppTypography.caption1Emphasized.copyWith(
                  color: stockedCount == 3 ? ext.successText : ext.primaryText,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          isId
              ? 'Ketuk bahan untuk mengubah stok.'
              : 'Tap an item to cycle stock.',
          style: AppTypography.footnote.copyWith(color: ext.textSecondary),
        ),
        const SizedBox(height: 14),
        SleraGroupedSection(
          dividerIndent: 16,
          children: [
            for (final (key, label) in entries)
              SleraListTile(
                title: label,
                subtitle: (_pantryStock[key] ?? 0) > 0
                    ? (isId ? 'Tersedia di dapur' : 'In your kitchen')
                    : (isId ? 'Habis · perlu dibeli' : 'Out · add to list'),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: (_pantryStock[key] ?? 0) > 0
                        ? ext.successBg
                        : ext.warningBg,
                    borderRadius: AppRadius.pillRadius,
                  ),
                  child: Text(
                    '${_pantryStock[key] ?? 0}×',
                    style: AppTypography.footnoteEmphasized.copyWith(
                      color: (_pantryStock[key] ?? 0) > 0
                          ? ext.successText
                          : ext.warningText,
                    ),
                  ),
                ),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    final cur = _pantryStock[key] ?? 0;
                    _pantryStock[key] = (cur + 1) % 4;
                  });
                },
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildShoppingStage(
    BuildContext context,
    AppLocalizations t,
    _LandingMockPricing pricing,
    bool isId,
  ) {
    final ext = AppThemeExtension.of(context);
    final items = [
      ('egg', t.landingShopEgg, pricing.eggPrice),
      ('onion', t.landingShopSpringOnion, pricing.onionPrice),
    ];
    final checkedCount = _shoppingChecked.values.where((v) => v).length;
    final remaining = items.fold<double>(
      0.0,
      (sum, item) => (_shoppingChecked[item.$1] ?? false) ? sum : sum + item.$3,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                t.shopping,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.headline.copyWith(color: ext.textPrimary),
              ),
            ),
            Text(
              t.landingMockPurchasedCount('$checkedCount/${items.length}'),
              style: AppTypography.caption1Emphasized.copyWith(
                color: ext.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SleraGroupedSection(
          dividerIndent: 52,
          children: [
            for (final (key, label, price) in items)
              SleraListTile(
                leading: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (_shoppingChecked[key] ?? false)
                        ? ext.successText
                        : ext.surfaceAltColor,
                    border: Border.all(
                      color: (_shoppingChecked[key] ?? false)
                          ? ext.successText
                          : ext.borderHairline,
                    ),
                  ),
                  child: (_shoppingChecked[key] ?? false)
                      ? const Center(
                          child: AppIcon(
                            AppIcons.checkCircle,
                            selected: true,
                            size: 14,
                            color: AppColors.white,
                          ),
                        )
                      : null,
                ),
                title: label,
                trailingText: pricing.format(price),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _shoppingChecked[key] = !(_shoppingChecked[key] ?? false);
                  });
                },
              ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ext.surfaceAltColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ext.borderHairline),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  isId ? 'Sisa estimasi' : 'Remaining total',
                  style: AppTypography.footnoteEmphasized.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
              ),
              Text(
                pricing.format(remaining),
                style: AppTypography.headline
                    .copyWith(color: ext.textPrimary)
                    .tabularFigures(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCookingStage(
    BuildContext context,
    AppLocalizations t,
    bool isId,
  ) {
    final ext = AppThemeExtension.of(context);
    final cookSteps = [
      t.landingCookStep1,
      t.landingCookStepText,
      t.landingCookStep3,
      t.landingCookStep4,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                isId
                    ? 'Langkah ${_cookStepIndex + 1} dari ${cookSteps.length}'
                    : 'Step ${_cookStepIndex + 1} of ${cookSteps.length}',
                style: AppTypography.caption1Emphasized.copyWith(
                  color: ext.primaryText,
                ),
              ),
            ),
            InkWell(
              borderRadius: AppRadius.pillRadius,
              onTap: () {
                HapticFeedback.lightImpact();
                setState(() => _timerRunning = !_timerRunning);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _timerRunning ? ext.tonalBg : ext.surfaceAltColor,
                  borderRadius: AppRadius.pillRadius,
                  border: Border.all(
                    color: _timerRunning ? ext.tonalBorder : ext.borderHairline,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(
                      _timerRunning ? AppIcons.pause : AppIcons.timer,
                      size: 14,
                      color: _timerRunning ? ext.primaryText : ext.textPrimary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _timerRunning ? '03:00' : (isId ? 'Timer 3m' : '3m timer'),
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: _timerRunning
                            ? ext.primaryText
                            : ext.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          constraints: const BoxConstraints(minHeight: 112),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: ext.surfaceAltColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: ext.borderHairline),
          ),
          alignment: Alignment.centerLeft,
          child: AnimatedSwitcher(
            duration: AppAnimations.resolve(context, AppAnimations.fast),
            child: Text(
              cookSteps[_cookStepIndex],
              key: ValueKey('cook_$_cookStepIndex'),
              style: AppTypography.body.copyWith(
                color: ext.textPrimary,
                height: 1.45,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: SleraButton.tonal(
                size: SleraButtonSize.small,
                label: t.landingCookPrevCommand,
                onPressed: _cookStepIndex > 0
                    ? () => setState(() => _cookStepIndex--)
                    : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SleraButton.filled(
                size: SleraButtonSize.small,
                label: t.landingCookNextCommand,
                onPressed: _cookStepIndex < cookSteps.length - 1
                    ? () => setState(() => _cookStepIndex++)
                    : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DesktopStepRow extends StatelessWidget {
  const _DesktopStepRow({
    required this.step,
    required this.selected,
    required this.ext,
    required this.onTap,
  });

  final _WalkthroughStep step;
  final bool selected;
  final AppThemeExtension ext;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: selected ? ext.tonalBg : AppColors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary.withValues(alpha: isDark ? 0.24 : 0.14)
                      : ext.surfaceAltColor,
                  borderRadius: AppRadius.mdRadius,
                ),
                child: Center(
                  child: AppIcon(
                    step.icon,
                    selected: selected,
                    size: AppIconSize.control,
                    color: selected ? ext.primaryText : ext.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  step.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.subheadlineEmphasized.copyWith(
                    color: selected ? ext.primaryText : ext.textPrimary,
                  ),
                ),
              ),
              if (selected)
                AppIcon(
                  AppIcons.forward,
                  size: AppIconSize.inline,
                  color: ext.primaryText,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
