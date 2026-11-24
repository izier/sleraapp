import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_economy_provider.dart';
import 'package:slera/features/pantry/presentation/widgets/subwidgets/household_food_economy_card.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/shopping/presentation/providers/shopping_list_provider.dart';
import 'package:slera/l10n/app_localizations.dart';

class FakeShoppingListController implements ShoppingListController {
  String? lastAddedName;

  @override
  Future<void> addItem({
    required String name,
    String quantity = '',
    String? category,
    String? storageType,
    double? price,
    String? currency,
    String? city,
    String? district,
    String? subdistrict,
    bool isChecked = false,
    String? ingredientId,
    bool? needsMapping,
    String? storeName,
    String? storeType,
    String? receiptId,
  }) async {
    lastAddedName = name;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockPersonalizationNotifier extends PersonalizationNotifier {
  @override
  Future<UserPersonalization> build() async => UserPersonalization.empty().copyWith(
        currency: 'IDR',
        region: 'Indonesia',
      );
}

void main() {
  group('HouseholdFoodEconomyCard Widget Tests', () {
    testWidgets('renders economy card with valuation, rescued metrics, and staples', (tester) async {
      const mockEconomy = HouseholdPantryEconomy(
        totalEstimatedValue: 325000.0,
        totalItemCount: 14,
        rescuedValue: 65000.0,
        rescuedServingsCount: 3,
        currency: 'IDR',
        riceStaple: StapleStockStatus(
          name: 'Rice',
          slug: 'rice',
          health: StapleHealth.secure,
          suggestedName: 'Beras',
          suggestedUnit: 'kg',
        ),
        eggStaple: StapleStockStatus(
          name: 'Eggs',
          slug: 'eggs',
          health: StapleHealth.low,
          suggestedName: 'Telur Ayam',
          suggestedUnit: 'butir',
        ),
        oilStaple: StapleStockStatus(
          name: 'Oil & Alliums',
          slug: 'cooking_base',
          health: StapleHealth.empty,
          suggestedName: 'Minyak Goreng',
          suggestedUnit: 'liter',
        ),
      );

      final fakeController = FakeShoppingListController();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            pantryEconomyProvider.overrideWithValue(mockEconomy),
            shoppingListControllerProvider.overrideWithValue(fakeController),
            personalizationProvider.overrideWith(() => MockPersonalizationNotifier()),
          ],
          child: MaterialApp(
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('id'),
            theme: ThemeData.light().copyWith(
              extensions: const [AppThemeExtension.light],
            ),
            home: const Scaffold(
              body: SingleChildScrollView(
                child: HouseholdFoodEconomyCard(),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Header
      expect(find.text('Ekonomi Pangan Dapur'), findsOneWidget);
      expect(find.text('14 bahan'), findsOneWidget);

      // Financial values
      expect(find.text('Estimasi Nilai Stok'), findsOneWidget);
      expect(find.textContaining('325.000'), findsOneWidget);
      expect(find.text('Uang Terselamatkan'), findsOneWidget);
      expect(find.textContaining('65.000'), findsOneWidget);
      expect(find.text('3 porsi terselamatkan'), findsOneWidget);

      // Staples
      expect(find.text('Bahan Pokok Vital'), findsOneWidget);
      expect(find.text('Beras'), findsOneWidget);
      expect(find.text('Aman'), findsOneWidget);
      expect(find.text('Telur'), findsOneWidget);
      expect(find.text('Menipis'), findsOneWidget);
      expect(find.text('Minyak & Bawang'), findsOneWidget);
      expect(find.text('+ Belanja'), findsOneWidget);

      // Tap "+ Belanja" on empty staple
      await tester.tap(find.text('+ Belanja'));
      await tester.pumpAndSettle();

      expect(fakeController.lastAddedName, 'Minyak Goreng');
    });
  });
}
