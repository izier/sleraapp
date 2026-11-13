import 'package:cupertino_ui/cupertino_ui.dart';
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
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/inputs/unified_item_sheet.dart';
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
    final theme = Theme.of(context);
    final pantryAsync = ref.watch(pantryLinesProvider);
    final shoppingAsync = ref.watch(shoppingListProvider);
    final readyMatches = ref.watch(pantryMatchedRecipesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: widget.sidePadding),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    t.kitchenGlance,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_activeTab == 0 && readyMatches.isNotEmpty) ...[
                    const SizedBox(width: AppSpacing.xs),
                    InkWell(
                      onTap: () => context.go(RouteNames.kitchen),
                      borderRadius: AppRadius.pillRadius,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.15),
                          borderRadius: AppRadius.pillRadius,
                          border: Border.all(
                            color: AppColors.success.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              CupertinoIcons.flame_fill,
                              size: 10,
                              color: AppColors.success,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${readyMatches.length} ${t.readyToCookTitle}',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.success,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              TextButton(
                onPressed: () {
                  context.go(RouteNames.kitchen);
                },
                child: Text(t.seeMore),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: widget.sidePadding),
          child: SleraSubTabBar<int>(
            selectedValue: _activeTab,
            onChanged: (val) => setState(() => _activeTab = val),
            items: [
              SleraSubTabItem(
                value: 0,
                label: t.inStock,
                icon: CupertinoIcons.archivebox,
              ),
              SleraSubTabItem(
                value: 1,
                label: t.toBuy,
                icon: CupertinoIcons.cart,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 110,
          child: _activeTab == 0
              ? pantryAsync.when(
                  data: (lines) {
                    final sorted = List<PantryLine>.from(lines)
                      ..sort((a, b) {
                        if (a.expirationExpected == null) return 1;
                        if (b.expirationExpected == null) return -1;
                        return a.expirationExpected!.compareTo(
                          b.expirationExpected!,
                        );
                      });
                    return ListView.builder(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      padding: EdgeInsets.symmetric(
                        horizontal: widget.sidePadding,
                      ),
                      itemCount: sorted.length + 1,
                      itemBuilder: (context, index) {
                        if (index == sorted.length) {
                          return _buildAddCard(
                            context,
                            onTap: () => _addPantryItem(context, ref),
                          );
                        }
                        final item = sorted[index];
                        final isLowConfidence = item.effectiveConfidence < 0.5;
                        final daysLeft = item.expirationExpected
                            ?.difference(DateTime.now())
                            .inDays;

                        final Color statusOutlineColor;
                        final String? statusLabel;
                        final Color statusLabelColor;

                        if (daysLeft != null) {
                          if (daysLeft <= 0) {
                            statusOutlineColor = AppColors.error;
                            statusLabel = t.homeExpiredBadge;
                            statusLabelColor = AppColors.error;
                          } else if (daysLeft <= 2) {
                            statusOutlineColor = AppColors.warning;
                            statusLabel = t.homeDaysLeft(daysLeft);
                            statusLabelColor = AppColors.warning;
                          } else {
                            statusOutlineColor = AppColors.success;
                            statusLabel = t.homeDaysLeft(daysLeft);
                            statusLabelColor = AppColors.success;
                          }
                        } else {
                          statusOutlineColor = isLowConfidence
                              ? AppColors.warning
                              : AppColors.success.withValues(alpha: 0.4);
                          statusLabel = null;
                          statusLabelColor = AppColors.success;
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
                )
              : shoppingAsync.when(
                  data: (items) {
                    final personalization =
                        ref.watch(personalizationProvider).value ??
                        UserPersonalization.empty();
                    final activeItems =
                        items.where((i) => !i.isChecked).toList();
                    final checkedItems =
                        items.where((i) => i.isChecked).toList();
                    final displayItems = [...activeItems, ...checkedItems];

                    return ListView.builder(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      padding: EdgeInsets.symmetric(
                        horizontal: widget.sidePadding,
                      ),
                      itemCount: displayItems.length + 1,
                      itemBuilder: (context, index) {
                        if (index == displayItems.length) {
                          return _buildAddCard(
                            context,
                            onTap: () => _addShoppingItem(context, ref),
                          );
                        }
                        final item = displayItems[index];
                        final price = item.price;
                        final priceLabel = (price != null && price > 0)
                            ? formatShoppingCurrency(
                                price,
                                item.currency,
                                personalization,
                              )
                            : null;

                        final quantityText = _formatItemQuantity(
                          quantityValue:
                              item.quantityValue > 0 ? item.quantityValue : null,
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
                ),
        ),
      ],
    );
  }

  Widget _buildAddCard(BuildContext context, {required VoidCallback onTap}) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.cardRadius,
      child: Container(
        width: 100,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: appTheme.cardColor.withValues(alpha: 0.5),
          borderRadius: AppRadius.cardRadius,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CupertinoIcons.plus,
              color: theme.colorScheme.primary,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              t.add,
              style: AppTypography.caption1Emphasized.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
            .replaceAll(RegExp(r'0+$'), '')
            .replaceAll(RegExp(r'\.$'), '');
    final u = quantityUnit?.trim() ?? '';
    return u.isNotEmpty ? '$valStr $u' : valStr;
  }
  if (rawQuantity != null && rawQuantity.isNotEmpty) {
    final match =
        RegExp(r'^(\d+(?:\.\d+)?)\s*(.*)$').firstMatch(rawQuantity.trim());
    if (match != null) {
      final numVal = double.tryParse(match.group(1)!);
      if (numVal != null) {
        final valStr = (numVal % 1 == 0)
            ? numVal.toInt().toString()
            : numVal
                .toString()
                .replaceAll(RegExp(r'0+$'), '')
                .replaceAll(RegExp(r'\.$'), '');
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
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;

    final borderColor = statusOutlineColor ??
        (isChecked
            ? AppColors.success.withValues(alpha: 0.5)
            : theme.colorScheme.outlineVariant.withValues(alpha: 0.2));

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.cardRadius,
        child: Ink(
          width: 140,
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: appTheme.cardColor,
            borderRadius: AppRadius.cardRadius,
            border: Border.all(
              color: borderColor,
              width: statusOutlineColor != null ? 1.5 : 1.0,
            ),
          ),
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
                        decoration:
                            isChecked ? TextDecoration.lineThrough : null,
                        color: isChecked
                            ? theme.colorScheme.onSurfaceVariant
                                .withValues(alpha: 0.6)
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  if (isShopping) ...[
                    const SizedBox(width: 4),
                    Icon(
                      isChecked
                          ? CupertinoIcons.checkmark_circle_fill
                          : CupertinoIcons.circle,
                      size: 16,
                      color: isChecked
                          ? AppColors.success
                          : theme.colorScheme.onSurfaceVariant
                              .withValues(alpha: 0.4),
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
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (statusLabel != null) ...[
                    const SizedBox(width: 4),
                    Text(
                      statusLabel!,
                      style: AppTypography.caption1.copyWith(
                        color: statusLabelColor ?? AppColors.success,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ] else if (priceLabel != null && priceLabel!.isNotEmpty) ...[
                    const SizedBox(width: 4),
                    Text(
                      priceLabel!,
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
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
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;
    final plansAsync = ref.watch(cookingPlansProvider);
    final pantryLines = ref.watch(pantryLinesProvider).asData?.value ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: sidePadding),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                t.yourCookingPlan,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {
                  context.go(RouteNames.activity);
                },
                child: Text(t.seeMore),
              ),
            ],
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
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: appTheme.cardColor,
                    borderRadius: AppRadius.cardRadius,
                  ),
                  child: Center(
                    child: Text(
                      t.noMealsPlannedToday,
                      style: AppTypography.subheadline.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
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
                    padding: EdgeInsets.symmetric(
                      horizontal: sidePadding,
                    ),
                    child: Text(
                      t.todaySchedule,
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ...todayPlans.map(
                    (p) => Padding(
                      padding: EdgeInsets.symmetric(horizontal: sidePadding),
                      child: _buildPlannedRecipeRow(context, ref, p, pantryLines),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (unscheduledPlans.isNotEmpty) ...[
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: sidePadding,
                    ),
                    child: Text(
                      t.unscheduledShelf,
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  SizedBox(
                    height: 140,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      padding: EdgeInsets.symmetric(
                        horizontal: sidePadding,
                      ),
                      itemCount: unscheduledPlans.length,
                      itemBuilder: (context, index) {
                        final p = unscheduledPlans[index];
                        final missingCount = const RecipePantryMatcher()
                            .countMissing(p.recipe, pantryLines);

                        return Container(
                          width: 200,
                          margin: const EdgeInsets.only(right: AppSpacing.sm),
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: appTheme.cardColor,
                            borderRadius: AppRadius.cardRadius,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.recipe.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.bodyEmphasized,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    missingCount == 0
                                        ? 'Ready to cook (0 missing)'
                                        : 'Needs $missingCount ingredients',
                                    style: AppTypography.caption1.copyWith(
                                      color: missingCount == 0
                                          ? AppColors.success
                                          : theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.primary
                                          .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      p.type.toUpperCase(),
                                      style: AppTypography.caption1Emphasized
                                          .copyWith(
                                            color: theme.colorScheme.primary,
                                            fontSize: 9,
                                          ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      CupertinoIcons.play_circle_fill,
                                      color: AppColors.primary,
                                    ),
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
    List<PantryLine> pantryLines,
  ) {
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;
    final missingCount =
        const RecipePantryMatcher().countMissing(p.recipe, pantryLines);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: appTheme.cardColor,
        borderRadius: AppRadius.cardRadius,
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: appTheme.surfaceAltColor,
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadius.sm),
              ),
              image: p.recipe.mainImageUrl != null
                  ? DecorationImage(
                      image: NetworkImage(p.recipe.mainImageUrl!),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: p.recipe.mainImageUrl == null
                ? Icon(CupertinoIcons.doc_text, color: theme.colorScheme.onSurfaceVariant)
                : null,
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
                  style: AppTypography.bodyEmphasized,
                ),
                const SizedBox(height: 2),
                Text(
                  missingCount == 0
                      ? 'Ready to cook'
                      : 'Missing $missingCount items',
                  style: AppTypography.caption1.copyWith(
                    color: missingCount == 0
                        ? AppColors.success
                        : AppColors.warning,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(
              CupertinoIcons.play_circle_fill,
              color: AppColors.error,
              size: 32,
            ),
            onPressed: () {
              context.push(RouteNames.cooking, extra: p.recipe);
            },
          ),
        ],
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
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;
    final reelsAsync = ref.watch(videoPostsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: sidePadding),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                t.foodReels,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {
                  context.push(
                    RouteNames.videoFeed,
                    extra: {'initialIndex': 0},
                  );
                },
                child: Text(t.seeMore),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 180,
          child: reelsAsync.when(
            data: (reels) {
              if (reels.isEmpty) {
                return Center(
                  child: Text(
                    t.homeNoReelsFound,
                    style: AppTypography.caption1.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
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
                  return GestureDetector(
                    onTap: () {
                      context.push(
                        RouteNames.videoFeed,
                        extra: {
                          'biteId': reel.id,
                          'initialIndex': index,
                        },
                      );
                    },
                    child: Container(
                      width: 110,
                      margin: const EdgeInsets.only(right: AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: appTheme.cardColor,
                        borderRadius: AppRadius.cardRadius,
                      ),
                      child: ClipRRect(
                        borderRadius: AppRadius.cardRadius,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (reel.thumbnail.trim().isNotEmpty)
                              Image.network(
                                reel.thumbnail.trim(),
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Container(
                                  color: appTheme.cardColor,
                                ),
                              ),
                            Container(
                              decoration: const BoxDecoration(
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
                              child: Icon(
                                CupertinoIcons.play_fill,
                                color: AppColors.textSecondaryDark,
                                size: 32,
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
                                    style: AppTypography.caption1Emphasized
                                        .copyWith(
                                          color: AppColors.textOnDark,
                                          fontSize: 9,
                                        ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    reel.caption,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.caption1.copyWith(
                                      color: AppColors.textSecondaryDark,
                                      fontSize: 8,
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
                style: AppTypography.caption2.copyWith(color: AppColors.error),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ───────── SHORT RECOMMENDED RECIPE LIST WIDGET ─────────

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
    final theme = Theme.of(context);
    final showAds = ref.watch(isFeatureEnabledProvider(AppFeature.ads));

    final List<Widget> cards = [];
    for (int i = 0; i < recipes.length; i++) {
      cards.add(
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: sidePadding,
            vertical: AppSpacing.xs,
          ),
          child: RecipeCard(
            recipe: recipes[i],
            onTap: () {
              context.push(RouteNames.recipeDetailPath(recipes[i].id));
            },
          ),
        ),
      );

      // Intersperse sponsored recipe at index 1 for free tier users when ads are enabled
      if (showAds && i == 0 && recipes.length > 1) {
        final sponsoredRecipe = Recipe(
          id: 'sponsored_recipe_home_1',
          title: 'Kecap Bango Chicken Wings',
          description:
              'Cita rasa manis gurih meresap dengan kedelai hitam pilihan.',
          authorId: 'bango_official',
          servings: 4,
          ingredients: const [],
          steps: const [],
          mainImageUrl:
              'https://images.unsplash.com/photo-1596797038530-2c107229654b?w=400',
          sourceType: 'sponsored',
          originalLanguage: 'en',
          createdAt: DateTime.now(),
        );

        const sponsoredAuthor = UserProfile(
          id: 'bango_official',
          username: 'bango_official',
          displayName: 'Kecap Bango',
          avatarUrl:
              'https://images.unsplash.com/photo-1596797038530-2c107229654b?w=100',
          subscriptionTier: SubscriptionTier.pro,
        );

        cards.add(
          Padding(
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
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(
                    alpha: 0.25,
                  ),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: theme.colorScheme.primary,
                    width: 0.5,
                  ),
                ),
                child: Text(
                  t.homeSponsoredBadge,
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 8,
                  ),
                ),
              ),
            ),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: sidePadding),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                t.recommendedRecipes,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {
                  context.push(RouteNames.search);
                },
                child: Text(t.seeMore),
              ),
            ],
          ),
        ),
        ...cards,
      ],
    );
  }
}
