import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:slera/features/shopping/domain/entities/shopping_item.dart';
import 'package:slera/services/home_widget/kitchen_home_widget_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final Map<String, dynamic> savedWidgetData = {};

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('home_widget'), (call) async {
      if (call.method == 'saveWidgetData') {
        final id = call.arguments['id'] as String;
        final data = call.arguments['data'];
        savedWidgetData[id] = data;
        return true;
      }
      if (call.method == 'updateWidget') {
        return true;
      }
      if (call.method == 'setAppGroupId') {
        return true;
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('home_widget'), null);
    savedWidgetData.clear();
  });

  group('KitchenHomeWidgetService Tests', () {
    test('resolveRouteFromUri maps slera custom schemes accurately', () {
      expect(
        KitchenHomeWidgetService.resolveRouteFromUri(Uri.parse('slera://shopping')),
        equals('/kitchen/shopping'),
      );

      expect(
        KitchenHomeWidgetService.resolveRouteFromUri(Uri.parse('slera://pantry')),
        equals('/kitchen/pantry'),
      );

      expect(
        KitchenHomeWidgetService.resolveRouteFromUri(Uri.parse('slera://scan')),
        equals('/kitchen/pantry'),
      );

      expect(
        KitchenHomeWidgetService.resolveRouteFromUri(Uri.parse('slera://pantry_chef')),
        equals('/kitchen/pantry'),
      );

      expect(
        KitchenHomeWidgetService.resolveRouteFromUri(Uri.parse('slera://meal_plan')),
        equals('/kitchen'),
      );

      expect(
        KitchenHomeWidgetService.resolveRouteFromUri(Uri.parse('slera://cook?recipeId=rec_rendang_123')),
        equals('/recipe/rec_rendang_123'),
      );

      expect(
        KitchenHomeWidgetService.resolveRouteFromUri(Uri.parse('https://google.com')),
        isNull,
      );

      expect(
        KitchenHomeWidgetService.resolveRouteFromUri(null),
        isNull,
      );
    });

    test('updateShoppingWidget handles empty and populated lists without exceptions', () async {
      final items = [
        const ShoppingListItem(
          id: 's1',
          name: 'Eggs',
          quantity: '10 pcs',
          isChecked: false,
          category: 'Dairy & Eggs',
          pantrySynced: false,
          createdAt: 1000,
        ),
        const ShoppingListItem(
          id: 's2',
          name: 'Milk',
          quantity: '1L',
          isChecked: false,
          category: 'Dairy & Eggs',
          pantrySynced: false,
          createdAt: 1001,
        ),
        const ShoppingListItem(
          id: 's3',
          name: 'Garlic',
          quantity: '1 bulb',
          isChecked: false,
          category: 'Produce',
          pantrySynced: false,
          createdAt: 1002,
        ),
        const ShoppingListItem(
          id: 's4',
          name: 'Olive Oil',
          quantity: '500ml',
          isChecked: false,
          category: 'Pantry',
          pantrySynced: false,
          createdAt: 1003,
        ),
        const ShoppingListItem(
          id: 's5',
          name: 'Shallots',
          quantity: '200g',
          isChecked: false,
          category: 'Produce',
          pantrySynced: false,
          createdAt: 1004,
        ),
        const ShoppingListItem(
          id: 's6',
          name: 'Rice',
          quantity: '5kg',
          isChecked: false,
          category: 'Grains',
          pantrySynced: false,
          createdAt: 1005,
        ),
        const ShoppingListItem(
          id: 's7',
          name: 'Checked Item',
          quantity: '1',
          isChecked: true,
          category: 'Other',
          pantrySynced: false,
          createdAt: 1006,
        ),
      ];

      // Should execute cleanly
      await KitchenHomeWidgetService.updateShoppingWidget(items);

      expect(savedWidgetData[KitchenHomeWidgetService.keyShoppingCount], equals(6));
      expect(savedWidgetData[KitchenHomeWidgetService.keyShoppingItem1], contains('Eggs'));
      expect(savedWidgetData[KitchenHomeWidgetService.keyShoppingRemaining], equals('+1 more items'));
    });

    test('updatePantryWidget processes expiring and non-expiring pantry lines', () async {
      final now = DateTime.now();
      final lines = [
        PantryLine(
          id: 'p1',
          householdId: 'h1',
          ingredientId: 'tofu',
          displayName: 'Fresh Tofu',
          quantityValue: 1,
          quantityUnit: 'pack',
          unitFamily: UnitFamily.count,
          quantityConfidence: 0.9,
          identityConfidence: 0.9,
          expirationExpected: now.add(const Duration(days: 1)), // Expiring tomorrow
          lastEventAt: now,
          lastUpdatedAt: now,
        ),
        PantryLine(
          id: 'p2',
          householdId: 'h1',
          ingredientId: 'milk',
          displayName: 'Fresh Milk',
          quantityValue: 1,
          quantityUnit: 'L',
          unitFamily: UnitFamily.volume,
          quantityConfidence: 0.85,
          identityConfidence: 0.85,
          expirationExpected: now.add(const Duration(days: 2)), // Expiring in 2 days
          lastEventAt: now,
          lastUpdatedAt: now,
        ),
        PantryLine(
          id: 'p3',
          householdId: 'h1',
          ingredientId: 'canned_beans',
          displayName: 'Canned Beans',
          quantityValue: 2,
          quantityUnit: 'cans',
          unitFamily: UnitFamily.count,
          quantityConfidence: 0.95,
          identityConfidence: 0.95,
          expirationExpected: now.add(const Duration(days: 180)), // Stable
          lastEventAt: now,
          lastUpdatedAt: now,
        ),
      ];

      await KitchenHomeWidgetService.updatePantryWidget(lines);

      expect(savedWidgetData[KitchenHomeWidgetService.keyPantryInStockCount], equals(3));
      expect(savedWidgetData[KitchenHomeWidgetService.keyPantryExpiringCount], equals(2));
      expect(savedWidgetData[KitchenHomeWidgetService.keyPantryExpiring1], contains('Fresh Tofu'));
    });

    test('updateMealPlanWidget and updateAllWidgets serialize safely', () async {
      await KitchenHomeWidgetService.updateMealPlanWidget(
        lunchTitle: 'Chicken Curry',
        dinnerTitle: 'Tom Yum Soup',
        lunchRecipeId: 'curry_123',
        dinnerRecipeId: 'tomyum_456',
      );

      expect(savedWidgetData[KitchenHomeWidgetService.keyMealPlanLunch], equals('Chicken Curry'));
      expect(savedWidgetData[KitchenHomeWidgetService.keyMealPlanDinner], equals('Tom Yum Soup'));
      expect(savedWidgetData[KitchenHomeWidgetService.keyMealPlanLunchId], equals('curry_123'));

      await KitchenHomeWidgetService.updateAllWidgets(
        shoppingItems: const [
          ShoppingListItem(
            id: '1',
            name: 'Salt',
            quantity: '1 pack',
            isChecked: false,
            category: 'Spices',
            pantrySynced: false,
            createdAt: 1000,
          ),
        ],
        pantryLines: const [],
        lunchTitle: 'Fried Rice',
      );

      expect(savedWidgetData[KitchenHomeWidgetService.keyMealPlanLunch], equals('Fried Rice'));
      expect(savedWidgetData[KitchenHomeWidgetService.keyShoppingCount], equals(1));
    });

    test('isSupported evaluates platform availability correctly', () {
      // In Flutter test environment (non-web, defaultTargetPlatform android), isSupported is true
      expect(KitchenHomeWidgetService.isSupported, isTrue);
    });
  });
}
