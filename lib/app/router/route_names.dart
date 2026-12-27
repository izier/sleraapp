class RouteNames {
  // Core
  static const splash = '/';
  static const landing = '/landing';
  static const auth = '/auth';
  static const forgotPassword = '/forgot-password';
  static const usernameSetup = '/username';
  static const verifyEmail = '/verify-email';
  static const privacy = '/privacy';
  static const terms = '/terms';

  // Main Shell
  static const home = '/home';
  static const kitchen = '/kitchen';
  static const activity = '/activity';
  static const chat = '/chat';
  static const profile = '/profile';
  static String userProfilePath(String id) =>
      '$profile/${Uri.encodeComponent(id)}';
  static String publicUsernamePath(String username) =>
      '/${Uri.encodeComponent(username.trim().toLowerCase())}';
  static String publicRecipePath(String id) =>
      '/${Uri.encodeComponent(id.trim())}';
  static const profileMenu = '/profile/menu';
  static const saved = '/profile/saved';
  static const editProfile = '/profile/edit';
  static const householdSettings = '/profile/household';
  static const householdJoin = '/household/join';
  static const accountSettings = '/profile/account';
  static const preferencesSettings = '/profile/preferences';
  static const aiCreditsSettings = '/profile/ai-credits';
  static const sleraPointsSettings = '/profile/slera-points';
  static const privacySafetySettings = '/profile/privacy-safety';
  static const notificationSettings = '/profile/notification-settings';
  static const billingPlansSettings = '/profile/billing-plans';
  static const storageSettings = '/profile/storage';
  static const blockedUsers = '/profile/blocked-users';
  static const reports = '/profile/reports';
  static const privacyPolicy = '/profile/privacy-policy';
  static const personalization = '/personalization';

  /// Full-screen search (recipes + people).
  static const search = '/search';
  static const notifications = '/notifications';

  // Home
  static const recipeDetail = '/recipe';
  static const recipeEditor = '/recipe-editor';
  static String recipeDetailPath(String id) =>
      '$recipeDetail/${Uri.encodeComponent(id)}';
  static const listDetail = '/list';
  static String listDetailPath(String id) =>
      '$listDetail/${Uri.encodeComponent(id)}';
  static const collectionDetail = listDetail;
  static String collectionDetailPath(String id) => listDetailPath(id);

  // Kitchen
  static const pantry = '/kitchen/pantry';
  static const shopping = '/kitchen/shopping';

  // Activity
  static const activityCurrent = '/activity/current';
  static const activityHistory = '/activity/history';
  static const activityStats = '/activity/stats';

  // Chat
  static const chatRoom = '/chat/room';
  static const chatDetail = '/chat/detail';
  static const groupInfo = '/chat/group-info';

  // Cooking
  static const cooking = '/cooking';
  static const onboarding = '/onboarding';
}
