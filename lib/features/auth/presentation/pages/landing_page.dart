import 'dart:async';
import 'package:flag/flag.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/providers/app_settings_provider.dart';
import '../../../../shared/widgets/buttons/adaptive_button.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/glass_container.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/list_items/ingredient_status_card.dart';

bool landingUsesBoundedWalkthroughForWidth(double width) {
  return SleraBreakpoints.classifyWidth(width).isMediumUp;
}

FlagsCode _flagForLocale(Locale loc) {
  final lang = loc.languageCode.toLowerCase();
  final country = loc.countryCode?.toUpperCase();
  switch (lang) {
    case 'id':
      return FlagsCode.ID;
    case 'en':
      return country == 'GB' ? FlagsCode.GB : FlagsCode.US;
    case 'ja':
      return FlagsCode.JP;
    case 'de':
      return FlagsCode.DE;
    case 'fr':
      return FlagsCode.FR;
    case 'es':
      return FlagsCode.ES;
    case 'it':
      return FlagsCode.IT;
    case 'zh':
      return FlagsCode.CN;
    case 'ko':
      return FlagsCode.KR;
    case 'hi':
      return FlagsCode.IN;
    default:
      if (country != null && FlagsCode.values.any((e) => e.name == country)) {
        return FlagsCode.values.firstWhere((e) => e.name == country);
      }
      return FlagsCode.US;
  }
}

String _nameForLocale(Locale loc, AppLocalizations t) {
  switch (loc.languageCode.toLowerCase()) {
    case 'id':
      return t.indonesian;
    case 'en':
    default:
      return t.english;
  }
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
    return NumberFormat.currency(
      locale: locale,
      symbol: symbol,
      decimalDigits: decimalDigits,
    ).format(amount);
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
  bool _isImporting = false;
  bool _isImported = false;
  double _importProgress = 0.0;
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
  double _pulseScale = 1.0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _pulseTimer = Timer.periodic(const Duration(milliseconds: 800), (timer) {
      if (mounted) {
        setState(() {
          _pulseScale = _pulseScale == 1.0 ? 1.25 : 1.0;
        });
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _importTimer?.cancel();
    _pulseTimer?.cancel();
    super.dispose();
  }

  void _runMockImport() {
    if (_isImporting || _isImported) return;
    setState(() {
      _isImporting = true;
      _importProgress = 0.0;
    });

    _importTimer = Timer.periodic(const Duration(milliseconds: 150), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _importProgress += 0.15;
        if (_importProgress >= 1.0) {
          _importProgress = 1.0;
          _isImporting = false;
          _isImported = true;
          timer.cancel();
        }
      });
    });
  }

  void _resetMockImport() {
    setState(() {
      _isImporting = false;
      _isImported = false;
      _importProgress = 0.0;
    });
  }

  Widget _buildLanguageSwitcher(
    BuildContext context,
    Locale locale,
    AppLocalizations t,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(AppRadius.xs),
        border: Border.all(
          color: Theme.of(
            context,
          ).colorScheme.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Locale>(
          value: locale,
          dropdownColor: isDark
              ? AppColors.surfaceDark
              : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          icon: AppIcon(
            AppIcons.chevronDown,
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.6),
            size: AppIconSize.inline,
          ),
          selectedItemBuilder: (context) {
            return AppLocalizations.supportedLocales.map((loc) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: Flag.fromCode(
                      _flagForLocale(loc),
                      height: 14,
                      width: 20,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _nameForLocale(loc, t),
                    style: AppTypography.labelMedium.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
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
                    borderRadius: BorderRadius.circular(2),
                    child: Flag.fromCode(
                      _flagForLocale(loc),
                      height: 14,
                      width: 20,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _nameForLocale(loc, t),
                    style: AppTypography.labelMedium.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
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
        backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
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
                                duration: const Duration(milliseconds: 300),
                                child: Row(
                                  key: ValueKey('title_$_currentPage'),
                                  children: [
                                    AppIcon(
                                      steps[_currentPage].icon,
                                      selected: true,
                                      color: AppColors.primary,
                                      size: AppIconSize.control,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Flexible(
                                      child: Text(
                                        steps[_currentPage].title,
                                        style: AppTypography.title3Emphasized
                                            .copyWith(
                                              fontWeight: FontWeight.bold,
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
                                  duration: const Duration(milliseconds: 300),
                                  child: Text(
                                    steps[_currentPage].description,
                                    key: ValueKey('desc_$_currentPage'),
                                    style: AppTypography.callout.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.7),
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
                                          duration: const Duration(
                                            milliseconds: 350,
                                          ),
                                          curve: Curves.easeInOutCubic,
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
                                          duration: const Duration(
                                            milliseconds: 350,
                                          ),
                                          curve: Curves.easeInOutCubic,
                                        );
                                      },
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 250,
                                        ),
                                        curve: Curves.easeOutCubic,
                                        margin: const EdgeInsets.symmetric(
                                          horizontal: 3,
                                        ),
                                        width: _currentPage == index ? 22 : 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            3.5,
                                          ),
                                          color: _currentPage == index
                                              ? AppColors.primary
                                              : Theme.of(context)
                                                    .colorScheme
                                                    .onSurface
                                                    .withValues(alpha: 0.2),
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
                                          duration: const Duration(
                                            milliseconds: 350,
                                          ),
                                          curve: Curves.easeInOutCubic,
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              AdaptiveButton(
                                width: double.infinity,
                                color: AppColors.primary,
                                textColor: AppColors.textOnPrimary,
                                onPressed: () {
                                  HapticFeedback.mediumImpact();
                                  context.push(RouteNames.auth);
                                },
                                child: Text(
                                  t.getStarted,
                                  style: AppTypography.buttonLarge.copyWith(
                                    color: AppColors.textOnPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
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
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: Alignment.center,
                            radius: 0.8,
                            colors: [
                              AppColors.primary.withValues(
                                alpha: isDark ? 0.15 : 0.08,
                              ),
                              AppColors.transparent,
                            ],
                          ),
                        ),
                        child: Center(
                          child: Container(
                            width: 360,
                            height: 640,
                            decoration: BoxDecoration(
                              borderRadius: AppRadius.cardRadius,
                              boxShadow: [
                                BoxShadow(
                                  color: theme.shadowColor.withValues(
                                    alpha: isDark ? 0.4 : 0.1,
                                  ),
                                  blurRadius: 30,
                                  offset: const Offset(0, 15),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: AppRadius.cardRadius,
                              child: Scaffold(
                                backgroundColor: isDark
                                    ? AppColors.surfaceDark
                                    : AppColors.surfaceLight,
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
                                              child: steps[index]
                                                  .previewBuilder(context),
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
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      body: Stack(
        children: [
          SafeArea(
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
                            horizontal:
                                SleraBreakpoints.contentSidePaddingForWidth(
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
                  child: GlassContainer(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.cardPadding),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          transitionBuilder: (child, animation) {
                            return FadeTransition(
                              opacity: animation,
                              child: child,
                            );
                          },
                          child: Row(
                            key: ValueKey('compact_title_$_currentPage'),
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AppIcon(
                                steps[_currentPage].icon,
                                selected: true,
                                color: AppColors.primary,
                                size: AppIconSize.control,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Flexible(
                                child: Text(
                                  steps[_currentPage].title,
                                  style: AppTypography.title3Emphasized
                                      .copyWith(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SizedBox(
                          height: descHeight,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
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
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withValues(alpha: 0.7),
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
                                    duration: const Duration(milliseconds: 350),
                                    curve: Curves.easeInOutCubic,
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
                                    duration: const Duration(milliseconds: 350),
                                    curve: Curves.easeInOutCubic,
                                  );
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 250),
                                  curve: Curves.easeOutCubic,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  width: _currentPage == index ? 22 : 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(3.5),
                                    color: _currentPage == index
                                        ? AppColors.primary
                                        : Theme.of(context)
                                              .colorScheme
                                              .onSurface
                                              .withValues(alpha: 0.2),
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
                                    duration: const Duration(milliseconds: 350),
                                    curve: Curves.easeInOutCubic,
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AdaptiveButton(
                          width: double.infinity,
                          color: AppColors.primary,
                          textColor: AppColors.textOnPrimary,
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            context.push(RouteNames.auth);
                          },
                          child: Text(
                            t.getStarted,
                            style: AppTypography.buttonLarge.copyWith(
                              color: AppColors.textOnPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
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
        ],
      ),
    );
  }

  // --- STAGE 1 (Capture) Preview Widget ---
  Widget _buildCapturePreview(
    BuildContext context,
    AppLocalizations t,
    _LandingMockPricing mockPricing,
  ) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GlassContainer(
          width: 340,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // URL input mock
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs + 2,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.05,
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.xs),
                        border: Border.all(
                          color: Theme.of(
                            context,
                          ).colorScheme.outlineVariant.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          AppIcon(
                            AppIcons.link,
                            size: 14,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              t.landingMockUrlPlaceholder,
                              style: AppTypography.caption2.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withValues(alpha: 0.5),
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
                  AdaptiveButton(
                    onPressed: _runMockImport,
                    color: _isImported ? AppColors.success : AppColors.primary,
                    borderRadius: AppRadius.xs,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      _isImported ? '✓' : t.landingTryImportBtn,
                      style: AppTypography.buttonSmall.copyWith(
                        color: AppColors.textOnPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Animated Parser Progress or Imported Result Card
              if (_isImporting) ...[
                Text(
                  t.loading,
                  style: AppTypography.caption1.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: _importProgress,
                    backgroundColor: theme.colorScheme.onSurface.withValues(
                      alpha: 0.08,
                    ),
                    color: AppColors.primary,
                    minHeight: 4,
                  ),
                ),
              ] else if (_isImported) ...[
                // Parsed Card Result (mimicking RecipeCard design)
                Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.cardRadius,
                  ),
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.cardPadding),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Recipe Image mockup
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer
                                .withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: AppIcon(
                            AppIcons.recipes,
                            color: theme.colorScheme.primary,
                            size: 32,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.base),
                        Expanded(
                          child: SizedBox(
                            height: 80,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        t.landingParsedResultTitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.headline.copyWith(
                                          color: theme.colorScheme.onSurface,
                                          fontSize: 14,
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
                                          size: 10,
                                        ),
                                        const SizedBox(width: 2),
                                        Text(
                                          '4.8',
                                          style: AppTypography
                                              .footnoteEmphasized
                                              .copyWith(fontSize: 10),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  t.landingMockAiEstimate(
                                    mockPricing.format(mockPricing.ramenPrice),
                                  ),
                                  style: AppTypography.footnoteEmphasized
                                      .copyWith(
                                        color: theme.colorScheme.primary,
                                        fontSize: 11,
                                      ),
                                ),
                                const Spacer(),
                                Row(
                                  children: [
                                    AppIcon(
                                      AppIcons.timer,
                                      size: 12,
                                      color: theme.colorScheme.primary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      t.minuteCountOther(15),
                                      style: AppTypography.caption1.copyWith(
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                        fontSize: 10,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    AppIcon(
                                      AppIcons.people,
                                      size: 12,
                                      color: theme.colorScheme.primary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      t.servingCountOther(2),
                                      style: AppTypography.caption1.copyWith(
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                        fontSize: 10,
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
                          color: theme.colorScheme.onSurfaceVariant,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Center(
                  child: SleraButton.ghost(
                    label: t.cancel,
                    size: SleraButtonSize.small,
                    foregroundColor: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.6),
                    onPressed: _resetMockImport,
                  ),
                ),
              ] else ...[
                // Initial prompt card
                Container(
                  height: 90,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.02),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(
                      color: Theme.of(
                        context,
                      ).colorScheme.outlineVariant.withValues(alpha: 0.1),
                    ),
                  ),
                  child: Text(
                    t.landingMockScraperPreview,
                    style: AppTypography.caption1.copyWith(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.4),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // --- STAGE 2 (Pantry) Preview Widget ---
  Widget _buildPantryPreview(BuildContext context, AppLocalizations t) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GlassContainer(
          width: 340,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.landingMockCabinetInventory,
                style: AppTypography.labelLarge.copyWith(
                  fontWeight: FontWeight.bold,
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
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    return IngredientStatusCard(
      title: name,
      subtitle: isOutOfStock ? '0 pcs' : '$count pcs',
      appIcon: isOutOfStock ? AppIcons.close : AppIcons.pantry,
      statusLabel: isOutOfStock ? t.pantryStatusOut : t.pantryStatusReady,
      statusColor: isOutOfStock ? AppColors.error : AppColors.success,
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
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
              ),
              child: const AppIcon(AppIcons.remove, size: 14),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$count',
            style: AppTypography.labelMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {
              setState(() => _pantryStock[stateKey] = count + 1);
              HapticFeedback.lightImpact();
            },
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
              ),
              child: const AppIcon(AppIcons.add, size: 14),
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
        GlassContainer(
          width: 340,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.shopping,
                style: AppTypography.labelLarge.copyWith(
                  fontWeight: FontWeight.bold,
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
                    style: AppTypography.caption1.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    t.landingMockPurchasedCount(formattedProgress),
                    style: AppTypography.caption2Emphasized.copyWith(
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: totalBudget > 0
                      ? (currentTotal / totalBudget).clamp(0.0, 1.0)
                      : 0.0,
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.08),
                  color: AppColors.success,
                  minHeight: 4,
                ),
              ),
            ],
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

    return IngredientStatusCard(
      title: name,
      subtitle: isChecked ? t.shoppingStatusBought : t.shoppingStatusToBuy,
      appIcon: isChecked ? AppIcons.checkCircle : AppIcons.shopping,
      statusLabel: isChecked ? t.shoppingStatusBought : t.shoppingStatusToBuy,
      statusColor: isChecked ? AppColors.success : AppColors.warning,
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
    final theme = Theme.of(context);
    final stepsList = [
      t.landingCookStep1,
      t.landingCookStepText,
      t.landingCookStep3,
      t.landingCookStep4,
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GlassContainer(
          width: 340,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Voice controller status bar
              Row(
                children: [
                  AnimatedScale(
                    scale: _pulseScale,
                    duration: const Duration(milliseconds: 600),
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.success,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      t.landingCookVoiceStatus,
                      style: AppTypography.caption1.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Step Progress
              LinearProgressIndicator(
                value: (_activeStep + 1) / stepsList.length,
                color: theme.colorScheme.primary,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              ),
              const SizedBox(height: AppSpacing.md),

              // Active step card content (mimicking real cooking steps page)
              Container(
                constraints: const BoxConstraints(minHeight: 140),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.02),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: 0.2,
                    ),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${_activeStep + 1}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      stepsList[_activeStep],
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        height: 1.4,
                        fontWeight: FontWeight.w500,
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
