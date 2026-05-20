import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/router/route_names.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../providers/personalization_provider.dart';

class PersonalizationPage extends ConsumerStatefulWidget {
  const PersonalizationPage({super.key, this.fromSettings = false});

  final bool fromSettings;

  @override
  ConsumerState<PersonalizationPage> createState() =>
      _PersonalizationPageState();
}

class _PersonalizationPageState extends ConsumerState<PersonalizationPage> {
  final Set<String> _dietary = {};
  final Set<String> _prohibitions = {};
  final Set<String> _allergies = {};
  final Set<String> _cuisines = {};
  String _skill = '';
  String _budget = '';
  bool _didHydrate = false;
  bool _isSaving = false;

  static const _dietaryOptions = [
    'Balanced',
    'Vegetarian',
    'Vegan',
    'High protein',
    'Low carb',
    'Halal',
    'Keto',
    'Paleo',
    'Mediterranean',
    'Kosher',
    'Jain',
    'Pescetarian',
  ];

  static const _prohibitionOptions = [
    'Pork',
    'Alcohol',
    'Beef',
    'Shellfish',
    'Dairy',
    'Gluten',
    'Meat',
    'Poultry',
    'Added Sugar',
  ];

  static const _allergyOptions = [
    'Peanuts',
    'Tree nuts',
    'Egg',
    'Soy',
    'Seafood',
    'Sesame',
    'Mustard',
    'Celery',
    'Lupin',
    'Sulphites',
  ];

  static const _cuisineOptions = [
    'Indonesian',
    'Japanese',
    'Korean',
    'Italian',
    'Middle Eastern',
    'Mexican',
    'Indian',
    'French',
    'Chinese',
    'Thai',
    'Vietnamese',
    'Mediterranean',
    'African',
    'American',
    'Quick meals',
  ];

  static const _skillOptions = ['Beginner', 'Comfortable', 'Advanced'];
  static const _budgetOptions = ['Budget', 'Flexible', 'Premium'];

  @override
  Widget build(BuildContext context) {
    final personalization = ref.watch(personalizationProvider);
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    final Map<String, String> dietaryLabels = {
      'Balanced': t.dietaryBalanced,
      'Vegetarian': t.dietaryVegetarian,
      'Vegan': t.dietaryVegan,
      'High protein': t.dietaryHighProtein,
      'Low carb': t.dietaryLowCarb,
      'Halal': t.dietaryHalal,
      'Keto': t.dietaryKeto,
      'Paleo': t.dietaryPaleo,
      'Mediterranean': t.dietaryMediterranean,
      'Kosher': t.dietaryKosher,
      'Jain': t.dietaryJain,
      'Pescetarian': t.dietaryPescetarian,
    };

    final Map<String, String> prohibitionLabels = {
      'Pork': t.prohibitionPork,
      'Alcohol': t.prohibitionAlcohol,
      'Beef': t.prohibitionBeef,
      'Shellfish': t.prohibitionShellfish,
      'Dairy': t.prohibitionDairy,
      'Gluten': t.prohibitionGluten,
      'Meat': t.prohibitionMeat,
      'Poultry': t.prohibitionPoultry,
      'Added Sugar': t.prohibitionSugar,
    };

    final Map<String, String> allergyLabels = {
      'Peanuts': t.allergyPeanuts,
      'Tree nuts': t.allergyTreeNuts,
      'Egg': t.allergyEgg,
      'Soy': t.allergySoy,
      'Seafood': t.allergySeafood,
      'Sesame': t.allergySesame,
      'Mustard': t.allergyMustard,
      'Celery': t.allergyCelery,
      'Lupin': t.allergyLupin,
      'Sulphites': t.allergySulphites,
    };

    final Map<String, String> cuisineLabels = {
      'Indonesian': t.cuisineIndonesian,
      'Japanese': t.cuisineJapanese,
      'Korean': t.cuisineKorean,
      'Italian': t.cuisineItalian,
      'Middle Eastern': t.cuisineMiddleEastern,
      'Mexican': t.cuisineMexican,
      'Indian': t.cuisineIndian,
      'French': t.cuisineFrench,
      'Chinese': t.cuisineChinese,
      'Thai': t.cuisineThai,
      'Vietnamese': t.cuisineVietnamese,
      'Mediterranean': t.cuisineMediterranean,
      'African': t.cuisineAfrican,
      'American': t.cuisineAmerican,
      'Quick meals': t.cuisineQuickMeals,
    };

    final Map<String, String> skillLabels = {
      'Beginner': t.skillBeginner,
      'Comfortable': t.skillComfortable,
      'Advanced': t.skillAdvanced,
    };

    final Map<String, String> budgetLabels = {
      'Budget': t.budgetBudget,
      'Flexible': t.budgetFlexible,
      'Premium': t.budgetPremium,
    };

    return Scaffold(
      body: personalization.when(
        loading: () => const Center(child: AppleLoadingIndicator()),
        error: (error, _) => _ErrorState(
          message: t.personalizationLoadError,
          retryLabel: t.retry,
          onRetry: () => ref.invalidate(personalizationProvider),
        ),
        data: (data) {
          _hydrate(data);

          return CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverAppBar.large(
                backgroundColor: theme.scaffoldBackgroundColor,
                surfaceTintColor: theme.colorScheme.surface,
                scrolledUnderElevation: 3,
                leading: widget.fromSettings
                    ? IconButton(
                        icon: const Icon(CupertinoIcons.back),
                        onPressed: () => context.pop(),
                      )
                    : null,
                title: Text(
                  widget.fromSettings
                      ? t.personalizationTitleSettings
                      : t.personalizationTitleOnboarding,
                ),
                actions: [
                  if (!widget.fromSettings)
                    TextButton(
                      onPressed: _isSaving ? null : _skip,
                      child: Text(t.personalizationSkip),
                    ),
                ],
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  AppSpacing.base,
                  AppSpacing.screenPadding,
                  AppSpacing.huge + MediaQuery.of(context).padding.bottom,
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    Text(
                      t.personalizationIntro,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _ChoiceSection(
                      title: t.personalizationEatingStyle,
                      values: _dietaryOptions,
                      labels: dietaryLabels,
                      selected: _dietary,
                      onChanged: () => setState(() {}),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _ChoiceSection(
                      title: t.personalizationFoodProhibitions,
                      values: _prohibitionOptions,
                      labels: prohibitionLabels,
                      selected: _prohibitions,
                      onChanged: () => setState(() {}),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _ChoiceSection(
                      title: t.personalizationAllergies,
                      values: _allergyOptions,
                      labels: allergyLabels,
                      selected: _allergies,
                      onChanged: () => setState(() {}),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _ChoiceSection(
                      title: t.personalizationFavoriteLanes,
                      values: _cuisineOptions,
                      labels: cuisineLabels,
                      selected: _cuisines,
                      onChanged: () => setState(() {}),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _SingleChoiceSection(
                      title: t.personalizationCookingConfidence,
                      values: _skillOptions,
                      labels: skillLabels,
                      selected: _skill,
                      onSelected: (value) => setState(() => _skill = value),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _SingleChoiceSection(
                      title: t.personalizationShoppingBudget,
                      values: _budgetOptions,
                      labels: budgetLabels,
                      selected: _budget,
                      onSelected: (value) => setState(() => _budget = value),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton(
                      onPressed: _isSaving ? null : _save,
                      child: _isSaving
                          ? const SizedBox.square(
                              dimension: AppSpacing.lg,
                              child: AppleLoadingIndicator(
                                size: AppSpacing.lg,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              widget.fromSettings
                                  ? t.personalizationSaveChanges
                                  : t.personalizationStartCooking,
                            ),
                    ),
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _hydrate(UserPersonalization data) {
    if (_didHydrate) return;
    _dietary.addAll(data.dietaryPreferences);
    _prohibitions.addAll(data.foodProhibitions);
    _allergies.addAll(data.allergies);
    _cuisines.addAll(data.cuisinePreferences);
    _skill = data.cookingSkill;
    _budget = data.budget;
    _didHydrate = true;
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final payload = UserPersonalization(
      dietaryPreferences: _dietary.toList(),
      foodProhibitions: _prohibitions.toList(),
      allergies: _allergies.toList(),
      cuisinePreferences: _cuisines.toList(),
      cookingSkill: _skill,
      budget: _budget,
      isComplete: true,
      wasSkipped: false,
    );
    await ref.read(personalizationControllerProvider).save(payload);
    if (!mounted) return;
    setState(() => _isSaving = false);
    widget.fromSettings ? context.pop() : context.go(RouteNames.home);
  }

  Future<void> _skip() async {
    setState(() => _isSaving = true);
    await ref.read(personalizationControllerProvider).skip();
    if (!mounted) return;
    setState(() => _isSaving = false);
    context.go(RouteNames.home);
  }
}

class _ChoiceSection extends StatelessWidget {
  const _ChoiceSection({
    required this.title,
    required this.values,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });

  final String title;
  final List<String> values;
  final Map<String, String> labels;
  final Set<String> selected;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appTheme = theme.extension<AppThemeExtension>()!;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: appTheme.cardColor,
        borderRadius: AppRadius.cardRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.base),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: values.map((value) {
                final isSelected = selected.contains(value);
                return FilterChip(
                  label: Text(labels[value] ?? value),
                  selected: isSelected,
                  onSelected: (_) {
                    isSelected ? selected.remove(value) : selected.add(value);
                    onChanged();
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _SingleChoiceSection extends StatelessWidget {
  const _SingleChoiceSection({
    required this.title,
    required this.values,
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final String title;
  final List<String> values;
  final Map<String, String> labels;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appTheme = theme.extension<AppThemeExtension>()!;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: appTheme.cardColor,
        borderRadius: AppRadius.cardRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.base),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: values.map((value) {
                final isSelected = selected == value;
                return ChoiceChip(
                  label: Text(labels[value] ?? value),
                  selected: isSelected,
                  onSelected: (_) => onSelected(value),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.md),
            FilledButton.tonal(onPressed: onRetry, child: Text(retryLabel)),
          ],
        ),
      ),
    );
  }
}
