import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:bumbu/features/activity/presentation/pages/notification_page.dart';
import 'package:bumbu/features/auth/presentation/pages/auth_page.dart';
import 'package:bumbu/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:bumbu/features/auth/presentation/pages/verification_waiting_page.dart';
import 'package:bumbu/features/auth/presentation/pages/landing_page.dart';
import 'package:bumbu/features/auth/presentation/providers/auth_provider.dart';
import 'package:bumbu/features/cooking/presentation/pages/cooking_mode_page.dart';
import 'package:bumbu/features/home/presentation/pages/home_page.dart';
import 'package:bumbu/features/pantry/presentation/pages/pantry_page.dart';
import 'package:bumbu/features/recipe/domain/entities/recipe.dart';
import 'package:bumbu/features/recipe/presentation/pages/recipe_detail_page.dart';
import 'package:bumbu/features/recipe/presentation/pages/recipe_editor_page.dart';
import 'package:bumbu/features/shopping/presentation/pages/shopping_page.dart';
import 'package:bumbu/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:bumbu/features/profile/presentation/pages/profile_menu_page.dart';
import 'package:bumbu/features/profile/presentation/pages/profile_page.dart';
import 'package:bumbu/features/profile/presentation/pages/user_profile_detail_page.dart';
import 'package:bumbu/features/profile/presentation/pages/social_user_list_page.dart';
import 'package:bumbu/features/profile/domain/entities/user_profile.dart';
import 'package:bumbu/features/search/presentation/pages/search_page.dart';
import 'package:bumbu/features/splash/presentation/pages/splash_page.dart';
import 'package:bumbu/features/activity/presentation/pages/activity_page.dart';
import 'package:bumbu/features/chat/presentation/pages/chat_page.dart';
import 'package:bumbu/features/kitchen/presentation/pages/kitchen_page.dart';
import 'package:bumbu/features/chat/presentation/pages/chat_room_page.dart';
import 'package:bumbu/features/profile/presentation/pages/household_settings_page.dart';
import 'package:bumbu/features/cooking/presentation/providers/cooking_provider.dart';
import 'package:bumbu/features/personalization/presentation/pages/onboarding_flow_page.dart';
import 'package:bumbu/features/personalization/presentation/providers/personalization_provider.dart';

import 'package:bumbu/app/shell/pages/app_shell.dart';
import 'package:bumbu/app/router/route_names.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

Recipe? recipeRouteExtra(Object? extra) => extra is Recipe ? extra : null;

Map<String, dynamic> mapRouteExtra(Object? extra) {
  if (extra is! Map) return const <String, dynamic>{};

  return {
    for (final entry in extra.entries)
      if (entry.key != null) entry.key.toString(): entry.value,
  };
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final routerNotifier = _AuthRouterNotifier(ref);

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: RouteNames.splash,
    refreshListenable: routerNotifier,
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);

      // If we are still loading the initial auth state, stay on splash
      if (authState.isLoading) return null;

      final user = authState.value;
      final isLoggedIn = user != null;
      final location = state.matchedLocation;

      final isSplash = location == RouteNames.splash;
      final isLanding = location == RouteNames.landing;
      final isAuth =
          location.startsWith(RouteNames.auth) ||
          location == RouteNames.forgotPassword ||
          location == RouteNames.verifyEmail;

      if (!isLoggedIn) {
        // Guest pages are Landing and Auth
        if (isLanding || isAuth) return null;
        // Redirect anything else (like Home or Splash) to Landing
        return RouteNames.landing;
      }

      // If logged in but not verified, redirect to verify-email
      if (!user.emailVerified && location != RouteNames.verifyEmail) {
        return RouteNames.verifyEmail;
      }

      // If logged in and verified, check onboarding
      final personalizationAsync = ref.read(personalizationProvider);
      if (personalizationAsync.hasValue) {
        final data = personalizationAsync.value!;
        final dismissedUserId = ref.read(personalizationDismissedUserProvider);

        // Comprehensive check for onboarding completion or skip
        final alreadyHandled =
            data.isComplete || data.wasSkipped || data.wasSeen;
        final justDismissed = dismissedUserId == user.id;
        final needsOnboarding = !alreadyHandled && !justDismissed;

        if (needsOnboarding && location != RouteNames.onboarding) {
          return RouteNames.onboarding;
        }

        // Prevent going back to onboarding if already handled
        if (alreadyHandled && location == RouteNames.onboarding) {
          return RouteNames.home;
        }
      }

      // If logged in and verified, don't allow guest pages or verify-email
      if (isSplash || isLanding || isAuth) {
        return RouteNames.home;
      }

      return null;
    },
    routes: [
      // ───────── CORE ─────────
      GoRoute(
        path: RouteNames.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: RouteNames.landing,
        builder: (context, state) => const LandingPage(),
      ),
      GoRoute(
        path: RouteNames.auth,
        builder: (context, state) => const AuthPage(),
      ),
      GoRoute(
        path: RouteNames.forgotPassword,
        builder: (context, state) => const ForgotPasswordPage(),
      ),
      GoRoute(
        path: RouteNames.notifications,
        name: 'notifications',
        builder: (context, state) => const NotificationPage(),
      ),
      GoRoute(
        path: RouteNames.verifyEmail,
        builder: (context, state) => const VerificationWaitingPage(),
      ),
      GoRoute(
        path: RouteNames.recipeEditor,
        builder: (context, state) {
          final recipe = recipeRouteExtra(state.extra);
          return RecipeEditorPage(recipe: recipe);
        },
      ),
      GoRoute(
        path: RouteNames.profileMenu,
        builder: (context, state) => const ProfileMenuPage(),
      ),
      GoRoute(
        path: RouteNames.editProfile,
        builder: (context, state) => const EditProfilePage(),
      ),
      GoRoute(
        path: RouteNames.householdSettings,
        builder: (context, state) => const HouseholdSettingsPage(),
      ),
      GoRoute(
        path: RouteNames.onboarding,
        builder: (context, state) => const OnboardingFlowPage(),
      ),
      GoRoute(
        path: RouteNames.personalization,
        builder: (context, state) => const OnboardingFlowPage(),
      ),
      GoRoute(
        path: '/profile/followers/:userId',
        builder: (context, state) {
          final userId = state.pathParameters['userId']!;
          final title = state.uri.queryParameters['title'] ?? '';
          return SocialUserListPage(
            title: title,
            userId: userId,
            type: SocialListType.followers,
          );
        },
      ),
      GoRoute(
        path: '/profile/following/:userId',
        builder: (context, state) {
          final userId = state.pathParameters['userId']!;
          final title = state.uri.queryParameters['title'] ?? '';
          return SocialUserListPage(
            title: title,
            userId: userId,
            type: SocialListType.following,
          );
        },
      ),
      GoRoute(
        path: '/profile/:userId',
        builder: (context, state) {
          final userId = state.pathParameters['userId']!;
          final profile = state.extra is UserProfile
              ? state.extra as UserProfile
              : null;
          return UserProfileDetailPage(userId: userId, profile: profile);
        },
      ),
      GoRoute(
        path: RouteNames.search,
        builder: (context, state) => const SearchPage(),
        routes: [
          GoRoute(
            path: 'user-profile',
            builder: (context, state) {
              if (state.extra is! UserProfile) {
                return const SearchPage();
              }
              final profile = state.extra! as UserProfile;
              return UserProfileDetailPage(
                userId: profile.id,
                profile: profile,
              );
            },
          ),
        ],
      ),

      // ───────── SHELL ─────────
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.home,
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.kitchen,
                builder: (context, state) => const KitchenPage(),
                routes: [
                  GoRoute(
                    path: 'pantry',
                    builder: (context, state) => const PantryPage(),
                  ),
                  GoRoute(
                    path: 'shopping',
                    builder: (context, state) => const ShoppingPage(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.activity,
                builder: (context, state) => const ActivityPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.chat,
                builder: (context, state) => const ChatPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.profile,
                builder: (context, state) => const ProfilePage(),
              ),
            ],
          ),
        ],
      ),

      // ───────── DEEP SCREENS ─────────
      GoRoute(
        path: '${RouteNames.recipeDetail}/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return RecipeDetailPage(id: id);
        },
      ),
      GoRoute(
        path: RouteNames.cooking,
        builder: (context, state) {
          final recipe = recipeRouteExtra(state.extra);
          return _CookingRoutePage(recipe: recipe);
        },
      ),
      GoRoute(
        path: RouteNames.chatRoom,
        builder: (context, state) {
          final extra = mapRouteExtra(state.extra);
          final roomId = extra['roomId']?.toString();
          if (roomId == null || roomId.isEmpty) {
            return const ChatPage();
          }
          return ChatRoomPage(
            roomId: roomId,
            otherParticipantName:
                extra['otherParticipantName']?.toString() ?? '',
            otherParticipantId: extra['otherParticipantId']?.toString(),
            targetMessageId: extra['targetMessageId']?.toString(),
          );
        },
      ),
    ],
  );

  ref.onDispose(routerNotifier.dispose);
  ref.onDispose(router.dispose);

  return router;
});

class _AuthRouterNotifier extends ChangeNotifier {
  _AuthRouterNotifier(Ref ref) {
    ref.listen(authStateProvider, (_, _) => notifyListeners());
    ref.listen(personalizationProvider, (_, _) => notifyListeners());
    ref.listen(
      personalizationDismissedUserProvider,
      (_, _) => notifyListeners(),
    );
  }
}

class _CookingRoutePage extends ConsumerWidget {
  const _CookingRoutePage({required this.recipe});

  final Recipe? recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeRecipe =
        recipe ?? ref.watch(cookingProvider).activeSession?.recipe;
    if (activeRecipe == null) {
      return const ActivityPage();
    }

    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        ref.read(isCookingPageActiveProvider.notifier).state = false;
      },
      child: CookingPage(recipe: activeRecipe),
    );
  }
}
