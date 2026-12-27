import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:slera/app/theme/tokens/app_icons.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/buttons/slera_button.dart';
import 'package:slera/shared/widgets/layout/app_empty_state.dart';

import 'package:slera/features/activity/presentation/pages/notification_page.dart';
import 'package:slera/features/activity/presentation/pages/activity_stats_page.dart';
import 'package:slera/features/auth/presentation/pages/auth_page.dart';
import 'package:slera/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:slera/features/auth/presentation/pages/username_setup_page.dart';
import 'package:slera/features/auth/presentation/pages/verification_waiting_page.dart';
import 'package:slera/features/auth/presentation/pages/landing_page.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/cooking/presentation/pages/cooking_mode_page.dart';
import 'package:slera/features/home/presentation/pages/home_page.dart';
import 'package:slera/features/pantry/presentation/pages/pantry_page.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/presentation/pages/recipe_detail_page.dart';
import 'package:slera/features/recipe/presentation/pages/recipe_editor_page.dart';
import 'package:slera/features/shopping/presentation/pages/shopping_page.dart';
import 'package:slera/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:slera/features/profile/presentation/pages/profile_menu_page.dart';
import 'package:slera/features/profile/presentation/pages/saved_recipes_page.dart';
import 'package:slera/features/profile/presentation/pages/profile_page.dart';
import 'package:slera/features/profile/presentation/pages/user_profile_detail_page.dart';
import 'package:slera/features/profile/presentation/pages/social_user_list_page.dart';
import 'package:slera/features/profile/presentation/pages/blocked_users_page.dart';
import 'package:slera/features/profile/presentation/pages/reports_page.dart';
import 'package:slera/features/profile/presentation/pages/privacy_policy_page.dart';
import 'package:slera/features/profile/presentation/pages/terms_of_service_page.dart';
import 'package:slera/features/profile/presentation/pages/household_settings_page.dart';
import 'package:slera/features/profile/domain/entities/user_profile.dart';
import 'package:slera/features/profile/presentation/settings/profile_settings_page_factory.dart';
import 'package:slera/features/search/presentation/pages/search_page.dart';
import 'package:slera/features/splash/presentation/pages/splash_page.dart';
import 'package:slera/features/activity/presentation/pages/activity_page.dart';
import 'package:slera/features/chat/presentation/pages/chat_page.dart';
import 'package:slera/features/kitchen/presentation/pages/kitchen_page.dart';
import 'package:slera/features/chat/presentation/pages/chat_room_page.dart';
import 'package:slera/features/chat/presentation/pages/chat_detail_page.dart';
import 'package:slera/features/chat/presentation/pages/group_info_page.dart';
import 'package:slera/features/chat/presentation/widgets/forward_chat_picker_sheet.dart';
import 'package:slera/features/cooking/presentation/providers/cooking_provider.dart';
import 'package:slera/features/personalization/presentation/pages/onboarding_flow_page.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/lists/presentation/pages/list_detail_page.dart';

import 'package:slera/app/shell/pages/app_shell.dart';
import 'package:slera/shared/widgets/loading/apple_loading_indicator.dart';
import 'package:slera/app/router/route_names.dart';
import 'package:slera/shared/widgets/media/web_embed_pointer_guard.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

class GuestModeNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void enterGuestMode() => state = true;

  void exitGuestMode() => state = false;
}

/// Session flag allowing unauthenticated visitors to explore Phase 1 discovery
/// and cook-mode surfaces before signing up.
final guestModeProvider = NotifierProvider<GuestModeNotifier, bool>(
  GuestModeNotifier.new,
);

Recipe? recipeRouteExtra(Object? extra) {
  if (extra is Recipe) return extra;
  if (extra is Map && extra['recipe'] is Recipe) {
    return extra['recipe'] as Recipe;
  }
  return null;
}

enum PersonalizationGateState { unknown, needsOnboarding, completed }

Map<String, dynamic> mapRouteExtra(Object? extra) {
  if (extra is! Map) return const <String, dynamic>{};

  return {
    for (final entry in extra.entries)
      if (entry.key != null) entry.key.toString(): entry.value,
  };
}

PersonalizationGateState personalizationGateState({
  required bool personalizationKnown,
  required bool personalizationComplete,
  required bool personalizationSkipped,
  required bool personalizationSeen,
  required bool personalizationDismissedForUser,
}) {
  if (!personalizationKnown) return PersonalizationGateState.unknown;

  final alreadyHandled =
      personalizationComplete ||
      personalizationSkipped ||
      personalizationSeen ||
      personalizationDismissedForUser;

  return alreadyHandled
      ? PersonalizationGateState.completed
      : PersonalizationGateState.needsOnboarding;
}

String _normalizeRouteLocation(String location) {
  final rawPath = Uri.tryParse(location)?.path ?? location;
  if (rawPath.length <= 1) return rawPath;
  final trimmed = rawPath.replaceFirst(RegExp(r'/+$'), '');
  return trimmed.isEmpty ? '/' : trimmed;
}

bool isGuestAllowedRoute(String location) {
  final normalized = _normalizeRouteLocation(location);
  if (normalized == RouteNames.home ||
      normalized == RouteNames.kitchen ||
      normalized == RouteNames.pantry ||
      normalized == RouteNames.shopping ||
      normalized == RouteNames.activity ||
      normalized == RouteNames.activityStats ||
      normalized == RouteNames.chat ||
      normalized == RouteNames.profile ||
      normalized == RouteNames.search ||
      normalized == RouteNames.cooking ||
      normalized == RouteNames.privacy ||
      normalized == RouteNames.terms ||
      normalized == RouteNames.privacyPolicy) {
    return true;
  }
  if (normalized.startsWith('${RouteNames.profile}/')) {
    const protectedProfileSubroutes = {
      RouteNames.profileMenu,
      RouteNames.saved,
      RouteNames.editProfile,
      RouteNames.householdSettings,
      RouteNames.accountSettings,
      RouteNames.preferencesSettings,
      RouteNames.aiCreditsSettings,
      RouteNames.sleraPointsSettings,
      RouteNames.privacySafetySettings,
      RouteNames.notificationSettings,
      RouteNames.billingPlansSettings,
      RouteNames.storageSettings,
      RouteNames.blockedUsers,
      RouteNames.reports,
    };
    return !protectedProfileSubroutes.contains(normalized);
  }
  return normalized.startsWith('${RouteNames.recipeDetail}/') ||
      normalized == RouteNames.recipeDetail ||
      normalized.startsWith('${RouteNames.listDetail}/') ||
      normalized == RouteNames.listDetail;
}

String? appRedirectLocation({
  required bool authIsLoading,
  required bool isLoggedIn,
  required bool emailVerified,
  required bool hasUsername,
  required String location,
  required bool personalizationKnown,
  required bool personalizationComplete,
  required bool personalizationSkipped,
  required bool personalizationSeen,
  required bool personalizationDismissedForUser,
  bool isFromSettings = false,
  bool isGuestMode = false,
}) {
  if (authIsLoading) return null;

  final normalized = _normalizeRouteLocation(location);
  if (normalized == RouteNames.privacy || normalized == RouteNames.terms) {
    return null;
  }

  final isSplash = normalized == RouteNames.splash;
  final isLanding = normalized == RouteNames.landing;
  final isVerifyEmail = normalized == RouteNames.verifyEmail;
  final isUsernameSetup = normalized == RouteNames.usernameSetup;
  final isForgotPassword = normalized == RouteNames.forgotPassword;
  final isAuthRoot = normalized.startsWith(RouteNames.auth);
  final isGuestAuth = isAuthRoot || isForgotPassword;
  final isOnboarding =
      normalized == RouteNames.onboarding ||
      normalized == RouteNames.personalization;

  if (!isLoggedIn) {
    if (isGuestAuth) return null;
    if (isGuestMode) {
      if (isSplash || isLanding) return RouteNames.home;
      if (isGuestAllowedRoute(normalized)) return null;
      return RouteNames.auth;
    }
    if (isLanding) return null;
    if (normalized.startsWith('${RouteNames.recipeDetail}/') ||
        normalized.startsWith('${RouteNames.listDetail}/')) {
      return null;
    }
    return RouteNames.landing;
  }

  if (!hasUsername) {
    return isUsernameSetup ? null : RouteNames.usernameSetup;
  }

  if (!emailVerified) {
    return isVerifyEmail ? null : RouteNames.verifyEmail;
  }

  final personalizationGate = personalizationGateState(
    personalizationKnown: personalizationKnown,
    personalizationComplete: personalizationComplete,
    personalizationSkipped: personalizationSkipped,
    personalizationSeen: personalizationSeen,
    personalizationDismissedForUser: personalizationDismissedForUser,
  );

  if (personalizationGate == PersonalizationGateState.unknown) {
    if (isSplash) return null;
    if (isLanding || isGuestAuth || isUsernameSetup) {
      return RouteNames.splash;
    }
    if (isOnboarding && !isFromSettings) {
      return RouteNames.splash;
    }
  }

  if (personalizationGate == PersonalizationGateState.needsOnboarding) {
    if (!isOnboarding) return RouteNames.onboarding;
  }

  if (personalizationGate == PersonalizationGateState.completed) {
    if (isOnboarding && !isFromSettings) return RouteNames.home;
  }

  if (isSplash || isLanding || isAuthRoot || isVerifyEmail || isUsernameSetup) {
    return RouteNames.home;
  }

  return null;
}

bool isShellBranchLocation(String location) {
  final path = Uri.tryParse(location)?.path ?? location;
  return path == RouteNames.home ||
      path == RouteNames.kitchen ||
      path == RouteNames.pantry ||
      path == RouteNames.shopping ||
      path == RouteNames.activity ||
      path == RouteNames.profile;
}

void navigateToAppLocation(
  GoRouter router,
  String location, {
  Object? extra,
}) {
  if (isShellBranchLocation(location)) {
    router.go(location, extra: extra);
  } else {
    router.push(location, extra: extra);
  }
}

@visibleForTesting
Page<void> buildAppShellPage(
  GoRouterState state,
  Widget child,
) {
  return NoTransitionPage<void>(
    key: state.pageKey,
    child: child,
  );
}

Page<void> _sleraTransitionPage(
  GoRouterState state,
  Widget child,
) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: const Duration(milliseconds: 220),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.disableAnimationsOf(context)) {
        return child;
      }
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.02),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final routerNotifier = _AuthRouterNotifier(ref);

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    observers: [WebModalRouteObserver()],
    initialLocation: RouteNames.splash,
    refreshListenable: routerNotifier,
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);

      // If we are still loading the initial auth state, stay on splash
      if (authState.isLoading) return null;

      final user = authState.value;
      final topPath = state.topRoute?.path;
      final location = _normalizeRouteLocation(
        (topPath == RouteNames.auth ||
                topPath == RouteNames.forgotPassword ||
                topPath == RouteNames.verifyEmail ||
                topPath == RouteNames.usernameSetup)
            ? topPath!
            : (state.uri.path.isNotEmpty
                  ? state.uri.path
                  : state.matchedLocation),
      );
      final personalizationAsync = ref.read(personalizationProvider);
      final personalization = personalizationAsync.hasValue
          ? personalizationAsync.value
          : null;
      final personalizationBelongsToUser =
          user != null && personalization?.userId == user.id;
      final dismissedUserId = ref.read(personalizationDismissedUserProvider);
      final isFromSettings = state.uri.queryParameters['source'] == 'settings';

      final isLocallyComplete = user != null &&
          Hive.isBoxOpen('settings') &&
          Hive.box('settings').get('personalization_completed_${user.id}') == true;

      return appRedirectLocation(
        authIsLoading: false,
        isLoggedIn: user != null,
        emailVerified: (user?.isGuest ?? false) || (user?.emailVerified ?? false),
        hasUsername: user?.username.trim().isNotEmpty == true,
        location: location,
        personalizationKnown:
            user == null ||
            user.isGuest ||
            isLocallyComplete ||
            personalizationAsync.hasError ||
            (personalizationAsync.hasValue && personalizationBelongsToUser),
        personalizationComplete:
            (user?.isGuest ?? false) ||
            (personalization?.isComplete ?? false) ||
            isLocallyComplete,
        personalizationSkipped: personalization?.wasSkipped ?? false,
        personalizationSeen:
            (personalization?.wasSeen ?? false) || isLocallyComplete,
        personalizationDismissedForUser:
            (user?.isGuest ?? false) ||
            (user != null && dismissedUserId == user.id) ||
            isLocallyComplete ||
            (user != null && personalizationAsync.hasError),
        isFromSettings: isFromSettings,
        isGuestMode: ref.read(guestModeProvider),
      );
    },
    errorBuilder: (context, state) => const _RouteFallbackPage(),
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
        path: RouteNames.usernameSetup,
        builder: (context, state) => const UsernameSetupPage(),
      ),
      GoRoute(
        path: RouteNames.verifyEmail,
        builder: (context, state) => const VerificationWaitingPage(),
      ),
      GoRoute(
        path: RouteNames.privacy,
        builder: (context, state) => const PrivacyPolicyPage(),
      ),
      GoRoute(
        path: RouteNames.terms,
        builder: (context, state) => const TermsOfServicePage(),
      ),
      GoRoute(
        path: RouteNames.recipeEditor,
        builder: (context, state) {
          final recipe = recipeRouteExtra(state.extra);
          return RecipeEditorPage(recipe: recipe);
        },
      ),
      GoRoute(
        path: RouteNames.householdJoin,
        builder: (context, state) {
          final joinId = state.uri.queryParameters['id'];
          return HouseholdSettingsPage(joinHouseholdId: joinId);
        },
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
      GoRoute(
        path: RouteNames.notifications,
        name: 'notifications',
        builder: (context, state) => const NotificationPage(),
      ),

      // ───────── SHELL ─────────
      StatefulShellRoute(
        navigatorContainerBuilder: (context, navigationShell, children) =>
            _AnimatedBranchContainer(
              currentIndex: navigationShell.currentIndex,
              children: children,
            ),
        pageBuilder: (context, state, navigationShell) => buildAppShellPage(
          state,
          AppShell(navigationShell: navigationShell),
        ),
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
                routes: [
                  GoRoute(
                    path: 'stats',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => const ActivityStatsPage(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.profile,
                builder: (context, state) => const ProfilePage(),
                routes: [
                  GoRoute(
                    path: 'menu',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => const ProfileMenuPage(),
                  ),
                  GoRoute(
                    path: 'saved',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => const SavedRecipesPage(),
                  ),
                  GoRoute(
                    path: 'edit',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => const EditProfilePage(),
                  ),
                  GoRoute(
                    path: 'household',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) =>
                        profileSettingsPageForRoute(state.matchedLocation),
                  ),
                  GoRoute(
                    path: 'account',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) =>
                        profileSettingsPageForRoute(state.matchedLocation),
                  ),
                  GoRoute(
                    path: 'preferences',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) =>
                        profileSettingsPageForRoute(state.matchedLocation),
                  ),
                  GoRoute(
                    path: 'ai-credits',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) =>
                        profileSettingsPageForRoute(state.matchedLocation),
                  ),
                  GoRoute(
                    path: 'slera-points',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) =>
                        profileSettingsPageForRoute(state.matchedLocation),
                  ),
                  GoRoute(
                    path: 'privacy-safety',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) =>
                        profileSettingsPageForRoute(state.matchedLocation),
                  ),
                  GoRoute(
                    path: 'notification-settings',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) =>
                        profileSettingsPageForRoute(state.matchedLocation),
                  ),
                  GoRoute(
                    path: 'billing-plans',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) =>
                        profileSettingsPageForRoute(state.matchedLocation),
                  ),
                  GoRoute(
                    path: 'storage',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) =>
                        profileSettingsPageForRoute(state.matchedLocation),
                  ),
                  GoRoute(
                    path: 'blocked-users',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => const BlockedUsersPage(),
                  ),
                  GoRoute(
                    path: 'reports',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => const ReportsPage(),
                  ),
                  GoRoute(
                    path: 'privacy-policy',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => const PrivacyPolicyPage(),
                  ),
                  GoRoute(
                    path: 'followers/:userId',
                    parentNavigatorKey: rootNavigatorKey,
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
                    path: 'following/:userId',
                    parentNavigatorKey: rootNavigatorKey,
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
                    path: ':userId',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) {
                      final userId = state.pathParameters['userId']!;
                      final profile = state.extra is UserProfile
                          ? state.extra as UserProfile
                          : null;
                      return UserProfileDetailPage(
                        userId: userId,
                        profile: profile,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),

      // ───────── DEEP SCREENS ─────────
      GoRoute(
        path: RouteNames.chat,
        builder: (context, state) => const ChatPage(),
      ),
      GoRoute(
        path: '${RouteNames.recipeDetail}/:id',
        pageBuilder: (context, state) {
          final id = state.pathParameters['id']!;
          return _sleraTransitionPage(state, RecipeDetailPage(id: id));
        },
      ),
      GoRoute(
        path: '${RouteNames.listDetail}/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return ListDetailPage(listId: id);
        },
      ),
      GoRoute(
        path: '/collection/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return ListDetailPage(listId: id);
        },
      ),
      GoRoute(
        path: RouteNames.cooking,
        builder: (context, state) {
          final recipe = recipeRouteExtra(state.extra);
          final recipeId = mapRouteExtra(state.extra)['recipeId']?.toString();
          return _CookingRoutePage(recipe: recipe, recipeId: recipeId);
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
            initialForwardingPayload:
                extra['forwardingPayload'] as ForwardingPayload?,
          );
        },
      ),
      GoRoute(
        path: RouteNames.chatDetail,
        builder: (context, state) {
          final extra = mapRouteExtra(state.extra);
          final roomId = extra['roomId']?.toString() ?? '';
          return ChatDetailPage(
            roomId: roomId,
            otherParticipantName:
                extra['otherParticipantName']?.toString() ?? '',
            otherParticipantId: extra['otherParticipantId']?.toString(),
          );
        },
      ),
      GoRoute(
        path: RouteNames.groupInfo,
        builder: (context, state) {
          final extra = mapRouteExtra(state.extra);
          final roomId = extra['roomId']?.toString() ?? '';
          final groupName = extra['groupName']?.toString() ?? 'Group';
          return GroupInfoPage(
            roomId: roomId,
            groupName: groupName,
          );
        },
      ),
      // Root-level vanity/permalink resolver: /<username> or /<recipeId>
      // Placed last so reserved routes always take precedence.
      GoRoute(
        path: '/:slug',
        pageBuilder: (context, state) {
          final slug = state.pathParameters['slug'] ?? '';
          return _sleraTransitionPage(
            state,
            _PublicSlugResolverPage(slug: slug),
          );
        },
      ),
    ],
  );

  ref.onDispose(routerNotifier.dispose);
  ref.onDispose(router.dispose);

  return router;
});

typedef _RouterRedirectSignal = ({
  bool authIsLoading,
  String? userId,
  bool emailVerified,
  bool hasUsername,
  bool isGuestMode,
  String? personalizationUserId,
  bool personalizationHasValue,
  bool personalizationHasError,
  bool personalizationComplete,
  bool personalizationSkipped,
  bool personalizationSeen,
  String? dismissedUserId,
});

class _AuthRouterNotifier extends ChangeNotifier {
  _AuthRouterNotifier(this._ref) : _lastSignal = _readSignal(_ref) {
    _ref.listen(authStateProvider, (_, next) {
      if (next.value != null && _ref.read(guestModeProvider)) {
        _ref.read(guestModeProvider.notifier).exitGuestMode();
      }
      _notifyIfSignalChanged();
    });
    _ref.listen(guestModeProvider, (_, _) => _notifyIfSignalChanged());
    _ref.listen(personalizationProvider, (_, _) => _notifyIfSignalChanged());
    _ref.listen(
      personalizationDismissedUserProvider,
      (_, _) => _notifyIfSignalChanged(),
    );
  }

  final Ref _ref;
  _RouterRedirectSignal _lastSignal;

  static _RouterRedirectSignal _readSignal(Ref ref) {
    final auth = ref.read(authStateProvider);
    final user = auth.asData?.value;
    final personalizationAsync = ref.read(personalizationProvider);
    final personalization = personalizationAsync.asData?.value;
    return (
      authIsLoading: auth.isLoading,
      userId: user?.id,
      emailVerified: user?.emailVerified ?? false,
      hasUsername: user?.username.trim().isNotEmpty == true,
      isGuestMode: ref.read(guestModeProvider),
      personalizationUserId: personalization?.userId,
      personalizationHasValue: personalizationAsync.hasValue,
      personalizationHasError: personalizationAsync.hasError,
      personalizationComplete: personalization?.isComplete ?? false,
      personalizationSkipped: personalization?.wasSkipped ?? false,
      personalizationSeen: personalization?.wasSeen ?? false,
      dismissedUserId: ref.read(personalizationDismissedUserProvider),
    );
  }

  void _notifyIfSignalChanged() {
    final nextSignal = _readSignal(_ref);
    if (nextSignal == _lastSignal) return;
    _lastSignal = nextSignal;
    notifyListeners();
  }
}

class _RouteFallbackPage extends ConsumerWidget {
  const _RouteFallbackPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final isGuestMode = ref.watch(guestModeProvider);
    final target = user == null
        ? (isGuestMode ? RouteNames.home : RouteNames.landing)
        : (user.emailVerified ? RouteNames.home : RouteNames.verifyEmail);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        context.go(target);
      }
    });

    return const Scaffold(
      body: Center(child: AppleLoadingIndicator()),
    );
  }
}

class _CookingRoutePage extends ConsumerStatefulWidget {
  const _CookingRoutePage({required this.recipe, this.recipeId});

  final Recipe? recipe;
  final String? recipeId;

  @override
  ConsumerState<_CookingRoutePage> createState() => _CookingRoutePageState();
}

class _CookingRoutePageState extends ConsumerState<_CookingRoutePage> {
  Recipe? _stickyRecipe;

  @override
  void initState() {
    super.initState();
    _stickyRecipe = widget.recipe;
  }

  @override
  void didUpdateWidget(covariant _CookingRoutePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.recipe != null) {
      _stickyRecipe = widget.recipe;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionRecipe = ref.watch(
      cookingProvider.select((s) {
        final id = widget.recipeId;
        if (id != null && id.isNotEmpty) {
          return s.sessions[id]?.recipe ?? s.activeSession?.recipe;
        }
        return s.activeSession?.recipe;
      }),
    );
    if (sessionRecipe != null &&
        (_stickyRecipe == null || _stickyRecipe!.id == sessionRecipe.id)) {
      _stickyRecipe = sessionRecipe;
    }

    final activeRecipe = widget.recipe ?? _stickyRecipe ?? sessionRecipe;
    if (activeRecipe == null) {
      return const Scaffold(
        body: Center(child: AppleLoadingIndicator()),
      );
    }

    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        ref.read(isCookingPageActiveProvider.notifier).state = false;
      },
      child: CookingPage(recipe: activeRecipe),
    );
  }
}

/// Zero-`saveLayer` container for [StatefulShellRoute] branches that keeps
/// every branch mounted and alive ([IndexedStack] + [TickerMode] +
/// [RepaintBoundary]) so tab switches are instant across all platforms.
class _AnimatedBranchContainer extends StatelessWidget {
  const _AnimatedBranchContainer({
    required this.currentIndex,
    required this.children,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return IndexedStack(
      index: currentIndex,
      children: List<Widget>.generate(children.length, (index) {
        final isCurrent = index == currentIndex;
        return RepaintBoundary(
          child: TickerMode(
            enabled: isCurrent,
            child: AnimatedOpacity(
              opacity: isCurrent ? 1.0 : 0.0,
              duration: duration,
              curve: Curves.easeOutCubic,
              child: children[index],
            ),
          ),
        );
      }),
    );
  }
}

class _PublicSlugResolverPage extends StatefulWidget {
  const _PublicSlugResolverPage({required this.slug});

  final String slug;

  @override
  State<_PublicSlugResolverPage> createState() =>
      _PublicSlugResolverPageState();
}

class _PublicSlugResolverPageState extends State<_PublicSlugResolverPage> {
  late Future<({String? userId, String? recipeId})> _lookupFuture;

  @override
  void initState() {
    super.initState();
    _lookupFuture = _resolveSlug(widget.slug);
  }

  @override
  void didUpdateWidget(covariant _PublicSlugResolverPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slug != widget.slug) {
      _lookupFuture = _resolveSlug(widget.slug);
    }
  }

  Future<({String? userId, String? recipeId})> _resolveSlug(String raw) async {
    final cleaned = raw.trim().replaceFirst(RegExp(r'^@+'), '');
    if (cleaned.isEmpty || cleaned.contains('/')) {
      return (userId: null, recipeId: null);
    }
    final db = FirebaseFirestore.instance;
    final lower = cleaned.toLowerCase();
    try {
      final usernameDoc = await db.collection('usernames').doc(lower).get();
      if (usernameDoc.exists) {
        final uid = usernameDoc.data()?['userId']?.toString();
        if (uid != null && uid.isNotEmpty) {
          return (userId: uid, recipeId: null);
        }
      }
    } catch (_) {}
    try {
      final recipeDoc = await db.collection('recipes').doc(cleaned).get();
      if (recipeDoc.exists) {
        return (userId: null, recipeId: cleaned);
      }
    } catch (_) {}
    return (userId: null, recipeId: null);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return FutureBuilder<({String? userId, String? recipeId})>(
      future: _lookupFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: AppleLoadingIndicator()),
          );
        }
        final resolved = snapshot.data;
        if (resolved?.userId != null) {
          return UserProfileDetailPage(userId: resolved!.userId!);
        }
        if (resolved?.recipeId != null) {
          return RecipeDetailPage(id: resolved!.recipeId!);
        }
        return Scaffold(
          body: Center(
            child: AppEmptyState(
              iconPair: AppIcons.search,
              title: t.slugNotFoundTitle,
              message: t.slugNotFoundSubtitle,
              action: SleraButton.filled(
                label: t.backToHome,
                onPressed: () => context.go(RouteNames.home),
              ),
            ),
          ),
        );
      },
    );
  }
}
