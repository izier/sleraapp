import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/router/app_router.dart';
import 'package:slera/app/router/route_names.dart';
import 'package:slera/app/shell/pages/app_shell.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/pages/auth_page.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/chat/domain/entities/chat_message.dart';
import 'package:slera/features/chat/presentation/providers/chat_provider.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe_parser/domain/entities/recipe_import_job.dart';
import 'package:slera/features/recipe_parser/presentation/providers/recipe_parser_provider.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/services/firebase/notification_service.dart';
import 'package:slera/shared/providers/app_settings_provider.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';

class _FakeAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  _FakeAuthNotifier() : super(const AsyncData(null));

  void emitUser(AppUser? user) {
    state = AsyncData(user);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSignInNotifier extends StateNotifier<AsyncValue<void>>
    implements SignInNotifier {
  _FakeSignInNotifier() : super(const AsyncData(null));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('route extra helpers', () {
    test('recipeRouteExtra only accepts Recipe extras or maps containing recipe', () {
      final recipe = _recipe('recipe-1');

      expect(recipeRouteExtra(recipe), same(recipe));
      expect(recipeRouteExtra({'recipe': recipe}), same(recipe));
      expect(recipeRouteExtra(null), isNull);
      expect(recipeRouteExtra({'id': 'recipe-1'}), isNull);
    });

    test('mapRouteExtra safely normalizes dynamic map extras', () {
      expect(mapRouteExtra(null), isEmpty);
      expect(mapRouteExtra('bad'), isEmpty);
      expect(
        mapRouteExtra({'roomId': 42, 'targetMessageId': 'm1'}),
        containsPair('roomId', 42),
      );
      expect(mapRouteExtra({1: 'one', null: 'skip'}), equals({'1': 'one'}));
    });
  });

  group('appRedirectLocation', () {
    test(
      'keeps signed-in users on splash while personalization is unknown',
      () {
        expect(
          appRedirectLocation(
            authIsLoading: false,
            isLoggedIn: true,
            emailVerified: true,
            hasUsername: true,
            location: RouteNames.splash,
            personalizationKnown: false,
            personalizationComplete: false,
            personalizationSkipped: false,
            personalizationSeen: false,
            personalizationDismissedForUser: false,
          ),
          isNull,
        );
        expect(
          appRedirectLocation(
            authIsLoading: false,
            isLoggedIn: true,
            emailVerified: true,
            hasUsername: true,
            location: RouteNames.auth,
            personalizationKnown: false,
            personalizationComplete: false,
            personalizationSkipped: false,
            personalizationSeen: false,
            personalizationDismissedForUser: false,
          ),
          RouteNames.splash,
        );
        expect(
          appRedirectLocation(
            authIsLoading: false,
            isLoggedIn: true,
            emailVerified: true,
            hasUsername: true,
            location: RouteNames.onboarding,
            personalizationKnown: false,
            personalizationComplete: false,
            personalizationSkipped: false,
            personalizationSeen: false,
            personalizationDismissedForUser: false,
          ),
          RouteNames.splash,
        );
      },
    );

    test('collapses dismissed personalization into completed gate state', () {
      expect(
        personalizationGateState(
          personalizationKnown: true,
          personalizationComplete: false,
          personalizationSkipped: false,
          personalizationSeen: false,
          personalizationDismissedForUser: true,
        ),
        PersonalizationGateState.completed,
      );
    });

    test('keeps unverified users on verify email and off onboarding', () {
      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: true,
          emailVerified: false,
          hasUsername: true,
          location: RouteNames.onboarding,
          personalizationKnown: true,
          personalizationComplete: false,
          personalizationSkipped: false,
          personalizationSeen: false,
          personalizationDismissedForUser: false,
        ),
        RouteNames.verifyEmail,
      );
      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: true,
          emailVerified: false,
          hasUsername: true,
          location: RouteNames.verifyEmail,
          personalizationKnown: true,
          personalizationComplete: false,
          personalizationSkipped: false,
          personalizationSeen: false,
          personalizationDismissedForUser: false,
        ),
        isNull,
      );
    });

    test('sends verified users from verify email to onboarding or home', () {
      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: true,
          emailVerified: true,
          hasUsername: true,
          location: RouteNames.verifyEmail,
          personalizationKnown: true,
          personalizationComplete: false,
          personalizationSkipped: false,
          personalizationSeen: false,
          personalizationDismissedForUser: false,
        ),
        RouteNames.onboarding,
      );
      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: true,
          emailVerified: true,
          hasUsername: true,
          location: RouteNames.verifyEmail,
          personalizationKnown: true,
          personalizationComplete: true,
          personalizationSkipped: false,
          personalizationSeen: false,
          personalizationDismissedForUser: false,
        ),
        RouteNames.home,
      );
    });

    test(
      'does not redirect already onboarded user to home if coming from settings',
      () {
        expect(
          appRedirectLocation(
            authIsLoading: false,
            isLoggedIn: true,
            emailVerified: true,
            hasUsername: true,
            location: RouteNames.personalization,
            personalizationKnown: true,
            personalizationComplete: true,
            personalizationSkipped: false,
            personalizationSeen: false,
            personalizationDismissedForUser: false,
            isFromSettings: true,
          ),
          isNull,
        );
      },
    );

    test('falls back to landing for guests leaving guest routes', () {
      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: false,
          emailVerified: false,
          hasUsername: false,
          location: RouteNames.home,
          personalizationKnown: false,
          personalizationComplete: false,
          personalizationSkipped: false,
          personalizationSeen: false,
          personalizationDismissedForUser: false,
        ),
        RouteNames.landing,
      );
    });

    test('allows public deep-link routes while keeping private routes on landing when signed out', () {
      expect(isPublicSlugRoute('/faiz'), isTrue);
      expect(isPublicSlugRoute('/abc123RecipeId'), isTrue);
      expect(isPublicSlugRoute('/home'), isFalse);
      expect(isPublicSlugRoute('/auth'), isFalse);

      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: false,
          emailVerified: false,
          hasUsername: false,
          location: '/faiz',
          personalizationKnown: false,
          personalizationComplete: false,
          personalizationSkipped: false,
          personalizationSeen: false,
          personalizationDismissedForUser: false,
        ),
        isNull,
      );
      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: false,
          emailVerified: false,
          hasUsername: false,
          location: RouteNames.recipeDetailPath('recipe-1'),
          personalizationKnown: false,
          personalizationComplete: false,
          personalizationSkipped: false,
          personalizationSeen: false,
          personalizationDismissedForUser: false,
        ),
        isNull,
      );
      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: false,
          emailVerified: false,
          hasUsername: false,
          location: RouteNames.profileMenu,
          personalizationKnown: false,
          personalizationComplete: false,
          personalizationSkipped: false,
          personalizationSeen: false,
          personalizationDismissedForUser: false,
        ),
        RouteNames.landing,
      );
    });

    test(
      'routes signed-in users without usernames to username setup first',
      () {
        expect(
          appRedirectLocation(
            authIsLoading: false,
            isLoggedIn: true,
            emailVerified: true,
            hasUsername: false,
            location: RouteNames.home,
            personalizationKnown: true,
            personalizationComplete: false,
            personalizationSkipped: false,
            personalizationSeen: false,
            personalizationDismissedForUser: false,
          ),
          RouteNames.usernameSetup,
        );
        expect(
          appRedirectLocation(
            authIsLoading: false,
            isLoggedIn: true,
            emailVerified: true,
            hasUsername: false,
            location: RouteNames.usernameSetup,
            personalizationKnown: true,
            personalizationComplete: false,
            personalizationSkipped: false,
            personalizationSeen: false,
            personalizationDismissedForUser: false,
          ),
          isNull,
        );
      },
    );

    test(
      'redirects signed-out user on verifyEmail to landing and allows signed-in user on forgotPassword',
      () {
        expect(
          appRedirectLocation(
            authIsLoading: false,
            isLoggedIn: false,
            emailVerified: false,
            hasUsername: false,
            location: RouteNames.verifyEmail,
            personalizationKnown: false,
            personalizationComplete: false,
            personalizationSkipped: false,
            personalizationSeen: false,
            personalizationDismissedForUser: false,
          ),
          RouteNames.landing,
        );
        expect(
          appRedirectLocation(
            authIsLoading: false,
            isLoggedIn: true,
            emailVerified: true,
            hasUsername: true,
            location: RouteNames.forgotPassword,
            personalizationKnown: true,
            personalizationComplete: true,
            personalizationSkipped: false,
            personalizationSeen: true,
            personalizationDismissedForUser: false,
          ),
          isNull,
        );
      },
    );

    test('allows active guest users on auth while redirecting non-guest users off auth', () {
      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: true,
          emailVerified: true,
          hasUsername: true,
          location: RouteNames.auth,
          personalizationKnown: true,
          personalizationComplete: true,
          personalizationSkipped: false,
          personalizationSeen: true,
          personalizationDismissedForUser: false,
          isGuest: true,
        ),
        isNull,
      );
      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: true,
          emailVerified: true,
          hasUsername: true,
          location: RouteNames.auth,
          personalizationKnown: true,
          personalizationComplete: true,
          personalizationSkipped: false,
          personalizationSeen: true,
          personalizationDismissedForUser: false,
          isGuest: false,
        ),
        RouteNames.home,
      );
      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: true,
          emailVerified: true,
          hasUsername: true,
          location: RouteNames.auth,
          personalizationKnown: false,
          personalizationComplete: false,
          personalizationSkipped: false,
          personalizationSeen: false,
          personalizationDismissedForUser: false,
          isGuest: false,
        ),
        RouteNames.splash,
      );
    });
  });

  testWidgets(
    'AuthPage navigates home when guest user upgrades to real account',
    (tester) async {
      final fakeAuth = _FakeAuthNotifier();
      final fakeSignIn = _FakeSignInNotifier();
      late GoRouter router;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith((_) => fakeAuth),
            signInStateProvider.overrideWith((_) => fakeSignIn),
            localeProvider.overrideWith((_) => const Locale('en')),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              router = GoRouter(
                initialLocation: RouteNames.profile,
                routes: [
                  GoRoute(
                    path: RouteNames.home,
                    builder: (_, _) =>
                        const Scaffold(body: Text('HOME_SCREEN')),
                  ),
                  GoRoute(
                    path: RouteNames.profile,
                    builder: (ctx, _) => Scaffold(
                      body: ElevatedButton(
                        onPressed: () => ctx.push(RouteNames.auth),
                        child: const Text('OPEN_AUTH'),
                      ),
                    ),
                  ),
                  GoRoute(
                    path: RouteNames.auth,
                    builder: (_, _) => const AuthPage(),
                  ),
                ],
              );

              return MaterialApp.router(
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                routerConfig: router,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      fakeAuth.emitUser(
        const AppUser(
          id: 'guest-1',
          email: '',
          username: 'guest_1',
          emailVerified: false,
          isGuest: true,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('OPEN_AUTH'));
      await tester.pumpAndSettle();
      expect(find.byType(AuthPage), findsOneWidget);

      fakeAuth.emitUser(
        const AppUser(
          id: 'user-1',
          email: 'chef@example.com',
          username: 'chef',
          emailVerified: true,
          isGuest: false,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AuthPage), findsNothing);
      expect(find.text('HOME_SCREEN'), findsOneWidget);
    },
  );

  group('shell navigation guards and StatefulShellRoute transitions', () {
    test('isShellBranchLocation distinguishes shell branches from top-level routes', () {
      expect(isShellBranchLocation(RouteNames.home), isTrue);
      expect(isShellBranchLocation(RouteNames.kitchen), isTrue);
      expect(isShellBranchLocation('${RouteNames.kitchen}?tab=pantry'), isTrue);
      expect(isShellBranchLocation(RouteNames.pantry), isTrue);
      expect(isShellBranchLocation(RouteNames.shopping), isTrue);
      expect(isShellBranchLocation('${RouteNames.activity}?tab=history'), isTrue);
      expect(isShellBranchLocation(RouteNames.profile), isTrue);

      expect(isShellBranchLocation(RouteNames.saved), isFalse);
      expect(isShellBranchLocation(RouteNames.profileMenu), isFalse);
      expect(isShellBranchLocation(RouteNames.storageSettings), isFalse);
      expect(isShellBranchLocation(RouteNames.recipeDetailPath('r1')), isFalse);
      expect(isShellBranchLocation(RouteNames.auth), isFalse);
    });

    testWidgets(
      'rapid go() shell exit/re-entry and navigateToAppLocation never trigger Duplicate GlobalKey',
      (tester) async {
        final fakeAuth = _FakeAuthNotifier();
        fakeAuth.emitUser(
          const AppUser(
            id: 'user-shell',
            email: 'chef@example.com',
            username: 'chef',
            emailVerified: true,
          ),
        );
        late GoRouter router;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateProvider.overrideWith((_) => fakeAuth),
              recipeParserControllerProvider.overrideWith(
                _FakeRecipeParserController.new,
              ),
              chatRoomsProvider.overrideWith(
                (_) => Stream.value(const <ChatRoom>[]),
              ),
              notificationCountProvider.overrideWith((_) => 0),
              localeProvider.overrideWith((_) => const Locale('en')),
            ],
            child: Builder(
              builder: (context) {
                router = GoRouter(
                  navigatorKey: rootNavigatorKey,
                  initialLocation: RouteNames.home,
                  routes: [
                    GoRoute(
                      path: '${RouteNames.recipeDetail}/:id',
                      builder: (_, state) => Scaffold(
                        body: Text('RECIPE_${state.pathParameters['id']}'),
                      ),
                    ),
                    StatefulShellRoute.indexedStack(
                      pageBuilder: (context, state, navigationShell) =>
                          buildAppShellPage(
                            state,
                            AppShell(navigationShell: navigationShell),
                          ),
                      branches: [
                        StatefulShellBranch(
                          routes: [
                            GoRoute(
                              path: RouteNames.home,
                              builder: (_, _) => const Center(child: Text('HOME_TAB')),
                            ),
                          ],
                        ),
                        StatefulShellBranch(
                          routes: [
                            GoRoute(
                              path: RouteNames.kitchen,
                              builder: (_, _) => const Center(child: Text('KITCHEN_TAB')),
                              routes: [
                                GoRoute(
                                  path: 'pantry',
                                  builder: (_, _) => const Center(child: Text('PANTRY_TAB')),
                                ),
                                GoRoute(
                                  path: 'shopping',
                                  builder: (_, _) => const Center(child: Text('SHOPPING_TAB')),
                                ),
                              ],
                            ),
                          ],
                        ),
                        StatefulShellBranch(
                          routes: [
                            GoRoute(
                              path: RouteNames.activity,
                              builder: (_, _) => const Center(child: Text('ACTIVITY_TAB')),
                            ),
                          ],
                        ),
                        StatefulShellBranch(
                          routes: [
                            GoRoute(
                              path: RouteNames.profile,
                              builder: (_, _) => const Center(child: Text('PROFILE_TAB')),
                              routes: [
                                GoRoute(
                                  path: 'menu',
                                  parentNavigatorKey: rootNavigatorKey,
                                  builder: (_, _) => const Scaffold(body: Text('MENU_PAGE')),
                                ),
                                GoRoute(
                                  path: 'saved',
                                  parentNavigatorKey: rootNavigatorKey,
                                  builder: (_, _) => const Scaffold(body: Text('SAVED_PAGE')),
                                ),
                                GoRoute(
                                  path: 'storage',
                                  parentNavigatorKey: rootNavigatorKey,
                                  builder: (_, _) => const Scaffold(body: Text('STORAGE_PAGE')),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                );

                return MaterialApp.router(
                  theme: appLightTheme.copyWith(
                    extensions: [AppThemeExtension.light],
                  ),
                  localizationsDelegates: AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  routerConfig: router,
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('HOME_TAB'), findsOneWidget);

        // Open and dismiss a root-navigator modal bottom sheet while on shell
        final modalContext = rootNavigatorKey.currentContext!;
        AppBottomSheet.show<void>(
          context: modalContext,
          title: 'Test Sheet',
          child: const Text('SHEET_CONTENT'),
        );
        await tester.pumpAndSettle();
        expect(find.text('SHEET_CONTENT'), findsOneWidget);
        Navigator.of(modalContext, rootNavigator: true).pop();
        await tester.pumpAndSettle();

        // Push a top-level route and pop back
        router.push(RouteNames.saved);
        await tester.pumpAndSettle();
        expect(find.text('SAVED_PAGE'), findsOneWidget);
        router.pop();
        await tester.pumpAndSettle();
        expect(find.text('HOME_TAB'), findsOneWidget);

        // Rapid go() transitions across shell & full-screen /profile/* routes within <300ms
        router.go(RouteNames.storageSettings);
        await tester.pump();
        router.go(RouteNames.home);
        await tester.pump();
        router.go(RouteNames.profileMenu);
        await tester.pump(const Duration(milliseconds: 50));
        router.go(RouteNames.profile);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('PROFILE_TAB'), findsOneWidget);

        // navigateToAppLocation routes shell branches with go() instead of stacking shells
        navigateToAppLocation(router, RouteNames.home);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('HOME_TAB'), findsOneWidget);

        navigateToAppLocation(router, RouteNames.shopping);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('SHOPPING_TAB'), findsOneWidget);
      },
    );
  });
}

class _FakeRecipeParserController extends RecipeParserController {
  @override
  Future<RecipeImportJob?> build() async => null;
}

Recipe _recipe(String id) {
  return Recipe(
    id: id,
    title: 'Test recipe',
    description: '',
    ingredients: const [],
    steps: const [],
    authorId: 'author-1',
    createdAt: DateTime.utc(2026),
    servings: 1,
    sourceType: 'manual',
    originalLanguage: 'en',
  );
}
