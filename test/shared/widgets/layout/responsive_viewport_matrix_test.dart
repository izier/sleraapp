// ignore_for_file: subtype_of_sealed_class

import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoIcons, GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/shell/pages/app_shell.dart';
import 'package:slera/app/shell/widgets/floating_nav_bar.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/app/theme/tokens/app_colors.dart';
import 'package:slera/app/theme/tokens/app_icons.dart';
import 'package:slera/shared/widgets/ds/slera_page_header.dart';
import 'package:slera/core/feature_flags/app_features.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/core/monetization/ai_credit_snapshot_provider.dart';
import 'package:slera/features/activity/presentation/pages/activity_page.dart';
import 'package:slera/features/activity/presentation/pages/activity_stats_page.dart';
import 'package:slera/features/activity/presentation/providers/activity_provider.dart';
import 'package:slera/features/activity/presentation/providers/notification_provider.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/pages/auth_page.dart';
import 'package:slera/features/auth/presentation/pages/landing_page.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/chat/domain/entities/chat_message.dart';
import 'package:slera/features/chat/presentation/pages/chat_page.dart';
import 'package:slera/features/chat/presentation/pages/chat_room_page.dart';
import 'package:slera/features/chat/presentation/providers/chat_provider.dart';
import 'package:slera/features/chat/presentation/widgets/voice_note_recorder_widget.dart';
import 'package:slera/features/collections/domain/entities/slera_collection.dart';
import 'package:slera/features/collections/presentation/providers/collections_provider.dart';
import 'package:slera/features/cooking/presentation/pages/cooking_mode_page.dart';
import 'package:slera/features/cooking/presentation/providers/cooking_provider.dart';
import 'package:slera/features/cooking/presentation/widgets/cooking_pip_overlay.dart';
import 'package:slera/features/home/presentation/pages/home_page.dart';
import 'package:slera/features/home/presentation/providers/home_filter_provider.dart';
import 'package:slera/features/home/presentation/widgets/recipe_card.dart';
import 'package:slera/features/kitchen/presentation/pages/kitchen_page.dart';
import 'package:slera/features/kitchen/presentation/widgets/kitchen_action_hub_sheet.dart';
import 'package:slera/features/lists/presentation/providers/lists_provider.dart';
import 'package:slera/features/meal_planning/domain/entities/meal_plan_entry.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_economy_provider.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_providers.dart';
import 'package:slera/features/pantry/presentation/providers/zero_waste_expiry_provider.dart';
import 'package:slera/features/pantry/presentation/widgets/pantry_list_content.dart';
import 'package:slera/features/pantry/presentation/widgets/subwidgets/pantry_leftovers_shelf.dart';
import 'package:slera/features/pantry/presentation/widgets/zero_waste_expiry_banner.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/plates/domain/entities/plate_post.dart';
import 'package:slera/features/plates/presentation/providers/plate_providers.dart';
import 'package:slera/features/plates/presentation/widgets/plate_feed_card.dart';
import 'package:slera/features/profile/domain/entities/household.dart';
import 'package:slera/features/profile/domain/entities/household_invitation.dart';
import 'package:slera/features/profile/domain/entities/user_profile.dart';
import 'package:slera/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:slera/features/profile/presentation/pages/profile_page.dart';
import 'package:slera/features/profile/presentation/pages/saved_recipes_page.dart';
import 'package:slera/features/profile/presentation/pages/settings_detail_pages.dart';
import 'package:slera/features/profile/presentation/providers/household_invitation_provider.dart';
import 'package:slera/features/profile/presentation/providers/household_provider.dart';
import 'package:slera/features/profile/presentation/providers/social_provider.dart';
import 'package:slera/features/profile/presentation/widgets/profile_collection_highlights.dart';
import 'package:slera/features/profile/presentation/widgets/profile_header.dart';
import 'package:slera/features/profile/presentation/widgets/profile_saved_recipes_tab.dart';
import 'package:slera/features/recipe/data/services/public_variation_service.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/recipe_rating.dart';
import 'package:slera/features/recipe/domain/entities/step.dart' as recipe_step;
import 'package:slera/features/recipe/domain/services/recipe_pantry_matcher.dart';
import 'package:slera/features/recipe/domain/services/variation_goal_catalog.dart';
import 'package:slera/features/recipe/presentation/pages/recipe_detail_page.dart';
import 'package:slera/features/recipe/presentation/providers/pantry_recipe_matcher_provider.dart';
import 'package:slera/features/recipe/presentation/providers/recipe_cost_provider.dart';
import 'package:slera/features/recipe/presentation/providers/recipe_provider.dart';
import 'package:slera/features/recipe/presentation/widgets/variation_selection_sheet.dart';
import 'package:slera/features/recipe_parser/domain/entities/recipe_import_job.dart';
import 'package:slera/features/recipe_parser/presentation/providers/recipe_parser_provider.dart';
import 'package:slera/features/recipe_parser/presentation/widgets/recipe_import_sheet.dart';
import 'package:slera/features/search/presentation/pages/search_page.dart';
import 'package:slera/features/shopping/domain/entities/regional_price_index.dart';
import 'package:slera/features/shopping/domain/entities/shopping_item.dart';
import 'package:slera/features/shopping/presentation/providers/shopping_list_provider.dart';
import 'package:slera/features/shopping/presentation/providers/shopping_price_estimate_provider.dart';
import 'package:slera/features/shopping/presentation/widgets/shopping_list_tab_content.dart';
import 'package:slera/features/social/domain/entities/slera_repost.dart';
import 'package:slera/features/social/presentation/providers/cooking_plans_provider.dart';
import 'package:slera/features/social/presentation/providers/repost_provider.dart';
import 'package:slera/features/social/presentation/providers/social_actions_provider.dart';
import 'package:slera/features/splash/presentation/pages/splash_page.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/services/feature_flags/feature_flag_service.dart';
import 'package:slera/shared/providers/app_settings_provider.dart';
import 'package:slera/shared/utils/culinary_quantity_formatter.dart';
import 'package:slera/shared/widgets/buttons/slera_button.dart';
import 'package:slera/shared/widgets/buttons/slera_filter_chip.dart';
import 'package:slera/shared/widgets/inputs/app_search_bar.dart';
import 'package:slera/shared/widgets/layout/adaptive_app_bar.dart';
import 'package:slera/shared/widgets/layout/adaptive_content_width.dart';
import 'package:slera/shared/widgets/layout/adaptive_navigation_scaffold.dart';
import 'package:slera/shared/widgets/layout/slera_bottom_action_bar.dart';
import 'package:slera/shared/widgets/layout/slera_breakpoints.dart';
import 'package:slera/shared/widgets/layout/slera_card.dart';
import 'package:slera/shared/widgets/list_items/ingredient_status_card.dart';
import 'package:slera/shared/widgets/modals/adaptive_dialog.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:slera/shared/widgets/modals/create_content_sheet.dart';
import 'package:slera/shared/widgets/modals/slera_text_input_dialog.dart';
import 'package:slera/shared/widgets/tabs/slera_tabs.dart';

const _canonicalViewports = <({Size size, String label, SleraScreenClass cls})>[
  (size: Size(320, 568), label: '320x568', cls: SleraScreenClass.mini),
  (size: Size(390, 844), label: '390x844', cls: SleraScreenClass.compact),
  (size: Size(768, 1024), label: '768x1024', cls: SleraScreenClass.medium),
  (size: Size(1024, 768), label: '1024x768', cls: SleraScreenClass.expanded),
  (size: Size(1440, 900), label: '1440x900', cls: SleraScreenClass.large),
];

List<({Locale locale, ThemeData theme, String label})> _localeThemeConfigs() => [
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

class _FakeAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  _FakeAuthNotifier(AppUser? user) : super(AsyncData(user));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSignInNotifier extends StateNotifier<AsyncValue<void>>
    with Fake
    implements SignInNotifier {
  _FakeSignInNotifier() : super(const AsyncData(null));
}

class _FakeAppSettingsNotifier extends AppSettingsNotifier {
  _FakeAppSettingsNotifier(this._locale);

  final Locale _locale;

  @override
  AppSettingsState build() {
    return AppSettingsState(
      themeMode: ThemeMode.light,
      locale: _locale,
      voiceGuideEnabled: true,
      voiceAutoReadNextStep: true,
      voiceConfirmActions: true,
      voiceTimerAnnouncements: true,
      voiceLanguageCode: _locale.languageCode,
      voiceSpeechRate: 1.0,
      notifyRecommendations: true,
      notifyPantryExpiry: true,
      notifySocial: true,
      notifyCookingTimers: true,
    );
  }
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

class _FakeCookingNotifier extends StateNotifier<CookingState>
    with Fake
    implements CookingNotifier {
  _FakeCookingNotifier(super.initialState);

  @override
  void startCooking(Recipe recipe, {bool resetIfCompleted = false}) {}
}

class _FakeChatController extends Fake implements ChatController {
  @override
  Future<void> markAsRead(String roomId) async {}

  @override
  Future<void> setTypingStatus({
    required String roomId,
    required bool isTyping,
  }) async {}
}

class _FakeRecipeController extends RecipeController {
  @override
  FutureOr<Recipe?> build() => null;

  @override
  Future<void> load(String id) async {}
}

class _FakeRecipeCostController extends StateNotifier<RecipeCostState>
    with Fake
    implements RecipeCostController {
  _FakeRecipeCostController() : super(const RecipeCostState());
}

class _FakeRecipeParserController extends RecipeParserController {
  _FakeRecipeParserController([this._job]);

  final RecipeImportJob? _job;

  @override
  Future<RecipeImportJob?> build() async => _job;
}

Recipe _sampleRecipe() => Recipe(
  id: 'matrix-recipe-1',
  title: 'Ayam Bakar Madu & Sambal Terasi',
  description: 'Caramelized honey grilled chicken with spicy chili relish',
  ingredients: const [
    Ingredient(
      id: 'ing-1',
      name: 'chicken thighs',
      displayName: '500 g chicken thighs',
      quantity: 500,
      unit: 'g',
      ingredientId: 'chicken-thighs',
    ),
    Ingredient(
      id: 'ing-2',
      name: 'honey',
      displayName: '3 tbsp honey',
      quantity: 3,
      unit: 'tbsp',
      ingredientId: 'honey',
    ),
  ],
  steps: const [
    recipe_step.Step(
      index: 0,
      instruction: 'Marinate chicken in spiced honey glaze for 20 minutes.',
      timers: [1200],
    ),
    recipe_step.Step(
      index: 1,
      instruction: 'Grill until lightly charred and glossy.',
      timers: [600],
    ),
  ],
  authorId: 'chef-1',
  createdAt: DateTime(2026, 1, 1),
  servings: 2,
  sourceType: 'manual',
  originalLanguage: 'id',
  visibility: 'public',
  ratingAverage: 4.8,
  ratingCount: 24,
  tags: const ['Dinner', 'High-Protein', 'Grill'],
);

PlatePost _samplePlate() => PlatePost(
  id: 'matrix-plate-1',
  userId: 'chef-1',
  authorName: 'Chef Raka Pratama',
  recipeId: 'matrix-recipe-1',
  recipeTitle: 'Ayam Bakar Madu',
  caption: 'Came out super tender on the grill tonight!',
  tweakNote: 'Added extra lime zest at the end',
  rating: 5.0,
  likeCount: 18,
  commentsCount: 4,
  repostsCount: 2,
  createdAt: DateTime(2026, 1, 2),
);

AppUser _sampleUser() => const AppUser(
  id: 'chef-1',
  email: 'chef@slera.app',
  displayName: 'Chef Raka Pratama',
  username: 'chefraka',
  bio: 'Home cook exploring Indonesian & Mediterranean comfort dishes.',
);

UserProfile _sampleProfile() => const UserProfile(
  id: 'chef-1',
  username: 'chefraka',
  displayName: 'Chef Raka Pratama',
);

Future<void> _runWithViewport(
  WidgetTester tester, {
  required Size size,
  required Future<void> Function() body,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;

  try {
    await body();
  } finally {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  }
}

Widget _materialShell({
  required Locale locale,
  required ThemeData theme,
  required Widget home,
  List<dynamic> overrides = const [],
  Widget Function(BuildContext, Widget?)? builder,
}) {
  return ProviderScope(
    key: UniqueKey(),
    overrides: overrides.cast(),
    child: MaterialApp(
      key: UniqueKey(),
      theme: theme,
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      builder: builder,
      home: home,
    ),
  );
}

void main() {
  setUpAll(() {
    HttpOverrides.global = _MockHttpOverrides();
  });

  group('Wave L1 Responsive Foundations (5 viewports x EN/ID x Light/Dark)', () {
    for (final vp in _canonicalViewports) {
      for (final cfg in _localeThemeConfigs()) {
        testWidgets(
          'Modals & layout foundations stay overflow-free and bounded at ${vp.label} (${cfg.label})',
          (tester) async {
            await _runWithViewport(
              tester,
              size: vp.size,
              body: () async {
                expect(SleraBreakpoints.classifyWidth(vp.size.width), vp.cls);

                late BuildContext hostContext;
                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    home: AdaptiveNavigationScaffold(
                      currentIndex: 0,
                      onDestinationSelected: (_) {},
                      destinations: const [
                        AdaptiveNavigationDestination(
                          icon: Icon(CupertinoIcons.house),
                          selectedIcon: Icon(CupertinoIcons.house_fill),
                          label: 'Home',
                        ),
                        AdaptiveNavigationDestination(
                          icon: Icon(CupertinoIcons.archivebox),
                          selectedIcon: Icon(CupertinoIcons.archivebox_fill),
                          label: 'Kitchen',
                        ),
                        AdaptiveNavigationDestination(
                          icon: Icon(CupertinoIcons.person),
                          selectedIcon: Icon(CupertinoIcons.person_fill),
                          label: 'Profile',
                        ),
                      ],
                      body: Scaffold(
                        appBar: const AdaptiveAppBar(
                          title: 'Slera Kitchen Workspace Title',
                        ),
                        bottomNavigationBar: vp.cls.isPhone
                            ? FloatingNavBar(
                                currentIndex: 0,
                                onTap: (_) {},
                                onSearchTap: () {},
                                items: const [
                                  BottomNavigationBarItem(
                                    icon: Icon(CupertinoIcons.house),
                                    label: 'Home',
                                  ),
                                  BottomNavigationBarItem(
                                    icon: Icon(CupertinoIcons.archivebox),
                                    label: 'Kitchen',
                                  ),
                                  BottomNavigationBarItem(
                                    icon: Icon(CupertinoIcons.person),
                                    label: 'Profile',
                                  ),
                                ],
                              )
                            : null,
                        body: Builder(
                          builder: (context) {
                            hostContext = context;
                            return AdaptiveContentWidth(
                              child: SizedBox(
                                key: const Key('bounded-shell-content'),
                                width: double.infinity,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ElevatedButton(
                                      onPressed: () {
                                        AppBottomSheet.show<void>(
                                          context: context,
                                          title: cfg.locale.languageCode == 'id'
                                              ? 'Bagikan Resep Favorit Anda'
                                              : 'Share Your Favorite Recipe',
                                          child: const Text(
                                            'Responsive sheet content that wraps cleanly across mini phones and wide desktops.',
                                          ),
                                        );
                                      },
                                      child: const Text('Open Sheet'),
                                    ),
                                    ElevatedButton(
                                      onPressed: () {
                                        AdaptiveDialog.showConfirmation(
                                          context: context,
                                          title: cfg.locale.languageCode == 'id'
                                              ? 'Hapus Dapur Bersama?'
                                              : 'Delete Shared Kitchen?',
                                          message:
                                              'Members will no longer have access to shared pantry items.',
                                          cancelText:
                                              cfg.locale.languageCode == 'id'
                                              ? 'Batal'
                                              : 'Cancel',
                                          confirmText:
                                              cfg.locale.languageCode == 'id'
                                              ? 'Hapus Dapur'
                                              : 'Delete Kitchen',
                                          isDestructive: true,
                                        );
                                      },
                                      child: const Text('Open Dialog'),
                                    ),
                                    ElevatedButton(
                                      onPressed: () {
                                        showSleraTextInputDialog(
                                          context,
                                          title: cfg.locale.languageCode == 'id'
                                              ? 'Buat Dapur Baru'
                                              : 'Create New Kitchen',
                                          hintText: 'Weekend Kitchen',
                                          cancelLabel:
                                              cfg.locale.languageCode == 'id'
                                              ? 'Batal'
                                              : 'Cancel',
                                          confirmLabel:
                                              cfg.locale.languageCode == 'id'
                                              ? 'Buat Baru'
                                              : 'Create New',
                                        );
                                      },
                                      child: const Text('Open Input Dialog'),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                );
                await tester.pumpAndSettle();

                // Verify Navigation & AdaptiveContentWidth bounds.
                if (vp.cls.isPhone) {
                  expect(find.byType(FloatingNavBar), findsOneWidget);
                  expect(
                    FloatingNavBar.totalHeight(hostContext),
                    greaterThan(0),
                  );
                } else {
                  expect(find.byType(NavigationRail), findsOneWidget);
                  expect(FloatingNavBar.totalHeight(hostContext), 0);
                }

                final contentWidth = tester
                    .getSize(find.byKey(const Key('bounded-shell-content')))
                    .width;
                if (vp.cls.isMediumUp) {
                  expect(
                    contentWidth,
                    lessThanOrEqualTo(
                      SleraBreakpoints.contentMaxWidthForWidth(vp.size.width),
                    ),
                  );
                }

                // Verify AppBottomSheet maxWidth <= 600 on medium+.
                await tester.tap(find.text('Open Sheet'));
                await tester.pumpAndSettle();
                final sheetSize = tester.getSize(find.byType(AppBottomSheet));
                if (vp.cls.isMediumUp) {
                  expect(
                    sheetSize.width,
                    lessThanOrEqualTo(SleraBreakpoints.bottomSheetMaxWidth),
                  );
                } else {
                  expect(sheetSize.width, lessThanOrEqualTo(vp.size.width));
                }
                Navigator.of(hostContext, rootNavigator: true).pop();
                await tester.pumpAndSettle();

                // Verify AdaptiveDialog maxWidth <= 440 on medium+.
                await tester.tap(find.text('Open Dialog'));
                await tester.pumpAndSettle();
                final dialogSurface = find
                    .descendant(
                      of: find.byType(Dialog),
                      matching: find.byType(Material),
                    )
                    .first;
                expect(
                  tester.getSize(dialogSurface).width,
                  lessThanOrEqualTo(SleraBreakpoints.dialogMaxWidth),
                );
                Navigator.of(hostContext, rootNavigator: true).pop();
                await tester.pumpAndSettle();

                // Verify showSleraTextInputDialog maxWidth <= 440 on medium+.
                await tester.tap(find.text('Open Input Dialog'));
                await tester.pumpAndSettle();
                final inputDialogSurface = find
                    .descendant(
                      of: find.byType(Dialog),
                      matching: find.byType(Material),
                    )
                    .first;
                expect(
                  tester.getSize(inputDialogSurface).width,
                  lessThanOrEqualTo(SleraBreakpoints.dialogMaxWidth),
                );
                Navigator.of(hostContext, rootNavigator: true).pop();
                await tester.pumpAndSettle();

                expect(tester.takeException(), isNull);
              },
            );
          },
        );
      }
    }
  });

  group('Wave L2 Pages (5 viewports x EN/ID x Light/Dark)', () {
    for (final vp in _canonicalViewports) {
      for (final cfg in _localeThemeConfigs()) {
        testWidgets(
          'SplashPage, ActivityStatsPage, and SavedRecipesPage render cleanly at ${vp.label} (${cfg.label})',
          (tester) async {
            await _runWithViewport(
              tester,
              size: vp.size,
              body: () async {
                // 1. SplashPage
                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    home: const SplashPage(),
                  ),
                );
                await tester.pump();
                expect(find.byType(SplashPage), findsOneWidget);

                // 2. ActivityStatsPage (guest empty state)
                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    overrides: [
                      authStateProvider.overrideWith(
                        (ref) => _FakeAuthNotifier(null),
                      ),
                    ],
                    home: const ActivityStatsPage(),
                  ),
                );
                await tester.pump();
                await tester.pump(const Duration(milliseconds: 50));
                expect(find.byType(ActivityStatsPage), findsOneWidget);

                // 3. SavedRecipesPage (with sample saved recipe)
                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    overrides: [
                      authStateProvider.overrideWith(
                        (ref) => _FakeAuthNotifier(_sampleUser()),
                      ),
                      personalizationProvider.overrideWith(
                        _FakePersonalizationNotifier.new,
                      ),
                      pantryMatchIndexProvider.overrideWithValue(
                        PantryMatchIndex.fromPantry(const []),
                      ),
                      userSavedRecipeIdsProvider.overrideWith(
                        (ref) => Stream.value(const <String>{}),
                      ),
                      homeSavedAndImportedRecipesProvider.overrideWithValue(
                        AsyncData([_sampleRecipe()]),
                      ),
                    ],
                    home: const SavedRecipesPage(),
                  ),
                );
                await tester.pump();
                await tester.pump(const Duration(milliseconds: 50));
                expect(find.byType(SavedRecipesPage), findsOneWidget);

                expect(tester.takeException(), isNull);
              },
            );
          },
        );
      }
    }
  });

  group('Wave L3 Pages, Cards, Cooking & PiP (5 viewports x EN/ID x Light/Dark)', () {
    for (final vp in _canonicalViewports) {
      for (final cfg in _localeThemeConfigs()) {
        testWidgets(
          'LandingPage renders cleanly at ${vp.label} (${cfg.label})',
          (tester) async {
            await _runWithViewport(
              tester,
              size: vp.size,
              body: () async {
                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    overrides: [
                      appSettingsProvider.overrideWith(
                        () => _FakeAppSettingsNotifier(cfg.locale),
                      ),
                    ],
                    home: const LandingPage(),
                  ),
                );
                await tester.pumpAndSettle();
                expect(find.byType(LandingPage), findsOneWidget);
                expect(tester.takeException(), isNull);
              },
            );
          },
        );

        testWidgets(
          'AuthPage renders cleanly at ${vp.label} (${cfg.label})',
          (tester) async {
            await _runWithViewport(
              tester,
              size: vp.size,
              body: () async {
                final authRouter = GoRouter(
                  initialLocation: '/auth',
                  routes: [
                    GoRoute(
                      path: '/auth',
                      builder: (_, _) => const AuthPage(),
                    ),
                  ],
                );
                addTearDown(authRouter.dispose);
                await tester.pumpWidget(
                  ProviderScope(
                    key: UniqueKey(),
                    overrides: [
                      appSettingsProvider.overrideWith(
                        () => _FakeAppSettingsNotifier(cfg.locale),
                      ),
                      authStateProvider.overrideWith(
                        (ref) => _FakeAuthNotifier(null),
                      ),
                      signInStateProvider.overrideWith(
                        (ref) => _FakeSignInNotifier(),
                      ),
                    ],
                    child: MaterialApp.router(
                      key: UniqueKey(),
                      theme: cfg.theme,
                      locale: cfg.locale,
                      localizationsDelegates: const [
                        AppLocalizations.delegate,
                        GlobalMaterialLocalizations.delegate,
                        GlobalWidgetsLocalizations.delegate,
                        GlobalCupertinoLocalizations.delegate,
                      ],
                      supportedLocales: AppLocalizations.supportedLocales,
                      routerConfig: authRouter,
                    ),
                  ),
                );
                await tester.pump();
                await tester.pump(const Duration(milliseconds: 50));
                expect(find.byType(AuthPage), findsOneWidget);
                expect(tester.takeException(), isNull);
              },
            );
          },
        );

        testWidgets(
          'Cards, ProfileHeader, and PreferencesSettingsPage render cleanly at ${vp.label} (${cfg.label})',
          (tester) async {
            await _runWithViewport(
              tester,
              size: vp.size,
              body: () async {
                final recipe = _sampleRecipe();
                final plate = _samplePlate();
                final user = _sampleUser();
                final profile = _sampleProfile();

                // 1. RecipeCard (standard & expanded) + PlateFeedCard + IngredientStatusCard + ProfileHeader
                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    overrides: [
                      authStateProvider.overrideWith(
                        (ref) => _FakeAuthNotifier(user),
                      ),
                      personalizationProvider.overrideWith(
                        _FakePersonalizationNotifier.new,
                      ),
                      pantryMatchIndexProvider.overrideWithValue(
                        PantryMatchIndex.fromPantry(const []),
                      ),
                      userSavedRecipeIdsProvider.overrideWith(
                        (ref) => Stream.value(const <String>{}),
                      ),
                      recipeSocialOverridesProvider.overrideWith(
                        () => RecipeSocialOverridesNotifier(),
                      ),
                      isItemRepostedProvider.overrideWith(
                        (ref, id) => Stream.value(false),
                      ),
                      plateLikedByMeProvider.overrideWith(
                        (ref, id) => Stream.value(false),
                      ),
                      userSavedPostIdsProvider.overrideWith(
                        (ref) => Stream.value(const <String>{}),
                      ),
                      userStatsProvider('chef-1').overrideWithValue(
                        const AsyncData((followers: 42, following: 19)),
                      ),
                    ],
                    home: Scaffold(
                      body: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: AdaptiveContentWidth(
                          maxWidth: 760,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ProfileHeader(user: user, recipeCount: 12),
                              const SizedBox(height: 16),
                              RecipeCard(
                                recipe: recipe,
                                authorProfile: profile,
                              ),
                              const SizedBox(height: 16),
                              RecipeCard(
                                recipe: recipe,
                                expanded: true,
                                authorProfile: profile,
                              ),
                              const SizedBox(height: 16),
                              PlateFeedCard(plate: plate),
                              const SizedBox(height: 16),
                              IngredientStatusCard(
                                title: 'Ayam Kampung Segar Organik',
                                subtitle: '500 g • In Fridge',
                                appIcon: AppIcons.pantry,
                                statusLabel:
                                    cfg.locale.languageCode == 'id'
                                    ? 'Tersedia'
                                    : 'In Stock',
                                statusColor: AppColors.primary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
                await tester.pump();
                await tester.pump(const Duration(milliseconds: 50));
                expect(find.byType(RecipeCard), findsNWidgets(2));
                expect(find.byType(PlateFeedCard), findsOneWidget);
                expect(find.byType(IngredientStatusCard), findsOneWidget);
                expect(find.byType(ProfileHeader), findsOneWidget);

                // 2. PreferencesSettingsPage (SettingsDetailScaffold)
                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    overrides: [
                      appSettingsProvider.overrideWith(
                        () => _FakeAppSettingsNotifier(cfg.locale),
                      ),
                    ],
                    home: const PreferencesSettingsPage(),
                  ),
                );
                await tester.pump();
                await tester.pump(const Duration(milliseconds: 50));
                expect(find.byType(PreferencesSettingsPage), findsOneWidget);

                expect(tester.takeException(), isNull);
              },
            );
          },
        );

        testWidgets(
          'CookingPage renders cleanly at ${vp.label} (${cfg.label})',
          (tester) async {
            await _runWithViewport(
              tester,
              size: vp.size,
              body: () async {
                final recipe = _sampleRecipe();
                final cookingState = CookingState(
                  activeRecipeId: recipe.id,
                  sessions: {
                    recipe.id: RecipeCookingState(
                      recipe: recipe,
                      currentStepIndex: 0,
                      timers: const [
                        StepTimer(
                          id: 'timer-1',
                          duration: 1200,
                          remaining: 900,
                        ),
                      ],
                      updatedAt: DateTime(2026, 1, 1),
                    ),
                  },
                );

                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    overrides: [
                      authStateProvider.overrideWith(
                        (ref) => _FakeAuthNotifier(null),
                      ),
                      cookingProvider.overrideWith(
                        (ref) => _FakeCookingNotifier(cookingState),
                      ),
                      personalizationProvider.overrideWith(
                        _FakePersonalizationNotifier.new,
                      ),
                    ],
                    home: CookingPage(recipe: recipe),
                  ),
                );
                await tester.pump();
                await tester.pump(const Duration(milliseconds: 50));
                expect(find.byType(CookingPage), findsOneWidget);
                if (cookingUsesWideStationForWidth(vp.size.width)) {
                  expect(find.byType(CookingIngredientsSheet), findsNothing);
                } else {
                  expect(find.byType(CookingIngredientsSheet), findsOneWidget);
                }

                expect(tester.takeException(), isNull);
              },
            );
          },
        );

        testWidgets(
          'CookingPipOverlay stays bounded & overflow-free at ${vp.label} (${cfg.label})',
          (tester) async {
            await _runWithViewport(
              tester,
              size: vp.size,
              body: () async {
                final recipe = _sampleRecipe();
                final cookingState = CookingState(
                  activeRecipeId: recipe.id,
                  sessions: {
                    recipe.id: RecipeCookingState(
                      recipe: recipe,
                      currentStepIndex: 0,
                      timers: const [
                        StepTimer(
                          id: 'timer-1',
                          duration: 1200,
                          remaining: 900,
                        ),
                      ],
                      updatedAt: DateTime(2026, 1, 1),
                    ),
                  },
                );

                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    overrides: [
                      cookingProvider.overrideWith(
                        (ref) => _FakeCookingNotifier(cookingState),
                      ),
                      cookingPipVisibleProvider.overrideWith((ref) => true),
                      cookingPipExpandedProvider.overrideWith((ref) => true),
                      isCookingPageActiveProvider.overrideWith((ref) => false),
                    ],
                    builder: (context, child) {
                      return Stack(
                        children: [
                          child ?? const SizedBox(),
                          const CookingPipOverlay(),
                        ],
                      );
                    },
                    home: const Scaffold(body: SizedBox.shrink()),
                  ),
                );
                await tester.pump();
                await tester.pump(const Duration(milliseconds: 260));

                final pipCard = find
                    .descendant(
                      of: find.byType(CookingPipOverlay),
                      matching: find.byType(AnimatedContainer),
                    )
                    .first;
                expect(pipCard, findsOneWidget);
                final pipRect = tester.getRect(pipCard);
                expect(pipRect.width, lessThanOrEqualTo(328.0));
                expect(pipRect.width, lessThanOrEqualTo(vp.size.width - 24.0));
                expect(pipRect.left, greaterThanOrEqualTo(0.0));
                expect(pipRect.right, lessThanOrEqualTo(vp.size.width));

                expect(tester.takeException(), isNull);
              },
            );
          },
        );
      }
    }
  });

  group('Challenger 2 & 3 Responsive Edge-Case Regressions', () {
    for (final cfg in _localeThemeConfigs()) {
      testWidgets(
        'SleraFilterChip with very long label ellipsizes without overflow at 320x568 (${cfg.label})',
        (tester) async {
          await _runWithViewport(
            tester,
            size: const Size(320, 568),
            body: () async {
              const longLabel =
                  'Resep Makanan Sehat Bebas Gluten Tinggi Protein Untuk Keluarga Besar Akhir Pekan';
              await tester.pumpWidget(
                _materialShell(
                  locale: cfg.locale,
                  theme: cfg.theme,
                  home: Scaffold(
                    body: Padding(
                      padding: const EdgeInsets.all(16),
                      child: SleraCard.elevated(
                        child: Row(
                          children: [
                            Expanded(
                              child: SleraFilterChip(
                                label: longLabel,
                                selected: true,
                                appIcon: AppIcons.recipes,
                                badge: const Text('12'),
                                onSelected: () {},
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text('99'),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
              await tester.pumpAndSettle();

              expect(tester.takeException(), isNull);
              final labelText = tester.widget<Text>(find.text(longLabel));
              expect(labelText.maxLines, 1);
              expect(labelText.overflow, TextOverflow.ellipsis);
              expect(
                tester.getSize(find.byType(SleraFilterChip)).width,
                lessThanOrEqualTo(320),
              );
            },
          );
        },
      );

      testWidgets(
        'Icon-less 3-item SleraTabBar<ThemeMode> keeps equal tab widths (> 44px) at 320x568 (${cfg.label})',
        (tester) async {
          await _runWithViewport(
            tester,
            size: const Size(320, 568),
            body: () async {
              final labels = cfg.locale.languageCode == 'id'
                  ? ('Sistem', 'Terang', 'Gelap')
                  : ('System', 'Light', 'Dark');

              await tester.pumpWidget(
                _materialShell(
                  locale: cfg.locale,
                  theme: cfg.theme,
                  home: Scaffold(
                    body: Padding(
                      padding: const EdgeInsets.all(16),
                      child: SleraTabBar<ThemeMode>(
                        selectedValue: ThemeMode.system,
                        onChanged: (_) {},
                        items: [
                          SleraTabItem(
                            value: ThemeMode.system,
                            label: labels.$1,
                          ),
                          SleraTabItem(
                            value: ThemeMode.light,
                            label: labels.$2,
                          ),
                          SleraTabItem(
                            value: ThemeMode.dark,
                            label: labels.$3,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
              await tester.pumpAndSettle();

              expect(tester.takeException(), isNull);
              final w1 = tester.getSize(find.text(labels.$1)).width;
              final w2 = tester.getSize(find.text(labels.$2)).width;
              final w3 = tester.getSize(find.text(labels.$3)).width;
              expect(w1, greaterThan(44.0));
              expect(w2, greaterThan(44.0));
              expect(w3, greaterThan(44.0));

              // Verify each tab's GestureDetector slot has equal width > 44px.
              final tabSlots = find.descendant(
                of: find.byType(SleraTabBar<ThemeMode>),
                matching: find.byType(GestureDetector),
              );
              expect(tabSlots, findsNWidgets(3));
              final slotWidths = [
                for (var i = 0; i < 3; i++)
                  tester.getSize(tabSlots.at(i)).width,
              ];
              expect(slotWidths[0], greaterThan(44.0));
              expect(slotWidths[1], closeTo(slotWidths[0], 0.5));
              expect(slotWidths[2], closeTo(slotWidths[0], 0.5));
            },
          );
        },
      );

      for (final textScale in [1.0, 1.3]) {
        testWidgets(
          'PantryLeftoversShelf & ZeroWasteExpiryBanner stay overflow-free at 320x568 ${textScale}x (${cfg.label})',
          (tester) async {
            await _runWithViewport(
              tester,
              size: const Size(320, 568),
              body: () async {
                final now = DateTime.now();
                final expiring = [
                  PantryLine(
                    id: 'exp-1',
                    householdId: 'hh-1',
                    ingredientId: 'milk',
                    displayName: 'Susu Segar Pasteurisasi Organik',
                    quantityValue: 500,
                    quantityUnit: 'ml',
                    unitFamily: UnitFamily.volume,
                    quantityConfidence: 1.0,
                    identityConfidence: 1.0,
                    expirationExpected: now.add(const Duration(days: 1)),
                    lastEventAt: now,
                    lastUpdatedAt: now,
                  ),
                  PantryLine(
                    id: 'exp-2',
                    householdId: 'hh-1',
                    ingredientId: 'spinach',
                    displayName: 'Bayam Hijau',
                    quantityValue: 200,
                    quantityUnit: 'g',
                    unitFamily: UnitFamily.mass,
                    quantityConfidence: 1.0,
                    identityConfidence: 1.0,
                    expirationExpected: now.add(const Duration(days: 2)),
                    lastEventAt: now,
                    lastUpdatedAt: now,
                  ),
                ];
                final leftovers = [
                  PantryLine(
                    id: 'left-1',
                    householdId: 'hh-1',
                    ingredientId: 'rendang',
                    displayName: 'Rendang Daging Sapi Leftovers',
                    quantityValue: 3,
                    quantityUnit: 'porsi',
                    unitFamily: UnitFamily.count,
                    quantityConfidence: 1.0,
                    identityConfidence: 1.0,
                    expirationExpected: now.add(const Duration(hours: 30)),
                    lastEventAt: now,
                    lastUpdatedAt: now,
                  ),
                  PantryLine(
                    id: 'left-2',
                    householdId: 'hh-1',
                    ingredientId: 'soto',
                    displayName: 'Soto Ayam Lamongan Leftovers',
                    quantityValue: 1,
                    quantityUnit: 'porsi',
                    unitFamily: UnitFamily.count,
                    quantityConfidence: 1.0,
                    identityConfidence: 1.0,
                    expirationExpected: now.add(const Duration(hours: 10)),
                    lastEventAt: now,
                    lastUpdatedAt: now,
                  ),
                ];

                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    overrides: [
                      expiringPantryItemsProvider.overrideWith(
                        (ref) async => expiring,
                      ),
                    ],
                    builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(
                        context,
                      ).copyWith(textScaler: TextScaler.linear(textScale)),
                      child: child!,
                    ),
                    home: Scaffold(
                      body: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ZeroWasteExpiryBanner(
                              onGenerateZeroWasteRecipe: () {},
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: PantryLeftoversShelf(
                                leftovers: leftovers,
                                onEatOneServing: (_) {},
                                onFinishAll: (_) {},
                                onDiscard: (_) {},
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
                await tester.pumpAndSettle();

                expect(tester.takeException(), isNull);
                expect(find.byType(ZeroWasteExpiryBanner), findsOneWidget);
                expect(find.byType(PantryLeftoversShelf), findsOneWidget);
              },
            );
          },
        );

        testWidgets(
          'LandingPage renders without overflow or clipping at 320x568 ${textScale}x (${cfg.label})',
          (tester) async {
            await _runWithViewport(
              tester,
              size: const Size(320, 568),
              body: () async {
                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    overrides: [
                      appSettingsProvider.overrideWith(
                        () => _FakeAppSettingsNotifier(cfg.locale),
                      ),
                    ],
                    builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(
                        context,
                      ).copyWith(textScaler: TextScaler.linear(textScale)),
                      child: child!,
                    ),
                    home: const LandingPage(),
                  ),
                );
                await tester.pumpAndSettle();

                expect(tester.takeException(), isNull);
                expect(find.byType(LandingPage), findsOneWidget);
                final t = AppLocalizations.of(
                  tester.element(find.byType(LandingPage)),
                )!;
                final getStartedRect = tester.getRect(
                  find.text(t.getStarted),
                );
                expect(getStartedRect.left, greaterThanOrEqualTo(0.0));
                expect(getStartedRect.right, lessThanOrEqualTo(320.0));
              },
            );
          },
        );
      }

      for (final vp in [
        (size: const Size(320, 568), label: '320x568'),
        (size: const Size(1440, 900), label: '1440x900'),
      ]) {
        testWidgets(
          'EditProfilePage renders cleanly at ${vp.label} (${cfg.label})',
          (tester) async {
            await _runWithViewport(
              tester,
              size: vp.size,
              body: () async {
                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    overrides: [
                      authStateProvider.overrideWith(
                        (ref) => _FakeAuthNotifier(_sampleUser()),
                      ),
                      signInStateProvider.overrideWith(
                        (ref) => _FakeSignInNotifier(),
                      ),
                    ],
                    home: const EditProfilePage(),
                  ),
                );
                await tester.pumpAndSettle();

                expect(tester.takeException(), isNull);
                expect(find.byType(EditProfilePage), findsOneWidget);
              },
            );
          },
        );

        testWidgets(
          'AppShellNavigationFrame 4-tab + badge + search renders cleanly at ${vp.label} (${cfg.label})',
          (tester) async {
            await _runWithViewport(
              tester,
              size: vp.size,
              body: () async {
                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    home: Builder(
                      builder: (context) {
                        final t = AppLocalizations.of(context)!;
                        return AppShellNavigationFrame(
                          currentIndex: 2,
                          onTap: (_) {},
                          onSearchTap: () {},
                          searchTooltip: t.searchTitle,
                          items: appShellNavigationItems(
                            t: t,
                            notificationCount: 5,
                          ),
                          body: const Center(child: Text('Shell Body')),
                        );
                      },
                    ),
                  ),
                );
                await tester.pumpAndSettle();

                expect(tester.takeException(), isNull);
                expect(find.text('5'), findsOneWidget);
                if (vp.size.width < 600) {
                  expect(find.byType(FloatingNavBar), findsOneWidget);
                  expect(
                    tester.getSize(find.byType(FloatingNavBar)).width,
                    lessThanOrEqualTo(vp.size.width),
                  );
                } else {
                  expect(find.byType(SleraSidebarNav), findsOneWidget);
                }
              },
            );
          },
        );
      }

      for (final vp in [
        (size: const Size(768, 1024), label: '768x1024', expectTwoCol: false),
        (size: const Size(1440, 900), label: '1440x900', expectTwoCol: true),
      ]) {
        testWidgets(
          'SavedRecipeListTab layout (${vp.expectTwoCol ? '2-col' : '1-col'}) renders cleanly at ${vp.label} (${cfg.label})',
          (tester) async {
            await _runWithViewport(
              tester,
              size: vp.size,
              body: () async {
                final r1 = _sampleRecipe();
                final r2 = _sampleRecipe().copyWith(
                  id: 'matrix-recipe-2',
                  title: 'Soto Ayam Lamongan Spesial',
                );

                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    overrides: [
                      authStateProvider.overrideWith(
                        (ref) => _FakeAuthNotifier(_sampleUser()),
                      ),
                      savedRecipesProvider.overrideWith(
                        (ref) => Stream.value([r1, r2]),
                      ),
                      savedPostsProvider.overrideWith(
                        (ref) async => const <PlatePost>[],
                      ),
                      userListsProvider.overrideWith(
                        (ref) => Stream.value(const <SleraList>[]),
                      ),
                      personalizationProvider.overrideWith(
                        _FakePersonalizationNotifier.new,
                      ),
                      pantryMatchIndexProvider.overrideWithValue(
                        PantryMatchIndex.fromPantry(const []),
                      ),
                      userSavedRecipeIdsProvider.overrideWith(
                        (ref) => Stream.value(const <String>{}),
                      ),
                      recipeSocialOverridesProvider.overrideWith(
                        () => RecipeSocialOverridesNotifier(),
                      ),
                      isItemRepostedProvider.overrideWith(
                        (ref, id) => Stream.value(false),
                      ),
                    ],
                    home: const Scaffold(body: SavedRecipeListTab()),
                  ),
                );
                await tester.pump();
                await tester.pump(const Duration(milliseconds: 50));

                expect(tester.takeException(), isNull);
                expect(find.byType(RecipeCard), findsNWidgets(2));
                final card0Rect = tester.getRect(find.byType(RecipeCard).at(0));
                final card1Rect = tester.getRect(find.byType(RecipeCard).at(1));
                if (vp.expectTwoCol) {
                  // 2-column side-by-side row at 1440x900
                  expect(card0Rect.top, closeTo(card1Rect.top, 2.0));
                  expect(card1Rect.left, greaterThan(card0Rect.right));
                } else {
                  // 1-column stacked layout at 768x1024
                  expect(card1Rect.top, greaterThanOrEqualTo(card0Rect.bottom));
                }
              },
            );
          },
        );
      }

      testWidgets(
        'ActivityPage calendar month header & grid stay overflow-free at 320x568 1.3x (${cfg.label})',
        (tester) async {
          await _runWithViewport(
            tester,
            size: const Size(320, 568),
            body: () async {
              await tester.pumpWidget(
                _materialShell(
                  locale: cfg.locale,
                  theme: cfg.theme,
                  overrides: [
                    authStateProvider.overrideWith(
                      (ref) => _FakeAuthNotifier(_sampleUser()),
                    ),
                    shoppingHistoryProvider.overrideWith(
                      (ref) => Stream.value(const <Map<String, dynamic>>[]),
                    ),
                    cookingHistoryProvider.overrideWith(
                      (ref) => Stream.value(const <Map<String, dynamic>>[]),
                    ),
                    cookingPlansProvider.overrideWith(
                      (ref) => Stream.value(const <PlannedRecipe>[]),
                    ),
                    cookingProvider.overrideWith(
                      (ref) => _FakeCookingNotifier(const CookingState()),
                    ),
                  ],
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(textScaler: const TextScaler.linear(1.3)),
                    child: child!,
                  ),
                  home: const ActivityPage(),
                ),
              );
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 50));

              expect(tester.takeException(), isNull);
              expect(find.byType(ActivityPage), findsOneWidget);
            },
          );
        },
      );
    }

    testWidgets(
      'VoiceNoteRecorderWidget error state wraps cleanly at 320x568 ID 1.3x without overflow',
      (tester) async {
        await _runWithViewport(
          tester,
          size: const Size(320, 568),
          body: () async {
            await tester.pumpWidget(
              _materialShell(
                locale: const Locale('id'),
                theme: appLightTheme.copyWith(
                  extensions: [AppThemeExtension.light],
                ),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(1.3)),
                  child: child!,
                ),
                home: Scaffold(
                  body: Padding(
                    padding: const EdgeInsets.all(16),
                    child: VoiceNoteRecorderWidget(
                      onRecordingComplete: (_) {},
                      onCancel: () {},
                    ),
                  ),
                ),
              ),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));

            expect(tester.takeException(), isNull);
            expect(find.byType(VoiceNoteRecorderWidget), findsOneWidget);
          },
        );
      },
    );

    testWidgets(
      'VoiceNoteRecorderWidget active recording mode renders cleanly at 320x568 ID 1.3x inside 296px container',
      (tester) async {
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        const permissionChannel = MethodChannel(
          'flutter.baseflow.com/permissions/methods',
        );
        const pathProviderChannel = MethodChannel(
          'plugins.flutter.io/path_provider',
        );
        const recordChannel = MethodChannel('com.llfbandit.record/messages');
        const audioPlayersChannel = MethodChannel('xyz.luan/audioplayers');
        const audioPlayersGlobalChannel = MethodChannel(
          'xyz.luan/audioplayers.global',
        );

        messenger.setMockMethodCallHandler(permissionChannel, (call) async {
          if (call.method == 'checkPermissionStatus') return 1;
          if (call.method == 'requestPermissions') {
            final args = (call.arguments as List?) ?? const [];
            return <int, int>{for (final id in args) (id as int): 1};
          }
          return null;
        });
        messenger.setMockMethodCallHandler(pathProviderChannel, (call) async {
          if (call.method == 'getTemporaryDirectory') {
            return Directory.systemTemp.path;
          }
          return null;
        });
        messenger.setMockMethodCallHandler(recordChannel, (call) async {
          switch (call.method) {
            case 'create':
              final recorderId = (call.arguments as Map?)?['recorderId'];
              if (recorderId is String && recorderId.isNotEmpty) {
                for (final suffix in ['events', 'eventsAmplitude']) {
                  final eventCh = MethodChannel(
                    'com.llfbandit.record/$suffix/$recorderId',
                  );
                  messenger.setMockMethodCallHandler(eventCh, (_) async => null);
                }
              }
              return null;
            case 'hasPermission':
              return true;
            case 'start':
              return null;
            case 'isRecording':
              return false;
            case 'getAmplitude':
              return <String, double>{'current': -20.0, 'max': -10.0};
            case 'stop':
            case 'cancel':
            case 'dispose':
              return null;
            default:
              return null;
          }
        });
        messenger.setMockMethodCallHandler(
          audioPlayersChannel,
          (_) async => null,
        );
        messenger.setMockMethodCallHandler(
          audioPlayersGlobalChannel,
          (_) async => null,
        );

        addTearDown(() {
          messenger.setMockMethodCallHandler(permissionChannel, null);
          messenger.setMockMethodCallHandler(pathProviderChannel, null);
          messenger.setMockMethodCallHandler(recordChannel, null);
          messenger.setMockMethodCallHandler(audioPlayersChannel, null);
          messenger.setMockMethodCallHandler(audioPlayersGlobalChannel, null);
        });

        await _runWithViewport(
          tester,
          size: const Size(320, 568),
          body: () async {
            await tester.pumpWidget(
              _materialShell(
                locale: const Locale('id'),
                theme: appLightTheme.copyWith(
                  extensions: [AppThemeExtension.light],
                ),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(1.3)),
                  child: child!,
                ),
                home: Scaffold(
                  body: Center(
                    child: SizedBox(
                      width: 296,
                      child: VoiceNoteRecorderWidget(
                        onRecordingComplete: (_) {},
                        onCancel: () {},
                      ),
                    ),
                  ),
                ),
              ),
            );

            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));
            await tester.pump(const Duration(milliseconds: 50));

            expect(tester.takeException(), isNull);
            expect(find.text('00:00'), findsOneWidget);
            expect(
              find.byWidgetPredicate(
                (w) => w is AppIcon && w.iconPair == AppIcons.pause,
              ),
              findsOneWidget,
            );
            expect(
              find.byWidgetPredicate(
                (w) => w is AppIcon && w.iconPair == AppIcons.delete,
              ),
              findsOneWidget,
            );
            expect(
              find.byWidgetPredicate(
                (w) => w is AppIcon && w.iconPair == AppIcons.arrowUp,
              ),
              findsOneWidget,
            );

            // Dispose widget cleanly before tearDown so periodic timers cancel.
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
          },
        );
      },
    );

    testWidgets(
      'ChatRoomPage selectionMode clamps incoming image bubble (<= 204px) without overflow at 320x568 ID 1.3x',
      (tester) async {
        await _runWithViewport(
          tester,
          size: const Size(320, 568),
          body: () async {
            const roomId = 'room-1';
            const meUser = AppUser(
              id: 'me-user',
              email: 'me@slera.app',
              displayName: 'Me User',
              username: 'meuser',
            );
            final imageMessage = ChatMessage(
              id: 'm1',
              senderId: 'other-user',
              text: 'Foto resep',
              type: 'image',
              imageUrl: 'https://example.com/recipe.jpg',
              timestamp: DateTime(2026, 1, 1),
            );
            const room = ChatRoom(
              id: roomId,
              participantIds: ['me-user', 'other-user'],
              participantNames: {
                'me-user': 'Me User',
                'other-user': 'Chef Raka',
              },
            );

            final container = ProviderContainer(
              overrides: [
                authStateProvider.overrideWith(
                  (ref) => _FakeAuthNotifier(meUser),
                ),
                chatControllerProvider.overrideWithValue(
                  _FakeChatController(),
                ),
                chatMessagesProvider(roomId).overrideWithValue(
                  AsyncData([imageMessage]),
                ),
                singleChatRoomStreamProvider(roomId).overrideWith(
                  (ref) => Stream.value(room),
                ),
                chatRoomsProvider.overrideWith(
                  (ref) => Stream.value([room]),
                ),
                blockedUsersProvider.overrideWith(
                  (ref) => Stream.value(const <String>{}),
                ),
                sendingMessageIdsProvider.overrideWith((ref) => <String>{}),
                copiedChatImageProvider.overrideWith((ref) => null),
                chatReplyingMessageProvider.overrideWith((ref) => null),
                activeChatRoomIdProvider.overrideWith((ref) => null),
              ],
            );
            addTearDown(container.dispose);

            await tester.pumpWidget(
              UncontrolledProviderScope(
                container: container,
                child: MaterialApp(
                  key: UniqueKey(),
                  theme: appLightTheme.copyWith(
                    extensions: [AppThemeExtension.light],
                  ),
                  locale: const Locale('id'),
                  localizationsDelegates: const [
                    AppLocalizations.delegate,
                    GlobalMaterialLocalizations.delegate,
                    GlobalWidgetsLocalizations.delegate,
                    GlobalCupertinoLocalizations.delegate,
                  ],
                  supportedLocales: AppLocalizations.supportedLocales,
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(textScaler: const TextScaler.linear(1.3)),
                    child: child!,
                  ),
                  home: const ChatRoomPage(
                    roomId: roomId,
                    otherParticipantName: 'Chef Raka',
                  ),
                ),
              ),
            );

            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));

            expect(tester.takeException(), isNull);
            final imageFinder = find.byType(CachedNetworkImage);
            expect(imageFinder, findsOneWidget);

            // Long-press the image bubble to open action sheet and enter selectionMode.
            await tester.longPress(imageFinder);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));

            final t = AppLocalizations.of(
              tester.element(find.byType(ChatRoomPage)),
            )!;
            final selectAction = find.text(t.chatSelect);
            await tester.ensureVisible(selectAction);
            await tester.pump();
            await tester.tap(selectAction);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));

            expect(tester.takeException(), isNull);
            expect(find.byType(Checkbox), findsOneWidget);
            expect(
              tester.getSize(imageFinder).width,
              lessThanOrEqualTo(204.0),
            );

            // Unmount ChatRoomPage while container is still alive so dispose microtasks settle cleanly.
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
          },
        );
      },
    );
  });

  group('Milestone 5 Desktop Foundations Matrix (5 viewports x EN/ID x Light/Dark)', () {
    for (final vp in _canonicalViewports) {
      for (final cfg in _localeThemeConfigs()) {
        testWidgets(
          'AppShellNavigationFrame, SleraTabBar, and SleraBottomActionBar adapt cleanly at ${vp.label} (${cfg.label})',
          (tester) async {
            await _runWithViewport(
              tester,
              size: vp.size,
              body: () async {
                final isDesktop = SleraBreakpoints.isDesktop(vp.size.width);

                // 1. AppShellNavigationFrame with desktop sidebar actions & badges
                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    home: Builder(
                      builder: (context) {
                        final t = AppLocalizations.of(context)!;
                        return AppShellNavigationFrame(
                          currentIndex: 0,
                          onTap: (_) {},
                          brandTitle: t.appName,
                          onSearchTap: () {},
                          searchTooltip: t.searchTitle,
                          onNotificationsTap: () {},
                          notificationsTooltip: t.notifications,
                          unreadNotificationsCount: 5,
                          onChatTap: () {},
                          chatTooltip: t.chat,
                          unreadChatsCount: 3,
                          onCreateTap: () {},
                          createLabel: t.create,
                          items: appShellNavigationItems(
                            t: t,
                            notificationCount: 5,
                          ),
                          body: Scaffold(
                            body: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: SleraTabBar<String>(
                                  selectedValue: 'recipes',
                                  onChanged: (_) {},
                                  items: [
                                    SleraTabItem(
                                      value: 'recipes',
                                      label: t.recipes,
                                      iconPair: AppIcons.recipes,
                                    ),
                                    SleraTabItem(
                                      value: 'plates',
                                      label: t.plates,
                                      iconPair: AppIcons.camera,
                                    ),
                                    SleraTabItem(
                                      value: 'reposts',
                                      label: t.reposts,
                                      iconPair: AppIcons.repost,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            bottomNavigationBar: SleraBottomActionBar(
                              child: SleraButton.filled(
                                key: const Key('matrix-bottom-action-btn'),
                                label: t.startCookingCta,
                                onPressed: () {},
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                );
                await tester.pumpAndSettle();

                expect(tester.takeException(), isNull);
                if (vp.size.width < 600) {
                  expect(find.byType(FloatingNavBar), findsOneWidget);
                  expect(find.byType(SleraSidebarNav), findsNothing);
                } else {
                  expect(find.byType(FloatingNavBar), findsNothing);
                  final rail = tester.widget<SleraSidebarNav>(
                    find.byType(SleraSidebarNav),
                  );
                  expect(
                    rail.isExtended,
                    vp.size.width >= 1200,
                  );
                }

                // SleraTabBar keeps all tab labels visible on desktop and fits viewport on mobile
                final tabBarSize = tester.getSize(
                  find.byType(SleraTabBar<String>),
                );
                expect(tabBarSize.width, lessThanOrEqualTo(vp.size.width));
                if (isDesktop) {
                  final t = AppLocalizations.of(
                    tester.element(find.byType(SleraTabBar<String>)),
                  )!;
                  expect(find.text(t.recipes), findsOneWidget);
                  expect(find.text(t.plates), findsOneWidget);
                  expect(find.text(t.reposts), findsOneWidget);
                }

                // SleraBottomActionBar spans full outer width and caps inner action <= 600 on desktop
                final barRect = tester.getRect(
                  find.byType(SleraBottomActionBar),
                );
                final btnRect = tester.getRect(
                  find.byKey(const Key('matrix-bottom-action-btn')),
                );
                if (isDesktop) {
                  expect(
                    btnRect.width,
                    lessThanOrEqualTo(SleraBreakpoints.feedColumnMaxWidth + 0.1),
                  );
                  expect(
                    barRect.width,
                    greaterThan(SleraBreakpoints.feedColumnMaxWidth),
                  );
                } else {
                  expect(btnRect.width, lessThanOrEqualTo(vp.size.width));
                }
              },
            );
          },
        );
      }
    }
  });

  group('Milestone 5 Desktop-Adapted Core Screens Matrix (5 viewports x EN/ID x Light/Dark)', () {
    for (final vp in _canonicalViewports) {
      for (final cfg in _localeThemeConfigs()) {
        testWidgets(
          'HomePage, SearchPage, and ProfilePage adapt cleanly at ${vp.label} (${cfg.label})',
          (tester) async {
            await _runWithViewport(
              tester,
              size: vp.size,
              body: () async {
                final isDesktop = SleraBreakpoints.isDesktop(vp.size.width);
                final user = _sampleUser();
                final profile = _sampleProfile();
                final r1 = _sampleRecipe();
                final r2 = _sampleRecipe().copyWith(
                  id: 'matrix-recipe-2',
                  title: 'Soto Ayam Lamongan',
                );
                final r3 = _sampleRecipe().copyWith(
                  id: 'matrix-recipe-3',
                  title: 'Rendang Daging Padang',
                );
                final r4 = _sampleRecipe().copyWith(
                  id: 'matrix-recipe-4',
                  title: 'Gado-Gado Betawi',
                );
                final recipes = [r1, r2, r3, r4];
                final plates = [_samplePlate()];

                List<dynamic> socialFeedOverrides() => [
                  appSettingsProvider.overrideWith(
                    () => _FakeAppSettingsNotifier(cfg.locale),
                  ),
                  authStateProvider.overrideWith(
                    (ref) => _FakeAuthNotifier(user),
                  ),
                  personalizationProvider.overrideWith(
                    _FakePersonalizationNotifier.new,
                  ),
                  recipeParserControllerProvider.overrideWith(
                    () => _FakeRecipeParserController(),
                  ),
                  pantryLinesProvider.overrideWith(
                    (ref) => Stream.value(const <PantryLine>[]),
                  ),
                  pantryMatchIndexProvider.overrideWithValue(
                    PantryMatchIndex.fromPantry(const []),
                  ),
                  pantryMatchedRecipesProvider.overrideWithValue([
                    PantryRecipeMatch(
                      recipe: r1,
                      matchPercentage: 1.0,
                      missingIngredients: const [],
                      rescuedIngredients: const [],
                    ),
                  ]),
                  pantryEconomyProvider.overrideWithValue(
                    HouseholdPantryEconomy.empty(currency: 'IDR'),
                  ),
                  publicPlatesProvider.overrideWith((ref) async => plates),
                  followingPlatesProvider.overrideWith(
                    (ref) async => const <PlatePost>[],
                  ),
                  followingRecipesProvider.overrideWith(
                    (ref) async => const <Recipe>[],
                  ),
                  followingUserIdsProvider.overrideWith(
                    (ref) => Stream.value(const <String>[]),
                  ),
                  isFeatureEnabledProvider(AppFeature.ads).overrideWithValue(
                    false,
                  ),
                  blockedUsersProvider.overrideWith(
                    (ref) => Stream.value(const <String>{}),
                  ),
                  userSavedRecipeIdsProvider.overrideWith(
                    (ref) => Stream.value(const <String>{}),
                  ),
                  userSavedPostIdsProvider.overrideWith(
                    (ref) => Stream.value(const <String>{}),
                  ),
                  recipeSocialOverridesProvider.overrideWith(
                    RecipeSocialOverridesNotifier.new,
                  ),
                  plateSocialOverridesProvider.overrideWith(
                    PlateSocialOverridesNotifier.new,
                  ),
                  isItemRepostedProvider.overrideWith(
                    (ref, id) => Stream.value(false),
                  ),
                  plateLikedByMeProvider.overrideWith(
                    (ref, id) => Stream.value(false),
                  ),
                  userProfileProvider.overrideWith(
                    (ref, id) async => profile,
                  ),
                  followersCountProvider.overrideWith(
                    (ref, id) => Stream.value(42),
                  ),
                  notificationsProvider.overrideWith(
                    (ref) => Stream.value(const []),
                  ),
                  chatNotificationsProvider.overrideWith(
                    (ref) => Stream.value(const []),
                  ),
                  unreadNotificationsCountProvider.overrideWithValue(0),
                  unreadChatsCountProvider.overrideWithValue(0),
                  allPublicCollectionsProvider.overrideWith(
                    (ref) => Stream.value(const <SleraCollection>[]),
                  ),
                  userProfilesProvider.overrideWith((ref) => [profile]),
                  searchRecipesLoaderProvider.overrideWithValue(
                    ({required String query, required Set<String> selectedTags}) async =>
                        recipes,
                  ),
                  userRecipesProvider(user.id).overrideWith(
                    (ref) => Stream.value(recipes),
                  ),
                  userPlatesProvider((
                    userId: user.id,
                    includePrivate: true,
                  )).overrideWith((ref) => Stream.value(plates)),
                  userListsProvider.overrideWith(
                    (ref) => Stream.value(const <SleraList>[]),
                  ),
                  userPublicCollectionsProvider(user.id).overrideWith(
                    (ref) => Stream.value(const <SleraList>[]),
                  ),
                  userRepostsProvider(user.id).overrideWith(
                    (ref) => Stream.value(const <SleraRepost>[]),
                  ),
                  userStatsProvider(user.id).overrideWithValue(
                    const AsyncData((followers: 42, following: 19)),
                  ),
                ];

                // 1. HomePage
                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    overrides: socialFeedOverrides(),
                    home: const HomePage(),
                  ),
                );
                await tester.pumpAndSettle();
                expect(tester.takeException(), isNull);
                expect(find.byType(HomePage), findsOneWidget);
                final homeT = AppLocalizations.of(
                  tester.element(find.byType(HomePage)),
                )!;
                if (vp.size.width >= 1024) {
                  expect(find.byType(SleraFloatingPillBar), findsOneWidget);
                  expect(find.text(homeT.quickActionsTitle), findsOneWidget);
                  expect(
                    find.text(homeT.pantryReadySummaryTitle),
                    findsOneWidget,
                  );
                  expect(find.text(homeT.exploreTags), findsOneWidget);
                } else {
                  expect(find.byType(SleraFloatingPillBar), findsOneWidget);
                  expect(find.text(homeT.quickActionsTitle), findsNothing);
                }

                // 2. SearchPage
                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    overrides: socialFeedOverrides(),
                    home: const SearchPage(),
                  ),
                );
                await tester.pumpAndSettle();
                expect(tester.takeException(), isNull);
                expect(find.byType(SearchPage), findsOneWidget);
                if (isDesktop) {
                  expect(find.byType(SleraFloatingPillBar), findsOneWidget);
                  expect(
                    tester.getSize(find.byType(AppSearchBar)).width,
                    lessThanOrEqualTo(SleraBreakpoints.searchBarMaxWidth + 0.1),
                  );
                  expect(
                    tester
                        .widget<RecipeCard>(find.byType(RecipeCard).first)
                        .gridLayout,
                    isTrue,
                  );
                } else {
                  expect(find.byType(SleraFloatingPillBar), findsOneWidget);
                  expect(
                    tester
                        .widget<RecipeCard>(find.byType(RecipeCard).first)
                        .gridLayout,
                    isFalse,
                  );
                }

                // 3. ProfilePage
                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    overrides: socialFeedOverrides(),
                    home: const ProfilePage(),
                  ),
                );
                await tester.pumpAndSettle();
                expect(tester.takeException(), isNull);
                expect(find.byType(ProfilePage), findsOneWidget);
                expect(find.byType(ProfileHeader), findsOneWidget);
                if (isDesktop) {
                  expect(find.byType(SleraFloatingPillBar), findsOneWidget);
                  expect(
                    tester.getSize(find.byType(ProfileHeader)).width,
                    lessThanOrEqualTo(SleraBreakpoints.profileMaxWidth + 0.1),
                  );
                  expect(
                    tester.getSize(find.byType(AppSearchBar)).width,
                    lessThanOrEqualTo(480.0 + 0.1),
                  );
                } else {
                  expect(find.byType(SleraFloatingPillBar), findsOneWidget);
                }
              },
            );
          },
        );

        testWidgets(
          'KitchenPage, ActivityPage, ChatPage, and RecipeDetailPage adapt cleanly at ${vp.label} (${cfg.label})',
          (tester) async {
            await _runWithViewport(
              tester,
              size: vp.size,
              body: () async {
                final isDesktop = SleraBreakpoints.isDesktop(vp.size.width);
                final user = _sampleUser();
                final recipe = _sampleRecipe();
                final profile = _sampleProfile();
                final room = ChatRoom(
                  id: 'matrix-room-1',
                  participantIds: [user.id, 'chef-2'],
                  participantNames: {
                    user.id: user.displayName,
                    'chef-2': 'Chef Budi',
                  },
                  lastMessage: 'Try adding lemongrass!',
                  lastMessageTime: DateTime(2026, 1, 1, 12, 0),
                  lastMessageSenderId: 'chef-2',
                  lastMessageSenderName: 'Chef Budi',
                );

                // 1. KitchenPage
                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    overrides: [
                      authStateProvider.overrideWith(
                        (ref) => _FakeAuthNotifier(user),
                      ),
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
                      personalizationProvider.overrideWith(
                        _FakePersonalizationNotifier.new,
                      ),
                      pantryMatchedRecipesProvider.overrideWithValue(const []),
                      shoppingTripPriceEstimateProvider.overrideWith(
                        (ref) async => const ShoppingTripPriceEstimate.empty(),
                      ),
                    ],
                    home: const KitchenPage(),
                  ),
                );
                await tester.pump();
                await tester.pump(const Duration(milliseconds: 50));
                expect(tester.takeException(), isNull);
                expect(find.byType(KitchenPage), findsOneWidget);
                if (isDesktop) {
                  expect(find.byType(PantryListContent), findsOneWidget);
                  expect(find.byType(ShoppingListTabContent), findsOneWidget);
                } else {
                  expect(find.byType(SleraTabBar<int>), findsOneWidget);
                }

                // 2. ActivityPage
                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    overrides: [
                      authStateProvider.overrideWith(
                        (ref) => _FakeAuthNotifier(user),
                      ),
                      shoppingHistoryProvider.overrideWith(
                        (ref) => Stream.value(const <Map<String, dynamic>>[]),
                      ),
                      cookingHistoryProvider.overrideWith(
                        (ref) => Stream.value(const <Map<String, dynamic>>[]),
                      ),
                      cookingPlansProvider.overrideWith(
                        (ref) => Stream.value([
                          PlannedRecipe(
                            recipe: recipe,
                            plan: MealPlanEntry(
                              recipeId: recipe.id,
                              type: 'dinner',
                              plannedAt: DateTime(2026, 1, 1),
                            ),
                          ),
                        ]),
                      ),
                      cookingProvider.overrideWith(
                        (ref) => _FakeCookingNotifier(const CookingState()),
                      ),
                      personalizationProvider.overrideWith(
                        _FakePersonalizationNotifier.new,
                      ),
                    ],
                    home: const ActivityPage(),
                  ),
                );
                await tester.pump();
                await tester.pump(const Duration(milliseconds: 50));
                expect(tester.takeException(), isNull);
                expect(find.byType(ActivityPage), findsOneWidget);
                if (isDesktop) {
                  final actT = AppLocalizations.of(
                    tester.element(find.byType(ActivityPage)),
                  )!;
                  expect(find.text(actT.unscheduledShelf), findsOneWidget);
                }

                // 3. ChatPage
                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    overrides: [
                      authStateProvider.overrideWith(
                        (ref) => _FakeAuthNotifier(user),
                      ),
                      chatControllerProvider.overrideWithValue(
                        _FakeChatController(),
                      ),
                      chatRoomsProvider.overrideWith(
                        (ref) => Stream.value([room]),
                      ),
                      blockedUsersProvider.overrideWith(
                        (ref) => Stream.value(const <String>{}),
                      ),
                    ],
                    home: const ChatPage(),
                  ),
                );
                await tester.pump();
                await tester.pump(const Duration(milliseconds: 50));
                expect(tester.takeException(), isNull);
                expect(find.byType(ChatPage), findsOneWidget);
                final chatT = AppLocalizations.of(
                  tester.element(find.byType(ChatPage)),
                )!;
                if (vp.size.width >= 960) {
                  expect(
                    find.text(chatT.chatSelectConversationTitle),
                    findsOneWidget,
                  );
                } else {
                  expect(
                    find.text(chatT.chatSelectConversationTitle),
                    findsNothing,
                  );
                }

                // 4. RecipeDetailPage
                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    overrides: [
                      authStateProvider.overrideWith(
                        (ref) => _FakeAuthNotifier(user),
                      ),
                      recipeControllerProvider.overrideWith(
                        _FakeRecipeController.new,
                      ),
                      recipeStreamProvider(recipe.id).overrideWith(
                        (ref) => Stream.value(recipe),
                      ),
                      personalizationProvider.overrideWith(
                        _FakePersonalizationNotifier.new,
                      ),
                      recipeCostProvider.overrideWith(
                        (ref, req) => _FakeRecipeCostController(),
                      ),
                      userProfileProvider(user.id).overrideWith(
                        (ref) async => profile,
                      ),
                      publicRecipeVariationsProvider(recipe.id).overrideWith(
                        (ref) => Stream.value(const <Recipe>[]),
                      ),
                      recipeRatingsProvider(recipe.id).overrideWith(
                        (ref) => Stream.value(const <RecipeRating>[]),
                      ),
                      recipePlatesProvider(recipe.id).overrideWith(
                        (ref) => Stream.value(const <PlatePost>[]),
                      ),
                      userRecipePlatesProvider(recipe.id).overrideWith(
                        (ref) => Stream.value(const <PlatePost>[]),
                      ),
                      pantryLinesProvider.overrideWith(
                        (ref) => Stream.value(const <PantryLine>[]),
                      ),
                      pantryMatchIndexWithStaplesProvider.overrideWithValue(
                        PantryMatchIndex.fromPantry(const []),
                      ),
                      userSavedRecipeIdsProvider.overrideWith(
                        (ref) => Stream.value(const <String>{}),
                      ),
                      isItemRepostedProvider(recipe.id).overrideWith(
                        (ref) => Stream.value(false),
                      ),
                      blockedUsersProvider.overrideWith(
                        (ref) => Stream.value(const <String>{}),
                      ),
                    ],
                    home: RecipeDetailPage(id: recipe.id),
                  ),
                );
                await tester.pump();
                await tester.pump(const Duration(milliseconds: 50));
                expect(tester.takeException(), isNull);
                expect(find.byType(RecipeDetailPage), findsOneWidget);
                final detailT = AppLocalizations.of(
                  tester.element(find.byType(RecipeDetailPage)),
                )!;
                expect(find.text(detailT.startCookingCta), findsOneWidget);
                if (isDesktop) {
                  expect(find.byType(SleraBottomActionBar), findsNothing);
                } else {
                  expect(find.byType(SleraBottomActionBar), findsOneWidget);
                }
              },
            );
          },
        );
      }
    }
  });

  group('Milestone 5 Heavy Modals Overflow & Floating Dialog Verification (Desktop & Mobile x EN/ID x Light/Dark)', () {
    const modalViewports = <({Size size, String label, bool expectDesktop})>[
      (size: Size(390, 844), label: '390x844', expectDesktop: false),
      (size: Size(1024, 768), label: '1024x768', expectDesktop: true),
      (size: Size(1440, 900), label: '1440x900', expectDesktop: true),
    ];

    for (final vp in modalViewports) {
      for (final cfg in _localeThemeConfigs()) {
        testWidgets(
          'RecipeImportSheet, VariationSelectionSheet, CreateContentSheet, and KitchenActionHubSheet render overflow-free at ${vp.label} (${cfg.label})',
          (tester) async {
            await _runWithViewport(
              tester,
              size: vp.size,
              body: () async {
                final user = _sampleUser();
                final recipe = _sampleRecipe();
                final parsedJob = RecipeImportJob(
                  id: 'matrix-job-1',
                  userId: user.id,
                  input: 'https://slera.app/recipes/ayam-bakar',
                  sourceUrl: 'https://slera.app/recipes/ayam-bakar',
                  status: RecipeImportStatus.success,
                  parsedRecipe: recipe,
                  createdAt: DateTime(2026, 2, 1),
                );
                final snapshot = AiCreditSnapshot(
                  accountId: 'user_${user.id}',
                  periodId: '2026-12',
                  tier: SubscriptionTier.free,
                  entitlement: AiCreditPolicy.entitlementFor(
                    SubscriptionTier.free,
                  ),
                  monthlyGranted: 15,
                  monthlyUsed: 3,
                  dailyGuardrail: 5,
                  dailyUsed: 0,
                  monthlyResetAt: DateTime.utc(2027, 1, 1),
                  dailyResetAt: DateTime.utc(2026, 12, 7),
                  isEstimated: false,
                  isSignedIn: true,
                );
                final variations = [
                  for (var i = 1; i <= 3; i++)
                    recipe.copyWith(
                      id: 'var-$i',
                      title: 'Variasi Ayam Bakar #$i',
                      description:
                          'Lower-sodium air-fried variation #$i with herbs.',
                    ),
                ];

                late BuildContext hostContext;
                await tester.pumpWidget(
                  _materialShell(
                    locale: cfg.locale,
                    theme: cfg.theme,
                    overrides: [
                      authStateProvider.overrideWith(
                        (ref) => _FakeAuthNotifier(user),
                      ),
                      personalizationProvider.overrideWith(
                        _FakePersonalizationNotifier.new,
                      ),
                      recipeCostProvider.overrideWith(
                        (ref, req) => _FakeRecipeCostController(),
                      ),
                      recipeParserControllerProvider.overrideWith(
                        () => _FakeRecipeParserController(parsedJob),
                      ),
                      aiCreditSnapshotProvider.overrideWith(
                        (ref) => Stream.value(snapshot),
                      ),
                      isFeatureEnabledProvider(AppFeature.ads)
                          .overrideWithValue(false),
                    ],
                    home: Scaffold(
                      body: Consumer(
                        builder: (context, ref, _) {
                          hostContext = context;
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ElevatedButton(
                                onPressed: () =>
                                    RecipeImportSheet.show(context),
                                child: const Text('Open Import'),
                              ),
                              ElevatedButton(
                                onPressed: () => VariationSelectionSheet.show(
                                  context: context,
                                  originalRecipe: recipe,
                                  variations: variations,
                                  onSelected: (_) {},
                                  suggestions: const [
                                    VariationGoalSuggestion(
                                      key: 'halal',
                                      category: VariationGoalCategory.dietary,
                                    ),
                                    VariationGoalSuggestion(
                                      key: 'vegan',
                                      category: VariationGoalCategory.dietary,
                                    ),
                                    VariationGoalSuggestion(
                                      key: 'low_cal',
                                      category: VariationGoalCategory.goal,
                                    ),
                                    VariationGoalSuggestion(
                                      key: 'budget',
                                      category: VariationGoalCategory.goal,
                                    ),
                                  ],
                                ),
                                child: const Text('Open Variations'),
                              ),
                              ElevatedButton(
                                onPressed: () =>
                                    showCreateContentSheet(context, ref),
                                child: const Text('Open Create'),
                              ),
                              ElevatedButton(
                                onPressed: () => KitchenActionHubSheet.show(
                                  context: context,
                                  onActionSelected: (_) {},
                                ),
                                child: const Text('Open Kitchen Hub'),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                );
                await tester.pumpAndSettle();

                Future<void> verifyModal(
                  String triggerText,
                  Finder expectedBodyFinder,
                ) async {
                  await tester.tap(find.text(triggerText));
                  await tester.pumpAndSettle();
                  expect(tester.takeException(), isNull);
                  expect(expectedBodyFinder, findsOneWidget);

                  final sheetFinder = find.byType(AppBottomSheet);
                  expect(sheetFinder, findsOneWidget);
                  final sheetRect = tester.getRect(sheetFinder);

                  if (vp.expectDesktop) {
                    expect(find.byType(Dialog), findsOneWidget);
                    expect(
                      sheetRect.width,
                      lessThanOrEqualTo(
                        SleraBreakpoints.desktopModalMaxWidth + 0.1,
                      ),
                    );
                    expect(
                      sheetRect.center.dx,
                      closeTo(vp.size.width / 2, 2.0),
                    );
                    final closeTooltip = MaterialLocalizations.of(
                      tester.element(sheetFinder),
                    ).closeButtonTooltip;
                    final closeBtn = find.byTooltip(closeTooltip);
                    expect(closeBtn, findsOneWidget);
                    await tester.tap(closeBtn);
                    await tester.pumpAndSettle();
                    expect(find.byType(Dialog), findsNothing);
                  } else {
                    expect(find.byType(Dialog), findsNothing);
                    expect(
                      sheetRect.width,
                      lessThanOrEqualTo(vp.size.width + 0.1),
                    );
                    Navigator.of(hostContext, rootNavigator: true).pop();
                    await tester.pumpAndSettle();
                  }
                  expect(find.byType(AppBottomSheet), findsNothing);
                }

                await verifyModal(
                  'Open Import',
                  find.byType(RecipeImportSheet),
                );
                await verifyModal(
                  'Open Variations',
                  find.byType(VariationSelectionSheet),
                );
                final hostT = AppLocalizations.of(hostContext)!;
                await verifyModal(
                  'Open Create',
                  find.text(hostT.createNewPost),
                );
                await verifyModal(
                  'Open Kitchen Hub',
                  find.byType(KitchenActionHubSheet),
                );
              },
            );
          },
        );
      }
    }
  });
}

class _MockHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _MockHttpClient();
}

class _MockHttpClient implements HttpClient {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    final name = invocation.memberName;
    if (name == #getUrl || name == #get || name == #open || name == #openUrl) {
      return Future.value(_MockHttpClientRequest());
    }
    return null;
  }
}

class _MockHttpClientRequest implements HttpClientRequest {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #close) {
      return Future.value(_MockHttpClientResponse());
    }
    if (invocation.memberName == #headers) return _MockHttpHeaders();
    return null;
  }
}

class _MockHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  static const _transparentPng = <int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
    0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
    0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
    0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
  ];

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(_transparentPng).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #statusCode) return 200;
    if (invocation.memberName == #reasonPhrase) return 'OK';
    if (invocation.memberName == #contentLength) return _transparentPng.length;
    if (invocation.memberName == #compressionState) {
      return HttpClientResponseCompressionState.notCompressed;
    }
    if (invocation.memberName == #headers) return _MockHttpHeaders();
    return null;
  }
}

class _MockHttpHeaders implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
