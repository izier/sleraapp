import 'dart:async';
import 'package:flag/flag.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_animations.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_shadows.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/providers/app_settings_provider.dart';
import '../../../../shared/utils/language_utils.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/list_items/ingredient_status_card.dart';

final Map<String, NumberFormat> _landingCurrencyFormatCache = {};

bool landingUsesBoundedWalkthroughForWidth(double width) {
  return SleraBreakpoints.classifyWidth(width).isMediumUp;
}

class _LandingMockPricing {
  const _LandingMockPricing({
    required this.ramenPrice,
    required this.eggPrice,
    required this.onionPrice,
    required this.totalBudget,
    required this.locale,
    required this.symbol,
    required this.decimalDigits,
  });

  factory _LandingMockPricing.forLocale(Locale locale) {
    switch (locale.languageCode.toLowerCase()) {
      case 'id':
        return const _LandingMockPricing(
          ramenPrice: 45000,
          eggPrice: 3000,
          onionPrice: 2000,
          totalBudget: 5000,
          locale: 'id_ID',
          symbol: 'Rp ',
          decimalDigits: 0,
        );
      case 'ja':
        return const _LandingMockPricing(
          ramenPrice: 650,
          eggPrice: 45,
          onionPrice: 30,
          totalBudget: 75,
          locale: 'ja_JP',
          symbol: '¥',
          decimalDigits: 0,
        );
      case 'hi':
        return const _LandingMockPricing(
          ramenPrice: 250,
          eggPrice: 15,
          onionPrice: 10,
          totalBudget: 25,
          locale: 'hi_IN',
          symbol: '₹',
          decimalDigits: 0,
        );
      case 'de':
      case 'fr':
      case 'it':
      case 'es':
      case 'nl':
      case 'pt':
        return const _LandingMockPricing(
          ramenPrice: 4.50,
          eggPrice: 0.60,
          onionPrice: 0.40,
          totalBudget: 1.00,
          locale: 'de_DE',
          symbol: '€',
          decimalDigits: 2,
        );
      case 'en':
      default:
        if (locale.countryCode?.toUpperCase() == 'GB') {
          return const _LandingMockPricing(
            ramenPrice: 3.80,
            eggPrice: 0.50,
            onionPrice: 0.30,
            totalBudget: 0.80,
            locale: 'en_GB',
            symbol: '£',
            decimalDigits: 2,
          );
        }
        return const _LandingMockPricing(
          ramenPrice: 4.50,
          eggPrice: 0.60,
          onionPrice: 0.40,
          totalBudget: 1.00,
          locale: 'en_US',
          symbol: '\$',
          decimalDigits: 2,
        );
    }
  }

  final double ramenPrice;
  final double eggPrice;
  final double onionPrice;
  final double totalBudget;
  final String locale;
  final String symbol;
  final int decimalDigits;

  String format(double amount) {
    final cacheKey = '$locale|$symbol|$decimalDigits';
    return _landingCurrencyFormatCache
        .putIfAbsent(
          cacheKey,
          () => NumberFormat.currency(
            locale: locale,
            symbol: symbol,
            decimalDigits: decimalDigits,
          ),
        )
        .format(amount);
  }
}

class LandingPage extends ConsumerStatefulWidget {
  const LandingPage({super.key});

  @override
  ConsumerState<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends ConsumerState<LandingPage> {
  late final PageController _pageController;
  int _currentPage = 0;

  // --- STAGE 1 (Capture) Mock State ---
  final ValueNotifier<({bool isImporting, bool isImported, double progress})>
      _importStateNotifier = ValueNotifier((
        isImporting: false,
        isImported: false,
        progress: 0.0,
      ));
  Timer? _importTimer;

  // --- STAGE 2 (Pantry) Mock State ---
  final Map<String, int> _pantryStock = {'Garlic': 3, 'Egg': 0, 'Noodles': 2};

  // --- STAGE 3 (Shopping) Mock State ---
  final Map<String, bool> _shoppingCheck = {
    'Egg': false,
    'Spring Onion': false,
  };

  // --- STAGE 4 (Cooking) Mock State ---
  int _activeStep = 1;
  Timer? _pulseTimer;
  final ValueNotifier<double> _pulseScaleNotifier = ValueNotifier<double>(1.0);

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _pulseTimer = Timer.periodic(const Duration(milliseconds: 800), (timer) {
      if (mounted) {
        _pulseScaleNotifier.value =
            _pulseScaleNotifier.value == 1.0 ? 1.25 : 1.0;
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _importTimer?.cancel();
    _importStateNotifier.dispose();
    _pulseTimer?.cancel();
    _pulseScaleNotifier.dispose();
    super.dispose();
  }

  void _runMockImport() {
    final current = _importStateNotifier.value;
    if (current.isImporting || current.isImported) return;
    _importStateNotifier.value = (
      isImporting: true,
      isImported: false,
      progress: 0.0,
    );

    _importTimer = Timer.periodic(const Duration(milliseconds: 150), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final nextProgress = _importStateNotifier.value.progress + 0.15;
      if (nextProgress >= 1.0) {
        _importStateNotifier.value = (
          isImporting: false,
          isImported: true,
          progress: 1.0,
        );
        timer.cancel();
      } else {
        _importStateNotifier.value = (
          isImporting: true,
          isImported: false,
          progress: nextProgress,
        );
      }
    });
  }

  void _resetMockImport() {
    _importTimer?.cancel();
    _importStateNotifier.value = (
      isImporting: false,
      isImported: false,
      progress: 0.0,
    );
  }

  Widget _buildLanguageSwitcher(
    BuildContext context,
    Locale locale,
    AppLocalizations t,
  ) {
    final ext = AppThemeExtension.of(context);
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        color: ext.cardColor,
        borderRadius: AppRadius.smRadius,
        border: Border.all(color: ext.borderHairline),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Locale>(
          value: locale,
          dropdownColor: ext.surfaceElevatedColor,
          borderRadius: AppRadius.mdRadius,
          icon: AppIcon(
            AppIcons.chevronDown,
            color: ext.textSecondary,
            size: AppIconSize.inline,
          ),
          selectedItemBuilder: (context) {
            return AppLocalizations.supportedLocales.map((loc) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: AppRadius.xxsRadius,
                    child: Flag.fromCode(
                      flagForLocale(loc),
                      height: 14,
                      width: 20,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs6),
                  Text(
                    nameForLocale(loc, t),
                    style: AppTypography.subheadlineEmphasized.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                ],
              );
            }).toList();
          },
          items: AppLocalizations.supportedLocales.map((loc) {
            return DropdownMenuItem<Locale>(
              value: loc,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: AppRadius.xxsRadius,
                    child: Flag.fromCode(
                      flagForLocale(loc),
                      height: 14,
                      width: 20,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    nameForLocale(loc, t),
                    style: AppTypography.subheadlineEmphasized.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              HapticFeedback.lightImpact();
              ref.read(appSettingsProvider.notifier).setLocale(value);
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final locale = ref.watch(localeProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ext = AppThemeExtension.of(context);

    final mockPricing = _LandingMockPricing.forLocale(locale);

    final steps = [
      _WalkthroughStep(
        title: t.landingStepCaptureTitle,
        description: t.landingStepCaptureDesc,
        icon: AppIcons.aiSparkles,
        previewBuilder: (context) =>
            _buildCapturePreview(context, t, mockPricing),
      ),
      _WalkthroughStep(
        title: t.landingStepPantryTitle,
        description: t.landingStepPantryDesc,
        icon: AppIcons.pantry,
        previewBuilder: (context) => _buildPantryPreview(context, t),
      ),
      _WalkthroughStep(
        title: t.landingStepShoppingTitle,
        description: t.landingStepShoppingDesc,
        icon: AppIcons.shopping,
        previewBuilder: (context) =>
            _buildShoppingPreview(context, t, mockPricing),
      ),
      _WalkthroughStep(
        title: t.landingStepCookingTitle,
        description: t.landingStepCookingDesc,
        icon: AppIcons.mic,
        previewBuilder: (context) => _buildCookingPreview(context, t),
      ),
    ];

    final double width = MediaQuery.sizeOf(context).width;
    final bool isWide = landingUsesBoundedWalkthroughForWidth(width);
    final textScaler = MediaQuery.textScalerOf(context);
    final double descHeight = textScaler.scale(80.0).clamp(78.0, 100.0);

    if (isWide) {
      return Scaffold(
        backgroundColor: ext.bgColor,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: SleraBreakpoints.contentSidePaddingForWidth(
                    width,
                    compactPadding: AppSpacing.screenPadding,
                  ),
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Image.asset(AppConstants.logo, height: 40),
                    const Spacer(),
                    _buildLanguageSwitcher(context, locale, t),
                  ],
                ),
              ),
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 360,
                      padding: const EdgeInsets.all(AppSpacing.cardPadding),
                      child: Center(
                        child: SizedBox(
                          width: 280,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AnimatedSwitcher(
                                duration: AppAnimations.medium,
                                child: Row(
                                  key: ValueKey('title_$_currentPage'),
                                  children: [
                                    AppIcon(
                                      steps[_currentPage].icon,
                                      selected: true,
                                      color: ext.primaryText,
                                      size: AppIconSize.control,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Flexible(
                                      child: Text(
                                        steps[_currentPage].title,
                                        style: AppTypography.title3Emphasized
                                            .copyWith(color: ext.textPrimary),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              SizedBox(
                                height: descHeight,
                                child: AnimatedSwitcher(
                                  duration: AppAnimations.medium,
                                  child: Text(
                                    steps[_currentPage].description,
                                    key: ValueKey('desc_$_currentPage'),
                                    style: AppTypography.callout.copyWith(
                                      color: ext.textSecondary,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Row(
                                children: [
                                  Visibility(
                                    visible: _currentPage > 0,
                                    maintainSize: true,
                                    maintainAnimation: true,
                                    maintainState: true,
                                    child: SleraIconButton.ghost(
                                      appIcon: AppIcons.back,
                                      size: SleraIconButtonSize.small,
                                      onPressed: () {
                                        _pageController.previousPage(
                                          duration: AppAnimations.slow,
                                          curve: AppAnimations.emphasized,
                                        );
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  ...List.generate(
                                    steps.length,
                                    (index) => GestureDetector(
                                      onTap: () {
                                        _pageController.animateToPage(
                                          index,
                                          duration: AppAnimations.slow,
                                          curve: AppAnimations.emphasized,
                                        );
                                      },
                                      child: AnimatedContainer(
                                        duration: AppAnimations.medium,
                                        curve: AppAnimations.spring,
                                        margin: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.xxs,
                                        ),
                                        width: _currentPage == index ? 22 : 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          borderRadius: AppRadius.pillRadius,
                                          color: _currentPage == index
                                              ? AppColors.primary
                                              : ext.dividerColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Visibility(
                                    visible: _currentPage < steps.length - 1,
                                    maintainSize: true,
                                    maintainAnimation: true,
                                    maintainState: true,
                                    child: SleraIconButton.ghost(
                                      appIcon: AppIcons.forward,
                                      size: SleraIconButtonSize.small,
                                      onPressed: () {
                                        _pageController.nextPage(
                                          duration: AppAnimations.slow,
                                          curve: AppAnimations.emphasized,
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              SleraButton.filled(
                                width: double.infinity,
                                label: t.getStarted,
                                onPressed: () {
                                  HapticFeedback.mediumImpact();
                                  context.push(RouteNames.auth);
                                },
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              SleraButton.ghost(
                                label: t.browseAsGuest,
                                size: SleraButtonSize.small,
                                width: double.infinity,
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  ref
                                      .read(guestModeProvider.notifier)
                                      .enterGuestMode();
                                  context.go(RouteNames.home);
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Container(
                          width: 360,
                          height: 640,
                          decoration: BoxDecoration(
                            borderRadius: AppRadius.cardRadius,
                            border: Border.all(
                              color: ext.borderHairline,
                              width: 0.8,
                            ),
                            boxShadow: isDark
                                ? AppShadows.floatingNavDark
                                : AppShadows.imageCard,
                          ),
                          child: ClipRRect(
                            borderRadius: AppRadius.cardRadius,
                            child: Scaffold(
                              backgroundColor: ext.cardColor,
                              body: PageView.builder(
                                controller: _pageController,
                                itemCount: steps.length,
                                onPageChanged: (index) {
                                  setState(() {
                                    _currentPage = index;
                                  });
                                },
                                itemBuilder: (context, index) {
                                  return LayoutBuilder(
                                    builder: (context, constraints) {
                                      return SingleChildScrollView(
                                        padding: const EdgeInsets.all(
                                          AppSpacing.md,
                                        ),
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(
                                            minHeight:
                                                constraints.maxHeight -
                                                (AppSpacing.md * 2),
                                          ),
                                          child: Center(
                                            child: steps[index].previewBuilder(
                                              context,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: ext.bgColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.all(
                SleraBreakpoints.contentSidePaddingForWidth(
                  width,
                  compactPadding: AppSpacing.screenPadding,
                ),
              ),
              child: AdaptiveContentWidth(
                child: Row(
                  children: [
                    Image.asset(AppConstants.logo, height: 40),
                    const Spacer(),
                    _buildLanguageSwitcher(context, locale, t),
                  ],
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: steps.length,
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index;
                  });
                },
                itemBuilder: (context, index) {
                  return Center(
                    child: AdaptiveContentWidth(
                      padding: EdgeInsets.symmetric(
                        horizontal: SleraBreakpoints.contentSidePaddingForWidth(
                          width,
                          compactPadding: AppSpacing.screenPadding,
                        ),
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          return SingleChildScrollView(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: constraints.maxHeight,
                              ),
                              child: Center(
                                child: steps[index].previewBuilder(context),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
            AdaptiveContentWidth(
              padding: EdgeInsets.all(
                SleraBreakpoints.contentSidePaddingForWidth(
                  width,
                  compactPadding: AppSpacing.screenPadding,
                ),
              ),
              child: SleraCard.elevated(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedSwitcher(
                      duration: AppAnimations.medium,
                      transitionBuilder: (child, animation) {
                        return FadeTransition(opacity: animation, child: child);
                      },
                      child: Row(
                        key: ValueKey('compact_title_$_currentPage'),
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AppIcon(
                            steps[_currentPage].icon,
                            selected: true,
                            color: ext.primaryText,
                            size: AppIconSize.control,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Flexible(
                            child: Text(
                              steps[_currentPage].title,
                              style: AppTypography.title3Emphasized.copyWith(
                                color: ext.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      height: descHeight,
                      child: AnimatedSwitcher(
                        duration: AppAnimations.medium,
                        transitionBuilder: (child, animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: child,
                          );
                        },
                        child: Text(
                          steps[_currentPage].description,
                          key: ValueKey('compact_desc_$_currentPage'),
                          textAlign: TextAlign.center,
                          style: AppTypography.callout.copyWith(
                            color: ext.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Visibility(
                          visible: _currentPage > 0,
                          maintainSize: true,
                          maintainAnimation: true,
                          maintainState: true,
                          child: SleraIconButton.ghost(
                            appIcon: AppIcons.back,
                            size: SleraIconButtonSize.small,
                            onPressed: () {
                              _pageController.previousPage(
                                duration: AppAnimations.slow,
                                curve: AppAnimations.emphasized,
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        ...List.generate(
                          steps.length,
                          (index) => GestureDetector(
                            onTap: () {
                              _pageController.animateToPage(
                                index,
                                duration: AppAnimations.slow,
                                curve: AppAnimations.emphasized,
                              );
                            },
                            child: AnimatedContainer(
                              duration: AppAnimations.medium,
                              curve: AppAnimations.spring,
                              margin: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xxs,
                              ),
                              width: _currentPage == index ? 22 : 7,
                              height: 7,
                              decoration: BoxDecoration(
                                borderRadius: AppRadius.pillRadius,
                                color: _currentPage == index
                                    ? AppColors.primary
                                    : ext.dividerColor,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Visibility(
                          visible: _currentPage < steps.length - 1,
                          maintainSize: true,
                          maintainAnimation: true,
                          maintainState: true,
                          child: SleraIconButton.ghost(
                            appIcon: AppIcons.forward,
                            size: SleraIconButtonSize.small,
                            onPressed: () {
                              _pageController.nextPage(
                                duration: AppAnimations.slow,
                                curve: AppAnimations.emphasized,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SleraButton.filled(
                      width: double.infinity,
                      label: t.getStarted,
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        context.push(RouteNames.auth);
                      },
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    SleraButton.ghost(
                      label: t.browseAsGuest,
                      size: SleraButtonSize.small,
                      width: double.infinity,
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        ref
                            .read(guestModeProvider.notifier)
                            .enterGuestMode();
                        context.go(RouteNames.home);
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

  // --- STAGE 1 (Capture) Preview Widget ---
  Widget _buildCapturePreview(
    BuildContext context,
    AppLocalizations t,
    _LandingMockPricing mockPricing,
  ) {
    final ext = AppThemeExtension.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 340,
          child: SleraCard.elevated(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // URL input mock + Animated Parser Progress / Result Card
                ValueListenableBuilder<
                  ({bool isImporting, bool isImported, double progress})
                >(
                  valueListenable: _importStateNotifier,
                  builder: (context, importState, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: AppSpacing.xs6,
                              ),
                              decoration: BoxDecoration(
                                color: ext.surfaceAltColor,
                                borderRadius: AppRadius.smRadius,
                                border: Border.all(color: ext.borderHairline),
                              ),
                              child: Row(
                                children: [
                                  AppIcon(
                                    AppIcons.link,
                                    size: AppIconSize.xs,
                                    color: ext.textTertiary,
                                  ),
                                  const SizedBox(width: AppSpacing.xs6),
                                  Expanded(
                                    child: Text(
                                      t.landingMockUrlPlaceholder,
                                      style: AppTypography.caption2.copyWith(
                                        color: ext.textSecondary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          SleraButton.filled(
                            size: SleraButtonSize.small,
                            backgroundColor: importState.isImported
                                ? AppColors.success
                                : AppColors.primary,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.base,
                            ),
                            onPressed: _runMockImport,
                            label: importState.isImported
                                ? '✓'
                                : t.landingTryImportBtn,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // Animated Parser Progress or Imported Result Card
                      if (importState.isImporting) ...[
                        Text(
                          t.loading,
                          style: AppTypography.caption1.copyWith(
                            color: ext.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.xs6),
                        ClipRRect(
                          borderRadius: AppRadius.pillRadius,
                          child: LinearProgressIndicator(
                            value: importState.progress,
                            backgroundColor: ext.surfaceAltColor,
                            color: AppColors.primary,
                            minHeight: 4,
                          ),
                        ),
                      ] else if (importState.isImported) ...[
                        // Parsed Card Result (mimicking RecipeCard design)
                        SleraCard.outlined(
                          padding: const EdgeInsets.all(AppSpacing.cardPadding),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Recipe Image mockup
                              Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  color: ext.tonalBg,
                                  borderRadius: AppRadius.mdRadius,
                                ),
                                child: AppIcon(
                                  AppIcons.recipes,
                                  color: ext.primaryText,
                                  size: AppIconSize.feature,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.base),
                              Expanded(
                                child: SizedBox(
                                  height: 80,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              t.landingParsedResultTitle,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTypography
                                                  .subheadlineEmphasized
                                                  .copyWith(
                                                    color: ext.textPrimary,
                                                  ),
                                            ),
                                          ),
                                          // Rating mockup
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const AppIcon(
                                                AppIcons.star,
                                                selected: true,
                                                color: AppColors.star,
                                                size: AppIconSize.micro,
                                              ),
                                              const SizedBox(
                                                width: AppSpacing.xxs,
                                              ),
                                              Text(
                                                '4.8',
                                                style: AppTypography
                                                    .caption2Emphasized
                                                    .copyWith(
                                                      color: ext.textPrimary,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: AppSpacing.xxs),
                                      Text(
                                        t.landingMockAiEstimate(
                                          mockPricing.format(
                                            mockPricing.ramenPrice,
                                          ),
                                        ),
                                        style: AppTypography.caption2Emphasized
                                            .copyWith(color: ext.priceColor),
                                      ),
                                      const Spacer(),
                                      Row(
                                        children: [
                                          AppIcon(
                                            AppIcons.timer,
                                            size: AppIconSize.micro,
                                            color: ext.primaryText,
                                          ),
                                          const SizedBox(width: AppSpacing.xs),
                                          Text(
                                            t.minuteCountOther(15),
                                            style: AppTypography.caption2
                                                .copyWith(
                                                  color: ext.textSecondary,
                                                ),
                                          ),
                                          const SizedBox(width: AppSpacing.md),
                                          AppIcon(
                                            AppIcons.people,
                                            size: AppIconSize.micro,
                                            color: ext.primaryText,
                                          ),
                                          const SizedBox(width: AppSpacing.xs),
                                          Text(
                                            t.servingCountOther(2),
                                            style: AppTypography.caption2
                                                .copyWith(
                                                  color: ext.textSecondary,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              AppIcon(
                                AppIcons.ellipsisVertical,
                                color: ext.textTertiary,
                                size: AppIconSize.control,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Center(
                          child: SleraButton.ghost(
                            label: t.cancel,
                            size: SleraButtonSize.small,
                            foregroundColor: ext.textSecondary,
                            onPressed: _resetMockImport,
                          ),
                        ),
                      ] else ...[
                        // Initial prompt card
                        Container(
                          height: 90,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: ext.surfaceAltColor,
                            borderRadius: AppRadius.smRadius,
                            border: Border.all(
                              color: ext.borderHairline,
                              width: 0.6,
                            ),
                          ),
                          child: Text(
                            t.landingMockScraperPreview,
                            style: AppTypography.caption1.copyWith(
                              color: ext.textTertiary,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --- STAGE 2 (Pantry) Preview Widget ---
  Widget _buildPantryPreview(BuildContext context, AppLocalizations t) {
    final ext = AppThemeExtension.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 340,
          child: SleraCard.elevated(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  t.landingMockCabinetInventory,
                  style: AppTypography.headline.copyWith(
                    color: ext.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                // Render list of items
                _buildPantryItemRow(context, t.landingPantryGarlic, 'Garlic'),
                _buildPantryItemRow(context, t.landingPantryEgg, 'Egg'),
                _buildPantryItemRow(context, t.landingPantryNoodles, 'Noodles'),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPantryItemRow(
    BuildContext context,
    String name,
    String stateKey,
  ) {
    final count = _pantryStock[stateKey] ?? 0;
    final isOutOfStock = count == 0;
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;

    return IngredientStatusCard(
      title: name,
      subtitle: isOutOfStock ? '0 pcs' : '$count pcs',
      appIcon: isOutOfStock ? AppIcons.close : AppIcons.pantry,
      statusLabel: isOutOfStock ? t.pantryStatusOut : t.pantryStatusReady,
      statusColor: isOutOfStock ? ext.errorText : ext.successText,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: () {
              if (count > 0) {
                setState(() => _pantryStock[stateKey] = count - 1);
                HapticFeedback.lightImpact();
              }
            },
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.xs),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ext.surfaceAltColor,
              ),
              child: AppIcon(
                AppIcons.remove,
                size: AppIconSize.xs,
                color: ext.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            '$count',
            style: AppTypography.subheadlineEmphasized.copyWith(
              color: ext.textPrimary,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          GestureDetector(
            onTap: () {
              setState(() => _pantryStock[stateKey] = count + 1);
              HapticFeedback.lightImpact();
            },
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.xs),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ext.surfaceAltColor,
              ),
              child: AppIcon(
                AppIcons.add,
                size: AppIconSize.xs,
                color: ext.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- STAGE 3 (Shopping) Preview Widget ---
  Widget _buildShoppingPreview(
    BuildContext context,
    AppLocalizations t,
    _LandingMockPricing mockPricing,
  ) {
    final ext = AppThemeExtension.of(context);
    // Missing gaps: Egg, Spring Onion
    final eggChecked = _shoppingCheck['Egg'] ?? false;
    final onionChecked = _shoppingCheck['Spring Onion'] ?? false;

    final totalBudget = mockPricing.totalBudget;
    double currentTotal = 0;
    if (eggChecked) currentTotal += mockPricing.eggPrice;
    if (onionChecked) currentTotal += mockPricing.onionPrice;

    final formattedTotal = mockPricing.format(totalBudget);
    final formattedProgress = mockPricing.format(currentTotal);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 340,
          child: SleraCard.elevated(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  t.shopping,
                  style: AppTypography.headline.copyWith(
                    color: ext.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                // Checklist
                _buildShoppingCheckRow(
                  context,
                  t.landingShopEgg,
                  'Egg',
                  mockPricing.format(mockPricing.eggPrice),
                ),
                _buildShoppingCheckRow(
                  context,
                  t.landingShopSpringOnion,
                  'Spring Onion',
                  mockPricing.format(mockPricing.onionPrice),
                ),
                const Divider(height: AppSpacing.lg),

                // Budget summary
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      t.landingShopBudgetSummary(formattedTotal),
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: ext.textSecondary,
                      ),
                    ),
                    Text(
                      t.landingMockPurchasedCount(formattedProgress),
                      style: AppTypography.caption2Emphasized.copyWith(
                        color: ext.successText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs6),
                ClipRRect(
                  borderRadius: AppRadius.pillRadius,
                  child: LinearProgressIndicator(
                    value: totalBudget > 0
                        ? (currentTotal / totalBudget).clamp(0.0, 1.0)
                        : 0.0,
                    backgroundColor: ext.surfaceAltColor,
                    color: AppColors.success,
                    minHeight: 4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildShoppingCheckRow(
    BuildContext context,
    String name,
    String stateKey,
    String price,
  ) {
    final isChecked = _shoppingCheck[stateKey] ?? false;
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);

    return IngredientStatusCard(
      title: name,
      subtitle: isChecked ? t.shoppingStatusBought : t.shoppingStatusToBuy,
      appIcon: isChecked ? AppIcons.checkCircle : AppIcons.shopping,
      statusLabel: isChecked ? t.shoppingStatusBought : t.shoppingStatusToBuy,
      statusColor: isChecked ? ext.successText : ext.warningText,
      priceLabel: price,
      titleDecoration: isChecked ? TextDecoration.lineThrough : null,
      onTap: () {
        setState(() => _shoppingCheck[stateKey] = !isChecked);
        HapticFeedback.lightImpact();
      },
      trailing: Transform.scale(
        scale: 1.2,
        child: Checkbox.adaptive(
          value: isChecked,
          onChanged: (value) {
            setState(() => _shoppingCheck[stateKey] = value ?? false);
            HapticFeedback.lightImpact();
          },
        ),
      ),
    );
  }

  // --- STAGE 4 (Cooking) Preview Widget ---
  Widget _buildCookingPreview(BuildContext context, AppLocalizations t) {
    final ext = AppThemeExtension.of(context);
    final stepsList = [
      t.landingCookStep1,
      t.landingCookStepText,
      t.landingCookStep3,
      t.landingCookStep4,
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 340,
          child: SleraCard.elevated(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Voice controller status bar
                Row(
                  children: [
                    ValueListenableBuilder<double>(
                      valueListenable: _pulseScaleNotifier,
                      builder: (context, pulseScale, child) => AnimatedScale(
                        scale: pulseScale,
                        duration: AppAnimations.tooltipWait,
                        child: child,
                      ),
                      child: Container(
                        width: AppSpacing.sm,
                        height: AppSpacing.sm,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: ext.successText,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        t.landingCookVoiceStatus,
                        style: AppTypography.caption1Emphasized.copyWith(
                          color: ext.successText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),

                // Step Progress
                ClipRRect(
                  borderRadius: AppRadius.pillRadius,
                  child: LinearProgressIndicator(
                    value: (_activeStep + 1) / stepsList.length,
                    color: AppColors.primary,
                    backgroundColor: ext.surfaceAltColor,
                    minHeight: 4,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Active step card content (mimicking real cooking steps page)
                Container(
                  constraints: const BoxConstraints(minHeight: 140),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: ext.surfaceAltColor,
                    borderRadius: AppRadius.smRadius,
                    border: Border.all(
                      color: ext.borderHairline,
                      width: 0.6,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: ext.tonalBg,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${_activeStep + 1}',
                          style: AppTypography.headline.copyWith(
                            color: ext.primaryText,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        stepsList[_activeStep],
                        textAlign: TextAlign.center,
                        style: AppTypography.subheadline.copyWith(
                          color: ext.textPrimary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Mock Voice Command buttons (matching hands free Slera button sizes)
                Row(
                  children: [
                    Expanded(
                      child: SleraButton.outlined(
                        label: t.landingCookPrevCommand,
                        icon: const AppIcon(
                          AppIcons.back,
                          size: AppIconSize.inline,
                        ),
                        size: SleraButtonSize.regular,
                        onPressed: _activeStep > 0
                            ? () {
                                setState(() => _activeStep--);
                                HapticFeedback.lightImpact();
                              }
                            : null,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: SleraButton.filled(
                        label: t.landingCookNextCommand,
                        icon: const AppIcon(
                          AppIcons.arrowRight,
                          size: AppIconSize.inline,
                        ),
                        size: SleraButtonSize.regular,
                        onPressed: _activeStep < stepsList.length - 1
                            ? () {
                                setState(() => _activeStep++);
                                HapticFeedback.lightImpact();
                              }
                            : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _WalkthroughStep {
  const _WalkthroughStep({
    required this.title,
    required this.description,
    required this.icon,
    required this.previewBuilder,
  });
  final String title;
  final String description;
  final AppIconPair icon;
  final WidgetBuilder previewBuilder;
}
