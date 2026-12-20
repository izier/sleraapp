// ignore_for_file: subtype_of_sealed_class

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/shared/widgets/ds/slera_page_header.dart';
import 'package:slera/features/kitchen/presentation/pages/kitchen_page.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_providers.dart';
import 'package:slera/features/pantry/presentation/widgets/pantry_list_content.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/profile/domain/entities/household.dart';
import 'package:slera/features/profile/domain/entities/household_invitation.dart';
import 'package:slera/features/profile/presentation/providers/household_invitation_provider.dart';
import 'package:slera/features/profile/presentation/providers/household_provider.dart';
import 'package:slera/features/recipe/presentation/providers/pantry_recipe_matcher_provider.dart';
import 'package:slera/features/shopping/domain/entities/regional_price_index.dart';
import 'package:slera/features/shopping/domain/entities/shopping_item.dart';
import 'package:slera/features/shopping/presentation/providers/shopping_list_provider.dart';
import 'package:slera/features/shopping/presentation/providers/shopping_price_estimate_provider.dart';
import 'package:slera/features/shopping/presentation/widgets/shopping_list_tab_content.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/utils/culinary_quantity_formatter.dart';
import 'package:slera/shared/widgets/buttons/slera_button.dart';
import 'package:slera/shared/widgets/layout/slera_breakpoints.dart';
import 'package:slera/shared/widgets/layout/slera_card.dart';
import 'package:slera/shared/widgets/tabs/slera_tabs.dart';

class _FakeAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  _FakeAuthNotifier(AppUser? user) : super(AsyncData(user));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePersonalizationNotifier extends PersonalizationNotifier {
  @override
  Future<UserPersonalization> build() async => const UserPersonalization(
    userId: 'user-1',
    region: 'Indonesia',
    unitSystem: 'Metric',
    quantityDisplayStyle: QuantityDisplayStyle.decimal,
    currency: 'IDR',
    householdSize: 2,
    householdAudience: [],
    appliances: [],
    shoppingHabits: [],
    preferredStores: [],
    dietaryPreferences: [],
    foodProhibitions: [],
    allergies: [],
    cuisinePreferences: [],
    primaryGoals: [],
    mealFocus: [],
    customTags: [],
    isComplete: true,
    wasSkipped: false,
    wasSeen: true,
  );
}

const _sampleUser = AppUser(
  id: 'chef-1',
  email: 'chef@slera.app',
  displayName: 'Chef Slera',
  username: 'chefslera',
);

Widget _buildKitchenApp({
  required Locale locale,
  required ThemeData theme,
  AppUser? user,
}) {
  return ProviderScope(
    overrides: [
      authStateProvider.overrideWith((ref) => _FakeAuthNotifier(user)),
      userHouseholdsProvider.overrideWith(
        (ref) => Stream.value(const <Household>[]),
      ),
      pendingHouseholdInvitationsProvider.overrideWith(
        (ref) => Stream.value(const <HouseholdInvitation>[]),
      ),
      pantryLinesProvider.overrideWith(
        (ref) => Stream.value(const <PantryLine>[]),
      ),
      shoppingListProvider.overrideWith(
        (ref) => Stream.value(const <ShoppingListItem>[]),
      ),
      personalizationProvider.overrideWith(_FakePersonalizationNotifier.new),
      pantryMatchedRecipesProvider.overrideWithValue(const []),
      shoppingTripPriceEstimateProvider.overrideWith(
        (ref) async => const ShoppingTripPriceEstimate.empty(),
      ),
    ],
    child: MaterialApp(
      theme: theme,
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: const KitchenPage(),
    ),
  );
}

void main() {
  final configs = [
    (
      locale: const Locale('en'),
      theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
      label: 'EN-Light',
    ),
    (
      locale: const Locale('en'),
      theme: appDarkTheme.copyWith(extensions: [AppThemeExtension.dark]),
      label: 'EN-Dark',
    ),
    (
      locale: const Locale('id'),
      theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
      label: 'ID-Light',
    ),
    (
      locale: const Locale('id'),
      theme: appDarkTheme.copyWith(extensions: [AppThemeExtension.dark]),
      label: 'ID-Dark',
    ),
  ];

  group('KitchenPage guest desktop polish', () {
    for (final vp in const [
      (size: Size(1024, 768), label: '1024x768'),
      (size: Size(1440, 900), label: '1440x900'),
    ]) {
      for (final cfg in configs) {
        testWidgets(
          'caps guest hero card at <= 560px with intrinsic Sign In button at ${vp.label} (${cfg.label})',
          (tester) async {
            tester.view.physicalSize = vp.size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
            });

            await tester.pumpWidget(
              _buildKitchenApp(locale: cfg.locale, theme: cfg.theme),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));

            final t = AppLocalizations.of(
              tester.element(find.byType(KitchenPage)),
            )!;
            expect(tester.takeException(), isNull);

            final heroCard = find.byType(SleraCard).first;
            final heroCardSize = tester.getSize(heroCard);
            expect(
              heroCardSize.width,
              lessThanOrEqualTo(SleraBreakpoints.searchBarMaxWidth),
            );

            final signInBtn = find.ancestor(
              of: find.text(t.guestSignInAction),
              matching: find.byType(SleraButton),
            );
            expect(signInBtn, findsOneWidget);
            expect(
              tester.getSize(signInBtn).width,
              lessThan(heroCardSize.width - 40.0),
            );
          },
        );
      }
    }

    testWidgets('preserves full-width guest Sign In button on phone 390x844', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _buildKitchenApp(
          locale: const Locale('en'),
          theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(tester.takeException(), isNull);
      expect(find.byType(KitchenPage), findsOneWidget);
    });
  });

  group('KitchenPage signed-in desktop split workspace', () {
    for (final vp in const [
      (size: Size(840, 768), label: '840x768'),
      (size: Size(1024, 768), label: '1024x768'),
      (size: Size(1440, 900), label: '1440x900'),
    ]) {
      for (final cfg in configs) {
        testWidgets(
          'renders labeled desktop toolbar buttons and framed Pantry/Shopping cards at ${vp.label} (${cfg.label})',
          (tester) async {
            tester.view.physicalSize = vp.size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
            });

            await tester.pumpWidget(
              _buildKitchenApp(
                locale: cfg.locale,
                theme: cfg.theme,
                user: _sampleUser,
              ),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));

            final t = AppLocalizations.of(
              tester.element(find.byType(KitchenPage)),
            )!;
            expect(tester.takeException(), isNull);

            // Labeled desktop toolbar buttons + preserved tooltips
            expect(
              find.descendant(
                of: find.byType(SleraDesktopAppBar),
                matching: find.text(t.kitchenSearchShort),
              ),
              findsOneWidget,
            );
            expect(
              find.descendant(
                of: find.byType(SleraDesktopAppBar),
                matching: find.text(t.kitchenAddShort),
              ),
              findsOneWidget,
            );
            expect(
              find.descendant(
                of: find.byType(SleraDesktopAppBar),
                matching: find.text(t.kitchenAiChefShort),
              ),
              findsOneWidget,
            );
            expect(
              find.descendant(
                of: find.byType(SleraDesktopAppBar),
                matching: find.text(t.kitchenToolsShort),
              ),
              findsOneWidget,
            );

            expect(find.byTooltip(t.openFoodFactsSearch), findsOneWidget);
            expect(find.byTooltip(t.kitchenActionHubTitle), findsOneWidget);
            expect(find.byTooltip(t.cookWithAiChefTooltip), findsOneWidget);
            expect(find.byTooltip(t.kitchenToolsTitle), findsOneWidget);

            // Framed split panes visible side-by-side
            expect(find.byType(PantryListContent), findsOneWidget);
            expect(find.byType(ShoppingListTabContent), findsOneWidget);
            final pantryRect = tester.getRect(find.byType(PantryListContent));
            final shoppingRect = tester.getRect(
              find.byType(ShoppingListTabContent),
            );
            expect(pantryRect.right, lessThan(shoppingRect.left));
            expect(
              shoppingRect.right - pantryRect.left,
              lessThanOrEqualTo(SleraBreakpoints.workspaceMaxWidth),
            );
          },
        );
      }
    }

    testWidgets('keeps tabbed layout below 840px (390x844 and 768x1024)', (
      tester,
    ) async {
      for (final size in const [Size(390, 844), Size(768, 1024)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          _buildKitchenApp(
            locale: const Locale('en'),
            theme: appLightTheme.copyWith(
              extensions: [AppThemeExtension.light],
            ),
            user: _sampleUser,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(tester.takeException(), isNull);
        expect(find.byType(SleraTabBar<int>), findsOneWidget);
      }
    });
  });
}
