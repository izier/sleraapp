import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../../features/pantry/domain/entities/pantry_line.dart';
import '../../features/shopping/domain/entities/shopping_item.dart';

class KitchenHomeWidgetService {
  KitchenHomeWidgetService._();

  static const String appGroupId = 'group.app.slera';

  // Android Widget Provider Class Names
  static const String shoppingWidgetProvider = 'SleraShoppingWidgetProvider';
  static const String pantryWidgetProvider = 'SleraPantryWidgetProvider';
  static const String mealPlanWidgetProvider = 'SleraMealPlanWidgetProvider';
  static const String quickActionsWidgetProvider = 'SleraQuickActionsWidgetProvider';

  // Keys - Shopping
  static const String keyShoppingCount = 'slera_shopping_count';
  static const String keyShoppingItem1 = 'slera_shopping_item_1';
  static const String keyShoppingItem2 = 'slera_shopping_item_2';
  static const String keyShoppingItem3 = 'slera_shopping_item_3';
  static const String keyShoppingItem4 = 'slera_shopping_item_4';
  static const String keyShoppingItem5 = 'slera_shopping_item_5';
  static const String keyShoppingRemaining = 'slera_shopping_remaining';

  // Keys - Pantry
  static const String keyPantryInStockCount = 'slera_pantry_in_stock_count';
  static const String keyPantryExpiringCount = 'slera_pantry_expiring_count';
  static const String keyPantryExpiring1 = 'slera_pantry_expiring_1';
  static const String keyPantryExpiring2 = 'slera_pantry_expiring_2';
  static const String keyPantryExpiring3 = 'slera_pantry_expiring_3';
  static const String keyPantryExpiringSummary = 'slera_pantry_expiring_summary';

  // Keys - Meal Plan
  static const String keyMealPlanLunch = 'slera_meal_plan_lunch';
  static const String keyMealPlanDinner = 'slera_meal_plan_dinner';
  static const String keyMealPlanLunchId = 'slera_meal_plan_lunch_id';
  static const String keyMealPlanDinnerId = 'slera_meal_plan_dinner_id';
  static const String keyMealPlanStatus = 'slera_meal_plan_status';

  // Common Keys
  static const String keyLastUpdated = 'slera_widget_last_updated';

  /// Home screen widgets are only supported on Android and iOS native mobile platforms.
  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> initialize() async {
    if (!isSupported) return;
    try {
      await HomeWidget.setAppGroupId(appGroupId);
    } catch (e) {
      debugPrint('[KitchenHomeWidgetService] init error: $e');
    }
  }

  static Future<void> updateShoppingWidget(List<ShoppingListItem> items) async {
    if (!isSupported) return;
    try {
      final unbought = items.where((i) => !i.isChecked).toList();
      final count = unbought.length;

      await HomeWidget.saveWidgetData<int>(keyShoppingCount, count);

      for (var i = 0; i < 5; i++) {
        final key = _shoppingItemKey(i + 1);
        if (i < unbought.length) {
          final item = unbought[i];
          final text = item.quantity.isNotEmpty
              ? '• ${item.name} (${item.quantity})'
              : '• ${item.name}';
          await HomeWidget.saveWidgetData<String>(key, text);
        } else {
          await HomeWidget.saveWidgetData<String>(key, '');
        }
      }

      final remaining = unbought.length > 5 ? '+${unbought.length - 5} more items' : '';
      await HomeWidget.saveWidgetData<String>(keyShoppingRemaining, remaining);
      await HomeWidget.saveWidgetData<String>(keyLastUpdated, _formatTimeNow());

      await HomeWidget.updateWidget(
        name: shoppingWidgetProvider,
        androidName: shoppingWidgetProvider,
      );
    } catch (e) {
      debugPrint('[KitchenHomeWidgetService] updateShoppingWidget error: $e');
    }
  }

  static Future<void> updatePantryWidget(List<PantryLine> lines) async {
    if (!isSupported) return;
    try {
      final inStock = lines.where((l) => l.identityConfidence >= 0.4 && l.quantityValue > 0).toList();
      final now = DateTime.now();

      final expiringLines = inStock.where((l) {
        if (l.expirationExpected == null) return false;
        final diffDays = l.expirationExpected!.difference(now).inDays;
        return diffDays >= 0 && diffDays <= 3;
      }).toList();

      await HomeWidget.saveWidgetData<int>(keyPantryInStockCount, inStock.length);
      await HomeWidget.saveWidgetData<int>(keyPantryExpiringCount, expiringLines.length);

      for (var i = 0; i < 3; i++) {
        final key = _pantryExpiringKey(i + 1);
        if (i < expiringLines.length) {
          final line = expiringLines[i];
          final days = line.expirationExpected!.difference(now).inDays;
          final expLabel = days == 0
              ? 'Today'
              : (days == 1 ? 'Tomorrow' : 'in ${days}d');
          await HomeWidget.saveWidgetData<String>(key, '⚠️ ${line.displayName} ($expLabel)');
        } else {
          await HomeWidget.saveWidgetData<String>(key, '');
        }
      }

      final summary = expiringLines.isEmpty
          ? 'All pantry items fresh ✓'
          : '${expiringLines.length} items need cooking soon!';
      await HomeWidget.saveWidgetData<String>(keyPantryExpiringSummary, summary);
      await HomeWidget.saveWidgetData<String>(keyLastUpdated, _formatTimeNow());

      await HomeWidget.updateWidget(
        name: pantryWidgetProvider,
        androidName: pantryWidgetProvider,
      );
    } catch (e) {
      debugPrint('[KitchenHomeWidgetService] updatePantryWidget error: $e');
    }
  }

  static Future<void> updateMealPlanWidget({
    String? lunchTitle,
    String? dinnerTitle,
    String? lunchRecipeId,
    String? dinnerRecipeId,
  }) async {
    if (!isSupported) return;
    try {
      await HomeWidget.saveWidgetData<String>(keyMealPlanLunch, lunchTitle ?? 'No lunch planned');
      await HomeWidget.saveWidgetData<String>(keyMealPlanDinner, dinnerTitle ?? 'No dinner planned');
      await HomeWidget.saveWidgetData<String>(keyMealPlanLunchId, lunchRecipeId ?? '');
      await HomeWidget.saveWidgetData<String>(keyMealPlanDinnerId, dinnerRecipeId ?? '');

      final status = (lunchTitle != null || dinnerTitle != null)
          ? 'Today\'s Cooking Ready'
          : 'Plan meals for today';
      await HomeWidget.saveWidgetData<String>(keyMealPlanStatus, status);
      await HomeWidget.saveWidgetData<String>(keyLastUpdated, _formatTimeNow());

      await HomeWidget.updateWidget(
        name: mealPlanWidgetProvider,
        androidName: mealPlanWidgetProvider,
      );
    } catch (e) {
      debugPrint('[KitchenHomeWidgetService] updateMealPlanWidget error: $e');
    }
  }

  static Future<void> updateQuickActionsWidget({
    required int shoppingCount,
    required int expiringCount,
  }) async {
    if (!isSupported) return;
    try {
      await HomeWidget.saveWidgetData<int>(keyShoppingCount, shoppingCount);
      await HomeWidget.saveWidgetData<int>(keyPantryExpiringCount, expiringCount);
      await HomeWidget.saveWidgetData<String>(keyLastUpdated, _formatTimeNow());

      await HomeWidget.updateWidget(
        name: quickActionsWidgetProvider,
        androidName: quickActionsWidgetProvider,
      );
    } catch (e) {
      debugPrint('[KitchenHomeWidgetService] updateQuickActionsWidget error: $e');
    }
  }

  static Future<void> updateAllWidgets({
    required List<ShoppingListItem> shoppingItems,
    required List<PantryLine> pantryLines,
    String? lunchTitle,
    String? dinnerTitle,
  }) async {
    if (!isSupported) return;
    await updateShoppingWidget(shoppingItems);
    await updatePantryWidget(pantryLines);
    await updateMealPlanWidget(lunchTitle: lunchTitle, dinnerTitle: dinnerTitle);

    final unboughtCount = shoppingItems.where((i) => !i.isChecked).length;
    final now = DateTime.now();
    final expiringCount = pantryLines.where((l) {
      if (l.expirationExpected == null) return false;
      final diff = l.expirationExpected!.difference(now).inDays;
      return diff >= 0 && diff <= 3;
    }).length;

    await updateQuickActionsWidget(
      shoppingCount: unboughtCount,
      expiringCount: expiringCount,
    );
  }

  static String? resolveRouteFromUri(Uri? uri) {
    if (uri == null) return null;
    if (uri.scheme != 'slera') return null;

    final host = uri.host.toLowerCase();
    switch (host) {
      case 'shopping':
        return '/kitchen/shopping';
      case 'pantry':
      case 'scan':
      case 'pantry_chef':
        return '/kitchen/pantry';
      case 'meal_plan':
        return '/kitchen';
      case 'cook':
        final recipeId = uri.queryParameters['recipeId'];
        if (recipeId != null && recipeId.isNotEmpty) {
          return '/recipe/$recipeId';
        }
        return '/kitchen';
      default:
        return null;
    }
  }

  static String _shoppingItemKey(int index) => switch (index) {
        1 => keyShoppingItem1,
        2 => keyShoppingItem2,
        3 => keyShoppingItem3,
        4 => keyShoppingItem4,
        _ => keyShoppingItem5,
      };

  static String _pantryExpiringKey(int index) => switch (index) {
        1 => keyPantryExpiring1,
        2 => keyPantryExpiring2,
        _ => keyPantryExpiring3,
      };

  static String _formatTimeNow() {
    final now = DateTime.now();
    final hour = now.hour.toString().padLeft(2, '0');
    final min = now.minute.toString().padLeft(2, '0');
    return '$hour:$min';
  }
}
