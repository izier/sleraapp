import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/utils/culinary_quantity_formatter.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../providers/personalization_provider.dart';
import '../../../../app/router/route_names.dart';
import '../widgets/personalization_option_tile.dart';
import '../widgets/custom_option_input.dart';

bool onboardingUsesBoundedStepForWidth(double width) {
  return SleraBreakpoints.classifyWidth(width).isMediumUp;
}

class OnboardingFlowPage extends ConsumerStatefulWidget {
  const OnboardingFlowPage({super.key});

  @override
  ConsumerState<OnboardingFlowPage> createState() => _OnboardingFlowPageState();
}

class _OnboardingFlowPageState extends ConsumerState<OnboardingFlowPage> {
  static const _totalSteps = 11;

  final PageController _pageController = PageController();
  int _currentStep = 0;
  bool _isSaving = false;
  late UserPersonalization _data;
  bool _initialized = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    HapticFeedback.mediumImpact();
    if (_currentStep < _totalSteps - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _save();
    }
  }

  void _back() {
    HapticFeedback.lightImpact();
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  Future<void> _save() async {
    final t = AppLocalizations.of(context)!;
    setState(() => _isSaving = true);
    final isFromSettings =
        GoRouterState.of(context).uri.queryParameters['source'] == 'settings';

    try {
      await ref.read(personalizationControllerProvider).save(_data);
      if (mounted) {
        if (isFromSettings) {
          context.pop();
        } else {
          context.go(RouteNames.home);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.personalizationSaveFailed(e.toString())),
            backgroundColor: AppColors.error,
          ),
        );
        if (isFromSettings) {
          context.pop();
        } else {
          context.go(RouteNames.home);
        }
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _skip() async {
    setState(() => _isSaving = true);
    try {
      await ref.read(personalizationControllerProvider).skip();
      if (mounted) {
        context.go(RouteNames.home);
      }
    } catch (e) {
      if (mounted) {
        // Even if remote sync fails, skip navigates forward using local state
        context.go(RouteNames.home);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isBounded = onboardingUsesBoundedStepForWidth(width);
    final personalization = ref.watch(personalizationProvider);
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isFromSettings =
        GoRouterState.of(context).uri.queryParameters['source'] == 'settings';

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: personalization.when(
        loading: () => const Center(child: AppleLoadingIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: Text(e.toString(), textAlign: TextAlign.center),
          ),
        ),
        data: (baseData) {
          if (!_initialized) {
            _data = baseData;
            _initialized = true;
          }

          return SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Unified Header
                AdaptiveContentWidth(
                  maxWidth: isBounded ? 600 : double.infinity,
                  padding: EdgeInsets.fromLTRB(
                    SleraBreakpoints.contentSidePaddingForWidth(
                      MediaQuery.sizeOf(context).width,
                      compactPadding: AppSpacing.screenPadding,
                    ),
                    AppSpacing.md,
                    SleraBreakpoints.contentSidePaddingForWidth(
                      MediaQuery.sizeOf(context).width,
                      compactPadding: AppSpacing.screenPadding,
                    ),
                    AppSpacing.sm,
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Text(
                            t.onboardingStepProgress(
                              _currentStep + 1,
                              _totalSteps,
                            ),
                            style: AppTypography.caption2Emphasized.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const Spacer(),
                          if (isFromSettings)
                            IconButton(
                              icon: const Icon(
                                CupertinoIcons.xmark_circle_fill,
                              ),
                              onPressed: () => context.pop(),
                              color: theme.colorScheme.onSurfaceVariant,
                            )
                          else
                            TextButton(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                              ),
                              onPressed: _isSaving ? null : _skip,
                              child: Text(
                                t.personalizationSkip,
                                style: AppTypography.buttonSmall.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.full),
                        child: LinearProgressIndicator(
                          value: (_currentStep + 1) / _totalSteps,
                          minHeight: 6,
                          backgroundColor:
                              theme.colorScheme.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation(
                            theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: PageView(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    onPageChanged: (i) => setState(() => _currentStep = i),
                    children: [
                      _RegionStep(
                        region: _data.region,
                        city: _data.city ?? '',
                        onRegionChanged: (v) =>
                            setState(() => _data = _data.copyWith(region: v)),
                        onCityChanged: (c) =>
                            setState(() => _data = _data.copyWith(city: c)),
                      ),
                      _QuantityDisplayStep(
                        style: _data.quantityDisplayStyle,
                        onChanged: (v) => setState(
                          () => _data = _data.copyWith(quantityDisplayStyle: v),
                        ),
                      ),
                      _HouseholdStep(
                        size: _data.householdSize,
                        onSizeChanged: (v) => setState(
                          () => _data = _data.copyWith(householdSize: v),
                        ),
                      ),
                      _HardwareStep(
                        selected: _data.appliances.toSet(),
                        onChanged: (v) => setState(
                          () => _data = _data.copyWith(appliances: v.toList()),
                        ),
                      ),
                      _HabitStep(
                        selected: _data.shoppingHabits.toSet(),
                        onChanged: (v) => setState(
                          () => _data = _data.copyWith(
                            shoppingHabits: v.toList(),
                          ),
                        ),
                      ),
                      _DietaryStep(
                        selected: _data.dietaryPreferences.toSet(),
                        onChanged: (v) => setState(
                          () => _data = _data.copyWith(
                            dietaryPreferences: v.toList(),
                          ),
                        ),
                      ),
                      _FoodProhibitionsStep(
                        prohibitions: _data.foodProhibitions.toSet(),
                        onChanged: (v) => setState(
                          () => _data = _data.copyWith(
                            foodProhibitions: v.toList(),
                          ),
                        ),
                      ),
                      _AllergiesStep(
                        allergies: _data.allergies.toSet(),
                        onChanged: (v) => setState(
                          () => _data = _data.copyWith(allergies: v.toList()),
                        ),
                      ),
                      _CuisineStep(
                        cuisines: _data.cuisinePreferences.toSet(),
                        onChanged: (v) => setState(
                          () => _data = _data.copyWith(
                            cuisinePreferences: v.toList(),
                          ),
                        ),
                      ),
                      _GoalStep(
                        goals: _data.primaryGoals.toSet(),
                        onChanged: (v) => setState(
                          () =>
                              _data = _data.copyWith(primaryGoals: v.toList()),
                        ),
                      ),
                      _MealFocusStep(
                        focus: _data.mealFocus.toSet(),
                        onChanged: (v) => setState(
                          () => _data = _data.copyWith(mealFocus: v.toList()),
                        ),
                      ),
                    ],
                  ),
                ),

                // Footer Actions
                AdaptiveContentWidth(
                  maxWidth: isBounded ? 600 : double.infinity,
                  padding: EdgeInsets.all(
                    SleraBreakpoints.contentSidePaddingForWidth(
                      MediaQuery.sizeOf(context).width,
                      compactPadding: AppSpacing.screenPadding,
                    ),
                  ),
                  child: Row(
                    children: [
                      if (_currentStep > 0) ...[
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                              ),
                            ),
                            onPressed: _isSaving ? null : _back,
                            child: Text(
                              t.back,
                              style: AppTypography.buttonMedium,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                      ],
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                          ),
                          onPressed: _isSaving ? null : _next,
                          child: _isSaving
                              ? const AppleLoadingIndicator(
                                  size: 20,
                                  color: AppColors.textOnPrimary,
                                )
                              : Text(
                                  _currentStep == _totalSteps - 1
                                      ? t.complete
                                      : t.continueAction,
                                  style: AppTypography.buttonLarge.copyWith(
                                    color: AppColors.textOnPrimary,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StepContainer extends StatelessWidget {
  const _StepContainer({
    required this.title,
    required this.subtitle,
    required this.child,
    this.useCenter = true,
  });
  final String title;
  final String subtitle;
  final Widget child;
  final bool useCenter;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isBounded = onboardingUsesBoundedStepForWidth(width);
    final theme = Theme.of(context);
    return AdaptiveContentWidth(
      maxWidth: isBounded ? 600 : double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: SleraBreakpoints.contentSidePaddingForWidth(
          MediaQuery.sizeOf(context).width,
          compactPadding: AppSpacing.screenPadding,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.lg),
          Text(
            title,
            style: AppTypography.title2Emphasized.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: AppTypography.subheadline.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Expanded(
            child: useCenter
                ? Center(child: SingleChildScrollView(child: child))
                : SingleChildScrollView(child: child),
          ),
        ],
      ),
    );
  }
}

class _RegionStep extends StatelessWidget {
  const _RegionStep({
    required this.region,
    required this.city,
    required this.onRegionChanged,
    required this.onCityChanged,
  });

  final String region;
  final String city;
  final ValueChanged<String> onRegionChanged;
  final ValueChanged<String> onCityChanged;

  static const _regions = [
    ('Indonesia', '🇮🇩'),
    ('USA', '🇺🇸'),
    ('UK', '🇬🇧'),
    ('Europe', '🇪🇺'),
    ('Australia', '🇦🇺'),
    ('Japan', '🇯🇵'),
    ('Korea', '🇰🇷'),
    ('Mexico', '🇲🇽'),
    ('India', '🇮🇳'),
    ('Other', '🌎'),
  ];

  static const _indonesiaCities = [
    'DKI Jakarta',
    'Surabaya',
    'Bandung',
    'Bekasi',
    'Yogyakarta',
    'Semarang',
    'Medan',
    'Tangerang',
    'Depok',
    'Bogor',
    'Denpasar',
    'Makassar',
    'Malang',
    'Palembang',
    'Batam',
    'Balikpapan',
    'Surakarta (Solo)',
  ];

  static const _usaCities = [
    'New York',
    'Los Angeles',
    'Chicago',
    'Houston',
    'San Francisco',
    'Seattle',
    'Austin',
    'Miami',
  ];

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final popularCities = region == 'Indonesia'
        ? _indonesiaCities
        : (region == 'USA' ? _usaCities : const <String>[]);

    return _StepContainer(
      title: t.personalizationRegionTitle,
      subtitle: t.personalizationRegionSubtitle,
      useCenter: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ..._regions.map((r) {
            return PersonalizationOptionTile(
              label: _regionLabel(t, r.$1),
              emoji: r.$2,
              isSelected: region == r.$1,
              onTap: () => onRegionChanged(r.$1),
              type: SelectionType.radio,
            );
          }),
          if (region.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        CupertinoIcons.location_solid,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          t.personalizationCityTitle,
                          style: AppTypography.subheadlineEmphasized.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    t.personalizationCitySubtitle,
                    style: AppTypography.caption1.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (popularCities.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: popularCities.map((cityName) {
                        final isSelected = city.toLowerCase() ==
                                cityName.toLowerCase() ||
                            (city.isNotEmpty &&
                                cityName
                                    .toLowerCase()
                                    .contains(city.toLowerCase()));
                        return FilterChip(
                          label: Text(cityName),
                          selected: isSelected,
                          onSelected: (selected) {
                            onCityChanged(selected ? cityName : '');
                          },
                          selectedColor: theme.colorScheme.primaryContainer,
                          checkmarkColor: theme.colorScheme.primary,
                          labelStyle: isSelected
                              ? AppTypography.footnoteEmphasized.copyWith(
                                  color: theme.colorScheme.onPrimaryContainer,
                                )
                              : AppTypography.footnote.copyWith(
                                  color: theme.colorScheme.onSurface,
                                ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.full),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  CustomOptionInput(
                    hintText: t.personalizationCityCustomHint,
                    onAdd: (customCity) {
                      if (customCity.trim().isNotEmpty) {
                        onCityChanged(customCity.trim());
                      }
                    },
                  ),
                  if (city.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        Text(
                          '${t.city}: ',
                          style: AppTypography.caption2.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          city,
                          style: AppTypography.caption2Emphasized.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () => onCityChanged(''),
                          child: Text(
                            t.clearAction,
                            style: AppTypography.caption2.copyWith(
                              color: theme.colorScheme.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuantityDisplayStep extends StatelessWidget {
  const _QuantityDisplayStep({required this.style, required this.onChanged});

  final QuantityDisplayStyle style;
  final ValueChanged<QuantityDisplayStyle> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return _StepContainer(
      title: t.quantityDisplayTitle,
      subtitle: t.quantityDisplaySubtitle,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PersonalizationOptionTile(
            label: t.quantityDisplayFraction,
            isSelected: style == QuantityDisplayStyle.fraction,
            onTap: () => onChanged(QuantityDisplayStyle.fraction),
            type: SelectionType.radio,
          ),
          PersonalizationOptionTile(
            label: t.quantityDisplayDecimal,
            isSelected: style == QuantityDisplayStyle.decimal,
            onTap: () => onChanged(QuantityDisplayStyle.decimal),
            type: SelectionType.radio,
          ),
        ],
      ),
    );
  }
}

class _HouseholdStep extends StatelessWidget {
  const _HouseholdStep({required this.size, required this.onSizeChanged});
  final int size;
  final ValueChanged<int> onSizeChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    return _StepContainer(
      title: t.householdSizeTitle,
      subtitle: t.householdSizeSubtitle,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Text(
              '$size',
              style: AppTypography.largeTitleEmphasized.copyWith(
                fontSize: 64,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            size == 1 ? t.personSingular : t.personPlural,
            style: AppTypography.headline.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Slider(
            value: size.toDouble(),
            min: 1,
            max: 10,
            divisions: 9,
            activeColor: theme.colorScheme.primary,
            onChanged: (v) => onSizeChanged(v.toInt()),
          ),
        ],
      ),
    );
  }
}

class _HardwareStep extends StatelessWidget {
  const _HardwareStep({required this.selected, required this.onChanged});
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;

  static const _options = [
    'Oven',
    'Air Fryer',
    'Slow Cooker',
    'Instant Pot',
    'Microwave',
    'Blender',
    'Food Processor',
    'Rice Cooker',
    'Toaster',
    'Grill',
    'Steamer',
    'Kettle',
    'Immersion Blender',
    'Pressure Cooker',
    'Kitchen Scale',
    'Meat Thermometer',
    'Wok',
    'Cast Iron Skillet',
  ];

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return _StepContainer(
      title: t.hardwareTitle,
      subtitle: t.hardwareSubtitle,
      useCenter: false,
      child: Column(
        children: [
          ..._options.map((o) {
            final isSelected = selected.contains(o);
            return PersonalizationOptionTile(
              label: _hardwareLabel(t, o),
              isSelected: isSelected,
              onTap: () {
                final next = Set<String>.from(selected);
                isSelected ? next.remove(o) : next.add(o);
                onChanged(next);
              },
            );
          }),
          // Render custom options that are already in the selected set but not in _options
          ...selected.where((s) => !_options.contains(s)).map((s) {
            return PersonalizationOptionTile(
              label: s,
              isSelected: true,
              onTap: () {
                final next = Set<String>.from(selected)..remove(s);
                onChanged(next);
              },
            );
          }),
          const SizedBox(height: AppSpacing.md),
          CustomOptionInput(
            hintText: t.hardwareCustomHint,
            onAdd: (val) {
              final next = Set<String>.from(selected)..add(val);
              onChanged(next);
            },
          ),
        ],
      ),
    );
  }
}

class _HabitStep extends StatelessWidget {
  const _HabitStep({required this.selected, required this.onChanged});
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;

  static const _habits = [
    ('Daily Fresh', CupertinoIcons.cart),
    ('Weekly Shopping', CupertinoIcons.calendar),
    ('Bi-weekly', CupertinoIcons.calendar_badge_plus),
    ('Monthly Bulk', CupertinoIcons.archivebox),
    ('Online Delivery', CupertinoIcons.device_phone_portrait),
    ('Farmer\'s Market', CupertinoIcons.house_alt),
    ('Bulk Shopping', CupertinoIcons.tray_full),
    ('Prep in Batches', CupertinoIcons.square_grid_2x2),
    ('Budget Conscious', CupertinoIcons.money_dollar_circle),
    ('Organic Preferred', CupertinoIcons.leaf_arrow_circlepath),
  ];

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return _StepContainer(
      title: t.shoppingHabitsTitle,
      subtitle: t.shoppingHabitsSubtitle,
      useCenter: false,
      child: Column(
        children: _habits.map((h) {
          final isSelected = selected.contains(h.$1);
          return PersonalizationOptionTile(
            label: _shoppingHabitLabel(t, h.$1),
            icon: h.$2,
            isSelected: isSelected,
            onTap: () {
              final next = Set<String>.from(selected);
              isSelected ? next.remove(h.$1) : next.add(h.$1);
              onChanged(next);
            },
          );
        }).toList(),
      ),
    );
  }
}

class _DietaryStep extends StatelessWidget {
  const _DietaryStep({required this.selected, required this.onChanged});
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;

  static const _options = [
    'Balanced',
    'Vegetarian',
    'Vegan',
    'Keto',
    'Paleo',
    'Low Carb',
    'High Protein',
    'Halal',
    'Kosher',
    'Gluten-Free',
    'Dairy-Free',
    'Low-Fodmap',
    'Pescatarian',
    'Jain',
    'High Fiber',
    'Low Sodium',
    'Mediterranean',
  ];

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return _StepContainer(
      title: t.personalizationEatingStyle,
      subtitle: t.personalizationIntro,
      useCenter: false,
      child: Column(
        children: [
          ..._options.map((o) {
            final isSelected = selected.contains(o);
            return PersonalizationOptionTile(
              label: _dietaryLabel(t, o),
              isSelected: isSelected,
              onTap: () {
                final next = Set<String>.from(selected);
                isSelected ? next.remove(o) : next.add(o);
                onChanged(next);
              },
            );
          }),
          // Render custom options that are already in the selected set but not in _options
          ...selected.where((s) => !_options.contains(s)).map((s) {
            return PersonalizationOptionTile(
              label: s,
              isSelected: true,
              onTap: () {
                final next = Set<String>.from(selected)..remove(s);
                onChanged(next);
              },
            );
          }),
          const SizedBox(height: AppSpacing.md),
          CustomOptionInput(
            hintText: t.dietaryCustomHint,
            onAdd: (val) {
              final next = Set<String>.from(selected)..add(val);
              onChanged(next);
            },
          ),
        ],
      ),
    );
  }
}

class _FoodProhibitionsStep extends StatelessWidget {
  const _FoodProhibitionsStep({
    required this.prohibitions,
    required this.onChanged,
  });

  final Set<String> prohibitions;
  final ValueChanged<Set<String>> onChanged;

  static const _options = [
    'Pork',
    'Alcohol',
    'Beef',
    'Gluten',
    'Dairy',
    'Sugar',
    'Shellfish',
    'Poultry',
    'Caffeine',
    'Artificial Sweeteners',
  ];

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return _StepContainer(
      title: t.prohibitions,
      subtitle: t.prohibitionsSubtitle,
      useCenter: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ..._options.map((p) {
            final isSelected = prohibitions.contains(p);
            return PersonalizationOptionTile(
              label: _prohibitionLabel(t, p),
              isSelected: isSelected,
              onTap: () {
                final next = Set<String>.from(prohibitions);
                isSelected ? next.remove(p) : next.add(p);
                onChanged(next);
              },
            );
          }),
          ...prohibitions.where((p) => !_options.contains(p)).map((p) {
            return PersonalizationOptionTile(
              label: p,
              isSelected: true,
              onTap: () {
                final next = Set<String>.from(prohibitions)..remove(p);
                onChanged(next);
              },
            );
          }),
          const SizedBox(height: AppSpacing.md),
          CustomOptionInput(
            hintText: t.prohibitionCustomHint,
            onAdd: (val) {
              final next = Set<String>.from(prohibitions)..add(val);
              onChanged(next);
            },
          ),
        ],
      ),
    );
  }
}

class _AllergiesStep extends StatelessWidget {
  const _AllergiesStep({required this.allergies, required this.onChanged});

  final Set<String> allergies;
  final ValueChanged<Set<String>> onChanged;

  static const _options = [
    'Peanuts',
    'Tree Nuts',
    'Seafood',
    'Soy',
    'Egg',
    'Sesame',
    'Mustard',
    'Celery',
    'Lupin',
    'Sulphites',
    'Coriander / Cilantro',
  ];

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return _StepContainer(
      title: t.allergies,
      subtitle: t.allergiesSubtitle,
      useCenter: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ..._options.map((a) {
            final isSelected = allergies.contains(a);
            return PersonalizationOptionTile(
              label: _allergyLabel(t, a),
              isSelected: isSelected,
              onTap: () {
                final next = Set<String>.from(allergies);
                isSelected ? next.remove(a) : next.add(a);
                onChanged(next);
              },
            );
          }),
          ...allergies.where((a) => !_options.contains(a)).map((a) {
            return PersonalizationOptionTile(
              label: a,
              isSelected: true,
              onTap: () {
                final next = Set<String>.from(allergies)..remove(a);
                onChanged(next);
              },
            );
          }),
          const SizedBox(height: AppSpacing.md),
          CustomOptionInput(
            hintText: t.allergyCustomHint,
            onAdd: (val) {
              final next = Set<String>.from(allergies)..add(val);
              onChanged(next);
            },
          ),
        ],
      ),
    );
  }
}

class _CuisineStep extends StatelessWidget {
  const _CuisineStep({required this.cuisines, required this.onChanged});

  final Set<String> cuisines;
  final ValueChanged<Set<String>> onChanged;

  static const _options = [
    'Indonesian',
    'Japanese',
    'Italian',
    'Mexican',
    'Indian',
    'Chinese',
    'French',
    'Thai',
    'Mediterranean',
    'African',
    'Vietnamese',
    'Middle Eastern',
    'Korean',
    'Spanish',
    'Greek',
    'Turkish',
    'Brazilian',
  ];

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return _StepContainer(
      title: t.favoriteCuisines,
      subtitle: t.favoriteCuisinesSubtitle,
      useCenter: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ..._options.map((c) {
            final isSelected = cuisines.contains(c);
            return PersonalizationOptionTile(
              label: _cuisineLabel(t, c),
              isSelected: isSelected,
              onTap: () {
                final next = Set<String>.from(cuisines);
                isSelected ? next.remove(c) : next.add(c);
                onChanged(next);
              },
            );
          }),
          ...cuisines.where((c) => !_options.contains(c)).map((c) {
            return PersonalizationOptionTile(
              label: c,
              isSelected: true,
              onTap: () {
                final next = Set<String>.from(cuisines)..remove(c);
                onChanged(next);
              },
            );
          }),
          const SizedBox(height: AppSpacing.md),
          CustomOptionInput(
            hintText: t.cuisineCustomHint,
            onAdd: (val) {
              final next = Set<String>.from(cuisines)..add(val);
              onChanged(next);
            },
          ),
        ],
      ),
    );
  }
}

class _GoalStep extends StatelessWidget {
  const _GoalStep({required this.goals, required this.onChanged});

  final Set<String> goals;
  final ValueChanged<Set<String>> onChanged;

  static const _options = [
    'Save Money',
    'Save Time',
    'Learn to Cook',
    'Healthy Living',
    'Meal Prep',
    'Try New Flavors',
    'Reduce Waste',
    'Cooking for Kids',
    'Eat More Veggies',
    'Build Muscle',
    'Reduce Sugar',
    'Master Techniques',
  ];

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return _StepContainer(
      title: t.primaryGoals,
      subtitle: t.primaryGoalsSubtitle,
      useCenter: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ..._options.map((g) {
            final isSelected = goals.contains(g);
            return PersonalizationOptionTile(
              label: _goalLabel(t, g),
              isSelected: isSelected,
              onTap: () {
                final next = Set<String>.from(goals);
                isSelected ? next.remove(g) : next.add(g);
                onChanged(next);
              },
            );
          }),
        ],
      ),
    );
  }
}

class _MealFocusStep extends StatelessWidget {
  const _MealFocusStep({required this.focus, required this.onChanged});
  final Set<String> focus;
  final ValueChanged<Set<String>> onChanged;

  static const _options = [
    'Breakfast',
    'Brunch',
    'Lunch',
    'Dinner',
    'Snacks',
    'Desserts',
    'Appetizers',
    'Drinks',
    'Baking',
    'Midnight Snack',
    'Pre-Workout',
    'Post-Workout',
  ];

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return _StepContainer(
      title: t.mealFocusTitle,
      subtitle: t.mealFocusSubtitle,
      useCenter: false,
      child: Column(
        children: _options.map((m) {
          final isSelected = focus.contains(m);
          return PersonalizationOptionTile(
            label: _mealLabel(t, m),
            isSelected: isSelected,
            onTap: () {
              final next = Set<String>.from(focus);
              isSelected ? next.remove(m) : next.add(m);
              onChanged(next);
            },
          );
        }).toList(),
      ),
    );
  }
}

String _regionLabel(AppLocalizations t, String value) {
  return switch (value) {
    'Indonesia' => t.regionIndonesia,
    'USA' => t.regionUsa,
    'UK' => t.regionUk,
    'Europe' => t.regionEurope,
    'Australia' => t.regionAustralia,
    'Japan' => t.regionJapan,
    'Korea' => t.regionKorea,
    'Mexico' => t.regionMexico,
    'India' => t.regionIndia,
    'Other' => t.regionOther,
    _ => value,
  };
}

String _hardwareLabel(AppLocalizations t, String value) {
  return switch (value) {
    'Oven' => t.hardwareOven,
    'Air Fryer' => t.hardwareAirFryer,
    'Slow Cooker' => t.hardwareSlowCooker,
    'Instant Pot' => t.hardwareInstantPot,
    'Microwave' => t.hardwareMicrowave,
    'Blender' => t.hardwareBlender,
    'Food Processor' => t.hardwareFoodProcessor,
    'Rice Cooker' => t.hardwareRiceCooker,
    'Toaster' => t.hardwareToaster,
    'Grill' => t.hardwareGrill,
    'Steamer' => t.hardwareSteamer,
    'Kettle' => t.hardwareKettle,
    'Immersion Blender' => t.hardwareImmersionBlender,
    'Pressure Cooker' => t.hardwarePressureCooker,
    'Kitchen Scale' => t.hardwareKitchenScale,
    'Meat Thermometer' => t.hardwareMeatThermometer,
    'Wok' => t.hardwareWok,
    'Cast Iron Skillet' => t.hardwareCastIronSkillet,
    _ => value,
  };
}

String _shoppingHabitLabel(AppLocalizations t, String value) {
  return switch (value) {
    'Daily Fresh' => t.shoppingDailyFresh,
    'Weekly Shopping' => t.shoppingWeekly,
    'Bi-weekly' => t.shoppingBiweekly,
    'Monthly Bulk' => t.shoppingMonthlyBulk,
    'Online Delivery' => t.shoppingOnlineDelivery,
    'Farmer\'s Market' => t.shoppingFarmersMarket,
    'Bulk Shopping' => t.shoppingBulk,
    'Prep in Batches' => t.shoppingPrepBatches,
    'Budget Conscious' => t.shoppingBudgetConscious,
    'Organic Preferred' => t.shoppingOrganicPreferred,
    _ => value,
  };
}

String _dietaryLabel(AppLocalizations t, String value) {
  return switch (value) {
    'Balanced' => t.dietaryBalanced,
    'Vegetarian' => t.dietaryVegetarian,
    'Vegan' => t.dietaryVegan,
    'Keto' => t.dietaryKeto,
    'Paleo' => t.dietaryPaleo,
    'Low Carb' => t.dietaryLowCarb,
    'High Protein' => t.dietaryHighProtein,
    'Halal' => t.dietaryHalal,
    'Kosher' => t.dietaryKosher,
    'Gluten-Free' => t.dietaryGlutenFree,
    'Dairy-Free' => t.dietaryDairyFree,
    'Low-Fodmap' => t.dietaryLowFodmap,
    'Pescatarian' => t.dietaryPescatarian,
    'Jain' => t.dietaryJain,
    'High Fiber' => t.dietaryHighFiber,
    'Low Sodium' => t.dietaryLowSodium,
    'Mediterranean' => t.dietaryMediterranean,
    _ => value,
  };
}

String _prohibitionLabel(AppLocalizations t, String value) {
  return switch (value) {
    'Pork' => t.prohibitionPork,
    'Alcohol' => t.prohibitionAlcohol,
    'Beef' => t.prohibitionBeef,
    'Gluten' => t.prohibitionGluten,
    'Dairy' => t.prohibitionDairy,
    'Sugar' => t.prohibitionSugar,
    'Shellfish' => t.prohibitionShellfish,
    'Poultry' => t.prohibitionPoultry,
    'Caffeine' => t.prohibitionCaffeine,
    'Artificial Sweeteners' => t.prohibitionArtificialSweeteners,
    _ => value,
  };
}

String _allergyLabel(AppLocalizations t, String value) {
  return switch (value) {
    'Peanuts' => t.allergyPeanuts,
    'Tree Nuts' => t.allergyTreeNuts,
    'Seafood' => t.allergySeafood,
    'Soy' => t.allergySoy,
    'Egg' => t.allergyEgg,
    'Sesame' => t.allergySesame,
    'Mustard' => t.allergyMustard,
    'Celery' => t.allergyCelery,
    'Lupin' => t.allergyLupin,
    'Sulphites' => t.allergySulphites,
    'Coriander / Cilantro' => t.allergyCorianderCilantro,
    _ => value,
  };
}

String _cuisineLabel(AppLocalizations t, String value) {
  return switch (value) {
    'Indonesian' => t.cuisineIndonesian,
    'Japanese' => t.cuisineJapanese,
    'Italian' => t.cuisineItalian,
    'Mexican' => t.cuisineMexican,
    'Indian' => t.cuisineIndian,
    'Chinese' => t.cuisineChinese,
    'French' => t.cuisineFrench,
    'Thai' => t.cuisineThai,
    'Mediterranean' => t.cuisineMediterranean,
    'African' => t.cuisineAfrican,
    'Vietnamese' => t.cuisineVietnamese,
    'Middle Eastern' => t.cuisineMiddleEastern,
    'Korean' => t.cuisineKorean,
    'Spanish' => t.cuisineSpanish,
    'Greek' => t.cuisineGreek,
    'Turkish' => t.cuisineTurkish,
    'Brazilian' => t.cuisineBrazilian,
    _ => value,
  };
}

String _goalLabel(AppLocalizations t, String value) {
  return switch (value) {
    'Save Money' => t.goalSaveMoney,
    'Save Time' => t.goalSaveTime,
    'Learn to Cook' => t.goalLearnToCook,
    'Healthy Living' => t.goalHealthyLiving,
    'Meal Prep' => t.goalMealPrep,
    'Try New Flavors' => t.goalTryNewFlavors,
    'Reduce Waste' => t.goalReduceWaste,
    'Cooking for Kids' => t.goalCookingForKids,
    'Eat More Veggies' => t.goalEatMoreVeggies,
    'Build Muscle' => t.goalBuildMuscle,
    'Reduce Sugar' => t.goalReduceSugar,
    'Master Techniques' => t.goalMasterTechniques,
    _ => value,
  };
}

String _mealLabel(AppLocalizations t, String value) {
  return switch (value) {
    'Breakfast' => t.mealBreakfast,
    'Brunch' => t.mealBrunch,
    'Lunch' => t.mealLunch,
    'Dinner' => t.mealDinner,
    'Snacks' => t.mealSnacks,
    'Desserts' => t.mealDesserts,
    'Appetizers' => t.mealAppetizers,
    'Drinks' => t.mealDrinks,
    'Baking' => t.mealBaking,
    'Midnight Snack' => t.mealMidnightSnack,
    'Pre-Workout' => t.mealPreWorkout,
    'Post-Workout' => t.mealPostWorkout,
    _ => value,
  };
}
