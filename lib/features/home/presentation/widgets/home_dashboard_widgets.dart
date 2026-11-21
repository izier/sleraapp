import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/utils/string_utils.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../shopping/presentation/widgets/subwidgets/shopping_summary_card.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/inputs/unified_item_sheet.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/layout/slera_section_header.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/tabs/slera_tabs.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../pantry/domain/entities/confidence_level.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/domain/services/recipe_pantry_matcher.dart';
import '../../../recipe/presentation/providers/pantry_recipe_matcher_provider.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../../social/presentation/providers/cooking_plans_provider.dart';
import '../../../social/presentation/providers/video_post_provider.dart';

import 'recipe_card.dart';

// ───────── KITCHEN GLANCE WIDGET (PANTRY & SHOPPING) ─────────

class KitchenGlanceWidget extends ConsumerStatefulWidget {
  const KitchenGlanceWidget({super.key, this.sidePadding = AppSpacing.md});

  final double sidePadding;

  @override
  ConsumerState<KitchenGlanceWidget> createState() =>
      _KitchenGlanceWidgetState();
}

class _KitchenGlanceWidgetState extends ConsumerState<KitchenGlanceWidget> {
  int _activeTab = 0; // 0 for In Stock (Pantry), 1 for To Buy (Shopping)

  void _addPantryItem(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context)!;

    final data = await UnifiedItemSheet.show(
      context,
      title: t.pantryAddSheetTitle,
      type: UnifiedItemType.pantry,
      useNavbarPadding: true,
    );

    if (data == null) return;

    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    try {
      final householdId = await resolvePantryHouseholdId(user);
      await ref
          .read(pantryRepositoryProvider)
          .appendSmartParseAdd(
            userId: user.id,
            householdId: householdId,
            actorUserId: user.id,
            draft: (
              name: data.name.toLowerCase(),
              amount: data.quantity,
              unit: data.unit,
              confidence: ConfidenceLevel.high,
            ),
          );
      if (context.mounted) {
        SleraToast.success(
          context,
          t.pantryItemAdded,
          actionLabel: t.tapToView,
          openRoute: '${RouteNames.kitchen}?tab=pantry',
        );
      }
    } catch (_) {
      if (context.mounted) {
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
    }
  }

  void _addShoppingItem(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context)!;

    final data = await UnifiedItemSheet.show(
      context,
      title: t.shoppingAddSheetTitle,
      type: UnifiedItemType.shopping,
      useNavbarPadding: true,
    );

    if (data == null) return;

    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    try {
      await ref
          .read(shoppingListControllerProvider)
          .addItem(
            name: data.name,
            quantity: '${data.quantity} ${data.unit}',
            category: data.category ?? 'Other',
            storageType: data.storageType ?? 'Pantry',
          );
      if (context.mounted) {
        SleraToast.success(
          context,
          t.shoppingItemAdded,
          actionLabel: t.tapToView,
          openRoute: '${RouteNames.kitchen}?tab=shopping',
        );
      }
    } catch (_) {
      if (context.mounted) {
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: widget.sidePadding),
          child: SleraSectionHeader(
            title: t.kitchenGlance,
            trailing: _activeTab == 0
                ? Consumer(
                    builder: (context, ref, _) {
                      final matchCount = ref.watch(
                        pantryMatchedRecipesProvider.select((m) => m.length),
                      );
                      if (matchCount <= 0) return const SizedBox.shrink();
                      return GestureDetector(
                        onTap: () => context.go(RouteNames.kitchen),
                        child: SleraBadge(
                          label: '$matchCount ${t.readyToCookTitle}',
                          tone: SleraBadgeTone.success,
                          icon: AppIcons.cook,
                          compact: true,
                          showBorder: true,
                        ),
                      );
                    },
                  )
                : null,
            actionLabel: t.seeMore,
            onAction: () => context.go(RouteNames.kitchen),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: widget.sidePadding),
          child: SleraSubTabBar<int>(
            selectedValue: _activeTab,
            onChanged: (val) => setState(() => _activeTab = val),
            items: [
              SleraSubTabItem(
                value: 0,
                label: t.inStock,
                iconPair: AppIcons.pantry,
              ),
              SleraSubTabItem(
                value: 1,
                label: t.toBuy,
                iconPair: AppIcons.shopping,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 110,
          child: _activeTab == 0
              ? _KitchenGlancePantryTab(
                  sidePadding: widget.sidePadding,
                  onAddTap: () => _addPantryItem(context, ref),
                )
              : _KitchenGlanceShoppingTab(
                  sidePadding: widget.sidePadding,
                  onAddTap: () => _addShoppingItem(context, ref),
                ),
        ),
      ],
    );
  }

  static Widget _buildAddCard(
    BuildContext context, {
    required VoidCallback onTap,
  }) {
    final t = AppLocalizations.of(context)!;
    final appTheme = AppThemeExtension.of(context);

    return SizedBox(
      width: 100,
      child: SleraCard.outlined(
        onTap: onTap,
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(
              AppIcons.add,
              color: appTheme.primaryText,
              size: AppIconSize.nav,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              t.add,
              style: AppTypography.caption1Emphasized.copyWith(
                color: appTheme.primaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KitchenGlancePantryTab extends ConsumerStatefulWidget {
  const _KitchenGlancePantryTab({
    required this.sidePadding,
    required this.onAddTap,
  });

  final double sidePadding;
  final VoidCallback onAddTap;

  @override
  ConsumerState<_KitchenGlancePantryTab> createState() =>
      _KitchenGlancePantryTabState();
}

class _KitchenGlancePantryTabState
    extends ConsumerState<_KitchenGlancePantryTab> {
  List<PantryLine>? _lastSourceLines;
  List<PantryLine> _sortedLines = const [];

  List<PantryLine> _getSortedLines(List<PantryLine> lines) {
    if (identical(_lastSourceLines, lines)) return _sortedLines;
    final sorted = List<PantryLine>.from(lines)
      ..sort((a, b) {
        if (a.expirationExpected == null) return 1;
        if (b.expirationExpected == null) return -1;
        return a.expirationExpected!.compareTo(b.expirationExpected!);
      });
    _lastSourceLines = lines;
    _sortedLines = sorted;
    return sorted;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final pantryAsync = ref.watch(pantryLinesProvider);

    return pantryAsync.when(
      data: (lines) {
        final sorted = _getSortedLines(lines);
        final now = DateTime.now();
        return ListView.builder(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: EdgeInsets.symmetric(horizontal: widget.sidePadding),
          itemCount: sorted.length + 1,
          itemBuilder: (context, index) {
            if (index == sorted.length) {
              return _KitchenGlanceWidgetState._buildAddCard(
                context,
                onTap: widget.onAddTap,
              );
            }
            final item = sorted[index];
            final isLowConfidence = item.effectiveConfidence < 0.5;
            final daysLeft = item.expirationExpected?.difference(now).inDays;

            final Color statusOutlineColor;
            final String? statusLabel;
            final Color statusLabelColor;

            if (daysLeft != null) {
              if (daysLeft <= 0) {
                statusOutlineColor = ext.errorText;
                statusLabel = t.homeExpiredBadge;
                statusLabelColor = ext.errorText;
              } else if (daysLeft <= 2) {
                statusOutlineColor = ext.warningText;
                statusLabel = t.homeDaysLeft(daysLeft);
                statusLabelColor = ext.warningText;
              } else {
                statusOutlineColor = ext.successText;
                statusLabel = t.homeDaysLeft(daysLeft);
                statusLabelColor = ext.successText;
              }
            } else {
              statusOutlineColor = isLowConfidence
                  ? ext.warningText
                  : ext.successText.withValues(alpha: 0.45);
              statusLabel = null;
              statusLabelColor = ext.successText;
            }

            final quantityText = _formatItemQuantity(
              quantityValue: item.quantityValue,
              quantityUnit: item.quantityUnit,
            );

            return Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: _KitchenGlanceItemCard(
                title: item.displayName,
                quantity: quantityText,
                statusOutlineColor: statusOutlineColor,
                statusLabel: statusLabel,
                statusLabelColor: statusLabelColor,
                onTap: () => context.go(RouteNames.kitchen),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
    );
  }
}

class _KitchenGlanceShoppingTab extends ConsumerWidget {
  const _KitchenGlanceShoppingTab({
    required this.sidePadding,
    required this.onAddTap,
  });

  final double sidePadding;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shoppingAsync = ref.watch(shoppingListProvider);

    return shoppingAsync.when(
      data: (items) {
        final personalization =
            ref.watch(personalizationProvider).asData?.value ??
            UserPersonalization.empty();
        final activeItems = <dynamic>[];
        final checkedItems = <dynamic>[];
        for (final item in items) {
          if (item.isChecked) {
            checkedItems.add(item);
          } else {
            activeItems.add(item);
          }
        }
        final displayItems = [...activeItems, ...checkedItems];

        return ListView.builder(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: EdgeInsets.symmetric(horizontal: sidePadding),
          itemCount: displayItems.length + 1,
          itemBuilder: (context, index) {
            if (index == displayItems.length) {
              return _KitchenGlanceWidgetState._buildAddCard(
                context,
                onTap: onAddTap,
              );
            }
            final item = displayItems[index];
            final price = item.price as double?;
            final priceLabel = (price != null && price > 0)
                ? formatShoppingCurrency(
                    price,
                    item.currency,
                    personalization,
                  )
                : null;

            final quantityText = _formatItemQuantity(
              quantityValue: item.quantityValue > 0 ? item.quantityValue : null,
              quantityUnit: item.quantityUnit,
              rawQuantity: item.quantity,
            );

            return Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: _KitchenGlanceItemCard(
                title: item.name,
                quantity: quantityText,
                priceLabel: priceLabel,
                isChecked: item.isChecked,
                isShopping: true,
                onTap: () {
                  HapticFeedback.selectionClick();
                  ref
                      .read(shoppingListControllerProvider)
                      .toggleItem(item.id, !item.isChecked);
                },
              ),
            );
          },
        );
      },
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
    );
  }
}

final RegExp _trailingZerosRegex = RegExp(r'0+$');
final RegExp _trailingDotRegex = RegExp(r'\.$');
final RegExp _leadingQuantityUnitRegex = RegExp(r'^(\d+(?:\.\d+)?)\s*(.*)$');

String _formatItemQuantity({
  double? quantityValue,
  String? quantityUnit,
  String? rawQuantity,
}) {
  if (quantityValue != null && quantityValue > 0) {
    final valStr = (quantityValue % 1 == 0)
        ? quantityValue.toInt().toString()
        : quantityValue
            .toString()
            .replaceAll(_trailingZerosRegex, '')
            .replaceAll(_trailingDotRegex, '');
    final u = quantityUnit?.trim() ?? '';
    return u.isNotEmpty ? '$valStr $u' : valStr;
  }
  if (rawQuantity != null && rawQuantity.isNotEmpty) {
    final match = _leadingQuantityUnitRegex.firstMatch(rawQuantity.trim());
    if (match != null) {
      final numVal = double.tryParse(match.group(1)!);
      if (numVal != null) {
        final valStr = (numVal % 1 == 0)
            ? numVal.toInt().toString()
            : numVal
                .toString()
                .replaceAll(_trailingZerosRegex, '')
                .replaceAll(_trailingDotRegex, '');
        final unit = match.group(2) ?? '';
        return unit.isNotEmpty ? '$valStr $unit' : valStr;
      }
    }
    return rawQuantity;
  }
  return '';
}

class _KitchenGlanceItemCard extends StatelessWidget {
  const _KitchenGlanceItemCard({
    required this.title,
    required this.quantity,
    this.statusOutlineColor,
    this.statusLabel,
    this.statusLabelColor,
    this.priceLabel,
    this.isChecked = false,
    this.isShopping = false,
    this.onTap,
  });

  final String title;
  final String quantity;
  final Color? statusOutlineColor;
  final String? statusLabel;
  final Color? statusLabelColor;
  final String? priceLabel;
  final bool isChecked;
  final bool isShopping;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final appTheme = AppThemeExtension.of(context);

    final borderColor =
        statusOutlineColor ??
        (isChecked
            ? appTheme.successText.withValues(alpha: 0.5)
            : appTheme.borderHairline);

    return SizedBox(
      width: 140,
      child: SleraCard.elevated(
        onTap: onTap,
        borderColor: borderColor,
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    title.capitalize(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyEmphasized.copyWith(
                      decoration: isChecked ? TextDecoration.lineThrough : null,
                      color: isChecked
                          ? appTheme.textSecondary.withValues(alpha: 0.6)
                          : appTheme.textPrimary,
                    ),
                  ),
                ),
                if (isShopping) ...[
                  const SizedBox(width: AppSpacing.xs),
                  AppIcon(
                    isChecked ? AppIcons.checkCircle : AppIcons.check,
                    selected: isChecked,
                    size: AppIconSize.inline,
                    color: isChecked
                        ? appTheme.successText
                        : appTheme.textTertiary,
                  ),
                ],
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    quantity,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption1.copyWith(
                      color: appTheme.textSecondary,
                    ),
                  ),
                ),
                if (statusLabel != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    statusLabel!,
                    style: AppTypography.caption1Emphasized.copyWith(
                      color: statusLabelColor ?? appTheme.successText,
                    ),
                  ),
                ] else if (priceLabel != null && priceLabel!.isNotEmpty) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    priceLabel!,
                    style: AppTypography.caption1Emphasized.copyWith(
                      color: appTheme.priceColor,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ───────── YOUR COOKING PLAN WIDGET ─────────

class CookingPlanWidget extends ConsumerWidget {
  const CookingPlanWidget({super.key, this.sidePadding = AppSpacing.md});

  final double sidePadding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final appTheme = AppThemeExtension.of(context);
    final plansAsync = ref.watch(cookingPlansProvider);
    final pantryIndex = ref.watch(pantryMatchIndexProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: sidePadding),
          child: SleraSectionHeader(
            title: t.yourCookingPlan,
            actionLabel: t.seeMore,
            onAction: () => context.go(RouteNames.activity),
          ),
        ),
        plansAsync.when(
          data: (plans) {
            final now = DateTime.now();
            final todayPlans = plans.where((p) {
              if (p.plannedFor == null) return false;
              final pf = p.plannedFor!;
              return pf.year == now.year &&
                  pf.month == now.month &&
                  pf.day == now.day;
            }).toList();

            final unscheduledPlans =
                plans.where((p) => p.plannedFor == null).toList();

            if (todayPlans.isEmpty && unscheduledPlans.isEmpty) {
              return Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: sidePadding,
                  vertical: AppSpacing.sm,
                ),
                child: SleraCard.elevated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Center(
                    child: Text(
                      t.noMealsPlannedToday,
                      style: AppTypography.subheadline.copyWith(
                        color: appTheme.textSecondary,
                      ),
                    ),
                  ),
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (todayPlans.isNotEmpty) ...[
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: sidePadding),
                    child: Text(
                      t.todaySchedule,
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: appTheme.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ...todayPlans.map(
                    (p) => Padding(
                      padding: EdgeInsets.symmetric(horizontal: sidePadding),
                      child: _buildPlannedRecipeRow(
                        context,
                        ref,
                        p,
                        pantryIndex,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (unscheduledPlans.isNotEmpty) ...[
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: sidePadding),
                    child: Text(
                      t.unscheduledShelf,
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: appTheme.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  SizedBox(
                    height: 140,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      padding: EdgeInsets.symmetric(horizontal: sidePadding),
                      itemCount: unscheduledPlans.length,
                      itemBuilder: (context, index) {
                        final p = unscheduledPlans[index];
                        final missingCount = const RecipePantryMatcher()
                            .countMissingWithIndex(p.recipe, pantryIndex);

                        return Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: SizedBox(
                            width: 200,
                            child: SleraCard.elevated(
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.recipe.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.bodyEmphasized
                                            .copyWith(
                                              color: appTheme.textPrimary,
                                            ),
                                      ),
                                      const SizedBox(height: AppSpacing.xxs),
                                      Text(
                                        missingCount == 0
                                            ? 'Ready to cook (0 missing)'
                                            : 'Needs $missingCount ingredients',
                                        style: AppTypography.caption1.copyWith(
                                          color: missingCount == 0
                                              ? appTheme.successText
                                              : appTheme.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      SleraBadge(
                                        label: p.type.toUpperCase(),
                                        tone: SleraBadgeTone.primary,
                                        compact: true,
                                      ),
                                      SleraIconButton.tonal(
                                        size: SleraIconButtonSize.small,
                                        appIcon: AppIcons.play,
                                        iconColor: appTheme.primaryText,
                                        onPressed: () {
                                          context.push(
                                            RouteNames.cooking,
                                            extra: p.recipe,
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
                    ),
                  ),
                ],
              ],
            );
          },
          loading: () => const Center(child: AppleLoadingIndicator()),
          error: (e, _) => Center(child: Text(e.toString())),
        ),
      ],
    );
  }

  Widget _buildPlannedRecipeRow(
    BuildContext context,
    WidgetRef ref,
    PlannedRecipe p,
    PantryMatchIndex pantryIndex,
  ) {
    final appTheme = AppThemeExtension.of(context);
    final missingCount = const RecipePantryMatcher().countMissingWithIndex(
      p.recipe,
      pantryIndex,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: SleraCard.elevated(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            RecipeImage(
              url: p.recipe.mainImageUrl,
              width: 50,
              height: 50,
              borderRadius: AppRadius.smRadius,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.recipe.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyEmphasized.copyWith(
                      color: appTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    missingCount == 0
                        ? 'Ready to cook'
                        : 'Missing $missingCount items',
                    style: AppTypography.caption1.copyWith(
                      color: missingCount == 0
                          ? appTheme.successText
                          : appTheme.warningText,
                    ),
                  ),
                ],
              ),
            ),
            SleraIconButton.tonal(
              appIcon: AppIcons.play,
              iconColor: appTheme.primaryText,
              onPressed: () {
                context.push(RouteNames.cooking, extra: p.recipe);
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ───────── FOOD REELS CAROUSEL WIDGET ─────────

class FoodReelsCarouselWidget extends ConsumerWidget {
  const FoodReelsCarouselWidget({super.key, this.sidePadding = AppSpacing.md});

  final double sidePadding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(
      isFeatureGloballyEnabledProvider(AppFeature.bitesVideoFeed),
    )) {
      return const SizedBox.shrink();
    }
    final t = AppLocalizations.of(context)!;
    final appTheme = AppThemeExtension.of(context);
    final reelsAsync = ref.watch(videoPostsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: sidePadding),
          child: SleraSectionHeader(
            title: t.foodReels,
            actionLabel: t.seeMore,
            onAction: () {
              context.push(RouteNames.videoFeed, extra: {'initialIndex': 0});
            },
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          height: 180,
          child: reelsAsync.when(
            data: (reels) {
              if (reels.isEmpty) {
                return Center(
                  child: Text(
                    t.homeNoReelsFound,
                    style: AppTypography.caption1.copyWith(
                      color: appTheme.textTertiary,
                    ),
                  ),
                );
              }
              return ListView.builder(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                padding: EdgeInsets.symmetric(horizontal: sidePadding),
                itemCount: reels.length,
                itemBuilder: (context, index) {
                  final reel = reels[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: SizedBox(
                      width: 112,
                      child: SleraCard.elevated(
                        padding: EdgeInsets.zero,
                        onTap: () {
                          context.push(
                            RouteNames.videoFeed,
                            extra: {'biteId': reel.id, 'initialIndex': index},
                          );
                        },
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (reel.thumbnail.trim().isNotEmpty)
                              RecipeImage(
                                url: reel.thumbnail.trim(),
                                borderRadius: BorderRadius.zero,
                              ),
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    AppColors.transparent,
                                    AppColors.overlayDark,
                                  ],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ),
                              ),
                            ),
                            const Center(
                              child: AppIcon(
                                AppIcons.play,
                                selected: true,
                                color: AppColors.textOnDark,
                                size: AppIconSize.hero,
                              ),
                            ),
                            Positioned(
                              left: AppSpacing.sm,
                              bottom: AppSpacing.sm,
                              right: AppSpacing.sm,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '@${reel.creatorName}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.caption2Emphasized
                                        .copyWith(color: AppColors.textOnDark),
                                  ),
                                  const SizedBox(height: AppSpacing.xxs),
                                  Text(
                                    reel.caption,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.caption2.copyWith(
                                      color: AppColors.textSecondaryDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: AppleLoadingIndicator(size: 24)),
            error: (error, _) => Center(
              child: Text(
                t.errorSomethingWentWrong,
                style: AppTypography.caption2.copyWith(
                  color: appTheme.errorText,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ───────── SHORT RECOMMENDED RECIPE LIST WIDGET ─────────

final DateTime _sponsoredHomeRecipeCreatedAt = DateTime(2026, 1, 1);

Widget _buildRecommendedRecipeCard({
  required BuildContext context,
  required Recipe recipe,
  required Map<String, dynamic> authorProfiles,
  required double sidePadding,
}) {
  final author = authorProfiles[recipe.authorId];
  return Padding(
    padding: EdgeInsets.symmetric(
      horizontal: sidePadding,
      vertical: AppSpacing.xs,
    ),
    child: RecipeCard(
      recipe: recipe,
      authorProfile: author is UserProfile ? author : null,
      onTap: () {
        context.push(RouteNames.recipeDetailPath(recipe.id));
      },
    ),
  );
}

Widget _buildSponsoredRecipeCard({
  required BuildContext context,
  required AppLocalizations t,
  required double sidePadding,
}) {
  final sponsoredRecipe = Recipe(
    id: 'sponsored_recipe_home_1',
    title: 'Kecap Bango Chicken Wings',
    description: 'Cita rasa manis gurih meresap dengan kedelai hitam pilihan.',
    authorId: 'bango_official',
    servings: 4,
    ingredients: const [],
    steps: const [],
    mainImageUrl: '',
    sourceType: 'sponsored',
    originalLanguage: 'en',
    createdAt: _sponsoredHomeRecipeCreatedAt,
  );

  const sponsoredAuthor = UserProfile(
    id: 'bango_official',
    username: 'bango_official',
    displayName: 'Kecap Bango',
    avatarUrl: '',
    subscriptionTier: SubscriptionTier.pro,
  );

  return Padding(
    padding: EdgeInsets.symmetric(
      horizontal: sidePadding,
      vertical: AppSpacing.xs,
    ),
    child: RecipeCard(
      recipe: sponsoredRecipe,
      authorProfile: sponsoredAuthor,
      onTap: () {
        AdaptiveDialog.show(
          context,
          title: t.homeSponsoredTitle,
          content: t.homeSponsoredMessage(sponsoredAuthor.displayName),
          actions: [
            AdaptiveDialogAction(
              onPressed: () => Navigator.pop(context),
              child: Text(t.cancel),
            ),
            AdaptiveDialogAction(
              isDefault: true,
              onPressed: () {
                Navigator.pop(context);
                context.push(RouteNames.billingPlansSettings);
              },
              child: Text(t.homeUpgradeNow),
            ),
          ],
        );
      },
      trailing: SleraBadge(
        label: t.homeSponsoredBadge,
        tone: SleraBadgeTone.primary,
        compact: true,
        showBorder: true,
      ),
    ),
  );
}

List<Widget> _buildShortRecipeRecommendationCards({
  required BuildContext context,
  required AppLocalizations t,
  required List<Recipe> recipes,
  required Map<String, dynamic> authorProfiles,
  required double sidePadding,
  required bool showAds,
}) {
  final cards = <Widget>[];
  for (int i = 0; i < recipes.length; i++) {
    cards.add(
      _buildRecommendedRecipeCard(
        context: context,
        recipe: recipes[i],
        authorProfiles: authorProfiles,
        sidePadding: sidePadding,
      ),
    );

    // Intersperse sponsored recipe at index 1 for free tier users when ads are enabled
    if (showAds && i == 0 && recipes.length > 1) {
      cards.add(
        _buildSponsoredRecipeCard(
          context: context,
          t: t,
          sidePadding: sidePadding,
        ),
      );
    }
  }
  return cards;
}

class SliverShortRecipeRecommendationWidget extends ConsumerWidget {
  const SliverShortRecipeRecommendationWidget({
    super.key,
    required this.recipes,
    required this.authorProfiles,
    this.sidePadding = AppSpacing.md,
  });

  final List<Recipe> recipes;
  final Map<String, dynamic> authorProfiles;
  final double sidePadding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final showAds = ref.watch(isFeatureEnabledProvider(AppFeature.ads));
    final hasSponsored = showAds && recipes.length > 1;
    final totalCards = recipes.length + (hasSponsored ? 1 : 0);

    return SliverList.builder(
      itemCount: totalCards + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return AdaptiveContentWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: sidePadding),
                  child: SleraSectionHeader(
                    title: t.recommendedRecipes,
                    actionLabel: t.seeMore,
                    onAction: () => context.push(RouteNames.search),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
            ),
          );
        }

        if (hasSponsored && index == 2) {
          return AdaptiveContentWidth(
            child: _buildSponsoredRecipeCard(
              context: context,
              t: t,
              sidePadding: sidePadding,
            ),
          );
        }

        final recipeIndex = (hasSponsored && index > 2) ? index - 2 : index - 1;
        return AdaptiveContentWidth(
          child: _buildRecommendedRecipeCard(
            context: context,
            recipe: recipes[recipeIndex],
            authorProfiles: authorProfiles,
            sidePadding: sidePadding,
          ),
        );
      },
    );
  }
}

class ShortRecipeRecommendationWidget extends ConsumerWidget {
  const ShortRecipeRecommendationWidget({
    super.key,
    required this.recipes,
    required this.authorProfiles,
    this.sidePadding = AppSpacing.md,
  });

  final List<Recipe> recipes;
  final Map<String, dynamic> authorProfiles;
  final double sidePadding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final showAds = ref.watch(isFeatureEnabledProvider(AppFeature.ads));
    final cards = _buildShortRecipeRecommendationCards(
      context: context,
      t: t,
      recipes: recipes,
      authorProfiles: authorProfiles,
      sidePadding: sidePadding,
      showAds: showAds,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: sidePadding),
          child: SleraSectionHeader(
            title: t.recommendedRecipes,
            actionLabel: t.seeMore,
            onAction: () => context.push(RouteNames.search),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        ...cards,
      ],
    );
  }
}
