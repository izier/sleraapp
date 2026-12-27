import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id')
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Slera'**
  String get appName;

  /// No description provided for @motto.
  ///
  /// In en, this message translates to:
  /// **'Your kitchen. Your flow.'**
  String get motto;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @kitchen.
  ///
  /// In en, this message translates to:
  /// **'Kitchen'**
  String get kitchen;

  /// No description provided for @activity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activity;

  /// No description provided for @chat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chat;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @discovery.
  ///
  /// In en, this message translates to:
  /// **'Discovery'**
  String get discovery;

  /// No description provided for @social.
  ///
  /// In en, this message translates to:
  /// **'Social'**
  String get social;

  /// No description provided for @recipes.
  ///
  /// In en, this message translates to:
  /// **'Recipes'**
  String get recipes;

  /// No description provided for @pantry.
  ///
  /// In en, this message translates to:
  /// **'Pantry'**
  String get pantry;

  /// No description provided for @shopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get shopping;

  /// No description provided for @cooking.
  ///
  /// In en, this message translates to:
  /// **'Cooking'**
  String get cooking;

  /// No description provided for @personalization.
  ///
  /// In en, this message translates to:
  /// **'Personalization'**
  String get personalization;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get getStarted;

  /// No description provided for @createANewAccount.
  ///
  /// In en, this message translates to:
  /// **'Join our community of food lovers.'**
  String get createANewAccount;

  /// No description provided for @logInToYourAccount.
  ///
  /// In en, this message translates to:
  /// **'Welcome back! Let\'s get cooking.'**
  String get logInToYourAccount;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createAccount;

  /// No description provided for @orContinueWith.
  ///
  /// In en, this message translates to:
  /// **'or continue with'**
  String get orContinueWith;

  /// No description provided for @alreadyHaveAnAccount.
  ///
  /// In en, this message translates to:
  /// **'Already part of the family? Log in'**
  String get alreadyHaveAnAccount;

  /// No description provided for @dontHaveAnAccount.
  ///
  /// In en, this message translates to:
  /// **'New here? Create an account'**
  String get dontHaveAnAccount;

  /// No description provided for @errorInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'That doesn\'t look like a valid email address.'**
  String get errorInvalidEmail;

  /// No description provided for @errorWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'The password you entered is incorrect.'**
  String get errorWrongPassword;

  /// No description provided for @errorUserNotFound.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find an account with that email or username.'**
  String get errorUserNotFound;

  /// No description provided for @errorEmailAlreadyUsed.
  ///
  /// In en, this message translates to:
  /// **'An account with this email already exists.'**
  String get errorEmailAlreadyUsed;

  /// No description provided for @errorWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Your password should be at least 6 characters long.'**
  String get errorWeakPassword;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Connection error. Please check your internet.'**
  String get errorNetwork;

  /// No description provided for @errorCancelled.
  ///
  /// In en, this message translates to:
  /// **'Sign-in was cancelled.'**
  String get errorCancelled;

  /// No description provided for @errorPopupClosed.
  ///
  /// In en, this message translates to:
  /// **'The sign-in window was closed.'**
  String get errorPopupClosed;

  /// No description provided for @errorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong on our end. Please try again.'**
  String get errorUnknown;

  /// No description provided for @errorEmailEmpty.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email.'**
  String get errorEmailEmpty;

  /// No description provided for @errorPasswordEmpty.
  ///
  /// In en, this message translates to:
  /// **'Please enter your password.'**
  String get errorPasswordEmpty;

  /// No description provided for @errorInvalidCredential.
  ///
  /// In en, this message translates to:
  /// **'The email or password you entered is incorrect.'**
  String get errorInvalidCredential;

  /// No description provided for @errorRequiresRecentLogin.
  ///
  /// In en, this message translates to:
  /// **'This operation is sensitive and requires recent authentication. Please log in again to delete your account.'**
  String get errorRequiresRecentLogin;

  /// No description provided for @recipeTitle.
  ///
  /// In en, this message translates to:
  /// **'Recipe Title'**
  String get recipeTitle;

  /// No description provided for @recipeTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Grandma\'s Secret Pasta'**
  String get recipeTitleHint;

  /// No description provided for @recipe.
  ///
  /// In en, this message translates to:
  /// **'Recipe'**
  String get recipe;

  /// No description provided for @createRecipe.
  ///
  /// In en, this message translates to:
  /// **'Create Recipe'**
  String get createRecipe;

  /// No description provided for @editRecipe.
  ///
  /// In en, this message translates to:
  /// **'Edit recipe'**
  String get editRecipe;

  /// No description provided for @deleteRecipe.
  ///
  /// In en, this message translates to:
  /// **'Delete recipe'**
  String get deleteRecipe;

  /// No description provided for @deleteRecipeConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this recipe?'**
  String get deleteRecipeConfirmation;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @recipeDeleted.
  ///
  /// In en, this message translates to:
  /// **'Recipe deleted'**
  String get recipeDeleted;

  /// No description provided for @inspiredBy.
  ///
  /// In en, this message translates to:
  /// **'Inspired by {recipeTitle}'**
  String inspiredBy(String recipeTitle);

  /// No description provided for @openRecipeDetail.
  ///
  /// In en, this message translates to:
  /// **'Open recipe detail'**
  String get openRecipeDetail;

  /// No description provided for @recipeId.
  ///
  /// In en, this message translates to:
  /// **'Recipe ID'**
  String get recipeId;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @descriptionHint.
  ///
  /// In en, this message translates to:
  /// **'A short story or tip about this dish...'**
  String get descriptionHint;

  /// No description provided for @servings.
  ///
  /// In en, this message translates to:
  /// **'Servings'**
  String get servings;

  /// No description provided for @ingredients.
  ///
  /// In en, this message translates to:
  /// **'Ingredients'**
  String get ingredients;

  /// No description provided for @ingredientName.
  ///
  /// In en, this message translates to:
  /// **'Ingredient name'**
  String get ingredientName;

  /// No description provided for @ingredientNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Chicken breast'**
  String get ingredientNameHint;

  /// No description provided for @quantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantity;

  /// No description provided for @unit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get unit;

  /// No description provided for @unitGram.
  ///
  /// In en, this message translates to:
  /// **'g'**
  String get unitGram;

  /// No description provided for @unitKilogram.
  ///
  /// In en, this message translates to:
  /// **'kg'**
  String get unitKilogram;

  /// No description provided for @unitMilliliter.
  ///
  /// In en, this message translates to:
  /// **'ml'**
  String get unitMilliliter;

  /// No description provided for @unitLiter.
  ///
  /// In en, this message translates to:
  /// **'l'**
  String get unitLiter;

  /// No description provided for @unitPiece.
  ///
  /// In en, this message translates to:
  /// **'pcs'**
  String get unitPiece;

  /// No description provided for @unitTablespoon.
  ///
  /// In en, this message translates to:
  /// **'tbsp'**
  String get unitTablespoon;

  /// No description provided for @unitTeaspoon.
  ///
  /// In en, this message translates to:
  /// **'tsp'**
  String get unitTeaspoon;

  /// No description provided for @unitCup.
  ///
  /// In en, this message translates to:
  /// **'cup'**
  String get unitCup;

  /// No description provided for @unitPound.
  ///
  /// In en, this message translates to:
  /// **'lb'**
  String get unitPound;

  /// No description provided for @unitOunce.
  ///
  /// In en, this message translates to:
  /// **'oz'**
  String get unitOunce;

  /// No description provided for @unitOns.
  ///
  /// In en, this message translates to:
  /// **'ons'**
  String get unitOns;

  /// No description provided for @unitPint.
  ///
  /// In en, this message translates to:
  /// **'pt'**
  String get unitPint;

  /// No description provided for @unitQuart.
  ///
  /// In en, this message translates to:
  /// **'qt'**
  String get unitQuart;

  /// No description provided for @unitGallon.
  ///
  /// In en, this message translates to:
  /// **'gal'**
  String get unitGallon;

  /// No description provided for @unitPinch.
  ///
  /// In en, this message translates to:
  /// **'pinch'**
  String get unitPinch;

  /// No description provided for @unitDash.
  ///
  /// In en, this message translates to:
  /// **'dash'**
  String get unitDash;

  /// No description provided for @unitHandful.
  ///
  /// In en, this message translates to:
  /// **'handful'**
  String get unitHandful;

  /// No description provided for @unitClove.
  ///
  /// In en, this message translates to:
  /// **'clove'**
  String get unitClove;

  /// No description provided for @unitBunch.
  ///
  /// In en, this message translates to:
  /// **'bunch'**
  String get unitBunch;

  /// No description provided for @unitPack.
  ///
  /// In en, this message translates to:
  /// **'pack'**
  String get unitPack;

  /// No description provided for @unitCan.
  ///
  /// In en, this message translates to:
  /// **'can'**
  String get unitCan;

  /// No description provided for @unitJar.
  ///
  /// In en, this message translates to:
  /// **'jar'**
  String get unitJar;

  /// No description provided for @unitBottle.
  ///
  /// In en, this message translates to:
  /// **'bottle'**
  String get unitBottle;

  /// No description provided for @unitSlice.
  ///
  /// In en, this message translates to:
  /// **'slice'**
  String get unitSlice;

  /// No description provided for @unitButir.
  ///
  /// In en, this message translates to:
  /// **'butir'**
  String get unitButir;

  /// No description provided for @unitSiung.
  ///
  /// In en, this message translates to:
  /// **'siung'**
  String get unitSiung;

  /// No description provided for @unitIkat.
  ///
  /// In en, this message translates to:
  /// **'ikat'**
  String get unitIkat;

  /// No description provided for @unitBungkus.
  ///
  /// In en, this message translates to:
  /// **'bungkus'**
  String get unitBungkus;

  /// No description provided for @unitPotong.
  ///
  /// In en, this message translates to:
  /// **'potong'**
  String get unitPotong;

  /// No description provided for @unitKaleng.
  ///
  /// In en, this message translates to:
  /// **'kaleng'**
  String get unitKaleng;

  /// No description provided for @unitBotol.
  ///
  /// In en, this message translates to:
  /// **'botol'**
  String get unitBotol;

  /// No description provided for @unitCubit.
  ///
  /// In en, this message translates to:
  /// **'cubit'**
  String get unitCubit;

  /// No description provided for @unitGenggam.
  ///
  /// In en, this message translates to:
  /// **'genggam'**
  String get unitGenggam;

  /// No description provided for @steps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get steps;

  /// No description provided for @instruction.
  ///
  /// In en, this message translates to:
  /// **'Instruction'**
  String get instruction;

  /// No description provided for @durationSeconds.
  ///
  /// In en, this message translates to:
  /// **'Duration (seconds)'**
  String get durationSeconds;

  /// No description provided for @secondsShort.
  ///
  /// In en, this message translates to:
  /// **'sec'**
  String get secondsShort;

  /// No description provided for @addIngredient.
  ///
  /// In en, this message translates to:
  /// **'Add ingredient'**
  String get addIngredient;

  /// No description provided for @addStep.
  ///
  /// In en, this message translates to:
  /// **'Add step'**
  String get addStep;

  /// No description provided for @saveRecipe.
  ///
  /// In en, this message translates to:
  /// **'Save recipe'**
  String get saveRecipe;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @removeIngredient.
  ///
  /// In en, this message translates to:
  /// **'Remove ingredient'**
  String get removeIngredient;

  /// No description provided for @removeStep.
  ///
  /// In en, this message translates to:
  /// **'Remove step'**
  String get removeStep;

  /// No description provided for @batchReviewItemCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No items ready for review} =1{1 item ready for review} other{{count} items ready for review}}'**
  String batchReviewItemCount(int count);

  /// No description provided for @batchReviewAddAction.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get batchReviewAddAction;

  /// No description provided for @batchReviewRemoveAction.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get batchReviewRemoveAction;

  /// No description provided for @batchReviewReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get batchReviewReady;

  /// No description provided for @batchReviewNeedsReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get batchReviewNeedsReview;

  /// No description provided for @batchReviewSourceVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get batchReviewSourceVoice;

  /// No description provided for @noIngredients.
  ///
  /// In en, this message translates to:
  /// **'No ingredients yet'**
  String get noIngredients;

  /// No description provided for @noSteps.
  ///
  /// In en, this message translates to:
  /// **'No steps yet'**
  String get noSteps;

  /// No description provided for @notAuthenticated.
  ///
  /// In en, this message translates to:
  /// **'Not authenticated'**
  String get notAuthenticated;

  /// No description provided for @recipeSaved.
  ///
  /// In en, this message translates to:
  /// **'Recipe saved'**
  String get recipeSaved;

  /// No description provided for @recipeUpdated.
  ///
  /// In en, this message translates to:
  /// **'Recipe updated'**
  String get recipeUpdated;

  /// No description provided for @editIngredient.
  ///
  /// In en, this message translates to:
  /// **'Edit ingredient'**
  String get editIngredient;

  /// No description provided for @editStep.
  ///
  /// In en, this message translates to:
  /// **'Edit step'**
  String get editStep;

  /// No description provided for @saveIngredient.
  ///
  /// In en, this message translates to:
  /// **'Save ingredient'**
  String get saveIngredient;

  /// No description provided for @saveStep.
  ///
  /// In en, this message translates to:
  /// **'Save step'**
  String get saveStep;

  /// No description provided for @menu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menu;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get logout;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @accountSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountSettingsTitle;

  /// No description provided for @preferencesSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferencesSettingsTitle;

  /// No description provided for @privacySafetySettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy & safety'**
  String get privacySafetySettingsTitle;

  /// No description provided for @billingPlansSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Billing & plans'**
  String get billingPlansSettingsTitle;

  /// No description provided for @settingsSharedKitchen.
  ///
  /// In en, this message translates to:
  /// **'Shared kitchen'**
  String get settingsSharedKitchen;

  /// No description provided for @settingsEmailVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified email'**
  String get settingsEmailVerified;

  /// No description provided for @settingsNotificationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Inbox, unread counts, and notification actions'**
  String get settingsNotificationSubtitle;

  /// No description provided for @settingsPrivacySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Blocked users, reports, and data boundaries'**
  String get settingsPrivacySubtitle;

  /// No description provided for @settingsBillingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Plan status and billing provider state'**
  String get settingsBillingSubtitle;

  /// No description provided for @blockedUsers.
  ///
  /// In en, this message translates to:
  /// **'Blocked users'**
  String get blockedUsers;

  /// No description provided for @blockedUsersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Blocked accounts are hidden from community surfaces.'**
  String get blockedUsersSubtitle;

  /// No description provided for @blockedUsersCount.
  ///
  /// In en, this message translates to:
  /// **'{count} blocked'**
  String blockedUsersCount(Object count);

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @reportsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reports you send are saved for moderation review.'**
  String get reportsSubtitle;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @privacyPolicySubtitle.
  ///
  /// In en, this message translates to:
  /// **'View how Slera handles your public profile and private kitchen data.'**
  String get privacyPolicySubtitle;

  /// No description provided for @privacyRulesSummary.
  ///
  /// In en, this message translates to:
  /// **'Your public profile, private kitchen data, and household data use separate access rules.'**
  String get privacyRulesSummary;

  /// No description provided for @notificationSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Open your notification inbox and notification actions.'**
  String get notificationSettingsSubtitle;

  /// No description provided for @notificationSettingsFutureControls.
  ///
  /// In en, this message translates to:
  /// **'Device push preference switches are not connected yet; inbox actions above are live.'**
  String get notificationSettingsFutureControls;

  /// No description provided for @notificationActivityUnread.
  ///
  /// In en, this message translates to:
  /// **'{count} activity unread'**
  String notificationActivityUnread(Object count);

  /// No description provided for @notificationChatUnread.
  ///
  /// In en, this message translates to:
  /// **'{count} chat unread'**
  String notificationChatUnread(Object count);

  /// No description provided for @notificationOpenInbox.
  ///
  /// In en, this message translates to:
  /// **'Open notification inbox'**
  String get notificationOpenInbox;

  /// No description provided for @notificationMarkActivityRead.
  ///
  /// In en, this message translates to:
  /// **'Mark activity read'**
  String get notificationMarkActivityRead;

  /// No description provided for @notificationMarkChatRead.
  ///
  /// In en, this message translates to:
  /// **'Mark chat read'**
  String get notificationMarkChatRead;

  /// No description provided for @notificationClearActivity.
  ///
  /// In en, this message translates to:
  /// **'Clear activity notifications'**
  String get notificationClearActivity;

  /// No description provided for @billingPlanStatus.
  ///
  /// In en, this message translates to:
  /// **'Plan status'**
  String get billingPlanStatus;

  /// No description provided for @billingCurrentPlan.
  ///
  /// In en, this message translates to:
  /// **'Current plan'**
  String get billingCurrentPlan;

  /// No description provided for @billingPlanComparison.
  ///
  /// In en, this message translates to:
  /// **'Plan comparison'**
  String get billingPlanComparison;

  /// No description provided for @billingPlanIncluded.
  ///
  /// In en, this message translates to:
  /// **'Included now'**
  String get billingPlanIncluded;

  /// No description provided for @billingFreePromise.
  ///
  /// In en, this message translates to:
  /// **'Free keeps the core kitchen loop usable.'**
  String get billingFreePromise;

  /// No description provided for @billingPlusPromise.
  ///
  /// In en, this message translates to:
  /// **'Plus gives solo cooks and couples plenty of daily AI and shared kitchen sync.'**
  String get billingPlusPromise;

  /// No description provided for @billingProPromise.
  ///
  /// In en, this message translates to:
  /// **'Pro gives larger households more monthly Sparks and up to 2 kitchens.'**
  String get billingProPromise;

  /// No description provided for @settingsDataBoundaries.
  ///
  /// In en, this message translates to:
  /// **'Data boundaries'**
  String get settingsDataBoundaries;

  /// No description provided for @settingsPublicProfileBoundary.
  ///
  /// In en, this message translates to:
  /// **'Public profile: username, display name, avatar, bio, public recipes, and social counts.'**
  String get settingsPublicProfileBoundary;

  /// No description provided for @settingsPrivateKitchenBoundary.
  ///
  /// In en, this message translates to:
  /// **'Private kitchen: pantry, shopping, receipt, cooking, and preference data.'**
  String get settingsPrivateKitchenBoundary;

  /// No description provided for @settingsHouseholdBoundary.
  ///
  /// In en, this message translates to:
  /// **'Household data: shared pantry, shopping, plans, member access, and shared Sparks.'**
  String get settingsHouseholdBoundary;

  /// No description provided for @settingsOpenAccountControls.
  ///
  /// In en, this message translates to:
  /// **'Open account controls'**
  String get settingsOpenAccountControls;

  /// No description provided for @settingsOpenPublicProfile.
  ///
  /// In en, this message translates to:
  /// **'Open public profile'**
  String get settingsOpenPublicProfile;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @systemTheme.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get systemTheme;

  /// No description provided for @lightTheme.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get lightTheme;

  /// No description provided for @darkTheme.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get darkTheme;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @indonesian.
  ///
  /// In en, this message translates to:
  /// **'Indonesian'**
  String get indonesian;

  /// No description provided for @searchLoadedRecipes.
  ///
  /// In en, this message translates to:
  /// **'Explore a world of flavors by searching recipes.'**
  String get searchLoadedRecipes;

  /// No description provided for @noRecipesFound.
  ///
  /// In en, this message translates to:
  /// **'No recipes found matching your search.'**
  String get noRecipesFound;

  /// No description provided for @tryAnotherSearchOrAddRecipe.
  ///
  /// In en, this message translates to:
  /// **'Try a different keyword or create your own recipe to share!'**
  String get tryAnotherSearchOrAddRecipe;

  /// No description provided for @couldNotLoadRecipes.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t fetch recipes right now.'**
  String get couldNotLoadRecipes;

  /// No description provided for @couldNotLoadYourRecipes.
  ///
  /// In en, this message translates to:
  /// **'Could not load your recipes'**
  String get couldNotLoadYourRecipes;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @loadTenMore.
  ///
  /// In en, this message translates to:
  /// **'Load 10 more'**
  String get loadTenMore;

  /// No description provided for @pullUpToLoadTenMore.
  ///
  /// In en, this message translates to:
  /// **'Pull up to load 10 more'**
  String get pullUpToLoadTenMore;

  /// No description provided for @allCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'You\'re all caught up on the latest!'**
  String get allCaughtUp;

  /// No description provided for @yourRecipesWillAppearHere.
  ///
  /// In en, this message translates to:
  /// **'Your culinary masterpieces will show up here.'**
  String get yourRecipesWillAppearHere;

  /// No description provided for @profileNoRecipesYetTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready to share your first recipe?'**
  String get profileNoRecipesYetTitle;

  /// No description provided for @profileNoRecipesYetBody.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t shared any recipes yet. Start your journey by adding your first creation!'**
  String get profileNoRecipesYetBody;

  /// No description provided for @loadingRecipes.
  ///
  /// In en, this message translates to:
  /// **'Loading recipes'**
  String get loadingRecipes;

  /// No description provided for @servingCountOne.
  ///
  /// In en, this message translates to:
  /// **'1 serving'**
  String get servingCountOne;

  /// No description provided for @servingCountOther.
  ///
  /// In en, this message translates to:
  /// **'{count} servings'**
  String servingCountOther(Object count);

  /// No description provided for @itemCountOne.
  ///
  /// In en, this message translates to:
  /// **'1 item'**
  String get itemCountOne;

  /// No description provided for @itemCountOther.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String itemCountOther(Object count);

  /// No description provided for @ingredientCountOne.
  ///
  /// In en, this message translates to:
  /// **'1 ingredient'**
  String get ingredientCountOne;

  /// No description provided for @ingredientCountOther.
  ///
  /// In en, this message translates to:
  /// **'{count} ingredients'**
  String ingredientCountOther(Object count);

  /// No description provided for @secondCountOne.
  ///
  /// In en, this message translates to:
  /// **'1 sec'**
  String get secondCountOne;

  /// No description provided for @secondCountOther.
  ///
  /// In en, this message translates to:
  /// **'{count} sec'**
  String secondCountOther(Object count);

  /// No description provided for @minuteCountOne.
  ///
  /// In en, this message translates to:
  /// **'1 min'**
  String get minuteCountOne;

  /// No description provided for @minuteCountOther.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String minuteCountOther(Object count);

  /// No description provided for @hourCountOne.
  ///
  /// In en, this message translates to:
  /// **'1 hr'**
  String get hourCountOne;

  /// No description provided for @hourCountOther.
  ///
  /// In en, this message translates to:
  /// **'{count} hr'**
  String hourCountOther(Object count);

  /// No description provided for @dayCountOne.
  ///
  /// In en, this message translates to:
  /// **'1 day'**
  String get dayCountOne;

  /// No description provided for @dayCountOther.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String dayCountOther(Object count);

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @searchForRecipe.
  ///
  /// In en, this message translates to:
  /// **'Search for recipe'**
  String get searchForRecipe;

  /// No description provided for @errorEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Give your recipe a catchy title!'**
  String get errorEmptyTitle;

  /// No description provided for @errorEmptyIngredientName.
  ///
  /// In en, this message translates to:
  /// **'What\'s the name of this ingredient?'**
  String get errorEmptyIngredientName;

  /// No description provided for @errorInvalidQuantity.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid amount.'**
  String get errorInvalidQuantity;

  /// No description provided for @errorEmptyInstruction.
  ///
  /// In en, this message translates to:
  /// **'Don\'t forget the instructions for this step!'**
  String get errorEmptyInstruction;

  /// No description provided for @errorInvalidDuration.
  ///
  /// In en, this message translates to:
  /// **'How long does this step take?'**
  String get errorInvalidDuration;

  /// No description provided for @errorEmptyIngredients.
  ///
  /// In en, this message translates to:
  /// **'Your recipe needs at least one ingredient.'**
  String get errorEmptyIngredients;

  /// No description provided for @errorEmptySteps.
  ///
  /// In en, this message translates to:
  /// **'Your recipe needs at least one step.'**
  String get errorEmptySteps;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @errorSomethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errorSomethingWentWrong;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @claimUsernameTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your Slera username'**
  String get claimUsernameTitle;

  /// No description provided for @claimUsernameSubtitle.
  ///
  /// In en, this message translates to:
  /// **'This is how other cooks find and recognize you.'**
  String get claimUsernameSubtitle;

  /// No description provided for @displayName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get displayName;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @errorPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get errorPasswordMismatch;

  /// No description provided for @errorUsernameMinLength.
  ///
  /// In en, this message translates to:
  /// **'Username must be at least 3 characters.'**
  String get errorUsernameMinLength;

  /// No description provided for @errorUsernameAlreadyUsed.
  ///
  /// In en, this message translates to:
  /// **'That username is already taken.'**
  String get errorUsernameAlreadyUsed;

  /// No description provided for @searchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchTitle;

  /// No description provided for @searchPeopleAndRecipes.
  ///
  /// In en, this message translates to:
  /// **'Discover foodies and trending recipes.'**
  String get searchPeopleAndRecipes;

  /// No description provided for @tabAccounts.
  ///
  /// In en, this message translates to:
  /// **'Creators'**
  String get tabAccounts;

  /// No description provided for @tabRecipes.
  ///
  /// In en, this message translates to:
  /// **'Recipes'**
  String get tabRecipes;

  /// No description provided for @follow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get follow;

  /// No description provided for @following.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get following;

  /// No description provided for @statRecipes.
  ///
  /// In en, this message translates to:
  /// **'Recipes'**
  String get statRecipes;

  /// No description provided for @statFollowers.
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get statFollowers;

  /// No description provided for @followerCountOne.
  ///
  /// In en, this message translates to:
  /// **'1 follower'**
  String get followerCountOne;

  /// No description provided for @followerCountOther.
  ///
  /// In en, this message translates to:
  /// **'{count} followers'**
  String followerCountOther(Object count);

  /// No description provided for @statFollowing.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get statFollowing;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @profileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get profileUpdated;

  /// No description provided for @featureComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get featureComingSoon;

  /// No description provided for @loadingApp.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loadingApp;

  /// No description provided for @brandGoogle.
  ///
  /// In en, this message translates to:
  /// **'Google'**
  String get brandGoogle;

  /// No description provided for @brandApple.
  ///
  /// In en, this message translates to:
  /// **'Apple'**
  String get brandApple;

  /// No description provided for @noSearchResults.
  ///
  /// In en, this message translates to:
  /// **'No creators found.'**
  String get noSearchResults;

  /// No description provided for @publicProfileNoRecipes.
  ///
  /// In en, this message translates to:
  /// **'This creator hasn\'t shared any recipes yet.'**
  String get publicProfileNoRecipes;

  /// No description provided for @publicProfileNoRecipesDetail.
  ///
  /// In en, this message translates to:
  /// **'Follow them to stay updated when they post their first masterpiece!'**
  String get publicProfileNoRecipesDetail;

  /// No description provided for @searchCreatorsEngage.
  ///
  /// In en, this message translates to:
  /// **'Discover new creators and fellow foodies.'**
  String get searchCreatorsEngage;

  /// No description provided for @searchRecipesEngage.
  ///
  /// In en, this message translates to:
  /// **'Find your next favorite meal or explore trending flavors.'**
  String get searchRecipesEngage;

  /// No description provided for @searchPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to load these results. Sign in again and retry.'**
  String get searchPermissionDenied;

  /// No description provided for @searchOfflineMessage.
  ///
  /// In en, this message translates to:
  /// **'You appear to be offline. Check your connection and retry.'**
  String get searchOfflineMessage;

  /// No description provided for @searchIndexPreparing.
  ///
  /// In en, this message translates to:
  /// **'Search is preparing its index. Try again in a moment.'**
  String get searchIndexPreparing;

  /// No description provided for @searchPartialFailureTitle.
  ///
  /// In en, this message translates to:
  /// **'Some results could not load'**
  String get searchPartialFailureTitle;

  /// No description provided for @searchPartialFailureMessage.
  ///
  /// In en, this message translates to:
  /// **'The results already shown are safe to browse. Retry to continue loading.'**
  String get searchPartialFailureMessage;

  /// No description provided for @addMissingToShoppingTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add missing ingredients to shopping'**
  String get addMissingToShoppingTooltip;

  /// No description provided for @shoppingRecipeAlreadyCovered.
  ///
  /// In en, this message translates to:
  /// **'Nice, your pantry and shopping list already cover this recipe.'**
  String get shoppingRecipeAlreadyCovered;

  /// No description provided for @shoppingRecipeIngredientsAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Added 1 missing ingredient to your shopping list.} other{Added {count} missing ingredients to your shopping list.}}'**
  String shoppingRecipeIngredientsAdded(int count);

  /// No description provided for @shoppingAddMissingIngredientsPrompt.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Add 1 missing ingredient to your shopping list.} other{Add {count} missing ingredients to your shopping list.}}'**
  String shoppingAddMissingIngredientsPrompt(int count);

  /// No description provided for @shoppingRecipeCoverage.
  ///
  /// In en, this message translates to:
  /// **'Covers {quantity}'**
  String shoppingRecipeCoverage(Object quantity);

  /// No description provided for @shoppingBoughtAddedToPantry.
  ///
  /// In en, this message translates to:
  /// **'{name} is stocked in your pantry now.'**
  String shoppingBoughtAddedToPantry(Object name);

  /// No description provided for @shoppingQuickAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick add'**
  String get shoppingQuickAddTitle;

  /// No description provided for @shoppingItemHint.
  ///
  /// In en, this message translates to:
  /// **'Ingredient'**
  String get shoppingItemHint;

  /// No description provided for @shoppingQuantityHint.
  ///
  /// In en, this message translates to:
  /// **'Qty'**
  String get shoppingQuantityHint;

  /// No description provided for @shoppingAddItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get shoppingAddItem;

  /// No description provided for @shoppingEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Start a grocery run'**
  String get shoppingEmptyTitle;

  /// No description provided for @shoppingEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Build your list from recipe ingredients, add items manually, or let Slera suggest what this kitchen may need next.'**
  String get shoppingEmptyMessage;

  /// No description provided for @shoppingAddEssentials.
  ///
  /// In en, this message translates to:
  /// **'Suggest restock'**
  String get shoppingAddEssentials;

  /// No description provided for @shoppingToBuy.
  ///
  /// In en, this message translates to:
  /// **'To buy'**
  String get shoppingToBuy;

  /// No description provided for @shoppingDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get shoppingDone;

  /// No description provided for @shoppingRemainingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} left to buy'**
  String shoppingRemainingCount(Object count);

  /// No description provided for @shoppingStatusToBuy.
  ///
  /// In en, this message translates to:
  /// **'To buy'**
  String get shoppingStatusToBuy;

  /// No description provided for @shoppingStatusBought.
  ///
  /// In en, this message translates to:
  /// **'Bought'**
  String get shoppingStatusBought;

  /// No description provided for @shoppingPutAwayBought.
  ///
  /// In en, this message translates to:
  /// **'Put away bought'**
  String get shoppingPutAwayBought;

  /// No description provided for @shoppingPutAwayHint.
  ///
  /// In en, this message translates to:
  /// **'Bought items go to your pantry only when you put them away.'**
  String get shoppingPutAwayHint;

  /// No description provided for @shoppingBoughtClearedToPantry.
  ///
  /// In en, this message translates to:
  /// **'{count} bought items moved to pantry.'**
  String shoppingBoughtClearedToPantry(Object count);

  /// No description provided for @shoppingBoughtPartiallyClearedToPantry.
  ///
  /// In en, this message translates to:
  /// **'{moved} bought items moved to pantry. {kept} items stayed in your shopping list so you can retry.'**
  String shoppingBoughtPartiallyClearedToPantry(Object kept, Object moved);

  /// No description provided for @shoppingPutAwayFailedBadge.
  ///
  /// In en, this message translates to:
  /// **'Retry put away'**
  String get shoppingPutAwayFailedBadge;

  /// No description provided for @pantryInStock.
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get pantryInStock;

  /// No description provided for @pantryMightBeOut.
  ///
  /// In en, this message translates to:
  /// **'Might be out'**
  String get pantryMightBeOut;

  /// No description provided for @pantrySmartAddHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 500 g yogurt, 2 cups flour…'**
  String get pantrySmartAddHint;

  /// No description provided for @pantryQuickAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick add'**
  String get pantryQuickAddTitle;

  /// No description provided for @pantryAddItem.
  ///
  /// In en, this message translates to:
  /// **'Add to pantry'**
  String get pantryAddItem;

  /// No description provided for @pantryStatusReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get pantryStatusReady;

  /// No description provided for @pantryStatusUnsure.
  ///
  /// In en, this message translates to:
  /// **'Unsure'**
  String get pantryStatusUnsure;

  /// No description provided for @pantryStatusOut.
  ///
  /// In en, this message translates to:
  /// **'Out of Stock'**
  String get pantryStatusOut;

  /// No description provided for @pantryConfirmAvailability.
  ///
  /// In en, this message translates to:
  /// **'Confirm availability'**
  String get pantryConfirmAvailability;

  /// No description provided for @pantryUnsureSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Might be in stock ({amount})'**
  String pantryUnsureSubtitle(Object amount);

  /// No description provided for @pantryExpiringSoon.
  ///
  /// In en, this message translates to:
  /// **'Expiring soon'**
  String get pantryExpiringSoon;

  /// No description provided for @pantryShelfLifeDays.
  ///
  /// In en, this message translates to:
  /// **'Shelf Life (Days)'**
  String get pantryShelfLifeDays;

  /// No description provided for @pantryShelfLifeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 7'**
  String get pantryShelfLifeHint;

  /// No description provided for @requiredHardware.
  ///
  /// In en, this message translates to:
  /// **'Required Hardware'**
  String get requiredHardware;

  /// No description provided for @missingHardwareWarning.
  ///
  /// In en, this message translates to:
  /// **'You are missing some required hardware: {hardware}'**
  String missingHardwareWarning(Object hardware);

  /// No description provided for @pantryGroupBy.
  ///
  /// In en, this message translates to:
  /// **'Group by'**
  String get pantryGroupBy;

  /// No description provided for @pantryGroupStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get pantryGroupStatus;

  /// No description provided for @pantryGroupCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get pantryGroupCategory;

  /// No description provided for @pantryGroupStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get pantryGroupStorage;

  /// No description provided for @categoryProduce.
  ///
  /// In en, this message translates to:
  /// **'Produce'**
  String get categoryProduce;

  /// No description provided for @categoryProtein.
  ///
  /// In en, this message translates to:
  /// **'Protein'**
  String get categoryProtein;

  /// No description provided for @categoryPantry.
  ///
  /// In en, this message translates to:
  /// **'Pantry'**
  String get categoryPantry;

  /// No description provided for @categoryDairy.
  ///
  /// In en, this message translates to:
  /// **'Dairy'**
  String get categoryDairy;

  /// No description provided for @categoryFrozen.
  ///
  /// In en, this message translates to:
  /// **'Frozen'**
  String get categoryFrozen;

  /// No description provided for @categoryBeverages.
  ///
  /// In en, this message translates to:
  /// **'Beverages'**
  String get categoryBeverages;

  /// No description provided for @categoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get categoryOther;

  /// No description provided for @storagePantry.
  ///
  /// In en, this message translates to:
  /// **'Pantry'**
  String get storagePantry;

  /// No description provided for @storageFridge.
  ///
  /// In en, this message translates to:
  /// **'Fridge'**
  String get storageFridge;

  /// No description provided for @storageFrozen.
  ///
  /// In en, this message translates to:
  /// **'Frozen'**
  String get storageFrozen;

  /// No description provided for @storageDry.
  ///
  /// In en, this message translates to:
  /// **'Dry'**
  String get storageDry;

  /// No description provided for @storageOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get storageOther;

  /// No description provided for @pantrySummary.
  ///
  /// In en, this message translates to:
  /// **'{total} pantry items - {ready} ready - {unsure} unsure'**
  String pantrySummary(Object ready, Object total, Object unsure);

  /// No description provided for @pantryAddSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Add to pantry'**
  String get pantryAddSheetTitle;

  /// No description provided for @pantryItemAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to pantry'**
  String get pantryItemAdded;

  /// No description provided for @pantryScanComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Scanning is coming soon'**
  String get pantryScanComingSoon;

  /// No description provided for @pantryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Stock your pantry'**
  String get pantryEmptyTitle;

  /// No description provided for @pantryEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Add ingredients you keep at home so Slera can track what is ready, what might be low, and what belongs on your shopping list.'**
  String get pantryEmptyMessage;

  /// No description provided for @pantryEmptyInStock.
  ///
  /// In en, this message translates to:
  /// **'Add something above to track what you have on hand.'**
  String get pantryEmptyInStock;

  /// No description provided for @pantryEmptyUncertain.
  ///
  /// In en, this message translates to:
  /// **'When we are less sure, items will show up here.'**
  String get pantryEmptyUncertain;

  /// No description provided for @pantryEmptyOut.
  ///
  /// In en, this message translates to:
  /// **'Items you are out of will appear here.'**
  String get pantryEmptyOut;

  /// No description provided for @dismissAlarm.
  ///
  /// In en, this message translates to:
  /// **'Dismiss Alarm'**
  String get dismissAlarm;

  /// No description provided for @cancelCooking.
  ///
  /// In en, this message translates to:
  /// **'Cancel Cooking?'**
  String get cancelCooking;

  /// No description provided for @cancelCookingProgressLost.
  ///
  /// In en, this message translates to:
  /// **'Your current progress will be lost.'**
  String get cancelCookingProgressLost;

  /// No description provided for @cookingHandsFreeMode.
  ///
  /// In en, this message translates to:
  /// **'Hands-free mode'**
  String get cookingHandsFreeMode;

  /// No description provided for @cookingLargeTypeMode.
  ///
  /// In en, this message translates to:
  /// **'Large type mode'**
  String get cookingLargeTypeMode;

  /// No description provided for @cookingShowIngredients.
  ///
  /// In en, this message translates to:
  /// **'Ingredients'**
  String get cookingShowIngredients;

  /// No description provided for @cookingPauseTimers.
  ///
  /// In en, this message translates to:
  /// **'Pause timers'**
  String get cookingPauseTimers;

  /// No description provided for @cookingResumeTimers.
  ///
  /// In en, this message translates to:
  /// **'Resume timers'**
  String get cookingResumeTimers;

  /// No description provided for @voiceControlPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Mic blocked. Tap to allow in Settings.'**
  String get voiceControlPermissionDenied;

  /// No description provided for @voiceControlInitializing.
  ///
  /// In en, this message translates to:
  /// **'Preparing voice control...'**
  String get voiceControlInitializing;

  /// No description provided for @voiceControlListening.
  ///
  /// In en, this message translates to:
  /// **'Listening for kitchen commands'**
  String get voiceControlListening;

  /// No description provided for @voiceControlTapToResume.
  ///
  /// In en, this message translates to:
  /// **'Voice paused. Tap to resume.'**
  String get voiceControlTapToResume;

  /// No description provided for @voiceGuideSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice guide'**
  String get voiceGuideSettingsTitle;

  /// No description provided for @voiceGuideSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Spoken cooking steps, confirmations, timers, and language'**
  String get voiceGuideSettingsSubtitle;

  /// No description provided for @voiceGuideEnabled.
  ///
  /// In en, this message translates to:
  /// **'Voice guide'**
  String get voiceGuideEnabled;

  /// No description provided for @voiceGuideEnabledSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Let Slera speak during hands-free cooking.'**
  String get voiceGuideEnabledSubtitle;

  /// No description provided for @voiceAutoReadNextStep.
  ///
  /// In en, this message translates to:
  /// **'Auto-read next step'**
  String get voiceAutoReadNextStep;

  /// No description provided for @voiceAutoReadNextStepSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read the new step after next or previous commands.'**
  String get voiceAutoReadNextStepSubtitle;

  /// No description provided for @voiceConfirmActions.
  ///
  /// In en, this message translates to:
  /// **'Confirm actions aloud'**
  String get voiceConfirmActions;

  /// No description provided for @voiceConfirmActionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Speak short confirmations for drawer and recovery commands.'**
  String get voiceConfirmActionsSubtitle;

  /// No description provided for @voiceTimerAnnouncements.
  ///
  /// In en, this message translates to:
  /// **'Timer announcements'**
  String get voiceTimerAnnouncements;

  /// No description provided for @voiceTimerAnnouncementsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Speak timer starts, pauses, stops, remaining time, and added time.'**
  String get voiceTimerAnnouncementsSubtitle;

  /// No description provided for @voiceGuideLanguage.
  ///
  /// In en, this message translates to:
  /// **'Voice language'**
  String get voiceGuideLanguage;

  /// No description provided for @voiceGuideLanguageApp.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get voiceGuideLanguageApp;

  /// No description provided for @voiceGuideSpeechRate.
  ///
  /// In en, this message translates to:
  /// **'Speech rate'**
  String get voiceGuideSpeechRate;

  /// No description provided for @voiceGuideSpeechRateValue.
  ///
  /// In en, this message translates to:
  /// **'{rate}x'**
  String voiceGuideSpeechRateValue(String rate);

  /// No description provided for @voiceItemTitle.
  ///
  /// In en, this message translates to:
  /// **'Add by voice'**
  String get voiceItemTitle;

  /// No description provided for @voiceItemListening.
  ///
  /// In en, this message translates to:
  /// **'Listening for an item...'**
  String get voiceItemListening;

  /// No description provided for @voiceItemTapToStart.
  ///
  /// In en, this message translates to:
  /// **'Tap the mic and say one pantry or shopping item.'**
  String get voiceItemTapToStart;

  /// No description provided for @voiceItemTranscriptLabel.
  ///
  /// In en, this message translates to:
  /// **'Heard'**
  String get voiceItemTranscriptLabel;

  /// No description provided for @voiceItemEmptyTranscript.
  ///
  /// In en, this message translates to:
  /// **'Say something like \"two eggs\" or \"500 grams chicken\".'**
  String get voiceItemEmptyTranscript;

  /// No description provided for @voiceItemReview.
  ///
  /// In en, this message translates to:
  /// **'Review item'**
  String get voiceItemReview;

  /// No description provided for @voiceItemTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get voiceItemTryAgain;

  /// No description provided for @voiceItemPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone is blocked. Enable it in Settings to add items by voice.'**
  String get voiceItemPermissionDenied;

  /// No description provided for @voiceItemUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice recognition is not available right now.'**
  String get voiceItemUnavailable;

  /// No description provided for @voiceItemExample.
  ///
  /// In en, this message translates to:
  /// **'Example: {example}'**
  String voiceItemExample(Object example);

  /// No description provided for @voiceItemAddCount.
  ///
  /// In en, this message translates to:
  /// **'Add {count}'**
  String voiceItemAddCount(Object count);

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @portionSize.
  ///
  /// In en, this message translates to:
  /// **'Portion size'**
  String get portionSize;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @recipeNotes.
  ///
  /// In en, this message translates to:
  /// **'Recipe notes'**
  String get recipeNotes;

  /// No description provided for @detailed.
  ///
  /// In en, this message translates to:
  /// **'Detailed'**
  String get detailed;

  /// No description provided for @smart.
  ///
  /// In en, this message translates to:
  /// **'Simple'**
  String get smart;

  /// No description provided for @smartHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 500g chicken, or one item per line'**
  String get smartHint;

  /// No description provided for @recipeBasics.
  ///
  /// In en, this message translates to:
  /// **'Recipe basics'**
  String get recipeBasics;

  /// No description provided for @tagsAndCategories.
  ///
  /// In en, this message translates to:
  /// **'Tags & Categories'**
  String get tagsAndCategories;

  /// No description provided for @addTag.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get addTag;

  /// No description provided for @clearDraft.
  ///
  /// In en, this message translates to:
  /// **'Clear draft'**
  String get clearDraft;

  /// No description provided for @upload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get upload;

  /// No description provided for @allIngredientsInStock.
  ///
  /// In en, this message translates to:
  /// **'All ingredients in stock'**
  String get allIngredientsInStock;

  /// No description provided for @pantryOnly.
  ///
  /// In en, this message translates to:
  /// **'Pantry Only'**
  String get pantryOnly;

  /// No description provided for @zeroSpend.
  ///
  /// In en, this message translates to:
  /// **'Zero Spend'**
  String get zeroSpend;

  /// No description provided for @pantryOnlyDescription.
  ///
  /// In en, this message translates to:
  /// **'Show recipes you can cook with what you already have'**
  String get pantryOnlyDescription;

  /// No description provided for @filterReadyToCook.
  ///
  /// In en, this message translates to:
  /// **'Ready to Cook'**
  String get filterReadyToCook;

  /// No description provided for @filterMissingOneOrTwo.
  ///
  /// In en, this message translates to:
  /// **'Missing 1-2 items'**
  String get filterMissingOneOrTwo;

  /// No description provided for @readyToCook.
  ///
  /// In en, this message translates to:
  /// **'Ready to cook'**
  String get readyToCook;

  /// No description provided for @recipeTrustCreator.
  ///
  /// In en, this message translates to:
  /// **'Creator recipe'**
  String get recipeTrustCreator;

  /// No description provided for @recipeTrustImported.
  ///
  /// In en, this message translates to:
  /// **'Imported source'**
  String get recipeTrustImported;

  /// No description provided for @recipeTrustAiVariation.
  ///
  /// In en, this message translates to:
  /// **'AI variation'**
  String get recipeTrustAiVariation;

  /// No description provided for @recipeTrustSourceLinked.
  ///
  /// In en, this message translates to:
  /// **'Source linked'**
  String get recipeTrustSourceLinked;

  /// No description provided for @recipeTrustPublic.
  ///
  /// In en, this message translates to:
  /// **'Public recipe'**
  String get recipeTrustPublic;

  /// No description provided for @inStock.
  ///
  /// In en, this message translates to:
  /// **'In Stock'**
  String get inStock;

  /// No description provided for @ingredientNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get ingredientNote;

  /// No description provided for @ingredientNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. finely chopped'**
  String get ingredientNoteHint;

  /// No description provided for @portionSizeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 250g / bowl'**
  String get portionSizeHint;

  /// No description provided for @recipeNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Any special instructions or variations...'**
  String get recipeNotesHint;

  /// No description provided for @tagHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Budget, Quick'**
  String get tagHint;

  /// No description provided for @finish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finish;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @nextStep.
  ///
  /// In en, this message translates to:
  /// **'Next Step'**
  String get nextStep;

  /// No description provided for @enjoyYourMeal.
  ///
  /// In en, this message translates to:
  /// **'Enjoy your meal!'**
  String get enjoyYourMeal;

  /// No description provided for @addTimer.
  ///
  /// In en, this message translates to:
  /// **'Add timer'**
  String get addTimer;

  /// No description provided for @addImage.
  ///
  /// In en, this message translates to:
  /// **'Add image'**
  String get addImage;

  /// No description provided for @addPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get addPhoto;

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'minutes'**
  String get minutes;

  /// No description provided for @customTimer.
  ///
  /// In en, this message translates to:
  /// **'Custom timer'**
  String get customTimer;

  /// No description provided for @stepVideoUrl.
  ///
  /// In en, this message translates to:
  /// **'Step video URL'**
  String get stepVideoUrl;

  /// No description provided for @likes.
  ///
  /// In en, this message translates to:
  /// **'Likes'**
  String get likes;

  /// No description provided for @comments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get comments;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @saveToCollection.
  ///
  /// In en, this message translates to:
  /// **'Save to list'**
  String get saveToCollection;

  /// No description provided for @addToPlan.
  ///
  /// In en, this message translates to:
  /// **'Add to plan'**
  String get addToPlan;

  /// No description provided for @planToCook.
  ///
  /// In en, this message translates to:
  /// **'Plan to cook'**
  String get planToCook;

  /// No description provided for @cookingPlans.
  ///
  /// In en, this message translates to:
  /// **'Cooking Plans'**
  String get cookingPlans;

  /// No description provided for @activeCooking.
  ///
  /// In en, this message translates to:
  /// **'Active cooking'**
  String get activeCooking;

  /// No description provided for @cookAsap.
  ///
  /// In en, this message translates to:
  /// **'Cook ASAP'**
  String get cookAsap;

  /// No description provided for @planned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get planned;

  /// No description provided for @plan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get plan;

  /// No description provided for @calendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendar;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @lastWeek.
  ///
  /// In en, this message translates to:
  /// **'Last week'**
  String get lastWeek;

  /// No description provided for @longTimeAgo.
  ///
  /// In en, this message translates to:
  /// **'A long time ago'**
  String get longTimeAgo;

  /// No description provided for @activityStatsThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get activityStatsThisMonth;

  /// No description provided for @activityStatsShoppingSpend.
  ///
  /// In en, this message translates to:
  /// **'Shopping spend'**
  String get activityStatsShoppingSpend;

  /// No description provided for @activityStatsCookingCost.
  ///
  /// In en, this message translates to:
  /// **'Cooking cost'**
  String get activityStatsCookingCost;

  /// No description provided for @activityStatsCooked.
  ///
  /// In en, this message translates to:
  /// **'Cooked'**
  String get activityStatsCooked;

  /// No description provided for @activityStatsCookedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} cooked'**
  String activityStatsCookedCount(Object count);

  /// No description provided for @activityStatsAverageServing.
  ///
  /// In en, this message translates to:
  /// **'Avg / serving'**
  String get activityStatsAverageServing;

  /// No description provided for @activityStatsNoPriceData.
  ///
  /// In en, this message translates to:
  /// **'No price yet'**
  String get activityStatsNoPriceData;

  /// No description provided for @activityStatsMissingPrices.
  ///
  /// In en, this message translates to:
  /// **'{count} ingredient prices still missing from cooked recipes.'**
  String activityStatsMissingPrices(Object count);

  /// No description provided for @shoppingHistory.
  ///
  /// In en, this message translates to:
  /// **'Shopping History'**
  String get shoppingHistory;

  /// No description provided for @cookingHistory.
  ///
  /// In en, this message translates to:
  /// **'Cooking History'**
  String get cookingHistory;

  /// No description provided for @noSavedRecipes.
  ///
  /// In en, this message translates to:
  /// **'No saved recipes yet'**
  String get noSavedRecipes;

  /// No description provided for @savedRecipes.
  ///
  /// In en, this message translates to:
  /// **'Saved Recipes'**
  String get savedRecipes;

  /// No description provided for @noPlansYet.
  ///
  /// In en, this message translates to:
  /// **'No plans yet'**
  String get noPlansYet;

  /// No description provided for @noPlansYetMessage.
  ///
  /// In en, this message translates to:
  /// **'Plan recipes you want to cook soon and Slera will keep them organized by active cooking, ASAP, and planned meals.'**
  String get noPlansYetMessage;

  /// No description provided for @noHistoryYet.
  ///
  /// In en, this message translates to:
  /// **'No history yet'**
  String get noHistoryYet;

  /// No description provided for @noHistoryYetMessage.
  ///
  /// In en, this message translates to:
  /// **'Completed shopping trips and cooking sessions will appear here, so you can revisit what you bought or cooked before.'**
  String get noHistoryYetMessage;

  /// No description provided for @customServings.
  ///
  /// In en, this message translates to:
  /// **'Custom...'**
  String get customServings;

  /// No description provided for @enterServings.
  ///
  /// In en, this message translates to:
  /// **'Enter number of servings'**
  String get enterServings;

  /// No description provided for @viewOriginalOn.
  ///
  /// In en, this message translates to:
  /// **'View original on {source}'**
  String viewOriginalOn(Object source);

  /// No description provided for @personalizeWithAi.
  ///
  /// In en, this message translates to:
  /// **'Personalize with AI'**
  String get personalizeWithAi;

  /// No description provided for @customGoal.
  ///
  /// In en, this message translates to:
  /// **'Custom goal...'**
  String get customGoal;

  /// No description provided for @enterCustomGoal.
  ///
  /// In en, this message translates to:
  /// **'What do you want to change?'**
  String get enterCustomGoal;

  /// No description provided for @lowerCalorie.
  ///
  /// In en, this message translates to:
  /// **'Lower calorie'**
  String get lowerCalorie;

  /// No description provided for @budgetFriendly.
  ///
  /// In en, this message translates to:
  /// **'Budget friendly'**
  String get budgetFriendly;

  /// No description provided for @halalVersion.
  ///
  /// In en, this message translates to:
  /// **'Halal version'**
  String get halalVersion;

  /// No description provided for @veganVersion.
  ///
  /// In en, this message translates to:
  /// **'Vegan version'**
  String get veganVersion;

  /// No description provided for @variations.
  ///
  /// In en, this message translates to:
  /// **'Variations'**
  String get variations;

  /// No description provided for @addAComment.
  ///
  /// In en, this message translates to:
  /// **'Add a comment...'**
  String get addAComment;

  /// No description provided for @post.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get post;

  /// No description provided for @noCommentsYet.
  ///
  /// In en, this message translates to:
  /// **'No comments yet'**
  String get noCommentsYet;

  /// No description provided for @replyingTo.
  ///
  /// In en, this message translates to:
  /// **'Replying to {name}'**
  String replyingTo(Object name);

  /// No description provided for @hideReplies.
  ///
  /// In en, this message translates to:
  /// **'Hide replies'**
  String get hideReplies;

  /// No description provided for @viewCountReplies.
  ///
  /// In en, this message translates to:
  /// **'View {count} replies'**
  String viewCountReplies(Object count);

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get justNow;

  /// No description provided for @minuteShort.
  ///
  /// In en, this message translates to:
  /// **'{count}m'**
  String minuteShort(Object count);

  /// No description provided for @hourShort.
  ///
  /// In en, this message translates to:
  /// **'{count}h'**
  String hourShort(Object count);

  /// No description provided for @dayShort.
  ///
  /// In en, this message translates to:
  /// **'{count}d'**
  String dayShort(Object count);

  /// No description provided for @reply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get reply;

  /// No description provided for @like.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get like;

  /// No description provided for @noFollowersYet.
  ///
  /// In en, this message translates to:
  /// **'No followers yet'**
  String get noFollowersYet;

  /// No description provided for @noFollowingYet.
  ///
  /// In en, this message translates to:
  /// **'No following yet'**
  String get noFollowingYet;

  /// No description provided for @userHasNoFollowers.
  ///
  /// In en, this message translates to:
  /// **'This user hasn\'t been followed by anyone yet.'**
  String get userHasNoFollowers;

  /// No description provided for @userFollowsNoOne.
  ///
  /// In en, this message translates to:
  /// **'This user hasn\'t followed anyone yet.'**
  String get userFollowsNoOne;

  /// No description provided for @missingIngredients.
  ///
  /// In en, this message translates to:
  /// **'Missing ingredients'**
  String get missingIngredients;

  /// No description provided for @movedToActiveCooking.
  ///
  /// In en, this message translates to:
  /// **'Moved to Active Cooking'**
  String get movedToActiveCooking;

  /// No description provided for @addedToMealPlan.
  ///
  /// In en, this message translates to:
  /// **'Added to meal plan'**
  String get addedToMealPlan;

  /// No description provided for @markedAsCookAsap.
  ///
  /// In en, this message translates to:
  /// **'Marked as Cook ASAP'**
  String get markedAsCookAsap;

  /// No description provided for @removedFromPlan.
  ///
  /// In en, this message translates to:
  /// **'Removed from plan'**
  String get removedFromPlan;

  /// No description provided for @removedFromSaved.
  ///
  /// In en, this message translates to:
  /// **'Removed from saved'**
  String get removedFromSaved;

  /// No description provided for @savedToCollection.
  ///
  /// In en, this message translates to:
  /// **'Saved to list'**
  String get savedToCollection;

  /// No description provided for @finishCooking.
  ///
  /// In en, this message translates to:
  /// **'Finish cooking'**
  String get finishCooking;

  /// No description provided for @cookingFinished.
  ///
  /// In en, this message translates to:
  /// **'Cooking finished! Recipe moved to history.'**
  String get cookingFinished;

  /// No description provided for @leftoversSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Save leftovers?'**
  String get leftoversSaveTitle;

  /// No description provided for @leftoversSaveMessage.
  ///
  /// In en, this message translates to:
  /// **'Add leftovers to pantry with a 2-day fridge reminder.'**
  String get leftoversSaveMessage;

  /// No description provided for @leftoversNone.
  ///
  /// In en, this message translates to:
  /// **'No leftovers'**
  String get leftoversNone;

  /// No description provided for @leftoversSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save leftovers. Add them from Pantry when you are ready.'**
  String get leftoversSaveFailed;

  /// No description provided for @tapToView.
  ///
  /// In en, this message translates to:
  /// **'Tap to view'**
  String get tapToView;

  /// No description provided for @listAnd.
  ///
  /// In en, this message translates to:
  /// **'and'**
  String get listAnd;

  /// No description provided for @listMore.
  ///
  /// In en, this message translates to:
  /// **'more'**
  String get listMore;

  /// No description provided for @pantryRecommendationMatch.
  ///
  /// In en, this message translates to:
  /// **'Pantry match'**
  String get pantryRecommendationMatch;

  /// No description provided for @pantryRecommendationReady.
  ///
  /// In en, this message translates to:
  /// **'Ready from pantry.'**
  String get pantryRecommendationReady;

  /// No description provided for @pantryRecommendationConfirmMatches.
  ///
  /// In en, this message translates to:
  /// **'Some pantry matches need confirmation.'**
  String get pantryRecommendationConfirmMatches;

  /// No description provided for @pantryRecommendationHiddenVegan.
  ///
  /// In en, this message translates to:
  /// **'Hidden for vegan preference'**
  String get pantryRecommendationHiddenVegan;

  /// No description provided for @pantryRecommendationHiddenVegetarian.
  ///
  /// In en, this message translates to:
  /// **'Hidden for vegetarian preference'**
  String get pantryRecommendationHiddenVegetarian;

  /// No description provided for @pantryRecommendationConfidenceWarning.
  ///
  /// In en, this message translates to:
  /// **'Check {name}; pantry confidence is {confidencePercent}%.'**
  String pantryRecommendationConfidenceWarning(Object confidencePercent, Object name);

  /// No description provided for @pantryRecommendationBudgetWarning.
  ///
  /// In en, this message translates to:
  /// **'Missing ingredients may exceed the {currency} budget target.'**
  String pantryRecommendationBudgetWarning(Object currency);

  /// No description provided for @pantryRecommendationUsesSoon.
  ///
  /// In en, this message translates to:
  /// **'Uses {ingredients}, which should be cooked soon.'**
  String pantryRecommendationUsesSoon(Object ingredients);

  /// No description provided for @pantryRecommendationNeedsIngredients.
  ///
  /// In en, this message translates to:
  /// **'Needs {count} ingredient(s) before cooking.'**
  String pantryRecommendationNeedsIngredients(Object count);

  /// No description provided for @pantryRecommendationMissingCost.
  ///
  /// In en, this message translates to:
  /// **'Missing ingredients are estimated at {currency} {amount}.'**
  String pantryRecommendationMissingCost(Object amount, Object currency);

  /// No description provided for @pantryRecommendationMatchesIngredients.
  ///
  /// In en, this message translates to:
  /// **'Matches {count} pantry ingredient(s).'**
  String pantryRecommendationMatchesIngredients(Object count);

  /// No description provided for @pantryRecommendationContainsAllergy.
  ///
  /// In en, this message translates to:
  /// **'Contains allergy: {allergy}'**
  String pantryRecommendationContainsAllergy(Object allergy);

  /// No description provided for @pantryRecommendationConflictsFoodRule.
  ///
  /// In en, this message translates to:
  /// **'Conflicts with food rule: {prohibition}'**
  String pantryRecommendationConflictsFoodRule(Object prohibition);

  /// No description provided for @cookingDeductionTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Ingredients Used'**
  String get cookingDeductionTitle;

  /// No description provided for @cookingDeductionMessage.
  ///
  /// In en, this message translates to:
  /// **'Adjust what you actually used to keep your pantry accurate.'**
  String get cookingDeductionMessage;

  /// No description provided for @cookingDeductionUsed.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get cookingDeductionUsed;

  /// No description provided for @cookingDeductionSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip pantry update'**
  String get cookingDeductionSkip;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @pantryChangesRestored.
  ///
  /// In en, this message translates to:
  /// **'Pantry changes restored.'**
  String get pantryChangesRestored;

  /// No description provided for @pantryUpdateConflict.
  ///
  /// In en, this message translates to:
  /// **'This pantry item changed on another device. Review the latest stock and try again.'**
  String get pantryUpdateConflict;

  /// No description provided for @shoppingUpdateConflict.
  ///
  /// In en, this message translates to:
  /// **'Your shopping list changed on another device. Review the latest list and try again.'**
  String get shoppingUpdateConflict;

  /// No description provided for @groupByRecipe.
  ///
  /// In en, this message translates to:
  /// **'Group by recipe'**
  String get groupByRecipe;

  /// No description provided for @makeHalal.
  ///
  /// In en, this message translates to:
  /// **'Make it halal'**
  String get makeHalal;

  /// No description provided for @alternativeIngredient.
  ///
  /// In en, this message translates to:
  /// **'Alternative ingredient'**
  String get alternativeIngredient;

  /// No description provided for @servingsScaled.
  ///
  /// In en, this message translates to:
  /// **'Scaled for {count} servings'**
  String servingsScaled(Object count);

  /// No description provided for @servingsScaledFrom.
  ///
  /// In en, this message translates to:
  /// **'scaled from {count}'**
  String servingsScaledFrom(Object count);

  /// No description provided for @personalizationLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load your kitchen profile.'**
  String get personalizationLoadError;

  /// No description provided for @personalizationTitleSettings.
  ///
  /// In en, this message translates to:
  /// **'Personalization'**
  String get personalizationTitleSettings;

  /// No description provided for @personalizationTitleOnboarding.
  ///
  /// In en, this message translates to:
  /// **'Make Slera yours'**
  String get personalizationTitleOnboarding;

  /// No description provided for @personalizationSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get personalizationSkip;

  /// No description provided for @personalizationIntro.
  ///
  /// In en, this message translates to:
  /// **'Tell Slera what fits your kitchen so recipes, shopping, and feed picks avoid the wrong ingredients.'**
  String get personalizationIntro;

  /// No description provided for @personalizationEatingStyle.
  ///
  /// In en, this message translates to:
  /// **'Eating style'**
  String get personalizationEatingStyle;

  /// No description provided for @personalizationFoodProhibitions.
  ///
  /// In en, this message translates to:
  /// **'Food prohibitions'**
  String get personalizationFoodProhibitions;

  /// No description provided for @personalizationAllergies.
  ///
  /// In en, this message translates to:
  /// **'Allergies'**
  String get personalizationAllergies;

  /// No description provided for @personalizationFavoriteLanes.
  ///
  /// In en, this message translates to:
  /// **'Favorite lanes'**
  String get personalizationFavoriteLanes;

  /// No description provided for @personalizationCookingConfidence.
  ///
  /// In en, this message translates to:
  /// **'Cooking confidence'**
  String get personalizationCookingConfidence;

  /// No description provided for @personalizationShoppingBudget.
  ///
  /// In en, this message translates to:
  /// **'Shopping budget'**
  String get personalizationShoppingBudget;

  /// No description provided for @favoriteStaples.
  ///
  /// In en, this message translates to:
  /// **'Favorite staples'**
  String get favoriteStaples;

  /// No description provided for @essentialShoppingItems.
  ///
  /// In en, this message translates to:
  /// **'Essential shopping items'**
  String get essentialShoppingItems;

  /// No description provided for @dislikedIngredients.
  ///
  /// In en, this message translates to:
  /// **'Disliked ingredients'**
  String get dislikedIngredients;

  /// No description provided for @personalizationStapleLabel.
  ///
  /// In en, this message translates to:
  /// **'Your kitchen staple'**
  String get personalizationStapleLabel;

  /// No description provided for @personalizationSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get personalizationSaveChanges;

  /// No description provided for @personalizationStartCooking.
  ///
  /// In en, this message translates to:
  /// **'Start cooking'**
  String get personalizationStartCooking;

  /// No description provided for @onboardingStepProgress.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String onboardingStepProgress(Object current, Object total);

  /// No description provided for @continueAction.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueAction;

  /// No description provided for @complete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get complete;

  /// No description provided for @personalizationSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to save: {error}'**
  String personalizationSaveFailed(Object error);

  /// No description provided for @personalizationSkipFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to skip: {error}'**
  String personalizationSkipFailed(Object error);

  /// No description provided for @personalizationRegionTitle.
  ///
  /// In en, this message translates to:
  /// **'Where do you live?'**
  String get personalizationRegionTitle;

  /// No description provided for @personalizationRegionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'This auto-sets your currency, unit system, and local staples.'**
  String get personalizationRegionSubtitle;

  /// No description provided for @personalizationCityTitle.
  ///
  /// In en, this message translates to:
  /// **'City or Municipality'**
  String get personalizationCityTitle;

  /// No description provided for @personalizationCitySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enables hyper-local ingredient prices and market intelligence.'**
  String get personalizationCitySubtitle;

  /// No description provided for @personalizationCityCustomHint.
  ///
  /// In en, this message translates to:
  /// **'Type custom city or district...'**
  String get personalizationCityCustomHint;

  /// No description provided for @personalizationDetailedLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Detailed Location (Optional)'**
  String get personalizationDetailedLocationTitle;

  /// No description provided for @personalizationDetailedLocationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'District, subdistrict, or address for precise local market intelligence.'**
  String get personalizationDetailedLocationSubtitle;

  /// No description provided for @personalizationDistrictLabel.
  ///
  /// In en, this message translates to:
  /// **'District / Kecamatan'**
  String get personalizationDistrictLabel;

  /// No description provided for @personalizationDistrictHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Kebayoran Baru, Gubeng, Brooklyn'**
  String get personalizationDistrictHint;

  /// No description provided for @personalizationSubdistrictLabel.
  ///
  /// In en, this message translates to:
  /// **'Subdistrict / Kelurahan'**
  String get personalizationSubdistrictLabel;

  /// No description provided for @personalizationSubdistrictHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Gandaria Utara, Baratajaya'**
  String get personalizationSubdistrictHint;

  /// No description provided for @personalizationAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Street / Venue Address'**
  String get personalizationAddressLabel;

  /// No description provided for @personalizationAddressHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Jl. Senopati No. 12, Apt 4B'**
  String get personalizationAddressHint;

  /// No description provided for @quantityDisplayTitle.
  ///
  /// In en, this message translates to:
  /// **'How should Slera show quantities?'**
  String get quantityDisplayTitle;

  /// No description provided for @quantityDisplaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the style that feels easiest while cooking.'**
  String get quantityDisplaySubtitle;

  /// No description provided for @quantityDisplayFraction.
  ///
  /// In en, this message translates to:
  /// **'Fractions (1 1/2 cups)'**
  String get quantityDisplayFraction;

  /// No description provided for @quantityDisplayDecimal.
  ///
  /// In en, this message translates to:
  /// **'Decimals (1.50 cups)'**
  String get quantityDisplayDecimal;

  /// No description provided for @regionIndonesia.
  ///
  /// In en, this message translates to:
  /// **'Indonesia'**
  String get regionIndonesia;

  /// No description provided for @regionUsa.
  ///
  /// In en, this message translates to:
  /// **'USA'**
  String get regionUsa;

  /// No description provided for @regionUk.
  ///
  /// In en, this message translates to:
  /// **'UK'**
  String get regionUk;

  /// No description provided for @regionEurope.
  ///
  /// In en, this message translates to:
  /// **'Europe'**
  String get regionEurope;

  /// No description provided for @regionAustralia.
  ///
  /// In en, this message translates to:
  /// **'Australia'**
  String get regionAustralia;

  /// No description provided for @regionJapan.
  ///
  /// In en, this message translates to:
  /// **'Japan'**
  String get regionJapan;

  /// No description provided for @regionKorea.
  ///
  /// In en, this message translates to:
  /// **'Korea'**
  String get regionKorea;

  /// No description provided for @regionMexico.
  ///
  /// In en, this message translates to:
  /// **'Mexico'**
  String get regionMexico;

  /// No description provided for @regionIndia.
  ///
  /// In en, this message translates to:
  /// **'India'**
  String get regionIndia;

  /// No description provided for @regionOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get regionOther;

  /// No description provided for @householdSizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Household size'**
  String get householdSizeTitle;

  /// No description provided for @householdSizeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Slera uses this to auto-scale recipe portions.'**
  String get householdSizeSubtitle;

  /// No description provided for @personSingular.
  ///
  /// In en, this message translates to:
  /// **'Person'**
  String get personSingular;

  /// No description provided for @personPlural.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get personPlural;

  /// No description provided for @hardwareTitle.
  ///
  /// In en, this message translates to:
  /// **'Kitchen hardware'**
  String get hardwareTitle;

  /// No description provided for @hardwareSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Recipes requiring missing gear will be deprioritized or adapted.'**
  String get hardwareSubtitle;

  /// No description provided for @hardwareCustomHint.
  ///
  /// In en, this message translates to:
  /// **'Add custom hardware'**
  String get hardwareCustomHint;

  /// No description provided for @shoppingHabitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Shopping habits'**
  String get shoppingHabitsTitle;

  /// No description provided for @shoppingHabitsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'How do you usually get your groceries?'**
  String get shoppingHabitsSubtitle;

  /// No description provided for @dietaryCustomHint.
  ///
  /// In en, this message translates to:
  /// **'Add custom eating style'**
  String get dietaryCustomHint;

  /// No description provided for @restrictionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Restrictions'**
  String get restrictionsTitle;

  /// No description provided for @restrictionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What should Slera never show you?'**
  String get restrictionsSubtitle;

  /// No description provided for @prohibitions.
  ///
  /// In en, this message translates to:
  /// **'Prohibitions'**
  String get prohibitions;

  /// No description provided for @prohibitionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Which ingredients should Slera avoid for you?'**
  String get prohibitionsSubtitle;

  /// No description provided for @allergies.
  ///
  /// In en, this message translates to:
  /// **'Allergies'**
  String get allergies;

  /// No description provided for @allergiesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Which allergies should Slera watch for?'**
  String get allergiesSubtitle;

  /// No description provided for @prohibitionCustomHint.
  ///
  /// In en, this message translates to:
  /// **'Add other prohibition'**
  String get prohibitionCustomHint;

  /// No description provided for @allergyCustomHint.
  ///
  /// In en, this message translates to:
  /// **'Add other allergy'**
  String get allergyCustomHint;

  /// No description provided for @cuisineGoalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Flavors and goals'**
  String get cuisineGoalsTitle;

  /// No description provided for @cuisineGoalsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us what you love and what you want to achieve.'**
  String get cuisineGoalsSubtitle;

  /// No description provided for @favoriteCuisines.
  ///
  /// In en, this message translates to:
  /// **'Favorite cuisines'**
  String get favoriteCuisines;

  /// No description provided for @favoriteCuisinesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Which cuisines should shape your recommendations?'**
  String get favoriteCuisinesSubtitle;

  /// No description provided for @primaryGoals.
  ///
  /// In en, this message translates to:
  /// **'Primary goals'**
  String get primaryGoals;

  /// No description provided for @primaryGoalsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What do you want Slera to help with most?'**
  String get primaryGoalsSubtitle;

  /// No description provided for @cuisineCustomHint.
  ///
  /// In en, this message translates to:
  /// **'Add other cuisine'**
  String get cuisineCustomHint;

  /// No description provided for @mealFocusTitle.
  ///
  /// In en, this message translates to:
  /// **'Meal focus'**
  String get mealFocusTitle;

  /// No description provided for @mealFocusSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Which meals do you cook most often?'**
  String get mealFocusSubtitle;

  /// No description provided for @verificationInstruction.
  ///
  /// In en, this message translates to:
  /// **'Please check {email} and click the verification link to continue.'**
  String verificationInstruction(Object email);

  /// No description provided for @verificationCheckingStatus.
  ///
  /// In en, this message translates to:
  /// **'Checking status...'**
  String get verificationCheckingStatus;

  /// No description provided for @verificationWaitingStatus.
  ///
  /// In en, this message translates to:
  /// **'Waiting for verification...'**
  String get verificationWaitingStatus;

  /// No description provided for @checkVerificationStatus.
  ///
  /// In en, this message translates to:
  /// **'Check verification status'**
  String get checkVerificationStatus;

  /// No description provided for @resendEmailCountdown.
  ///
  /// In en, this message translates to:
  /// **'Resend email in {seconds}s'**
  String resendEmailCountdown(Object seconds);

  /// No description provided for @resendVerificationEmail.
  ///
  /// In en, this message translates to:
  /// **'Resend verification email'**
  String get resendVerificationEmail;

  /// No description provided for @authLoginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your details and get back to your kitchen.'**
  String get authLoginSubtitle;

  /// No description provided for @authRegisterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create your Slera profile and start cooking with AI.'**
  String get authRegisterSubtitle;

  /// No description provided for @planOptionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Available plans'**
  String get planOptionsTitle;

  /// No description provided for @planOptionCredits.
  ///
  /// In en, this message translates to:
  /// **'{monthly} monthly Sparks'**
  String planOptionCredits(Object monthly);

  /// No description provided for @planOptionDaily.
  ///
  /// In en, this message translates to:
  /// **'{daily} daily limit'**
  String planOptionDaily(Object daily);

  /// No description provided for @planOptionAccounts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} account} other{{count} accounts}}'**
  String planOptionAccounts(num count);

  /// No description provided for @planOptionKitchens.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} kitchen} other{{count} kitchens}}'**
  String planOptionKitchens(num count);

  /// No description provided for @planOptionPooled.
  ///
  /// In en, this message translates to:
  /// **'Shared kitchen Sparks'**
  String get planOptionPooled;

  /// No description provided for @planOptionSolo.
  ///
  /// In en, this message translates to:
  /// **'Single account Sparks'**
  String get planOptionSolo;

  /// No description provided for @recipeParser.
  ///
  /// In en, this message translates to:
  /// **'Import Recipe'**
  String get recipeParser;

  /// No description provided for @magicAiParser.
  ///
  /// In en, this message translates to:
  /// **'Magic AI Parser'**
  String get magicAiParser;

  /// No description provided for @pasteLinkOrText.
  ///
  /// In en, this message translates to:
  /// **'Paste a recipe link...'**
  String get pasteLinkOrText;

  /// No description provided for @aiParsedResult.
  ///
  /// In en, this message translates to:
  /// **'AI Parsed Result'**
  String get aiParsedResult;

  /// No description provided for @importToCommunity.
  ///
  /// In en, this message translates to:
  /// **'Import to Slera Community'**
  String get importToCommunity;

  /// Error message when no recipe evidence is found at a URL
  ///
  /// In en, this message translates to:
  /// **'Slera could not read enough recipe evidence from this URL. Try another recipe link.'**
  String get errorRecipeEvidenceMissing;

  /// Error message when a link cannot be parsed
  ///
  /// In en, this message translates to:
  /// **'This recipe link is not supported yet. Try another recipe URL.'**
  String get errorLinkUnavailable;

  /// Error message when recipe import input is not exactly one URL
  ///
  /// In en, this message translates to:
  /// **'Paste only one recipe URL to import.'**
  String get errorRecipeUrlRequired;

  /// Error message when no ingredients or steps are found
  ///
  /// In en, this message translates to:
  /// **'No recipe content found at this link. Make sure it points to a recipe with ingredients and steps.'**
  String get errorNoRecipeContent;

  /// No description provided for @recipeImported.
  ///
  /// In en, this message translates to:
  /// **'Recipe imported to community collection'**
  String get recipeImported;

  /// No description provided for @failedToParse.
  ///
  /// In en, this message translates to:
  /// **'Failed to parse recipe'**
  String get failedToParse;

  /// No description provided for @minimize.
  ///
  /// In en, this message translates to:
  /// **'Minimize'**
  String get minimize;

  /// No description provided for @openRecipe.
  ///
  /// In en, this message translates to:
  /// **'Open recipe'**
  String get openRecipe;

  /// No description provided for @recipeImportHint.
  ///
  /// In en, this message translates to:
  /// **'Slera checks existing source links first, then parses supported recipe pages in the background.'**
  String get recipeImportHint;

  /// No description provided for @checkingExistingRecipe.
  ///
  /// In en, this message translates to:
  /// **'Checking whether this recipe is already in Slera...'**
  String get checkingExistingRecipe;

  /// No description provided for @parsingInBackground.
  ///
  /// In en, this message translates to:
  /// **'Parsing in the background. You can minimize this and keep using Slera.'**
  String get parsingInBackground;

  /// No description provided for @existingRecipeFound.
  ///
  /// In en, this message translates to:
  /// **'This source was already imported'**
  String get existingRecipeFound;

  /// No description provided for @recipeImportPriceCoverageTitle.
  ///
  /// In en, this message translates to:
  /// **'Ingredient price preview'**
  String get recipeImportPriceCoverageTitle;

  /// No description provided for @recipeImportPriceCoverageSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} ingredients estimated. Priced subtotal: {amount}'**
  String recipeImportPriceCoverageSummary(Object amount, Object count, Object total);

  /// No description provided for @translateRecipe.
  ///
  /// In en, this message translates to:
  /// **'Translate recipe'**
  String get translateRecipe;

  /// No description provided for @showOriginalRecipe.
  ///
  /// In en, this message translates to:
  /// **'Show original'**
  String get showOriginalRecipe;

  /// No description provided for @translatingRecipe.
  ///
  /// In en, this message translates to:
  /// **'Translating recipe...'**
  String get translatingRecipe;

  /// No description provided for @byAuthor.
  ///
  /// In en, this message translates to:
  /// **'by {authorName}'**
  String byAuthor(String authorName);

  /// No description provided for @personalizationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Preferences, prohibitions, allergies'**
  String get personalizationSubtitle;

  /// No description provided for @dietaryBalanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get dietaryBalanced;

  /// No description provided for @dietaryVegetarian.
  ///
  /// In en, this message translates to:
  /// **'Vegetarian'**
  String get dietaryVegetarian;

  /// No description provided for @dietaryVegan.
  ///
  /// In en, this message translates to:
  /// **'Vegan'**
  String get dietaryVegan;

  /// No description provided for @dietaryHighProtein.
  ///
  /// In en, this message translates to:
  /// **'High protein'**
  String get dietaryHighProtein;

  /// No description provided for @dietaryLowCarb.
  ///
  /// In en, this message translates to:
  /// **'Low carb'**
  String get dietaryLowCarb;

  /// No description provided for @dietaryHalal.
  ///
  /// In en, this message translates to:
  /// **'Halal'**
  String get dietaryHalal;

  /// No description provided for @dietaryKeto.
  ///
  /// In en, this message translates to:
  /// **'Keto'**
  String get dietaryKeto;

  /// No description provided for @dietaryPaleo.
  ///
  /// In en, this message translates to:
  /// **'Paleo'**
  String get dietaryPaleo;

  /// No description provided for @dietaryMediterranean.
  ///
  /// In en, this message translates to:
  /// **'Mediterranean'**
  String get dietaryMediterranean;

  /// No description provided for @dietaryKosher.
  ///
  /// In en, this message translates to:
  /// **'Kosher'**
  String get dietaryKosher;

  /// No description provided for @dietaryJain.
  ///
  /// In en, this message translates to:
  /// **'Jain'**
  String get dietaryJain;

  /// No description provided for @dietaryPescetarian.
  ///
  /// In en, this message translates to:
  /// **'Pescetarian'**
  String get dietaryPescetarian;

  /// No description provided for @prohibitionPork.
  ///
  /// In en, this message translates to:
  /// **'Pork'**
  String get prohibitionPork;

  /// No description provided for @prohibitionAlcohol.
  ///
  /// In en, this message translates to:
  /// **'Alcohol'**
  String get prohibitionAlcohol;

  /// No description provided for @prohibitionBeef.
  ///
  /// In en, this message translates to:
  /// **'Beef'**
  String get prohibitionBeef;

  /// No description provided for @prohibitionShellfish.
  ///
  /// In en, this message translates to:
  /// **'Shellfish'**
  String get prohibitionShellfish;

  /// No description provided for @prohibitionDairy.
  ///
  /// In en, this message translates to:
  /// **'Dairy'**
  String get prohibitionDairy;

  /// No description provided for @prohibitionGluten.
  ///
  /// In en, this message translates to:
  /// **'Gluten'**
  String get prohibitionGluten;

  /// No description provided for @prohibitionMeat.
  ///
  /// In en, this message translates to:
  /// **'Meat'**
  String get prohibitionMeat;

  /// No description provided for @prohibitionPoultry.
  ///
  /// In en, this message translates to:
  /// **'Poultry'**
  String get prohibitionPoultry;

  /// No description provided for @prohibitionSugar.
  ///
  /// In en, this message translates to:
  /// **'Added Sugar'**
  String get prohibitionSugar;

  /// No description provided for @allergyPeanuts.
  ///
  /// In en, this message translates to:
  /// **'Peanuts'**
  String get allergyPeanuts;

  /// No description provided for @allergyTreeNuts.
  ///
  /// In en, this message translates to:
  /// **'Tree nuts'**
  String get allergyTreeNuts;

  /// No description provided for @allergyEgg.
  ///
  /// In en, this message translates to:
  /// **'Egg'**
  String get allergyEgg;

  /// No description provided for @allergySoy.
  ///
  /// In en, this message translates to:
  /// **'Soy'**
  String get allergySoy;

  /// No description provided for @allergySeafood.
  ///
  /// In en, this message translates to:
  /// **'Seafood'**
  String get allergySeafood;

  /// No description provided for @allergySesame.
  ///
  /// In en, this message translates to:
  /// **'Sesame'**
  String get allergySesame;

  /// No description provided for @allergyMustard.
  ///
  /// In en, this message translates to:
  /// **'Mustard'**
  String get allergyMustard;

  /// No description provided for @allergyCelery.
  ///
  /// In en, this message translates to:
  /// **'Celery'**
  String get allergyCelery;

  /// No description provided for @allergyLupin.
  ///
  /// In en, this message translates to:
  /// **'Lupin'**
  String get allergyLupin;

  /// No description provided for @allergySulphites.
  ///
  /// In en, this message translates to:
  /// **'Sulphites'**
  String get allergySulphites;

  /// No description provided for @cuisineIndonesian.
  ///
  /// In en, this message translates to:
  /// **'Indonesian'**
  String get cuisineIndonesian;

  /// No description provided for @cuisineJapanese.
  ///
  /// In en, this message translates to:
  /// **'Japanese'**
  String get cuisineJapanese;

  /// No description provided for @cuisineKorean.
  ///
  /// In en, this message translates to:
  /// **'Korean'**
  String get cuisineKorean;

  /// No description provided for @cuisineItalian.
  ///
  /// In en, this message translates to:
  /// **'Italian'**
  String get cuisineItalian;

  /// No description provided for @cuisineMiddleEastern.
  ///
  /// In en, this message translates to:
  /// **'Middle Eastern'**
  String get cuisineMiddleEastern;

  /// No description provided for @cuisineMexican.
  ///
  /// In en, this message translates to:
  /// **'Mexican'**
  String get cuisineMexican;

  /// No description provided for @cuisineIndian.
  ///
  /// In en, this message translates to:
  /// **'Indian'**
  String get cuisineIndian;

  /// No description provided for @cuisineFrench.
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get cuisineFrench;

  /// No description provided for @cuisineChinese.
  ///
  /// In en, this message translates to:
  /// **'Chinese'**
  String get cuisineChinese;

  /// No description provided for @cuisineThai.
  ///
  /// In en, this message translates to:
  /// **'Thai'**
  String get cuisineThai;

  /// No description provided for @cuisineVietnamese.
  ///
  /// In en, this message translates to:
  /// **'Vietnamese'**
  String get cuisineVietnamese;

  /// No description provided for @cuisineMediterranean.
  ///
  /// In en, this message translates to:
  /// **'Mediterranean'**
  String get cuisineMediterranean;

  /// No description provided for @cuisineAfrican.
  ///
  /// In en, this message translates to:
  /// **'African'**
  String get cuisineAfrican;

  /// No description provided for @cuisineAmerican.
  ///
  /// In en, this message translates to:
  /// **'American'**
  String get cuisineAmerican;

  /// No description provided for @cuisineQuickMeals.
  ///
  /// In en, this message translates to:
  /// **'Quick meals'**
  String get cuisineQuickMeals;

  /// No description provided for @hardwareOven.
  ///
  /// In en, this message translates to:
  /// **'Oven'**
  String get hardwareOven;

  /// No description provided for @hardwareAirFryer.
  ///
  /// In en, this message translates to:
  /// **'Air fryer'**
  String get hardwareAirFryer;

  /// No description provided for @hardwareSlowCooker.
  ///
  /// In en, this message translates to:
  /// **'Slow cooker'**
  String get hardwareSlowCooker;

  /// No description provided for @hardwareInstantPot.
  ///
  /// In en, this message translates to:
  /// **'Instant Pot'**
  String get hardwareInstantPot;

  /// No description provided for @hardwareMicrowave.
  ///
  /// In en, this message translates to:
  /// **'Microwave'**
  String get hardwareMicrowave;

  /// No description provided for @hardwareBlender.
  ///
  /// In en, this message translates to:
  /// **'Blender'**
  String get hardwareBlender;

  /// No description provided for @hardwareFoodProcessor.
  ///
  /// In en, this message translates to:
  /// **'Food processor'**
  String get hardwareFoodProcessor;

  /// No description provided for @hardwareRiceCooker.
  ///
  /// In en, this message translates to:
  /// **'Rice cooker'**
  String get hardwareRiceCooker;

  /// No description provided for @hardwareToaster.
  ///
  /// In en, this message translates to:
  /// **'Toaster'**
  String get hardwareToaster;

  /// No description provided for @hardwareGrill.
  ///
  /// In en, this message translates to:
  /// **'Grill'**
  String get hardwareGrill;

  /// No description provided for @hardwareSteamer.
  ///
  /// In en, this message translates to:
  /// **'Steamer'**
  String get hardwareSteamer;

  /// No description provided for @hardwareKettle.
  ///
  /// In en, this message translates to:
  /// **'Kettle'**
  String get hardwareKettle;

  /// No description provided for @hardwareImmersionBlender.
  ///
  /// In en, this message translates to:
  /// **'Immersion blender'**
  String get hardwareImmersionBlender;

  /// No description provided for @hardwarePressureCooker.
  ///
  /// In en, this message translates to:
  /// **'Pressure cooker'**
  String get hardwarePressureCooker;

  /// No description provided for @hardwareKitchenScale.
  ///
  /// In en, this message translates to:
  /// **'Kitchen scale'**
  String get hardwareKitchenScale;

  /// No description provided for @hardwareMeatThermometer.
  ///
  /// In en, this message translates to:
  /// **'Meat thermometer'**
  String get hardwareMeatThermometer;

  /// No description provided for @hardwareWok.
  ///
  /// In en, this message translates to:
  /// **'Wok'**
  String get hardwareWok;

  /// No description provided for @hardwareCastIronSkillet.
  ///
  /// In en, this message translates to:
  /// **'Cast iron skillet'**
  String get hardwareCastIronSkillet;

  /// No description provided for @shoppingDailyFresh.
  ///
  /// In en, this message translates to:
  /// **'Daily fresh'**
  String get shoppingDailyFresh;

  /// No description provided for @shoppingWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly shopping'**
  String get shoppingWeekly;

  /// No description provided for @shoppingBiweekly.
  ///
  /// In en, this message translates to:
  /// **'Bi-weekly'**
  String get shoppingBiweekly;

  /// No description provided for @shoppingMonthlyBulk.
  ///
  /// In en, this message translates to:
  /// **'Monthly bulk'**
  String get shoppingMonthlyBulk;

  /// No description provided for @shoppingOnlineDelivery.
  ///
  /// In en, this message translates to:
  /// **'Online delivery'**
  String get shoppingOnlineDelivery;

  /// No description provided for @shoppingFarmersMarket.
  ///
  /// In en, this message translates to:
  /// **'Farmer\'s market'**
  String get shoppingFarmersMarket;

  /// No description provided for @shoppingBulk.
  ///
  /// In en, this message translates to:
  /// **'Bulk shopping'**
  String get shoppingBulk;

  /// No description provided for @shoppingPrepBatches.
  ///
  /// In en, this message translates to:
  /// **'Prep in batches'**
  String get shoppingPrepBatches;

  /// No description provided for @shoppingBudgetConscious.
  ///
  /// In en, this message translates to:
  /// **'Budget conscious'**
  String get shoppingBudgetConscious;

  /// No description provided for @shoppingOrganicPreferred.
  ///
  /// In en, this message translates to:
  /// **'Organic preferred'**
  String get shoppingOrganicPreferred;

  /// No description provided for @dietaryGlutenFree.
  ///
  /// In en, this message translates to:
  /// **'Gluten-free'**
  String get dietaryGlutenFree;

  /// No description provided for @dietaryDairyFree.
  ///
  /// In en, this message translates to:
  /// **'Dairy-free'**
  String get dietaryDairyFree;

  /// No description provided for @dietaryLowFodmap.
  ///
  /// In en, this message translates to:
  /// **'Low-FODMAP'**
  String get dietaryLowFodmap;

  /// No description provided for @dietaryPescatarian.
  ///
  /// In en, this message translates to:
  /// **'Pescatarian'**
  String get dietaryPescatarian;

  /// No description provided for @dietaryHighFiber.
  ///
  /// In en, this message translates to:
  /// **'High fiber'**
  String get dietaryHighFiber;

  /// No description provided for @dietaryLowSodium.
  ///
  /// In en, this message translates to:
  /// **'Low sodium'**
  String get dietaryLowSodium;

  /// No description provided for @prohibitionCaffeine.
  ///
  /// In en, this message translates to:
  /// **'Caffeine'**
  String get prohibitionCaffeine;

  /// No description provided for @prohibitionArtificialSweeteners.
  ///
  /// In en, this message translates to:
  /// **'Artificial sweeteners'**
  String get prohibitionArtificialSweeteners;

  /// No description provided for @allergyCorianderCilantro.
  ///
  /// In en, this message translates to:
  /// **'Coriander / cilantro'**
  String get allergyCorianderCilantro;

  /// No description provided for @cuisineSpanish.
  ///
  /// In en, this message translates to:
  /// **'Spanish'**
  String get cuisineSpanish;

  /// No description provided for @cuisineGreek.
  ///
  /// In en, this message translates to:
  /// **'Greek'**
  String get cuisineGreek;

  /// No description provided for @cuisineTurkish.
  ///
  /// In en, this message translates to:
  /// **'Turkish'**
  String get cuisineTurkish;

  /// No description provided for @cuisineBrazilian.
  ///
  /// In en, this message translates to:
  /// **'Brazilian'**
  String get cuisineBrazilian;

  /// No description provided for @goalSaveMoney.
  ///
  /// In en, this message translates to:
  /// **'Save money'**
  String get goalSaveMoney;

  /// No description provided for @goalSaveTime.
  ///
  /// In en, this message translates to:
  /// **'Save time'**
  String get goalSaveTime;

  /// No description provided for @goalLearnToCook.
  ///
  /// In en, this message translates to:
  /// **'Learn to cook'**
  String get goalLearnToCook;

  /// No description provided for @goalHealthyLiving.
  ///
  /// In en, this message translates to:
  /// **'Healthy living'**
  String get goalHealthyLiving;

  /// No description provided for @goalMealPrep.
  ///
  /// In en, this message translates to:
  /// **'Meal prep'**
  String get goalMealPrep;

  /// No description provided for @goalTryNewFlavors.
  ///
  /// In en, this message translates to:
  /// **'Try new flavors'**
  String get goalTryNewFlavors;

  /// No description provided for @goalReduceWaste.
  ///
  /// In en, this message translates to:
  /// **'Reduce waste'**
  String get goalReduceWaste;

  /// No description provided for @goalCookingForKids.
  ///
  /// In en, this message translates to:
  /// **'Cooking for kids'**
  String get goalCookingForKids;

  /// No description provided for @goalEatMoreVeggies.
  ///
  /// In en, this message translates to:
  /// **'Eat more veggies'**
  String get goalEatMoreVeggies;

  /// No description provided for @goalBuildMuscle.
  ///
  /// In en, this message translates to:
  /// **'Build muscle'**
  String get goalBuildMuscle;

  /// No description provided for @goalReduceSugar.
  ///
  /// In en, this message translates to:
  /// **'Reduce sugar'**
  String get goalReduceSugar;

  /// No description provided for @goalMasterTechniques.
  ///
  /// In en, this message translates to:
  /// **'Master techniques'**
  String get goalMasterTechniques;

  /// No description provided for @mealBreakfast.
  ///
  /// In en, this message translates to:
  /// **'Breakfast'**
  String get mealBreakfast;

  /// No description provided for @mealBrunch.
  ///
  /// In en, this message translates to:
  /// **'Brunch'**
  String get mealBrunch;

  /// No description provided for @mealLunch.
  ///
  /// In en, this message translates to:
  /// **'Lunch'**
  String get mealLunch;

  /// No description provided for @mealDinner.
  ///
  /// In en, this message translates to:
  /// **'Dinner'**
  String get mealDinner;

  /// No description provided for @mealSnacks.
  ///
  /// In en, this message translates to:
  /// **'Snacks'**
  String get mealSnacks;

  /// No description provided for @mealDesserts.
  ///
  /// In en, this message translates to:
  /// **'Desserts'**
  String get mealDesserts;

  /// No description provided for @mealAppetizers.
  ///
  /// In en, this message translates to:
  /// **'Appetizers'**
  String get mealAppetizers;

  /// No description provided for @mealDrinks.
  ///
  /// In en, this message translates to:
  /// **'Drinks'**
  String get mealDrinks;

  /// No description provided for @mealBaking.
  ///
  /// In en, this message translates to:
  /// **'Baking'**
  String get mealBaking;

  /// No description provided for @mealMidnightSnack.
  ///
  /// In en, this message translates to:
  /// **'Midnight snack'**
  String get mealMidnightSnack;

  /// No description provided for @mealPreWorkout.
  ///
  /// In en, this message translates to:
  /// **'Pre-workout'**
  String get mealPreWorkout;

  /// No description provided for @mealPostWorkout.
  ///
  /// In en, this message translates to:
  /// **'Post-workout'**
  String get mealPostWorkout;

  /// No description provided for @skillBeginner.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get skillBeginner;

  /// No description provided for @skillComfortable.
  ///
  /// In en, this message translates to:
  /// **'Comfortable'**
  String get skillComfortable;

  /// No description provided for @skillAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get skillAdvanced;

  /// No description provided for @budgetBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get budgetBudget;

  /// No description provided for @budgetFlexible.
  ///
  /// In en, this message translates to:
  /// **'Flexible'**
  String get budgetFlexible;

  /// No description provided for @budgetPremium.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get budgetPremium;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @personalizationWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Personalization Alert'**
  String get personalizationWarningTitle;

  /// No description provided for @containsAllergen.
  ///
  /// In en, this message translates to:
  /// **'This recipe may contain ingredients you are allergic to: {allergens}'**
  String containsAllergen(Object allergens);

  /// No description provided for @containsProhibition.
  ///
  /// In en, this message translates to:
  /// **'This recipe may contain prohibited ingredients: {prohibitions}'**
  String containsProhibition(Object prohibitions);

  /// No description provided for @pantryAllergenWarning.
  ///
  /// In en, this message translates to:
  /// **'Allergy Alert: {name}'**
  String pantryAllergenWarning(Object name);

  /// No description provided for @pantryPersonalizedStaple.
  ///
  /// In en, this message translates to:
  /// **'Your kitchen staple'**
  String get pantryPersonalizedStaple;

  /// No description provided for @shoppingPersonalizedEssential.
  ///
  /// In en, this message translates to:
  /// **'Recommended essential based on your preferences'**
  String get shoppingPersonalizedEssential;

  /// No description provided for @shoppingAllergenWarning.
  ///
  /// In en, this message translates to:
  /// **'Warning: {name} matches your allergies'**
  String shoppingAllergenWarning(Object name);

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete your account? This action is permanent and all your data (recipes, pantry, history) will be lost forever.'**
  String get deleteAccountConfirmation;

  /// No description provided for @deleteAccountSuccess.
  ///
  /// In en, this message translates to:
  /// **'Your account has been successfully deleted.'**
  String get deleteAccountSuccess;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password'**
  String get forgotPassword;

  /// No description provided for @forgotPasswordInstruction.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address and we\'ll send you a link to reset your password.'**
  String get forgotPasswordInstruction;

  /// No description provided for @sendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get sendResetLink;

  /// No description provided for @resetLinkSent.
  ///
  /// In en, this message translates to:
  /// **'Password reset link sent! Please check your email inbox.'**
  String get resetLinkSent;

  /// No description provided for @resetLinkSentDetail.
  ///
  /// In en, this message translates to:
  /// **'We sent reset instructions to your email address. Please check your spam inbox if you do not receive it shortly.'**
  String get resetLinkSentDetail;

  /// No description provided for @backToLogin.
  ///
  /// In en, this message translates to:
  /// **'Back to login'**
  String get backToLogin;

  /// No description provided for @bio.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get bio;

  /// No description provided for @tellUsAboutYourself.
  ///
  /// In en, this message translates to:
  /// **'Tell us about yourself...'**
  String get tellUsAboutYourself;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @price.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get price;

  /// No description provided for @city.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get city;

  /// No description provided for @district.
  ///
  /// In en, this message translates to:
  /// **'District'**
  String get district;

  /// No description provided for @subdistrict.
  ///
  /// In en, this message translates to:
  /// **'Subdistrict'**
  String get subdistrict;

  /// No description provided for @totalPrice.
  ///
  /// In en, this message translates to:
  /// **'Total Price'**
  String get totalPrice;

  /// No description provided for @shoppingRegionalEstimate.
  ///
  /// In en, this message translates to:
  /// **'Regional estimate'**
  String get shoppingRegionalEstimate;

  /// No description provided for @shoppingGeneratedNationalEstimate.
  ///
  /// In en, this message translates to:
  /// **'AI national estimate'**
  String get shoppingGeneratedNationalEstimate;

  /// No description provided for @shoppingEstimatedRange.
  ///
  /// In en, this message translates to:
  /// **'Estimated range'**
  String get shoppingEstimatedRange;

  /// No description provided for @shoppingRegionalPriceCoverage.
  ///
  /// In en, this message translates to:
  /// **'items estimated from local prices'**
  String get shoppingRegionalPriceCoverage;

  /// No description provided for @shoppingEstimatedPriceCoverage.
  ///
  /// In en, this message translates to:
  /// **'items estimated'**
  String get shoppingEstimatedPriceCoverage;

  /// No description provided for @shoppingBudgetWatch.
  ///
  /// In en, this message translates to:
  /// **'Budget watch: store prices may vary'**
  String get shoppingBudgetWatch;

  /// No description provided for @shoppingPriceTrustLine.
  ///
  /// In en, this message translates to:
  /// **'Why this: {userCount} saved, {indexedCount} indexed, {generatedCount} AI, {missingCount} unpriced · {scope}'**
  String shoppingPriceTrustLine(Object generatedCount, Object indexedCount, Object missingCount, Object scope, Object userCount);

  /// No description provided for @shoppingPreferredStoreEstimate.
  ///
  /// In en, this message translates to:
  /// **'Preferred-store estimate'**
  String get shoppingPreferredStoreEstimate;

  /// No description provided for @detailedLocation.
  ///
  /// In en, this message translates to:
  /// **'Detailed Location'**
  String get detailedLocation;

  /// No description provided for @website.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get website;

  /// No description provided for @socialLinks.
  ///
  /// In en, this message translates to:
  /// **'Social Links'**
  String get socialLinks;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @verifyEmail.
  ///
  /// In en, this message translates to:
  /// **'Verify email'**
  String get verifyEmail;

  /// No description provided for @verificationEmailSent.
  ///
  /// In en, this message translates to:
  /// **'Verification email sent! Please check your inbox.'**
  String get verificationEmailSent;

  /// No description provided for @chatNoMessagesYet.
  ///
  /// In en, this message translates to:
  /// **'No messages yet.'**
  String get chatNoMessagesYet;

  /// No description provided for @chatNoMessagesYetMessage.
  ///
  /// In en, this message translates to:
  /// **'Start a conversation with another cook to share recipes, photos, and meal ideas in one place.'**
  String get chatNoMessagesYetMessage;

  /// No description provided for @householdNoHousehold.
  ///
  /// In en, this message translates to:
  /// **'No household found'**
  String get householdNoHousehold;

  /// No description provided for @householdNoHouseholdMessage.
  ///
  /// In en, this message translates to:
  /// **'Your kitchen profile is being set up. If this takes too long, please try logging in again.'**
  String get householdNoHouseholdMessage;

  /// No description provided for @chatStartConversation.
  ///
  /// In en, this message translates to:
  /// **'Start a conversation.'**
  String get chatStartConversation;

  /// No description provided for @chatSearchUsersHint.
  ///
  /// In en, this message translates to:
  /// **'Search for users...'**
  String get chatSearchUsersHint;

  /// No description provided for @chatSearchUsersEmpty.
  ///
  /// In en, this message translates to:
  /// **'Start typing to find users'**
  String get chatSearchUsersEmpty;

  /// No description provided for @chatNoUsersFound.
  ///
  /// In en, this message translates to:
  /// **'No users found'**
  String get chatNoUsersFound;

  /// No description provided for @chatMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Write a message...'**
  String get chatMessageHint;

  /// No description provided for @chatSearchMessages.
  ///
  /// In en, this message translates to:
  /// **'Search messages'**
  String get chatSearchMessages;

  /// No description provided for @chatSearchMessagesHint.
  ///
  /// In en, this message translates to:
  /// **'Search for messages...'**
  String get chatSearchMessagesHint;

  /// No description provided for @chatNoMessagesFound.
  ///
  /// In en, this message translates to:
  /// **'No messages found'**
  String get chatNoMessagesFound;

  /// No description provided for @chatDeleteForMe.
  ///
  /// In en, this message translates to:
  /// **'Delete for Me'**
  String get chatDeleteForMe;

  /// No description provided for @chatDeleteForEveryone.
  ///
  /// In en, this message translates to:
  /// **'Delete for Everyone'**
  String get chatDeleteForEveryone;

  /// No description provided for @chatForward.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get chatForward;

  /// No description provided for @chatSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get chatSelect;

  /// No description provided for @chatSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String chatSelected(Object count);

  /// No description provided for @chatShareToSlera.
  ///
  /// In en, this message translates to:
  /// **'Share to Slera Chat'**
  String get chatShareToSlera;

  /// No description provided for @chatShareToOther.
  ///
  /// In en, this message translates to:
  /// **'Share to other apps'**
  String get chatShareToOther;

  /// No description provided for @chatSharedToChat.
  ///
  /// In en, this message translates to:
  /// **'Recipe shared to chat'**
  String get chatSharedToChat;

  /// No description provided for @chatSendTo.
  ///
  /// In en, this message translates to:
  /// **'Send to...'**
  String get chatSendTo;

  /// No description provided for @chatAttach.
  ///
  /// In en, this message translates to:
  /// **'Attach'**
  String get chatAttach;

  /// No description provided for @chatAttachPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get chatAttachPhoto;

  /// No description provided for @chatAttachRecipe.
  ///
  /// In en, this message translates to:
  /// **'Recipe'**
  String get chatAttachRecipe;

  /// No description provided for @chatPhotoMessage.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get chatPhotoMessage;

  /// No description provided for @chatChooseRecipeToSend.
  ///
  /// In en, this message translates to:
  /// **'Choose a recipe to send'**
  String get chatChooseRecipeToSend;

  /// No description provided for @chatCopyMessage.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get chatCopyMessage;

  /// No description provided for @chatDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get chatDeleteMessage;

  /// No description provided for @chatMessageCopied.
  ///
  /// In en, this message translates to:
  /// **'Message copied.'**
  String get chatMessageCopied;

  /// No description provided for @chatImageSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send photo.'**
  String get chatImageSendFailed;

  /// No description provided for @chatRecipeSendSoon.
  ///
  /// In en, this message translates to:
  /// **'Recipe sharing needs recipe selection next.'**
  String get chatRecipeSendSoon;

  /// No description provided for @chatNewGroup.
  ///
  /// In en, this message translates to:
  /// **'New Group'**
  String get chatNewGroup;

  /// No description provided for @chatGroupChat.
  ///
  /// In en, this message translates to:
  /// **'Group Chat'**
  String get chatGroupChat;

  /// No description provided for @chatUnpinChat.
  ///
  /// In en, this message translates to:
  /// **'Unpin Chat'**
  String get chatUnpinChat;

  /// No description provided for @chatPinToTop.
  ///
  /// In en, this message translates to:
  /// **'Pin to Top'**
  String get chatPinToTop;

  /// No description provided for @chatUnmuteNotifications.
  ///
  /// In en, this message translates to:
  /// **'Unmute Notifications'**
  String get chatUnmuteNotifications;

  /// No description provided for @chatMuteNotifications.
  ///
  /// In en, this message translates to:
  /// **'Mute Notifications'**
  String get chatMuteNotifications;

  /// No description provided for @chatMarkAsRead.
  ///
  /// In en, this message translates to:
  /// **'Mark as Read'**
  String get chatMarkAsRead;

  /// No description provided for @chatClearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear History'**
  String get chatClearHistory;

  /// No description provided for @chatClearHistoryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to clear the chat history? All messages and shared media will be deleted.'**
  String get chatClearHistoryConfirm;

  /// No description provided for @chatDeleteChat.
  ///
  /// In en, this message translates to:
  /// **'Delete Chat'**
  String get chatDeleteChat;

  /// No description provided for @chatDeleteChatConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this chat conversation?'**
  String get chatDeleteChatConfirm;

  /// No description provided for @chatTyping.
  ///
  /// In en, this message translates to:
  /// **'typing...'**
  String get chatTyping;

  /// No description provided for @chatMembersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 member} other{{count} members}}'**
  String chatMembersCount(int count);

  /// No description provided for @chatSearchInChat.
  ///
  /// In en, this message translates to:
  /// **'Search in Chat'**
  String get chatSearchInChat;

  /// No description provided for @chatAudioCall.
  ///
  /// In en, this message translates to:
  /// **'Audio Call'**
  String get chatAudioCall;

  /// No description provided for @chatVideoCall.
  ///
  /// In en, this message translates to:
  /// **'Video Call'**
  String get chatVideoCall;

  /// No description provided for @chatDetails.
  ///
  /// In en, this message translates to:
  /// **'Chat Details'**
  String get chatDetails;

  /// No description provided for @chatSearchConversationHint.
  ///
  /// In en, this message translates to:
  /// **'Search in conversation...'**
  String get chatSearchConversationHint;

  /// No description provided for @chatPinnedMessage.
  ///
  /// In en, this message translates to:
  /// **'Pinned message'**
  String get chatPinnedMessage;

  /// No description provided for @chatUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get chatUnpin;

  /// No description provided for @chatPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get chatPin;

  /// No description provided for @chatStar.
  ///
  /// In en, this message translates to:
  /// **'Star'**
  String get chatStar;

  /// No description provided for @chatUnstar.
  ///
  /// In en, this message translates to:
  /// **'Unstar'**
  String get chatUnstar;

  /// No description provided for @chatReply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get chatReply;

  /// No description provided for @chatEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get chatEdit;

  /// No description provided for @chatCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get chatCall;

  /// No description provided for @chatVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get chatVideo;

  /// No description provided for @chatMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get chatMute;

  /// No description provided for @chatMuted.
  ///
  /// In en, this message translates to:
  /// **'Muted'**
  String get chatMuted;

  /// No description provided for @chatTabMedia.
  ///
  /// In en, this message translates to:
  /// **'Media ({count})'**
  String chatTabMedia(int count);

  /// No description provided for @chatTabRecipes.
  ///
  /// In en, this message translates to:
  /// **'Recipes ({count})'**
  String chatTabRecipes(int count);

  /// No description provided for @chatTabAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio ({count})'**
  String chatTabAudio(int count);

  /// No description provided for @chatTabLinks.
  ///
  /// In en, this message translates to:
  /// **'Links ({count})'**
  String chatTabLinks(int count);

  /// No description provided for @chatTabStarred.
  ///
  /// In en, this message translates to:
  /// **'Starred ({count})'**
  String chatTabStarred(int count);

  /// No description provided for @chatNoSharedMedia.
  ///
  /// In en, this message translates to:
  /// **'No shared media yet'**
  String get chatNoSharedMedia;

  /// No description provided for @chatNoSharedRecipes.
  ///
  /// In en, this message translates to:
  /// **'No shared recipes yet'**
  String get chatNoSharedRecipes;

  /// No description provided for @chatNoSharedAudio.
  ///
  /// In en, this message translates to:
  /// **'No audio messages yet'**
  String get chatNoSharedAudio;

  /// No description provided for @chatNoSharedLinks.
  ///
  /// In en, this message translates to:
  /// **'No links shared yet'**
  String get chatNoSharedLinks;

  /// No description provided for @chatNoStarredMessages.
  ///
  /// In en, this message translates to:
  /// **'No starred messages yet'**
  String get chatNoStarredMessages;

  /// No description provided for @chatCalling.
  ///
  /// In en, this message translates to:
  /// **'Calling...'**
  String get chatCalling;

  /// No description provided for @chatCallConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get chatCallConnected;

  /// No description provided for @chatCallEnded.
  ///
  /// In en, this message translates to:
  /// **'Call Ended'**
  String get chatCallEnded;

  /// No description provided for @chatSpeaker.
  ///
  /// In en, this message translates to:
  /// **'Speaker'**
  String get chatSpeaker;

  /// No description provided for @chatEndCall.
  ///
  /// In en, this message translates to:
  /// **'End Call'**
  String get chatEndCall;

  /// No description provided for @chatCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get chatCamera;

  /// No description provided for @callAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get callAnswer;

  /// No description provided for @callDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get callDecline;

  /// No description provided for @callMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get callMute;

  /// No description provided for @callUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get callUnmute;

  /// No description provided for @callSpeaker.
  ///
  /// In en, this message translates to:
  /// **'Speaker'**
  String get callSpeaker;

  /// No description provided for @callEarpiece.
  ///
  /// In en, this message translates to:
  /// **'Earpiece'**
  String get callEarpiece;

  /// No description provided for @callFlipCamera.
  ///
  /// In en, this message translates to:
  /// **'Flip'**
  String get callFlipCamera;

  /// No description provided for @callMinimize.
  ///
  /// In en, this message translates to:
  /// **'Minimize'**
  String get callMinimize;

  /// No description provided for @callIncomingAudio.
  ///
  /// In en, this message translates to:
  /// **'Incoming audio call...'**
  String get callIncomingAudio;

  /// No description provided for @callIncomingVideo.
  ///
  /// In en, this message translates to:
  /// **'Incoming video call...'**
  String get callIncomingVideo;

  /// No description provided for @callIncoming.
  ///
  /// In en, this message translates to:
  /// **'Incoming call...'**
  String get callIncoming;

  /// No description provided for @callGroupAudio.
  ///
  /// In en, this message translates to:
  /// **'Group Audio Call'**
  String get callGroupAudio;

  /// No description provided for @callGroupVideo.
  ///
  /// In en, this message translates to:
  /// **'Group Video Call'**
  String get callGroupVideo;

  /// No description provided for @callParticipantsConnected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 participant connected} other{{count} participants connected}}'**
  String callParticipantsConnected(int count);

  /// No description provided for @callAlreadyActive.
  ///
  /// In en, this message translates to:
  /// **'You are already on another call.'**
  String get callAlreadyActive;

  /// No description provided for @callMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed Call'**
  String get callMissed;

  /// No description provided for @callDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined Call'**
  String get callDeclined;

  /// No description provided for @callEnded.
  ///
  /// In en, this message translates to:
  /// **'Call Ended'**
  String get callEnded;

  /// No description provided for @callBack.
  ///
  /// In en, this message translates to:
  /// **'Call Back'**
  String get callBack;

  /// No description provided for @callDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration: {duration}'**
  String callDuration(String duration);

  /// No description provided for @chatGroupName.
  ///
  /// In en, this message translates to:
  /// **'Group Name'**
  String get chatGroupName;

  /// No description provided for @chatGroupNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Weekend Cooking Club'**
  String get chatGroupNameHint;

  /// No description provided for @chatSelectParticipants.
  ///
  /// In en, this message translates to:
  /// **'Select Participants'**
  String get chatSelectParticipants;

  /// No description provided for @chatCreateGroup.
  ///
  /// In en, this message translates to:
  /// **'Create Group'**
  String get chatCreateGroup;

  /// No description provided for @chatCreatePoll.
  ///
  /// In en, this message translates to:
  /// **'Create Poll'**
  String get chatCreatePoll;

  /// No description provided for @chatPollQuestionHint.
  ///
  /// In en, this message translates to:
  /// **'Ask a question...'**
  String get chatPollQuestionHint;

  /// No description provided for @chatPollOption.
  ///
  /// In en, this message translates to:
  /// **'Option {number}'**
  String chatPollOption(int number);

  /// No description provided for @chatPollAddOption.
  ///
  /// In en, this message translates to:
  /// **'Add Option'**
  String get chatPollAddOption;

  /// No description provided for @chatPollMultipleAnswers.
  ///
  /// In en, this message translates to:
  /// **'Allow multiple answers'**
  String get chatPollMultipleAnswers;

  /// No description provided for @chatShareLocation.
  ///
  /// In en, this message translates to:
  /// **'Share Location'**
  String get chatShareLocation;

  /// No description provided for @chatCurrentLocation.
  ///
  /// In en, this message translates to:
  /// **'Current Location'**
  String get chatCurrentLocation;

  /// No description provided for @chatSearchLocationHint.
  ///
  /// In en, this message translates to:
  /// **'Search city, place, or address...'**
  String get chatSearchLocationHint;

  /// No description provided for @chatLocationNoGpsHint.
  ///
  /// In en, this message translates to:
  /// **'GPS disabled. Drag map or search to pick any location.'**
  String get chatLocationNoGpsHint;

  /// No description provided for @chatLocationSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching locations...'**
  String get chatLocationSearching;

  /// No description provided for @chatLocationNoResults.
  ///
  /// In en, this message translates to:
  /// **'No locations found'**
  String get chatLocationNoResults;

  /// No description provided for @chatLocationPinName.
  ///
  /// In en, this message translates to:
  /// **'Location Name'**
  String get chatLocationPinName;

  /// No description provided for @chatLocationAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get chatLocationAddress;

  /// No description provided for @chatLocatingGps.
  ///
  /// In en, this message translates to:
  /// **'Locating via GPS...'**
  String get chatLocatingGps;

  /// No description provided for @chatZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom In'**
  String get chatZoomIn;

  /// No description provided for @chatZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom Out'**
  String get chatZoomOut;

  /// No description provided for @chatPhotosAndVideos.
  ///
  /// In en, this message translates to:
  /// **'Photos & Videos'**
  String get chatPhotosAndVideos;

  /// No description provided for @chatLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get chatLocation;

  /// No description provided for @chatPoll.
  ///
  /// In en, this message translates to:
  /// **'Poll'**
  String get chatPoll;

  /// No description provided for @chatBiteVideo.
  ///
  /// In en, this message translates to:
  /// **'Bite Video'**
  String get chatBiteVideo;

  /// No description provided for @chatWatchBite.
  ///
  /// In en, this message translates to:
  /// **'Watch Bite'**
  String get chatWatchBite;

  /// No description provided for @chatCookingSessionLive.
  ///
  /// In en, this message translates to:
  /// **'Live Cooking Session'**
  String get chatCookingSessionLive;

  /// No description provided for @chatJoinCooking.
  ///
  /// In en, this message translates to:
  /// **'Join Cooking'**
  String get chatJoinCooking;

  /// No description provided for @chatSharedPantryItem.
  ///
  /// In en, this message translates to:
  /// **'Shared Pantry Item'**
  String get chatSharedPantryItem;

  /// No description provided for @chatSharedShoppingList.
  ///
  /// In en, this message translates to:
  /// **'Shared Shopping List'**
  String get chatSharedShoppingList;

  /// No description provided for @chatChecklist.
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get chatChecklist;

  /// No description provided for @chatCreateChecklist.
  ///
  /// In en, this message translates to:
  /// **'Create Checklist'**
  String get chatCreateChecklist;

  /// No description provided for @chatChecklistTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Checklist title (e.g. Dinner Party Prep)'**
  String get chatChecklistTitleHint;

  /// No description provided for @chatChecklistAddItem.
  ///
  /// In en, this message translates to:
  /// **'Add Task'**
  String get chatChecklistAddItem;

  /// No description provided for @chatChecklistShare.
  ///
  /// In en, this message translates to:
  /// **'Share Checklist'**
  String get chatChecklistShare;

  /// No description provided for @chatChecklistCompletedCount.
  ///
  /// In en, this message translates to:
  /// **'{completed} of {total} completed'**
  String chatChecklistCompletedCount(int completed, int total);

  /// No description provided for @chatChecklistAllCompleted.
  ///
  /// In en, this message translates to:
  /// **'All tasks completed!'**
  String get chatChecklistAllCompleted;

  /// No description provided for @chatChecklistTaskHint.
  ///
  /// In en, this message translates to:
  /// **'Task item'**
  String get chatChecklistTaskHint;

  /// No description provided for @chatShoppingShareAll.
  ///
  /// In en, this message translates to:
  /// **'Share All ({count} items)'**
  String chatShoppingShareAll(int count);

  /// No description provided for @chatImportedShoppingList.
  ///
  /// In en, this message translates to:
  /// **'Imported {count} items to your shopping list'**
  String chatImportedShoppingList(int count);

  /// No description provided for @chatItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String chatItemsCount(int count);

  /// No description provided for @chatMoreItemsCount.
  ///
  /// In en, this message translates to:
  /// **'+{count} more items'**
  String chatMoreItemsCount(int count);

  /// No description provided for @chatEstTotal.
  ///
  /// In en, this message translates to:
  /// **'Est. Total: {total}'**
  String chatEstTotal(String total);

  /// No description provided for @chatAddToPantry.
  ///
  /// In en, this message translates to:
  /// **'+ Pantry'**
  String get chatAddToPantry;

  /// No description provided for @chatAddToShopping.
  ///
  /// In en, this message translates to:
  /// **'+ Shopping List'**
  String get chatAddToShopping;

  /// No description provided for @chatVote.
  ///
  /// In en, this message translates to:
  /// **'Vote'**
  String get chatVote;

  /// No description provided for @chatVotesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 vote} other{{count} votes}}'**
  String chatVotesCount(int count);

  /// No description provided for @chatSlideToCancel.
  ///
  /// In en, this message translates to:
  /// **'Slide to cancel'**
  String get chatSlideToCancel;

  /// No description provided for @chatReleaseToSend.
  ///
  /// In en, this message translates to:
  /// **'Release to send'**
  String get chatReleaseToSend;

  /// No description provided for @chatCrop.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get chatCrop;

  /// No description provided for @chatDraw.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get chatDraw;

  /// No description provided for @chatText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get chatText;

  /// No description provided for @chatFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get chatFilters;

  /// No description provided for @chatTrimVideo.
  ///
  /// In en, this message translates to:
  /// **'Trim Video'**
  String get chatTrimVideo;

  /// No description provided for @chatStepsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 step} other{{count} steps}}'**
  String chatStepsCount(int count);

  /// No description provided for @chatEmptyShoppingList.
  ///
  /// In en, this message translates to:
  /// **'Your shopping list is empty.'**
  String get chatEmptyShoppingList;

  /// No description provided for @chatRecordVoiceNote.
  ///
  /// In en, this message translates to:
  /// **'Record Voice Note'**
  String get chatRecordVoiceNote;

  /// No description provided for @unknownUser.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknownUser;

  /// No description provided for @deleteSelectedItemsConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Delete {count} items?'**
  String deleteSelectedItemsConfirmation(Object count);

  /// No description provided for @storageErrorEmptyRecipeImage.
  ///
  /// In en, this message translates to:
  /// **'Cannot upload recipe image: filePath is empty'**
  String get storageErrorEmptyRecipeImage;

  /// No description provided for @storageErrorEmptyAvatar.
  ///
  /// In en, this message translates to:
  /// **'Cannot upload avatar: filePath is empty'**
  String get storageErrorEmptyAvatar;

  /// No description provided for @storageErrorEmptyChatImage.
  ///
  /// In en, this message translates to:
  /// **'Cannot upload chat image: filePath is empty'**
  String get storageErrorEmptyChatImage;

  /// No description provided for @aiErrorEmptyTranslation.
  ///
  /// In en, this message translates to:
  /// **'Empty translation response from Gemini'**
  String get aiErrorEmptyTranslation;

  /// No description provided for @aiErrorEmptyAdaptation.
  ///
  /// In en, this message translates to:
  /// **'Empty adaptation response from Gemini'**
  String get aiErrorEmptyAdaptation;

  /// No description provided for @aiErrorEmptyResponse.
  ///
  /// In en, this message translates to:
  /// **'Empty response from AI'**
  String get aiErrorEmptyResponse;

  /// No description provided for @recipeNotFound.
  ///
  /// In en, this message translates to:
  /// **'Recipe not found'**
  String get recipeNotFound;

  /// No description provided for @shelfLocationHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Shelf A, Top Drawer'**
  String get shelfLocationHint;

  /// No description provided for @newest.
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get newest;

  /// No description provided for @popular.
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get popular;

  /// No description provided for @clearRating.
  ///
  /// In en, this message translates to:
  /// **'Clear Rating'**
  String get clearRating;

  /// No description provided for @ratingSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to save rating: {error}'**
  String ratingSaveFailed(Object error);

  /// No description provided for @noRatingsYet.
  ///
  /// In en, this message translates to:
  /// **'No ratings yet.'**
  String get noRatingsYet;

  /// No description provided for @translationFailed.
  ///
  /// In en, this message translates to:
  /// **'Translation failed: {error}'**
  String translationFailed(Object error);

  /// No description provided for @adaptationFailed.
  ///
  /// In en, this message translates to:
  /// **'Adaptation failed: {error}'**
  String adaptationFailed(Object error);

  /// No description provided for @switchedToVariation.
  ///
  /// In en, this message translates to:
  /// **'Switched to {name}'**
  String switchedToVariation(Object name);

  /// No description provided for @aiVariationActive.
  ///
  /// In en, this message translates to:
  /// **'AI Variation Active'**
  String get aiVariationActive;

  /// No description provided for @replyingToName.
  ///
  /// In en, this message translates to:
  /// **'Replying to {name}'**
  String replyingToName(Object name);

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View All'**
  String get viewAll;

  /// No description provided for @noNotificationsYet.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get noNotificationsYet;

  /// No description provided for @noNotificationsYetMessage.
  ///
  /// In en, this message translates to:
  /// **'Likes, comments, follows, chat updates, and cooking reminders will show up here when there is something new.'**
  String get noNotificationsYetMessage;

  /// No description provided for @clearAllNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear all notifications?'**
  String get clearAllNotificationsTitle;

  /// No description provided for @clearAllNotificationsBody.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone.'**
  String get clearAllNotificationsBody;

  /// No description provided for @clearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear All'**
  String get clearAll;

  /// No description provided for @markAllNotificationsRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get markAllNotificationsRead;

  /// No description provided for @loadingImportStatus.
  ///
  /// In en, this message translates to:
  /// **'Loading import status...'**
  String get loadingImportStatus;

  /// No description provided for @original.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get original;

  /// No description provided for @backToOriginalRecipeContent.
  ///
  /// In en, this message translates to:
  /// **'Back to the original recipe content.'**
  String get backToOriginalRecipeContent;

  /// No description provided for @generateNewWithAi.
  ///
  /// In en, this message translates to:
  /// **'Generate New with AI'**
  String get generateNewWithAi;

  /// No description provided for @review.
  ///
  /// In en, this message translates to:
  /// **'review'**
  String get review;

  /// No description provided for @reviews.
  ///
  /// In en, this message translates to:
  /// **'reviews'**
  String get reviews;

  /// No description provided for @cookRatings.
  ///
  /// In en, this message translates to:
  /// **'Cook Ratings'**
  String get cookRatings;

  /// No description provided for @cachedVariations.
  ///
  /// In en, this message translates to:
  /// **'Cached Variations'**
  String get cachedVariations;

  /// No description provided for @noVariationsYet.
  ///
  /// In en, this message translates to:
  /// **'No variations yet'**
  String get noVariationsYet;

  /// No description provided for @noVariationsYetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use AI to create a personalized version of this recipe!'**
  String get noVariationsYetSubtitle;

  /// No description provided for @variationPeanutFree.
  ///
  /// In en, this message translates to:
  /// **'Peanut-free'**
  String get variationPeanutFree;

  /// No description provided for @variationSeafoodFree.
  ///
  /// In en, this message translates to:
  /// **'Seafood-free'**
  String get variationSeafoodFree;

  /// No description provided for @variationEggFree.
  ///
  /// In en, this message translates to:
  /// **'Egg-free'**
  String get variationEggFree;

  /// No description provided for @variationPorkFree.
  ///
  /// In en, this message translates to:
  /// **'Pork-free'**
  String get variationPorkFree;

  /// No description provided for @variationAlcoholFree.
  ///
  /// In en, this message translates to:
  /// **'Alcohol-free'**
  String get variationAlcoholFree;

  /// No description provided for @variationFaster.
  ///
  /// In en, this message translates to:
  /// **'Faster'**
  String get variationFaster;

  /// No description provided for @variationBeginnerFriendly.
  ///
  /// In en, this message translates to:
  /// **'Beginner friendly'**
  String get variationBeginnerFriendly;

  /// No description provided for @variationKidFriendly.
  ///
  /// In en, this message translates to:
  /// **'Kid friendly'**
  String get variationKidFriendly;

  /// No description provided for @variationUseLeftovers.
  ///
  /// In en, this message translates to:
  /// **'Use leftovers'**
  String get variationUseLeftovers;

  /// No description provided for @variationPantryFriendly.
  ///
  /// In en, this message translates to:
  /// **'Pantry friendly'**
  String get variationPantryFriendly;

  /// No description provided for @variationAirFryer.
  ///
  /// In en, this message translates to:
  /// **'Air fryer'**
  String get variationAirFryer;

  /// No description provided for @variationRiceCooker.
  ///
  /// In en, this message translates to:
  /// **'Rice cooker'**
  String get variationRiceCooker;

  /// No description provided for @variationOvenFree.
  ///
  /// In en, this message translates to:
  /// **'Oven-free'**
  String get variationOvenFree;

  /// No description provided for @variationNoBlender.
  ///
  /// In en, this message translates to:
  /// **'No blender'**
  String get variationNoBlender;

  /// No description provided for @variationForOne.
  ///
  /// In en, this message translates to:
  /// **'For one'**
  String get variationForOne;

  /// No description provided for @variationFamilySize.
  ///
  /// In en, this message translates to:
  /// **'Family size'**
  String get variationFamilySize;

  /// No description provided for @variationLocalPantrySwap.
  ///
  /// In en, this message translates to:
  /// **'Local pantry swap'**
  String get variationLocalPantrySwap;

  /// No description provided for @variationCuisineStyle.
  ///
  /// In en, this message translates to:
  /// **'{cuisine} style'**
  String variationCuisineStyle(Object cuisine);

  /// No description provided for @variationGoalDietary.
  ///
  /// In en, this message translates to:
  /// **'Adapt this recipe for {label} while preserving the dish identity.'**
  String variationGoalDietary(Object label);

  /// No description provided for @variationGoalFreeFrom.
  ///
  /// In en, this message translates to:
  /// **'Adapt this recipe to be {label} while preserving the dish identity.'**
  String variationGoalFreeFrom(Object label);

  /// No description provided for @variationGoalEquipment.
  ///
  /// In en, this message translates to:
  /// **'Adapt this recipe for {label} cooking while preserving the dish identity.'**
  String variationGoalEquipment(Object label);

  /// No description provided for @variationGoalHousehold.
  ///
  /// In en, this message translates to:
  /// **'Adapt this recipe for {label} while preserving the dish identity.'**
  String variationGoalHousehold(Object label);

  /// No description provided for @variationGoalCuisine.
  ///
  /// In en, this message translates to:
  /// **'Adapt this recipe into a {label} version while preserving the dish identity.'**
  String variationGoalCuisine(Object label);

  /// No description provided for @variationGoalLocalPantry.
  ///
  /// In en, this message translates to:
  /// **'Adapt this recipe for a local pantry in {region} while preserving the dish identity.'**
  String variationGoalLocalPantry(Object region);

  /// No description provided for @variationGoalGeneral.
  ///
  /// In en, this message translates to:
  /// **'Adapt this recipe to be {label} while preserving the dish identity.'**
  String variationGoalGeneral(Object label);

  /// No description provided for @variationGoalPersonalizedProfile.
  ///
  /// In en, this message translates to:
  /// **'Personalize this recipe based on my dietary profile and kitchen preferences.'**
  String get variationGoalPersonalizedProfile;

  /// No description provided for @variationGoalReplaceUnsafeIngredient.
  ///
  /// In en, this message translates to:
  /// **'Make this recipe safe for {restriction} by replacing {ingredient}.'**
  String variationGoalReplaceUnsafeIngredient(Object ingredient, Object restriction);

  /// No description provided for @variationGenerationStarted.
  ///
  /// In en, this message translates to:
  /// **'Generating a variation...'**
  String get variationGenerationStarted;

  /// No description provided for @variationGenerationFinished.
  ///
  /// In en, this message translates to:
  /// **'Generated {title}'**
  String variationGenerationFinished(Object title);

  /// No description provided for @noIngredientAlternativesFound.
  ///
  /// In en, this message translates to:
  /// **'No specific alternatives found yet.'**
  String get noIngredientAlternativesFound;

  /// No description provided for @newMessage.
  ///
  /// In en, this message translates to:
  /// **'New Message'**
  String get newMessage;

  /// No description provided for @recipeParsingFinished.
  ///
  /// In en, this message translates to:
  /// **'Recipe Parsing Finished'**
  String get recipeParsingFinished;

  /// No description provided for @recipeParsingFinishedBody.
  ///
  /// In en, this message translates to:
  /// **'Your recipe \'{title}\' has been successfully parsed and is ready for review.'**
  String recipeParsingFinishedBody(Object title);

  /// No description provided for @youHaveCookedThisRecipe.
  ///
  /// In en, this message translates to:
  /// **'You have cooked this recipe {count} times'**
  String youHaveCookedThisRecipe(Object count);

  /// No description provided for @failedToSaveRating.
  ///
  /// In en, this message translates to:
  /// **'Failed to save rating: {error}'**
  String failedToSaveRating(Object error);

  /// No description provided for @videoParsingFailed.
  ///
  /// In en, this message translates to:
  /// **'Video recipe links are not supported yet. Try a recipe page URL.'**
  String get videoParsingFailed;

  /// No description provided for @parsingVideoReceipt.
  ///
  /// In en, this message translates to:
  /// **'Analyzing cooking video with Magic AI...'**
  String get parsingVideoReceipt;

  /// No description provided for @videoInputTitle.
  ///
  /// In en, this message translates to:
  /// **'Cooking Video Link'**
  String get videoInputTitle;

  /// No description provided for @startConversationAboutRecipe.
  ///
  /// In en, this message translates to:
  /// **'Start the conversation about this recipe!'**
  String get startConversationAboutRecipe;

  /// No description provided for @scanBarcode.
  ///
  /// In en, this message translates to:
  /// **'Scan Barcode'**
  String get scanBarcode;

  /// No description provided for @scanReceipt.
  ///
  /// In en, this message translates to:
  /// **'Scan Receipt'**
  String get scanReceipt;

  /// No description provided for @lookingUpProduct.
  ///
  /// In en, this message translates to:
  /// **'Looking up product: {barcode}...'**
  String lookingUpProduct(Object barcode);

  /// No description provided for @analyzingReceiptWithAi.
  ///
  /// In en, this message translates to:
  /// **'Analyzing receipt with AI...'**
  String get analyzingReceiptWithAi;

  /// No description provided for @receiptStageOptimizing.
  ///
  /// In en, this message translates to:
  /// **'Preparing receipt image...'**
  String get receiptStageOptimizing;

  /// No description provided for @receiptStageCharging.
  ///
  /// In en, this message translates to:
  /// **'Checking Slera Sparks...'**
  String get receiptStageCharging;

  /// No description provided for @receiptStageReading.
  ///
  /// In en, this message translates to:
  /// **'Reading visible receipt lines...'**
  String get receiptStageReading;

  /// No description provided for @receiptStageReviewing.
  ///
  /// In en, this message translates to:
  /// **'Reviewing extracted items...'**
  String get receiptStageReviewing;

  /// No description provided for @receiptStageAdding.
  ///
  /// In en, this message translates to:
  /// **'Adding receipt items...'**
  String get receiptStageAdding;

  /// No description provided for @receiptItemsAdded.
  ///
  /// In en, this message translates to:
  /// **'{count} grocery items added from receipt.'**
  String receiptItemsAdded(Object count);

  /// No description provided for @quickPlan.
  ///
  /// In en, this message translates to:
  /// **'Quick Plan'**
  String get quickPlan;

  /// No description provided for @scheduleMeal.
  ///
  /// In en, this message translates to:
  /// **'Schedule Meal'**
  String get scheduleMeal;

  /// No description provided for @mealTime.
  ///
  /// In en, this message translates to:
  /// **'Meal Time'**
  String get mealTime;

  /// No description provided for @planLeftovers.
  ///
  /// In en, this message translates to:
  /// **'Plan Leftovers'**
  String get planLeftovers;

  /// No description provided for @leftoverServingsLabel.
  ///
  /// In en, this message translates to:
  /// **'Leftover Servings'**
  String get leftoverServingsLabel;

  /// No description provided for @savePlan.
  ///
  /// In en, this message translates to:
  /// **'Save Plan'**
  String get savePlan;

  /// No description provided for @notificationPreferences.
  ///
  /// In en, this message translates to:
  /// **'Notification Preferences'**
  String get notificationPreferences;

  /// No description provided for @notificationRecommendations.
  ///
  /// In en, this message translates to:
  /// **'Recipe Recommendations'**
  String get notificationRecommendations;

  /// No description provided for @notificationRecommendationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Get suggestions and personalized recipe recommendations.'**
  String get notificationRecommendationsSubtitle;

  /// No description provided for @notificationPantry.
  ///
  /// In en, this message translates to:
  /// **'Pantry Reminders'**
  String get notificationPantry;

  /// No description provided for @notificationPantrySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Get alerted when ingredients in your pantry are expiring soon.'**
  String get notificationPantrySubtitle;

  /// No description provided for @notificationSocial.
  ///
  /// In en, this message translates to:
  /// **'Social Updates'**
  String get notificationSocial;

  /// No description provided for @notificationSocialSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Get notified about comments, likes, and follows.'**
  String get notificationSocialSubtitle;

  /// No description provided for @notificationTimers.
  ///
  /// In en, this message translates to:
  /// **'Cooking Timers'**
  String get notificationTimers;

  /// No description provided for @notificationTimersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Get alerts when cooking steps or timers are finished.'**
  String get notificationTimersSubtitle;

  /// No description provided for @receiptNoItemsFound.
  ///
  /// In en, this message translates to:
  /// **'Could not extract grocery items from this receipt. Try a clearer image or add items manually.'**
  String get receiptNoItemsFound;

  /// No description provided for @receiptProcessingError.
  ///
  /// In en, this message translates to:
  /// **'Receipt scan failed: {error}'**
  String receiptProcessingError(Object error);

  /// No description provided for @aiCreditsInsufficient.
  ///
  /// In en, this message translates to:
  /// **'Not enough Slera Sparks for this action.'**
  String get aiCreditsInsufficient;

  /// No description provided for @aiCreditsDailyGuardrail.
  ///
  /// In en, this message translates to:
  /// **'Today\'s daily Spark limit has been reached. Try again tomorrow.'**
  String get aiCreditsDailyGuardrail;

  /// No description provided for @aiCreditsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Slera Sparks are temporarily unavailable. Please try again soon.'**
  String get aiCreditsUnavailable;

  /// No description provided for @aiCreditConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Use Slera Sparks?'**
  String get aiCreditConfirmTitle;

  /// No description provided for @aiCreditConfirmSummary.
  ///
  /// In en, this message translates to:
  /// **'Slera checks saved results first. If Chef AI is needed for {action}, this uses {cost, plural, =1{1 Spark} other{{cost} Sparks}}.'**
  String aiCreditConfirmSummary(Object action, num cost);

  /// No description provided for @aiCreditConfirmTrustTitle.
  ///
  /// In en, this message translates to:
  /// **'Before Slera spends'**
  String get aiCreditConfirmTrustTitle;

  /// No description provided for @aiCreditConfirmCacheNote.
  ///
  /// In en, this message translates to:
  /// **'Cached or saved results are used first.'**
  String get aiCreditConfirmCacheNote;

  /// No description provided for @aiCreditConfirmRefundNote.
  ///
  /// In en, this message translates to:
  /// **'Failed generation is refunded automatically.'**
  String get aiCreditConfirmRefundNote;

  /// No description provided for @aiCreditConfirmCostLabel.
  ///
  /// In en, this message translates to:
  /// **'{cost, plural, =1{1 Spark} other{{cost} Sparks}}'**
  String aiCreditConfirmCostLabel(num cost);

  /// No description provided for @aiCreditConfirmUse.
  ///
  /// In en, this message translates to:
  /// **'Use {cost, plural, =1{1 Spark} other{{cost} Sparks}}'**
  String aiCreditConfirmUse(num cost);

  /// No description provided for @itemsAddedFromReceipt.
  ///
  /// In en, this message translates to:
  /// **'Items added from receipt!'**
  String get itemsAddedFromReceipt;

  /// No description provided for @resolveMappingTitle.
  ///
  /// In en, this message translates to:
  /// **'Resolve Mapping'**
  String get resolveMappingTitle;

  /// No description provided for @productMappingTitle.
  ///
  /// In en, this message translates to:
  /// **'Product Mapping'**
  String get productMappingTitle;

  /// No description provided for @shoppingMapToGenericIngredient.
  ///
  /// In en, this message translates to:
  /// **'Map to generic ingredient'**
  String get shoppingMapToGenericIngredient;

  /// No description provided for @shoppingNeedsMapping.
  ///
  /// In en, this message translates to:
  /// **'Needs mapping'**
  String get shoppingNeedsMapping;

  /// No description provided for @resolveMappingMessage.
  ///
  /// In en, this message translates to:
  /// **'Help Slera identify this brand item. Map \"{name}\" to a generic ingredient to register it globally and submit points for review.'**
  String resolveMappingMessage(Object name);

  /// No description provided for @resolveMappingSuccess.
  ///
  /// In en, this message translates to:
  /// **'Mapping submitted. Contribution points are pending validation.'**
  String get resolveMappingSuccess;

  /// No description provided for @resolveMappingError.
  ///
  /// In en, this message translates to:
  /// **'Failed to map product: {error}'**
  String resolveMappingError(Object error);

  /// No description provided for @productNotFoundTryManual.
  ///
  /// In en, this message translates to:
  /// **'Product not found. Try adding manually.'**
  String get productNotFoundTryManual;

  /// No description provided for @contributePriceTooltip.
  ///
  /// In en, this message translates to:
  /// **'Contribute price for review'**
  String get contributePriceTooltip;

  /// No description provided for @priceContributionTitle.
  ///
  /// In en, this message translates to:
  /// **'Contribute Price'**
  String get priceContributionTitle;

  /// No description provided for @priceContributionHelp.
  ///
  /// In en, this message translates to:
  /// **'Help the community by sharing the price of {name} in your area.'**
  String priceContributionHelp(Object name);

  /// No description provided for @priceContributionPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Price ({currency})'**
  String priceContributionPriceLabel(Object currency);

  /// No description provided for @priceContributionPriceHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 15000'**
  String get priceContributionPriceHint;

  /// No description provided for @priceContributionUnitLabel.
  ///
  /// In en, this message translates to:
  /// **'per {unit}'**
  String priceContributionUnitLabel(Object unit);

  /// No description provided for @priceContributionStoreLabel.
  ///
  /// In en, this message translates to:
  /// **'Store Name (Optional)'**
  String get priceContributionStoreLabel;

  /// No description provided for @priceContributionStoreHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Indomaret, Superindo'**
  String get priceContributionStoreHint;

  /// No description provided for @priceContributionStoreTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Store type'**
  String get priceContributionStoreTypeLabel;

  /// No description provided for @priceContributionStoreTypeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not sure'**
  String get priceContributionStoreTypeUnknown;

  /// No description provided for @priceContributionStoreTypeTraditionalMarket.
  ///
  /// In en, this message translates to:
  /// **'Traditional market'**
  String get priceContributionStoreTypeTraditionalMarket;

  /// No description provided for @priceContributionStoreTypeSupermarket.
  ///
  /// In en, this message translates to:
  /// **'Supermarket'**
  String get priceContributionStoreTypeSupermarket;

  /// No description provided for @priceContributionStoreTypeSpecialty.
  ///
  /// In en, this message translates to:
  /// **'Specialty shop'**
  String get priceContributionStoreTypeSpecialty;

  /// No description provided for @priceContributionStoreTypeOnline.
  ///
  /// In en, this message translates to:
  /// **'Online delivery'**
  String get priceContributionStoreTypeOnline;

  /// No description provided for @priceContributionStoreTypeWholesale.
  ///
  /// In en, this message translates to:
  /// **'Wholesale'**
  String get priceContributionStoreTypeWholesale;

  /// No description provided for @priceContributionSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit for Review'**
  String get priceContributionSubmit;

  /// No description provided for @priceContributionThanksPending.
  ///
  /// In en, this message translates to:
  /// **'Thank you. Contribution points are pending validation.'**
  String get priceContributionThanksPending;

  /// No description provided for @priceContributionError.
  ///
  /// In en, this message translates to:
  /// **'Price contribution failed: {error}'**
  String priceContributionError(Object error);

  /// No description provided for @storeWritingFormatDetected.
  ///
  /// In en, this message translates to:
  /// **'Store Writing Format Detected'**
  String get storeWritingFormatDetected;

  /// No description provided for @confirmStoreFormat.
  ///
  /// In en, this message translates to:
  /// **'Confirm Store Format'**
  String get confirmStoreFormat;

  /// No description provided for @confirmStoreFormatSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Saving this receipt format helps Slera instantly recognize it for everyone.'**
  String get confirmStoreFormatSubtitle;

  /// No description provided for @storeChainLabel.
  ///
  /// In en, this message translates to:
  /// **'Store Chain'**
  String get storeChainLabel;

  /// No description provided for @suggestedSkuMatch.
  ///
  /// In en, this message translates to:
  /// **'Suggested Match'**
  String get suggestedSkuMatch;

  /// No description provided for @confirmAndSavePrice.
  ///
  /// In en, this message translates to:
  /// **'Confirm & Save Price'**
  String get confirmAndSavePrice;

  /// No description provided for @storeFormatSavedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Store writing format and price saved to Slera intelligence!'**
  String get storeFormatSavedSuccess;

  /// No description provided for @newStoreFormatBadge.
  ///
  /// In en, this message translates to:
  /// **'New Store Format'**
  String get newStoreFormatBadge;

  /// No description provided for @totalEstimatedCost.
  ///
  /// In en, this message translates to:
  /// **'Total Estimated Cost:'**
  String get totalEstimatedCost;

  /// No description provided for @recipeCostAiEstimated.
  ///
  /// In en, this message translates to:
  /// **'AI Estimated for your region'**
  String get recipeCostAiEstimated;

  /// No description provided for @recipeCostBasedOnHistory.
  ///
  /// In en, this message translates to:
  /// **'Based on your history ({count} ingredients)'**
  String recipeCostBasedOnHistory(Object count);

  /// No description provided for @recipeCostLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load recipe cost estimates. You can populate ingredient prices manually by tapping the tag icon next to ingredients below.'**
  String get recipeCostLoadError;

  /// No description provided for @recipeCostPerServing.
  ///
  /// In en, this message translates to:
  /// **'{amount} / serving'**
  String recipeCostPerServing(Object amount);

  /// No description provided for @recipeCostSourcePantry.
  ///
  /// In en, this message translates to:
  /// **'Local pantry price'**
  String get recipeCostSourcePantry;

  /// No description provided for @recipeCostSourceManual.
  ///
  /// In en, this message translates to:
  /// **'Manual shopping price'**
  String get recipeCostSourceManual;

  /// No description provided for @recipeCostSourceLocalIndex.
  ///
  /// In en, this message translates to:
  /// **'Local price'**
  String get recipeCostSourceLocalIndex;

  /// No description provided for @recipeCostSourceRegionalIndex.
  ///
  /// In en, this message translates to:
  /// **'Regional price'**
  String get recipeCostSourceRegionalIndex;

  /// No description provided for @recipeCostSourceGeneratedNational.
  ///
  /// In en, this message translates to:
  /// **'AI national estimate'**
  String get recipeCostSourceGeneratedNational;

  /// No description provided for @recipeCostSourceMixed.
  ///
  /// In en, this message translates to:
  /// **'Mixed price sources'**
  String get recipeCostSourceMixed;

  /// No description provided for @recipeCostTrustLine.
  ///
  /// In en, this message translates to:
  /// **'{pricedCount} priced · {missingCount} unpriced · {scope} · {confidencePercent}% confidence'**
  String recipeCostTrustLine(Object confidencePercent, Object missingCount, Object pricedCount, Object scope);

  /// No description provided for @recipeCostMissingPrices.
  ///
  /// In en, this message translates to:
  /// **'{count} ingredient prices missing'**
  String recipeCostMissingPrices(Object count);

  /// No description provided for @recipeCostGenerateCreditHint.
  ///
  /// In en, this message translates to:
  /// **'Uses {cost, plural, =1{1 Spark} other{{cost} Sparks}} for national estimates'**
  String recipeCostGenerateCreditHint(num cost);

  /// No description provided for @recipeCostGenerateMissing.
  ///
  /// In en, this message translates to:
  /// **'Estimate missing prices'**
  String get recipeCostGenerateMissing;

  /// No description provided for @recipeCostGeneratingMissing.
  ///
  /// In en, this message translates to:
  /// **'Estimating prices...'**
  String get recipeCostGeneratingMissing;

  /// No description provided for @recipeCostGeneratedMissing.
  ///
  /// In en, this message translates to:
  /// **'Estimated {count} missing prices'**
  String recipeCostGeneratedMissing(Object count);

  /// No description provided for @recipeCostNoGeneratedPrices.
  ///
  /// In en, this message translates to:
  /// **'No new prices were generated. Add local prices manually or try again later.'**
  String get recipeCostNoGeneratedPrices;

  /// No description provided for @addedProductToPantry.
  ///
  /// In en, this message translates to:
  /// **'Added {name} to pantry'**
  String addedProductToPantry(Object name);

  /// No description provided for @householdSettings.
  ///
  /// In en, this message translates to:
  /// **'Household Settings'**
  String get householdSettings;

  /// No description provided for @householdName.
  ///
  /// In en, this message translates to:
  /// **'Household Name'**
  String get householdName;

  /// No description provided for @members.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get members;

  /// No description provided for @inviteMember.
  ///
  /// In en, this message translates to:
  /// **'Invite Member'**
  String get inviteMember;

  /// No description provided for @inviteHint.
  ///
  /// In en, this message translates to:
  /// **'Enter user ID or email'**
  String get inviteHint;

  /// No description provided for @invite.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get invite;

  /// No description provided for @memberAdded.
  ///
  /// In en, this message translates to:
  /// **'Member added!'**
  String get memberAdded;

  /// No description provided for @householdMemberLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Your current plan supports up to {count} accounts in this kitchen.'**
  String householdMemberLimitReached(Object count);

  /// No description provided for @owner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get owner;

  /// No description provided for @leaveHousehold.
  ///
  /// In en, this message translates to:
  /// **'Leave Household'**
  String get leaveHousehold;

  /// No description provided for @leaveHouseholdConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave this household?'**
  String get leaveHouseholdConfirmTitle;

  /// No description provided for @leaveHouseholdConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'You will return to your own private kitchen.'**
  String get leaveHouseholdConfirmMessage;

  /// No description provided for @leaveHouseholdSuccess.
  ///
  /// In en, this message translates to:
  /// **'Left household'**
  String get leaveHouseholdSuccess;

  /// No description provided for @renameHousehold.
  ///
  /// In en, this message translates to:
  /// **'Rename Kitchen'**
  String get renameHousehold;

  /// No description provided for @renameHouseholdHint.
  ///
  /// In en, this message translates to:
  /// **'Enter kitchen name'**
  String get renameHouseholdHint;

  /// No description provided for @renameHouseholdSuccess.
  ///
  /// In en, this message translates to:
  /// **'Kitchen renamed successfully'**
  String get renameHouseholdSuccess;

  /// No description provided for @joinHousehold.
  ///
  /// In en, this message translates to:
  /// **'Join a Kitchen'**
  String get joinHousehold;

  /// No description provided for @joinHouseholdCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Enter household code'**
  String get joinHouseholdCodeHint;

  /// No description provided for @joinHouseholdSuccess.
  ///
  /// In en, this message translates to:
  /// **'Joined kitchen successfully!'**
  String get joinHouseholdSuccess;

  /// No description provided for @pendingInvitations.
  ///
  /// In en, this message translates to:
  /// **'Pending Invitations'**
  String get pendingInvitations;

  /// No description provided for @invitedBy.
  ///
  /// In en, this message translates to:
  /// **'Invited by {name}'**
  String invitedBy(String name);

  /// No description provided for @acceptInvite.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get acceptInvite;

  /// No description provided for @declineInvite.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get declineInvite;

  /// No description provided for @cancelInvite.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelInvite;

  /// No description provided for @inviteSent.
  ///
  /// In en, this message translates to:
  /// **'Invitation sent!'**
  String get inviteSent;

  /// No description provided for @inviteAccepted.
  ///
  /// In en, this message translates to:
  /// **'Joined {name} successfully!'**
  String inviteAccepted(String name);

  /// No description provided for @inviteDeclined.
  ///
  /// In en, this message translates to:
  /// **'Invitation declined'**
  String get inviteDeclined;

  /// No description provided for @inviteCancelled.
  ///
  /// In en, this message translates to:
  /// **'Invitation cancelled'**
  String get inviteCancelled;

  /// No description provided for @kitchenInviteBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Kitchen Invitation'**
  String get kitchenInviteBannerTitle;

  /// No description provided for @kitchenInviteBannerBody.
  ///
  /// In en, this message translates to:
  /// **'{name} invited you to join \"{household}\"'**
  String kitchenInviteBannerBody(String name, String household);

  /// No description provided for @alreadyMember.
  ///
  /// In en, this message translates to:
  /// **'User is already a member'**
  String get alreadyMember;

  /// No description provided for @switchKitchen.
  ///
  /// In en, this message translates to:
  /// **'Switch Kitchen'**
  String get switchKitchen;

  /// No description provided for @yourKitchens.
  ///
  /// In en, this message translates to:
  /// **'Your Kitchens'**
  String get yourKitchens;

  /// No description provided for @createKitchen.
  ///
  /// In en, this message translates to:
  /// **'Create New Kitchen'**
  String get createKitchen;

  /// No description provided for @createKitchenHint.
  ///
  /// In en, this message translates to:
  /// **'Enter kitchen name (e.g. Vacation Home)'**
  String get createKitchenHint;

  /// No description provided for @createKitchenSuccess.
  ///
  /// In en, this message translates to:
  /// **'Kitchen created successfully!'**
  String get createKitchenSuccess;

  /// No description provided for @deleteKitchen.
  ///
  /// In en, this message translates to:
  /// **'Delete Kitchen'**
  String get deleteKitchen;

  /// No description provided for @deleteKitchenConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this Kitchen?'**
  String get deleteKitchenConfirmTitle;

  /// No description provided for @deleteKitchenConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This will permanently remove this kitchen and its separate inventory. This action cannot be undone.'**
  String get deleteKitchenConfirmBody;

  /// No description provided for @deleteKitchenSuccess.
  ///
  /// In en, this message translates to:
  /// **'Kitchen deleted successfully'**
  String get deleteKitchenSuccess;

  /// No description provided for @cannotDeleteSoleKitchen.
  ///
  /// In en, this message translates to:
  /// **'You cannot delete your only kitchen'**
  String get cannotDeleteSoleKitchen;

  /// No description provided for @multiKitchenProTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage Multiple Kitchens'**
  String get multiKitchenProTitle;

  /// No description provided for @multiKitchenProDescription.
  ///
  /// In en, this message translates to:
  /// **'Pro includes up to 2 kitchens (e.g. Home & Studio) with separate pantries and pooled Slera Sparks.'**
  String get multiKitchenProDescription;

  /// No description provided for @upgradeToPro.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to Pro'**
  String get upgradeToPro;

  /// No description provided for @activeKitchen.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get activeKitchen;

  /// No description provided for @kitchenLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Kitchen limit reached for your plan'**
  String get kitchenLimitReached;

  /// No description provided for @cameraPermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Camera Access Needed'**
  String get cameraPermissionRequired;

  /// No description provided for @cameraPermissionExplanation.
  ///
  /// In en, this message translates to:
  /// **'Slera uses your camera to scan barcodes and receipts. Please enable camera access in your device settings to continue.'**
  String get cameraPermissionExplanation;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get openSettings;

  /// No description provided for @grantPermission.
  ///
  /// In en, this message translates to:
  /// **'Grant Permission'**
  String get grantPermission;

  /// No description provided for @cameraNoAvailableDescription.
  ///
  /// In en, this message translates to:
  /// **'No camera hardware was detected on this device.'**
  String get cameraNoAvailableDescription;

  /// No description provided for @cameraErrorOccurred.
  ///
  /// In en, this message translates to:
  /// **'Camera initialization failed: {error}'**
  String cameraErrorOccurred(Object error);

  /// No description provided for @barcodeScannerInstructions.
  ///
  /// In en, this message translates to:
  /// **'Align the barcode inside the frame to scan'**
  String get barcodeScannerInstructions;

  /// No description provided for @reportContent.
  ///
  /// In en, this message translates to:
  /// **'Report Content'**
  String get reportContent;

  /// No description provided for @reportReasonSpam.
  ///
  /// In en, this message translates to:
  /// **'Spam'**
  String get reportReasonSpam;

  /// No description provided for @reportReasonInappropriate.
  ///
  /// In en, this message translates to:
  /// **'Inappropriate Content'**
  String get reportReasonInappropriate;

  /// No description provided for @reportReasonHarassment.
  ///
  /// In en, this message translates to:
  /// **'Harassment'**
  String get reportReasonHarassment;

  /// No description provided for @reportReasonHateSpeech.
  ///
  /// In en, this message translates to:
  /// **'Hate Speech'**
  String get reportReasonHateSpeech;

  /// No description provided for @reportReasonFalseInfo.
  ///
  /// In en, this message translates to:
  /// **'False Information'**
  String get reportReasonFalseInfo;

  /// No description provided for @reportReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get reportReasonOther;

  /// No description provided for @reportReasonPrompt.
  ///
  /// In en, this message translates to:
  /// **'Why are you reporting this?'**
  String get reportReasonPrompt;

  /// No description provided for @reportDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'Please provide more details...'**
  String get reportDetailsHint;

  /// No description provided for @reportSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit Report'**
  String get reportSubmit;

  /// No description provided for @reportThankYou.
  ///
  /// In en, this message translates to:
  /// **'Thank you for reporting. We will review it shortly.'**
  String get reportThankYou;

  /// No description provided for @blockUser.
  ///
  /// In en, this message translates to:
  /// **'Block User'**
  String get blockUser;

  /// No description provided for @userBlocked.
  ///
  /// In en, this message translates to:
  /// **'User blocked'**
  String get userBlocked;

  /// No description provided for @unblockUser.
  ///
  /// In en, this message translates to:
  /// **'Unblock User'**
  String get unblockUser;

  /// No description provided for @userUnblocked.
  ///
  /// In en, this message translates to:
  /// **'User unblocked'**
  String get userUnblocked;

  /// No description provided for @reportRecipe.
  ///
  /// In en, this message translates to:
  /// **'Report Recipe'**
  String get reportRecipe;

  /// No description provided for @reportUser.
  ///
  /// In en, this message translates to:
  /// **'Report User'**
  String get reportUser;

  /// No description provided for @deleteComment.
  ///
  /// In en, this message translates to:
  /// **'Delete Comment'**
  String get deleteComment;

  /// No description provided for @deleteCommentConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete your comment?'**
  String get deleteCommentConfirmation;

  /// No description provided for @deleteRating.
  ///
  /// In en, this message translates to:
  /// **'Delete Rating'**
  String get deleteRating;

  /// No description provided for @deleteRatingConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete your rating?'**
  String get deleteRatingConfirmation;

  /// No description provided for @aiCreditMeterTitle.
  ///
  /// In en, this message translates to:
  /// **'Slera Sparks'**
  String get aiCreditMeterTitle;

  /// No description provided for @aiCreditMeterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly Sparks, daily limits, and shared kitchen usage.'**
  String get aiCreditMeterSubtitle;

  /// No description provided for @subscriptionFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get subscriptionFree;

  /// No description provided for @subscriptionPlus.
  ///
  /// In en, this message translates to:
  /// **'Plus'**
  String get subscriptionPlus;

  /// No description provided for @subscriptionPro.
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get subscriptionPro;

  /// No description provided for @userTierBadgePlus.
  ///
  /// In en, this message translates to:
  /// **'Plus verified'**
  String get userTierBadgePlus;

  /// No description provided for @userTierBadgePro.
  ///
  /// In en, this message translates to:
  /// **'Pro verified'**
  String get userTierBadgePro;

  /// No description provided for @subscriptionTierLabel.
  ///
  /// In en, this message translates to:
  /// **'{tier} plan'**
  String subscriptionTierLabel(Object tier);

  /// No description provided for @aiCreditEstimated.
  ///
  /// In en, this message translates to:
  /// **'Estimated'**
  String get aiCreditEstimated;

  /// No description provided for @aiCreditMonthlyRemaining.
  ///
  /// In en, this message translates to:
  /// **'{remaining} of {total} monthly Sparks left'**
  String aiCreditMonthlyRemaining(Object remaining, Object total);

  /// No description provided for @aiCreditDailyRemaining.
  ///
  /// In en, this message translates to:
  /// **'{remaining} of {total} daily limit left'**
  String aiCreditDailyRemaining(Object remaining, Object total);

  /// No description provided for @aiCreditResetDate.
  ///
  /// In en, this message translates to:
  /// **'Monthly Sparks reset on {date}.'**
  String aiCreditResetDate(Object date);

  /// No description provided for @aiCreditResetUtcNote.
  ///
  /// In en, this message translates to:
  /// **'Slera follows the backend UTC reset window; the time above is shown in your local time.'**
  String get aiCreditResetUtcNote;

  /// No description provided for @aiCreditPooled.
  ///
  /// In en, this message translates to:
  /// **'Plus and Pro Sparks are shared across the household kitchen.'**
  String get aiCreditPooled;

  /// No description provided for @aiCreditSolo.
  ///
  /// In en, this message translates to:
  /// **'Sparks are reserved for this account.'**
  String get aiCreditSolo;

  /// No description provided for @aiCreditCostsTitle.
  ///
  /// In en, this message translates to:
  /// **'Typical Spark usage'**
  String get aiCreditCostsTitle;

  /// No description provided for @aiCreditCostSummary.
  ///
  /// In en, this message translates to:
  /// **'Schema.org web links and backups use 0 Sparks. Unstructured text, web, receipts, adaptations, and price estimates use {basicCost, plural, =1{1 Spark} other{{basicCost} Sparks}}. Video imports use {videoCost, plural, =1{1 Spark} other{{videoCost} Sparks}}.'**
  String aiCreditCostSummary(num basicCost, num videoCost);

  /// No description provided for @aiCreditUpgradeCta.
  ///
  /// In en, this message translates to:
  /// **'View plan options'**
  String get aiCreditUpgradeCta;

  /// No description provided for @aiCreditUsageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Spark usage could not be loaded right now.'**
  String get aiCreditUsageUnavailable;

  /// No description provided for @billingProviderNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Localized billing prices will appear after App Store and Play Store products are connected.'**
  String get billingProviderNotConfigured;

  /// No description provided for @rewardsTitle.
  ///
  /// In en, this message translates to:
  /// **'Slera Points'**
  String get rewardsTitle;

  /// No description provided for @rewardsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Contribution points stay pending until a submission is validated.'**
  String get rewardsSubtitle;

  /// No description provided for @rewardPendingPoints.
  ///
  /// In en, this message translates to:
  /// **'{points} pending points'**
  String rewardPendingPoints(Object points);

  /// No description provided for @rewardAcceptedPoints.
  ///
  /// In en, this message translates to:
  /// **'{points} accepted points'**
  String rewardAcceptedPoints(Object points);

  /// No description provided for @rewardRejectedSubmissions.
  ///
  /// In en, this message translates to:
  /// **'{count} rejected submissions'**
  String rewardRejectedSubmissions(Object count);

  /// No description provided for @rewardTrustLevel.
  ///
  /// In en, this message translates to:
  /// **'Trust level: {level}'**
  String rewardTrustLevel(Object level);

  /// No description provided for @rewardTrustNew.
  ///
  /// In en, this message translates to:
  /// **'New contributor'**
  String get rewardTrustNew;

  /// No description provided for @rewardTrustGrowing.
  ///
  /// In en, this message translates to:
  /// **'Growing contributor'**
  String get rewardTrustGrowing;

  /// No description provided for @rewardTrustTrusted.
  ///
  /// In en, this message translates to:
  /// **'Trusted contributor'**
  String get rewardTrustTrusted;

  /// No description provided for @rewardRedemptionTitle.
  ///
  /// In en, this message translates to:
  /// **'Redemption'**
  String get rewardRedemptionTitle;

  /// No description provided for @rewardRedemptionBody.
  ///
  /// In en, this message translates to:
  /// **'Accepted points can be redeemed for bonus Slera Sparks after validation and anti-abuse checks are enabled.'**
  String get rewardRedemptionBody;

  /// No description provided for @rewardMonthlyCap.
  ///
  /// In en, this message translates to:
  /// **'{used} of {cap} monthly reward points counted'**
  String rewardMonthlyCap(Object cap, Object used);

  /// No description provided for @rewardNoEventsYet.
  ///
  /// In en, this message translates to:
  /// **'Submit price mappings or product mappings to start earning pending points.'**
  String get rewardNoEventsYet;

  /// No description provided for @rewardLoadError.
  ///
  /// In en, this message translates to:
  /// **'Reward activity could not be loaded right now.'**
  String get rewardLoadError;

  /// No description provided for @noIngredientsSeededYet.
  ///
  /// In en, this message translates to:
  /// **'No ingredients have been seeded yet.'**
  String get noIngredientsSeededYet;

  /// No description provided for @recipeVideoUrl.
  ///
  /// In en, this message translates to:
  /// **'Recipe video URL'**
  String get recipeVideoUrl;

  /// No description provided for @addVideo.
  ///
  /// In en, this message translates to:
  /// **'Add video'**
  String get addVideo;

  /// No description provided for @videoLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get videoLink;

  /// No description provided for @videoFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get videoFile;

  /// No description provided for @videoUrlHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. https://...'**
  String get videoUrlHint;

  /// No description provided for @pickFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Pick from Gallery'**
  String get pickFromGallery;

  /// No description provided for @addVideoLink.
  ///
  /// In en, this message translates to:
  /// **'Add Video Link'**
  String get addVideoLink;

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// No description provided for @chatMessageNotFound.
  ///
  /// In en, this message translates to:
  /// **'Message not found'**
  String get chatMessageNotFound;

  /// No description provided for @landingStepCaptureTitle.
  ///
  /// In en, this message translates to:
  /// **'1. Capture & Import'**
  String get landingStepCaptureTitle;

  /// No description provided for @landingStepCaptureDesc.
  ///
  /// In en, this message translates to:
  /// **'Paste any recipe link or text. AI parses ingredients, steps, and estimated costs instantly.'**
  String get landingStepCaptureDesc;

  /// No description provided for @landingStepPantryTitle.
  ///
  /// In en, this message translates to:
  /// **'2. Track Pantry'**
  String get landingStepPantryTitle;

  /// No description provided for @landingStepPantryDesc.
  ///
  /// In en, this message translates to:
  /// **'Track pantry stock at home easily. Reduce kitchen waste and cook with what is available.'**
  String get landingStepPantryDesc;

  /// No description provided for @landingStepShoppingTitle.
  ///
  /// In en, this message translates to:
  /// **'3. Auto-Generate List'**
  String get landingStepShoppingTitle;

  /// No description provided for @landingStepShoppingDesc.
  ///
  /// In en, this message translates to:
  /// **'Generate smart shopping lists quickly based on missing items between recipes and pantry.'**
  String get landingStepShoppingDesc;

  /// No description provided for @landingStepCookingTitle.
  ///
  /// In en, this message translates to:
  /// **'4. Hands-Free Cooking'**
  String get landingStepCookingTitle;

  /// No description provided for @landingStepCookingDesc.
  ///
  /// In en, this message translates to:
  /// **'Follow step-by-step guided instructions using voice commands for seamless cooking time.'**
  String get landingStepCookingDesc;

  /// No description provided for @landingTryImportBtn.
  ///
  /// In en, this message translates to:
  /// **'Import with AI'**
  String get landingTryImportBtn;

  /// No description provided for @landingMockUrlPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'https://recipe-blog.com/ramen-recipe'**
  String get landingMockUrlPlaceholder;

  /// No description provided for @landingParsedResultTitle.
  ///
  /// In en, this message translates to:
  /// **'Spicy Garlic Ramen'**
  String get landingParsedResultTitle;

  /// No description provided for @landingPantryGarlic.
  ///
  /// In en, this message translates to:
  /// **'Garlic'**
  String get landingPantryGarlic;

  /// No description provided for @landingPantryEgg.
  ///
  /// In en, this message translates to:
  /// **'Egg'**
  String get landingPantryEgg;

  /// No description provided for @landingPantryNoodles.
  ///
  /// In en, this message translates to:
  /// **'Noodles'**
  String get landingPantryNoodles;

  /// No description provided for @landingShopEgg.
  ///
  /// In en, this message translates to:
  /// **'Egg'**
  String get landingShopEgg;

  /// No description provided for @landingShopSpringOnion.
  ///
  /// In en, this message translates to:
  /// **'Spring Onion'**
  String get landingShopSpringOnion;

  /// No description provided for @landingShopBudgetSummary.
  ///
  /// In en, this message translates to:
  /// **'Total Budget: {total}'**
  String landingShopBudgetSummary(String total);

  /// No description provided for @landingCookVoiceStatus.
  ///
  /// In en, this message translates to:
  /// **'Listening... Try saying \'Next step\''**
  String get landingCookVoiceStatus;

  /// No description provided for @landingCookStepText.
  ///
  /// In en, this message translates to:
  /// **'Step 2: Boil ramen noodles for 3 minutes until al dente.'**
  String get landingCookStepText;

  /// No description provided for @landingCookNextCommand.
  ///
  /// In en, this message translates to:
  /// **'Next Step'**
  String get landingCookNextCommand;

  /// No description provided for @landingCookPrevCommand.
  ///
  /// In en, this message translates to:
  /// **'Back Step'**
  String get landingCookPrevCommand;

  /// No description provided for @landingMockScraperPreview.
  ///
  /// In en, this message translates to:
  /// **'AI Scraper Preview'**
  String get landingMockScraperPreview;

  /// No description provided for @landingMockCabinetInventory.
  ///
  /// In en, this message translates to:
  /// **'Cabinet Inventory'**
  String get landingMockCabinetInventory;

  /// No description provided for @landingMockAiEstimate.
  ///
  /// In en, this message translates to:
  /// **'AI National Estimate: {amount}'**
  String landingMockAiEstimate(String amount);

  /// No description provided for @landingMockPurchasedCount.
  ///
  /// In en, this message translates to:
  /// **'{progress} purchased'**
  String landingMockPurchasedCount(String progress);

  /// No description provided for @landingCookStep1.
  ///
  /// In en, this message translates to:
  /// **'Step 1: Prep ingredients (chop garlic, soft-boil eggs).'**
  String get landingCookStep1;

  /// No description provided for @landingCookStep3.
  ///
  /// In en, this message translates to:
  /// **'Step 3: Simmer ramen broth with spices and garlic.'**
  String get landingCookStep3;

  /// No description provided for @landingCookStep4.
  ///
  /// In en, this message translates to:
  /// **'Step 4: Serve ramen topped with egg and spring onion.'**
  String get landingCookStep4;

  /// No description provided for @kitchenGlance.
  ///
  /// In en, this message translates to:
  /// **'Kitchen Glance'**
  String get kitchenGlance;

  /// No description provided for @toBuy.
  ///
  /// In en, this message translates to:
  /// **'To Buy'**
  String get toBuy;

  /// No description provided for @yourCookingPlan.
  ///
  /// In en, this message translates to:
  /// **'Your Cooking Plan'**
  String get yourCookingPlan;

  /// No description provided for @foodReels.
  ///
  /// In en, this message translates to:
  /// **'Slera Bites'**
  String get foodReels;

  /// No description provided for @recommendedRecipes.
  ///
  /// In en, this message translates to:
  /// **'Recommended Recipes'**
  String get recommendedRecipes;

  /// No description provided for @seeMore.
  ///
  /// In en, this message translates to:
  /// **'See More'**
  String get seeMore;

  /// No description provided for @addMore.
  ///
  /// In en, this message translates to:
  /// **'Add More'**
  String get addMore;

  /// No description provided for @cookNow.
  ///
  /// In en, this message translates to:
  /// **'Cook Now'**
  String get cookNow;

  /// No description provided for @recipeOfTheMonth.
  ///
  /// In en, this message translates to:
  /// **'Recipe of the Month'**
  String get recipeOfTheMonth;

  /// No description provided for @noMealsPlannedToday.
  ///
  /// In en, this message translates to:
  /// **'No meals planned for today.'**
  String get noMealsPlannedToday;

  /// No description provided for @noIngredientsInPantry.
  ///
  /// In en, this message translates to:
  /// **'Pantry is empty.'**
  String get noIngredientsInPantry;

  /// No description provided for @unscheduledShelf.
  ///
  /// In en, this message translates to:
  /// **'Cook ASAP / Unscheduled'**
  String get unscheduledShelf;

  /// No description provided for @todaySchedule.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Schedule'**
  String get todaySchedule;

  /// No description provided for @shoppingAddSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Add to shopping list'**
  String get shoppingAddSheetTitle;

  /// No description provided for @shoppingItemAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to shopping list'**
  String get shoppingItemAdded;

  /// No description provided for @posts.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get posts;

  /// No description provided for @bites.
  ///
  /// In en, this message translates to:
  /// **'Bites'**
  String get bites;

  /// No description provided for @uploadBite.
  ///
  /// In en, this message translates to:
  /// **'Upload Bite'**
  String get uploadBite;

  /// No description provided for @searchBites.
  ///
  /// In en, this message translates to:
  /// **'Search for bites by creator, caption, or category'**
  String get searchBites;

  /// No description provided for @searchSavedBites.
  ///
  /// In en, this message translates to:
  /// **'Search saved bites...'**
  String get searchSavedBites;

  /// No description provided for @searchCollections.
  ///
  /// In en, this message translates to:
  /// **'Search lists...'**
  String get searchCollections;

  /// No description provided for @noBitesFound.
  ///
  /// In en, this message translates to:
  /// **'No Bites Found'**
  String get noBitesFound;

  /// No description provided for @noBitesFoundQuery.
  ///
  /// In en, this message translates to:
  /// **'No video bites matched \"{query}\".'**
  String noBitesFoundQuery(String query);

  /// No description provided for @noBitesYet.
  ///
  /// In en, this message translates to:
  /// **'No Bites Yet'**
  String get noBitesYet;

  /// No description provided for @noBitesYetMe.
  ///
  /// In en, this message translates to:
  /// **'Record or upload your first cooking bite linked to a structured recipe!'**
  String get noBitesYetMe;

  /// No description provided for @noBitesYetCreator.
  ///
  /// In en, this message translates to:
  /// **'This creator has not posted any video bites yet.'**
  String get noBitesYetCreator;

  /// No description provided for @noSavedBitesFound.
  ///
  /// In en, this message translates to:
  /// **'No Saved Bites Found'**
  String get noSavedBitesFound;

  /// No description provided for @noSavedBitesFoundQuery.
  ///
  /// In en, this message translates to:
  /// **'No saved bites matched \"{query}\".'**
  String noSavedBitesFoundQuery(String query);

  /// No description provided for @noSavedBites.
  ///
  /// In en, this message translates to:
  /// **'No Saved Bites'**
  String get noSavedBites;

  /// No description provided for @noSavedBitesDesc.
  ///
  /// In en, this message translates to:
  /// **'Video bites you bookmark while watching will appear here.'**
  String get noSavedBitesDesc;

  /// No description provided for @newCollection.
  ///
  /// In en, this message translates to:
  /// **'New List'**
  String get newCollection;

  /// No description provided for @curateRecipesBites.
  ///
  /// In en, this message translates to:
  /// **'Curate recipes & bites'**
  String get curateRecipesBites;

  /// No description provided for @termsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get termsOfService;

  /// No description provided for @logOut.
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get logOut;

  /// No description provided for @logOutConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to log out of Slera?'**
  String get logOutConfirmation;

  /// No description provided for @editImage.
  ///
  /// In en, this message translates to:
  /// **'Edit Image'**
  String get editImage;

  /// No description provided for @crop.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get crop;

  /// No description provided for @freeCrop.
  ///
  /// In en, this message translates to:
  /// **'Freeform'**
  String get freeCrop;

  /// No description provided for @rotate.
  ///
  /// In en, this message translates to:
  /// **'Rotate'**
  String get rotate;

  /// No description provided for @flipHorizontal.
  ///
  /// In en, this message translates to:
  /// **'Flip Horizontal'**
  String get flipHorizontal;

  /// No description provided for @flipVertical.
  ///
  /// In en, this message translates to:
  /// **'Flip Vertical'**
  String get flipVertical;

  /// No description provided for @draw.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get draw;

  /// No description provided for @pen.
  ///
  /// In en, this message translates to:
  /// **'Pen'**
  String get pen;

  /// No description provided for @pencil.
  ///
  /// In en, this message translates to:
  /// **'Pencil'**
  String get pencil;

  /// No description provided for @brush.
  ///
  /// In en, this message translates to:
  /// **'Brush'**
  String get brush;

  /// No description provided for @highlighter.
  ///
  /// In en, this message translates to:
  /// **'Highlighter'**
  String get highlighter;

  /// No description provided for @addText.
  ///
  /// In en, this message translates to:
  /// **'Add Text'**
  String get addText;

  /// No description provided for @adjustments.
  ///
  /// In en, this message translates to:
  /// **'Adjustments'**
  String get adjustments;

  /// No description provided for @exposure.
  ///
  /// In en, this message translates to:
  /// **'Exposure'**
  String get exposure;

  /// No description provided for @contrast.
  ///
  /// In en, this message translates to:
  /// **'Contrast'**
  String get contrast;

  /// No description provided for @saturation.
  ///
  /// In en, this message translates to:
  /// **'Saturation'**
  String get saturation;

  /// No description provided for @warmth.
  ///
  /// In en, this message translates to:
  /// **'Warmth'**
  String get warmth;

  /// No description provided for @redo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get redo;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @viewOnce.
  ///
  /// In en, this message translates to:
  /// **'View Once'**
  String get viewOnce;

  /// No description provided for @timedMedia.
  ///
  /// In en, this message translates to:
  /// **'Timed Media'**
  String get timedMedia;

  /// No description provided for @voiceNotePreview.
  ///
  /// In en, this message translates to:
  /// **'Voice Note Preview'**
  String get voiceNotePreview;

  /// No description provided for @sendVoiceNote.
  ///
  /// In en, this message translates to:
  /// **'Send Voice Note'**
  String get sendVoiceNote;

  /// No description provided for @discardRecording.
  ///
  /// In en, this message translates to:
  /// **'Discard Recording'**
  String get discardRecording;

  /// No description provided for @editAnnotate.
  ///
  /// In en, this message translates to:
  /// **'Edit / Annotate'**
  String get editAnnotate;

  /// No description provided for @openedMedia.
  ///
  /// In en, this message translates to:
  /// **'Opened'**
  String get openedMedia;

  /// No description provided for @viewOncePhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo (View Once)'**
  String get viewOncePhoto;

  /// No description provided for @viewOnceVideo.
  ///
  /// In en, this message translates to:
  /// **'Video (View Once)'**
  String get viewOnceVideo;

  /// No description provided for @viewOnceVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice Note (View Once)'**
  String get viewOnceVoice;

  /// No description provided for @timedPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo ({seconds}s)'**
  String timedPhoto(int seconds);

  /// No description provided for @timedVideo.
  ///
  /// In en, this message translates to:
  /// **'Video ({seconds}s)'**
  String timedVideo(int seconds);

  /// No description provided for @timedVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice Note ({seconds}s)'**
  String timedVoice(int seconds);

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @collections.
  ///
  /// In en, this message translates to:
  /// **'Lists'**
  String get collections;

  /// No description provided for @editPhoto.
  ///
  /// In en, this message translates to:
  /// **'Edit / Annotate Photo'**
  String get editPhoto;

  /// No description provided for @nutrition.
  ///
  /// In en, this message translates to:
  /// **'Nutrition'**
  String get nutrition;

  /// No description provided for @nutritionFacts.
  ///
  /// In en, this message translates to:
  /// **'Nutrition Facts'**
  String get nutritionFacts;

  /// No description provided for @nutritionBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Nutrition Breakdown'**
  String get nutritionBreakdown;

  /// No description provided for @calories.
  ///
  /// In en, this message translates to:
  /// **'Calories'**
  String get calories;

  /// No description provided for @protein.
  ///
  /// In en, this message translates to:
  /// **'Protein'**
  String get protein;

  /// No description provided for @carbs.
  ///
  /// In en, this message translates to:
  /// **'Carbs'**
  String get carbs;

  /// No description provided for @fat.
  ///
  /// In en, this message translates to:
  /// **'Fat'**
  String get fat;

  /// No description provided for @saturatedFat.
  ///
  /// In en, this message translates to:
  /// **'Saturated Fat'**
  String get saturatedFat;

  /// No description provided for @fiber.
  ///
  /// In en, this message translates to:
  /// **'Dietary Fiber'**
  String get fiber;

  /// No description provided for @sugar.
  ///
  /// In en, this message translates to:
  /// **'Sugar'**
  String get sugar;

  /// No description provided for @sodium.
  ///
  /// In en, this message translates to:
  /// **'Sodium'**
  String get sodium;

  /// No description provided for @perServing.
  ///
  /// In en, this message translates to:
  /// **'Per Serving'**
  String get perServing;

  /// No description provided for @totalRecipe.
  ///
  /// In en, this message translates to:
  /// **'Total Recipe'**
  String get totalRecipe;

  /// No description provided for @nutriScore.
  ///
  /// In en, this message translates to:
  /// **'Nutri-Score'**
  String get nutriScore;

  /// No description provided for @novaScore.
  ///
  /// In en, this message translates to:
  /// **'NOVA Group'**
  String get novaScore;

  /// No description provided for @openFoodFacts.
  ///
  /// In en, this message translates to:
  /// **'OpenFoodFacts'**
  String get openFoodFacts;

  /// No description provided for @openFoodFactsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search OpenFoodFacts'**
  String get openFoodFactsSearch;

  /// No description provided for @openFoodFactsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search grocery products, snacks, ingredients...'**
  String get openFoodFactsSearchHint;

  /// No description provided for @scannedProduct.
  ///
  /// In en, this message translates to:
  /// **'Scanned Product'**
  String get scannedProduct;

  /// No description provided for @cookWithThis.
  ///
  /// In en, this message translates to:
  /// **'Cook With This'**
  String get cookWithThis;

  /// No description provided for @recipesUsingThis.
  ///
  /// In en, this message translates to:
  /// **'Find Recipes'**
  String get recipesUsingThis;

  /// No description provided for @allergenWarning.
  ///
  /// In en, this message translates to:
  /// **'Allergen Warning'**
  String get allergenWarning;

  /// No description provided for @containsAllergens.
  ///
  /// In en, this message translates to:
  /// **'Contains allergens matching your profile: {allergens}'**
  String containsAllergens(String allergens);

  /// No description provided for @noNutritionData.
  ///
  /// In en, this message translates to:
  /// **'Nutrition data not available'**
  String get noNutritionData;

  /// No description provided for @highProtein.
  ///
  /// In en, this message translates to:
  /// **'High Protein'**
  String get highProtein;

  /// No description provided for @lowCarb.
  ///
  /// In en, this message translates to:
  /// **'Low Carb'**
  String get lowCarb;

  /// No description provided for @lowCalorie.
  ///
  /// In en, this message translates to:
  /// **'Low Calorie'**
  String get lowCalorie;

  /// No description provided for @highFiber.
  ///
  /// In en, this message translates to:
  /// **'High Fiber'**
  String get highFiber;

  /// No description provided for @lowSodium.
  ///
  /// In en, this message translates to:
  /// **'Low Sodium'**
  String get lowSodium;

  /// No description provided for @ketoFriendly.
  ///
  /// In en, this message translates to:
  /// **'Keto Friendly'**
  String get ketoFriendly;

  /// No description provided for @ultraProcessed.
  ///
  /// In en, this message translates to:
  /// **'Ultra-processed'**
  String get ultraProcessed;

  /// No description provided for @processedFood.
  ///
  /// In en, this message translates to:
  /// **'Processed'**
  String get processedFood;

  /// No description provided for @unprocessedFood.
  ///
  /// In en, this message translates to:
  /// **'Unprocessed / Natural'**
  String get unprocessedFood;

  /// No description provided for @lookupNutrition.
  ///
  /// In en, this message translates to:
  /// **'Lookup Nutrition'**
  String get lookupNutrition;

  /// No description provided for @scanBarcodePrompt.
  ///
  /// In en, this message translates to:
  /// **'Scan food barcode to inspect nutrition and allergens'**
  String get scanBarcodePrompt;

  /// No description provided for @brand.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get brand;

  /// No description provided for @ingredientsList.
  ///
  /// In en, this message translates to:
  /// **'Ingredients'**
  String get ingredientsList;

  /// No description provided for @ecoScore.
  ///
  /// In en, this message translates to:
  /// **'Eco-Score'**
  String get ecoScore;

  /// No description provided for @reposts.
  ///
  /// In en, this message translates to:
  /// **'Reposts'**
  String get reposts;

  /// No description provided for @repost.
  ///
  /// In en, this message translates to:
  /// **'Repost'**
  String get repost;

  /// No description provided for @reposted.
  ///
  /// In en, this message translates to:
  /// **'Reposted'**
  String get reposted;

  /// No description provided for @removeRepost.
  ///
  /// In en, this message translates to:
  /// **'Remove Repost'**
  String get removeRepost;

  /// No description provided for @repostedBy.
  ///
  /// In en, this message translates to:
  /// **'Reposted by {name}'**
  String repostedBy(String name);

  /// No description provided for @repostRecipeSuccess.
  ///
  /// In en, this message translates to:
  /// **'Recipe reposted to your profile'**
  String get repostRecipeSuccess;

  /// No description provided for @repostBiteSuccess.
  ///
  /// In en, this message translates to:
  /// **'Bite reposted to your profile'**
  String get repostBiteSuccess;

  /// No description provided for @repostRemoved.
  ///
  /// In en, this message translates to:
  /// **'Repost removed'**
  String get repostRemoved;

  /// No description provided for @noRepostsTitle.
  ///
  /// In en, this message translates to:
  /// **'No Reposts Yet'**
  String get noRepostsTitle;

  /// No description provided for @noRepostsSelfSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Recipes and bites you repost will appear here.'**
  String get noRepostsSelfSubtitle;

  /// No description provided for @noRepostsOtherSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{name} hasn\'t reposted anything yet.'**
  String noRepostsOtherSubtitle(String name);

  /// No description provided for @searchRecipes.
  ///
  /// In en, this message translates to:
  /// **'Search recipes...'**
  String get searchRecipes;

  /// No description provided for @searchReposts.
  ///
  /// In en, this message translates to:
  /// **'Search reposts...'**
  String get searchReposts;

  /// No description provided for @searchSaved.
  ///
  /// In en, this message translates to:
  /// **'Search saved items...'**
  String get searchSaved;

  /// No description provided for @tabMedia.
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get tabMedia;

  /// No description provided for @tabDocs.
  ///
  /// In en, this message translates to:
  /// **'Docs'**
  String get tabDocs;

  /// No description provided for @tabLinks.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get tabLinks;

  /// No description provided for @tabAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get tabAudio;

  /// No description provided for @tabMisc.
  ///
  /// In en, this message translates to:
  /// **'Misc'**
  String get tabMisc;

  /// No description provided for @chatTabDocs.
  ///
  /// In en, this message translates to:
  /// **'Docs ({count})'**
  String chatTabDocs(int count);

  /// No description provided for @chatTabMisc.
  ///
  /// In en, this message translates to:
  /// **'Misc ({count})'**
  String chatTabMisc(int count);

  /// No description provided for @chatNoSharedDocs.
  ///
  /// In en, this message translates to:
  /// **'No documents shared yet'**
  String get chatNoSharedDocs;

  /// No description provided for @chatNoSharedMisc.
  ///
  /// In en, this message translates to:
  /// **'No shared activities yet'**
  String get chatNoSharedMisc;

  /// No description provided for @publicCollections.
  ///
  /// In en, this message translates to:
  /// **'Public Lists'**
  String get publicCollections;

  /// No description provided for @noPublicCollectionsFound.
  ///
  /// In en, this message translates to:
  /// **'No public lists found'**
  String get noPublicCollectionsFound;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @filterRecipes.
  ///
  /// In en, this message translates to:
  /// **'Filter Recipes'**
  String get filterRecipes;

  /// No description provided for @filterDifficulty.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get filterDifficulty;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get filterEasy;

  /// No description provided for @filterMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get filterMedium;

  /// No description provided for @filterHard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get filterHard;

  /// No description provided for @filterMaxCookingTime.
  ///
  /// In en, this message translates to:
  /// **'Max Cooking Time'**
  String get filterMaxCookingTime;

  /// No description provided for @filterAnyTime.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get filterAnyTime;

  /// No description provided for @filterUnder15m.
  ///
  /// In en, this message translates to:
  /// **'< 15m'**
  String get filterUnder15m;

  /// No description provided for @filterUnder30m.
  ///
  /// In en, this message translates to:
  /// **'< 30m'**
  String get filterUnder30m;

  /// No description provided for @filterUnder60m.
  ///
  /// In en, this message translates to:
  /// **'< 60m'**
  String get filterUnder60m;

  /// No description provided for @filterPantryMatch.
  ///
  /// In en, this message translates to:
  /// **'Pantry Inventory Match'**
  String get filterPantryMatch;

  /// No description provided for @filterAllRecipes.
  ///
  /// In en, this message translates to:
  /// **'All Recipes'**
  String get filterAllRecipes;

  /// No description provided for @filterMax2Missing.
  ///
  /// In en, this message translates to:
  /// **'Max 2 Missing'**
  String get filterMax2Missing;

  /// No description provided for @filterHideAllergens.
  ///
  /// In en, this message translates to:
  /// **'Hide recipes containing my allergens'**
  String get filterHideAllergens;

  /// No description provided for @filterReset.
  ///
  /// In en, this message translates to:
  /// **'Reset All'**
  String get filterReset;

  /// No description provided for @filterApply.
  ///
  /// In en, this message translates to:
  /// **'Apply Filters'**
  String get filterApply;

  /// No description provided for @activityStatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity Statistics'**
  String get activityStatsTitle;

  /// No description provided for @activityStatsMonthSummary.
  ///
  /// In en, this message translates to:
  /// **'Monthly Summary'**
  String get activityStatsMonthSummary;

  /// No description provided for @activityStatsSpendingBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Spending Breakdown'**
  String get activityStatsSpendingBreakdown;

  /// No description provided for @activityStatsCookingHistory.
  ///
  /// In en, this message translates to:
  /// **'Cooking History'**
  String get activityStatsCookingHistory;

  /// No description provided for @activityStatsShoppingHistory.
  ///
  /// In en, this message translates to:
  /// **'Shopping History'**
  String get activityStatsShoppingHistory;

  /// No description provided for @activityStatsNoData.
  ///
  /// In en, this message translates to:
  /// **'No activity data recorded for this month.'**
  String get activityStatsNoData;

  /// No description provided for @pantryPulseTitle.
  ///
  /// In en, this message translates to:
  /// **'Pantry Pulse'**
  String get pantryPulseTitle;

  /// No description provided for @pantryPulsePrompt.
  ///
  /// In en, this message translates to:
  /// **'Still have {item} in stock?'**
  String pantryPulsePrompt(String item);

  /// No description provided for @pantryPulseStillHave.
  ///
  /// In en, this message translates to:
  /// **'In Stock'**
  String get pantryPulseStillHave;

  /// No description provided for @pantryPulseLow.
  ///
  /// In en, this message translates to:
  /// **'Running Low'**
  String get pantryPulseLow;

  /// No description provided for @pantryPulseDepleted.
  ///
  /// In en, this message translates to:
  /// **'All Gone'**
  String get pantryPulseDepleted;

  /// No description provided for @pantryPulseLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get pantryPulseLater;

  /// No description provided for @pantryPulseConfirmedToast.
  ///
  /// In en, this message translates to:
  /// **'Pantry inventory updated!'**
  String get pantryPulseConfirmedToast;

  /// No description provided for @pantryLeftoversShelfTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready to Eat (Leftovers)'**
  String get pantryLeftoversShelfTitle;

  /// No description provided for @pantryLeftoversExpiresIn.
  ///
  /// In en, this message translates to:
  /// **'Expires in {hours}h'**
  String pantryLeftoversExpiresIn(int hours);

  /// No description provided for @pantryLeftoversExpiresSoon.
  ///
  /// In en, this message translates to:
  /// **'Expires today!'**
  String get pantryLeftoversExpiresSoon;

  /// No description provided for @pantryLeftoversEatOne.
  ///
  /// In en, this message translates to:
  /// **'Eat 1 Serving'**
  String get pantryLeftoversEatOne;

  /// No description provided for @pantryLeftoversEatAll.
  ///
  /// In en, this message translates to:
  /// **'Finished All'**
  String get pantryLeftoversEatAll;

  /// No description provided for @pantryLeftoversDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get pantryLeftoversDiscard;

  /// No description provided for @pantryLeftoversRescuedToast.
  ///
  /// In en, this message translates to:
  /// **'Great! You enjoyed {servings} serving(s) and prevented food waste.'**
  String pantryLeftoversRescuedToast(String servings);

  /// No description provided for @cogsSimulatorTab.
  ///
  /// In en, this message translates to:
  /// **'Margin & Profit'**
  String get cogsSimulatorTab;

  /// No description provided for @cogsIngredientsTab.
  ///
  /// In en, this message translates to:
  /// **'Ingredient Costs'**
  String get cogsIngredientsTab;

  /// No description provided for @cogsSimulatorTitle.
  ///
  /// In en, this message translates to:
  /// **'COGS & Profit Margin Simulator'**
  String get cogsSimulatorTitle;

  /// No description provided for @sellingPricePerServing.
  ///
  /// In en, this message translates to:
  /// **'Selling Price / Portion'**
  String get sellingPricePerServing;

  /// No description provided for @foodCostPercentage.
  ///
  /// In en, this message translates to:
  /// **'Food Cost'**
  String get foodCostPercentage;

  /// No description provided for @grossMargin.
  ///
  /// In en, this message translates to:
  /// **'Gross Margin'**
  String get grossMargin;

  /// No description provided for @grossProfitPerServing.
  ///
  /// In en, this message translates to:
  /// **'Profit / Portion'**
  String get grossProfitPerServing;

  /// No description provided for @batchGrossProfit.
  ///
  /// In en, this message translates to:
  /// **'Batch Profit'**
  String get batchGrossProfit;

  /// No description provided for @healthyFoodCost.
  ///
  /// In en, this message translates to:
  /// **'Healthy (< 30%)'**
  String get healthyFoodCost;

  /// No description provided for @standardFoodCost.
  ///
  /// In en, this message translates to:
  /// **'Standard (30-35%)'**
  String get standardFoodCost;

  /// No description provided for @thinFoodCost.
  ///
  /// In en, this message translates to:
  /// **'Thin Margin (> 35%)'**
  String get thinFoodCost;

  /// No description provided for @recommendedMenuPrice.
  ///
  /// In en, this message translates to:
  /// **'Recommended Menu Price (30% target)'**
  String get recommendedMenuPrice;

  /// No description provided for @costDriversTitle.
  ///
  /// In en, this message translates to:
  /// **'Top Cost Drivers (80/20)'**
  String get costDriversTitle;

  /// No description provided for @marketRadarTitle.
  ///
  /// In en, this message translates to:
  /// **'Slera Market Radar'**
  String get marketRadarTitle;

  /// No description provided for @marketRadarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Regional commodity prices & inflation index'**
  String get marketRadarSubtitle;

  /// No description provided for @trendRising.
  ///
  /// In en, this message translates to:
  /// **'Rising'**
  String get trendRising;

  /// No description provided for @trendFalling.
  ///
  /// In en, this message translates to:
  /// **'Falling'**
  String get trendFalling;

  /// No description provided for @trendStable.
  ///
  /// In en, this message translates to:
  /// **'Stable'**
  String get trendStable;

  /// No description provided for @scalingPresetFamily.
  ///
  /// In en, this message translates to:
  /// **'Family (4)'**
  String get scalingPresetFamily;

  /// No description provided for @scalingPresetGathering.
  ///
  /// In en, this message translates to:
  /// **'Party (10)'**
  String get scalingPresetGathering;

  /// No description provided for @scalingPresetEvent.
  ///
  /// In en, this message translates to:
  /// **'Event (25)'**
  String get scalingPresetEvent;

  /// No description provided for @scalingPresetCatering.
  ///
  /// In en, this message translates to:
  /// **'Catering (50)'**
  String get scalingPresetCatering;

  /// No description provided for @scalingPresetBulk.
  ///
  /// In en, this message translates to:
  /// **'Commercial (100)'**
  String get scalingPresetBulk;

  /// No description provided for @marketRadarCoverage.
  ///
  /// In en, this message translates to:
  /// **'{covered} of {total} staples tracked'**
  String marketRadarCoverage(int covered, int total);

  /// No description provided for @marketRadarTradVsSupermarket.
  ///
  /// In en, this message translates to:
  /// **'Traditional markets are ~{percent}% cheaper than supermarkets in your region.'**
  String marketRadarTradVsSupermarket(String percent);

  /// No description provided for @exportQuotationTitle.
  ///
  /// In en, this message translates to:
  /// **'Catering Quotation Summary'**
  String get exportQuotationTitle;

  /// No description provided for @exportQuotationButton.
  ///
  /// In en, this message translates to:
  /// **'Share Quotation'**
  String get exportQuotationButton;

  /// No description provided for @costOptimizationTitle.
  ///
  /// In en, this message translates to:
  /// **'Cost Optimization'**
  String get costOptimizationTitle;

  /// No description provided for @costOptimizationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Lower your COGS with smart culinary substitutes'**
  String get costOptimizationSubtitle;

  /// No description provided for @copyQuotationText.
  ///
  /// In en, this message translates to:
  /// **'Copy Summary'**
  String get copyQuotationText;

  /// No description provided for @quotationCopiedToast.
  ///
  /// In en, this message translates to:
  /// **'Quotation summary copied to clipboard!'**
  String get quotationCopiedToast;

  /// No description provided for @readyToCookTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready to Cook Today'**
  String get readyToCookTitle;

  /// No description provided for @readyToCookSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Cook immediately with what is in your kitchen'**
  String get readyToCookSubtitle;

  /// No description provided for @perfectPantryMatch.
  ///
  /// In en, this message translates to:
  /// **'100% Ready'**
  String get perfectPantryMatch;

  /// No description provided for @missingItemsCount.
  ///
  /// In en, this message translates to:
  /// **'Missing {count}'**
  String missingItemsCount(int count);

  /// No description provided for @zeroWasteRescueBadge.
  ///
  /// In en, this message translates to:
  /// **'Rescues {ingredient}'**
  String zeroWasteRescueBadge(String ingredient);

  /// No description provided for @addMissingToShopping.
  ///
  /// In en, this message translates to:
  /// **'+ Add to List'**
  String get addMissingToShopping;

  /// No description provided for @cookNowAction.
  ///
  /// In en, this message translates to:
  /// **'Cook Now'**
  String get cookNowAction;

  /// No description provided for @emptyReadyToCook.
  ///
  /// In en, this message translates to:
  /// **'Add more pantry items to unlock instant recipe matches'**
  String get emptyReadyToCook;

  /// No description provided for @readyToCookShelfBadge.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 Recipe} other{{count} Recipes}}'**
  String readyToCookShelfBadge(int count);

  /// No description provided for @pantryEconomyTitle.
  ///
  /// In en, this message translates to:
  /// **'Kitchen Food Economy'**
  String get pantryEconomyTitle;

  /// No description provided for @pantryAssetValuation.
  ///
  /// In en, this message translates to:
  /// **'Estimated Stock Value'**
  String get pantryAssetValuation;

  /// No description provided for @pantryAssetItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String pantryAssetItemsCount(int count);

  /// No description provided for @foodWasteRescuedValue.
  ///
  /// In en, this message translates to:
  /// **'Waste Rescued'**
  String get foodWasteRescuedValue;

  /// No description provided for @rescuedMealsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} meals saved'**
  String rescuedMealsCount(int count);

  /// No description provided for @staplesHealthTitle.
  ///
  /// In en, this message translates to:
  /// **'Essential Staples'**
  String get staplesHealthTitle;

  /// No description provided for @stapleRice.
  ///
  /// In en, this message translates to:
  /// **'Rice'**
  String get stapleRice;

  /// No description provided for @stapleEggs.
  ///
  /// In en, this message translates to:
  /// **'Eggs'**
  String get stapleEggs;

  /// No description provided for @stapleCookingBase.
  ///
  /// In en, this message translates to:
  /// **'Oil & Alliums'**
  String get stapleCookingBase;

  /// No description provided for @stapleStatusSecure.
  ///
  /// In en, this message translates to:
  /// **'Secure'**
  String get stapleStatusSecure;

  /// No description provided for @stapleStatusLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get stapleStatusLow;

  /// No description provided for @stapleStatusEmpty.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get stapleStatusEmpty;

  /// No description provided for @stapleAddToShopping.
  ///
  /// In en, this message translates to:
  /// **'+ Buy'**
  String get stapleAddToShopping;

  /// No description provided for @stapleAddedToast.
  ///
  /// In en, this message translates to:
  /// **'{name} added to shopping list'**
  String stapleAddedToast(String name);

  /// No description provided for @receiptInboxTitle.
  ///
  /// In en, this message translates to:
  /// **'Incoming Receipts'**
  String get receiptInboxTitle;

  /// No description provided for @receiptInboxBannerText.
  ///
  /// In en, this message translates to:
  /// **'New receipt from {channel}: {storeName} ({count} items)'**
  String receiptInboxBannerText(String channel, String storeName, int count);

  /// No description provided for @receiptInboxReviewAction.
  ///
  /// In en, this message translates to:
  /// **'Review & Put Away'**
  String get receiptInboxReviewAction;

  /// No description provided for @receiptInboxDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get receiptInboxDismiss;

  /// No description provided for @receiptForwarderTitle.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp & Telegram Forwarder'**
  String get receiptForwarderTitle;

  /// No description provided for @receiptForwarderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Forward receipts directly without opening the app'**
  String get receiptForwarderSubtitle;

  /// No description provided for @receiptForwarderLinkCode.
  ///
  /// In en, this message translates to:
  /// **'Your Link Code: {code}'**
  String receiptForwarderLinkCode(String code);

  /// No description provided for @receiptForwarderCopyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy Code'**
  String get receiptForwarderCopyCode;

  /// No description provided for @receiptForwarderOpenWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Open WhatsApp'**
  String get receiptForwarderOpenWhatsApp;

  /// No description provided for @receiptForwarderOpenTelegram.
  ///
  /// In en, this message translates to:
  /// **'Open Telegram'**
  String get receiptForwarderOpenTelegram;

  /// No description provided for @receiptForwarderCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Link code copied to clipboard'**
  String get receiptForwarderCodeCopied;

  /// No description provided for @receiptForwarderInstructions.
  ///
  /// In en, this message translates to:
  /// **'Send photos or PDFs of receipts to the bot. Send \'PAIR <code>\' first to connect your household.'**
  String get receiptForwarderInstructions;

  /// No description provided for @cookingDepletionStatus.
  ///
  /// In en, this message translates to:
  /// **'Remaining Stock'**
  String get cookingDepletionStatus;

  /// No description provided for @depletionStatusPlenty.
  ///
  /// In en, this message translates to:
  /// **'Still Have'**
  String get depletionStatusPlenty;

  /// No description provided for @depletionStatusLow.
  ///
  /// In en, this message translates to:
  /// **'Running Low'**
  String get depletionStatusLow;

  /// No description provided for @depletionStatusEmpty.
  ///
  /// In en, this message translates to:
  /// **'All Gone'**
  String get depletionStatusEmpty;

  /// No description provided for @depletionCalibratedToast.
  ///
  /// In en, this message translates to:
  /// **'{name} updated: {status}'**
  String depletionCalibratedToast(String name, String status);

  /// No description provided for @pulseProgressIndicator.
  ///
  /// In en, this message translates to:
  /// **'{current} of {total} to check'**
  String pulseProgressIndicator(int current, int total);

  /// No description provided for @sleraPremiumTitle.
  ///
  /// In en, this message translates to:
  /// **'Slera Premium'**
  String get sleraPremiumTitle;

  /// No description provided for @sleraPlusTitle.
  ///
  /// In en, this message translates to:
  /// **'Slera Plus'**
  String get sleraPlusTitle;

  /// No description provided for @sleraPlusSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Regular Home Cook'**
  String get sleraPlusSubtitle;

  /// No description provided for @sleraProTitle.
  ///
  /// In en, this message translates to:
  /// **'Slera Pro'**
  String get sleraProTitle;

  /// No description provided for @sleraProSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Family & Multi-Cook'**
  String get sleraProSubtitle;

  /// No description provided for @billedYearly.
  ///
  /// In en, this message translates to:
  /// **'Billed {price}/yr'**
  String billedYearly(String price);

  /// No description provided for @billedMonthly.
  ///
  /// In en, this message translates to:
  /// **'Billed monthly'**
  String get billedMonthly;

  /// No description provided for @planHighlightPlusCredits.
  ///
  /// In en, this message translates to:
  /// **'Everyday AI Tools'**
  String get planHighlightPlusCredits;

  /// No description provided for @planHighlightPlusAccounts.
  ///
  /// In en, this message translates to:
  /// **'2 Household Accounts'**
  String get planHighlightPlusAccounts;

  /// No description provided for @planHighlightAdFree.
  ///
  /// In en, this message translates to:
  /// **'100% Ad-Free Cooking'**
  String get planHighlightAdFree;

  /// No description provided for @planHighlightRecipeAdapt.
  ///
  /// In en, this message translates to:
  /// **'Recipe Adaptation & OCR'**
  String get planHighlightRecipeAdapt;

  /// No description provided for @planHighlightProCredits.
  ///
  /// In en, this message translates to:
  /// **'Max Household AI'**
  String get planHighlightProCredits;

  /// No description provided for @planHighlightProAccounts.
  ///
  /// In en, this message translates to:
  /// **'6 Accounts & 2 Kitchens'**
  String get planHighlightProAccounts;

  /// No description provided for @planHighlightPrioritySupport.
  ///
  /// In en, this message translates to:
  /// **'Priority Support & History'**
  String get planHighlightPrioritySupport;

  /// No description provided for @storeBillingNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Store billing is not available on this device.'**
  String get storeBillingNotAvailable;

  /// No description provided for @restoringPurchasesWait.
  ///
  /// In en, this message translates to:
  /// **'Restoring purchases... Please wait.'**
  String get restoringPurchasesWait;

  /// No description provided for @restorePurchasesAction.
  ///
  /// In en, this message translates to:
  /// **'Restore Purchases'**
  String get restorePurchasesAction;

  /// No description provided for @recordVideo.
  ///
  /// In en, this message translates to:
  /// **'Record Video'**
  String get recordVideo;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take Photo'**
  String get takePhoto;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove Photo'**
  String get removePhoto;

  /// No description provided for @clearAction.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearAction;

  /// No description provided for @barcodeSimulationEmulatorHint.
  ///
  /// In en, this message translates to:
  /// **'You can still simulate barcode scanning by typing a barcode number below (perfect for emulators):'**
  String get barcodeSimulationEmulatorHint;

  /// No description provided for @barcodeNumberFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Barcode Number (e.g. 3017620422003)'**
  String get barcodeNumberFieldLabel;

  /// No description provided for @desktopWebBarcodeSimulation.
  ///
  /// In en, this message translates to:
  /// **'Desktop / Web Simulation'**
  String get desktopWebBarcodeSimulation;

  /// No description provided for @cameraSupportedPhysicalDevicesOnly.
  ///
  /// In en, this message translates to:
  /// **'Camera scanning is supported only on physical Android & iOS devices. Enter a barcode manually to simulate scanning:'**
  String get cameraSupportedPhysicalDevicesOnly;

  /// No description provided for @earnedBonusCredits.
  ///
  /// In en, this message translates to:
  /// **'Earned +{amount} Bonus Sparks!'**
  String earnedBonusCredits(int amount);

  /// No description provided for @watchAdForBonusCredits.
  ///
  /// In en, this message translates to:
  /// **'Watch Ad to Earn Bonus Sparks'**
  String get watchAdForBonusCredits;

  /// No description provided for @timerFinishedTitle.
  ///
  /// In en, this message translates to:
  /// **'Timer Finished!'**
  String get timerFinishedTitle;

  /// No description provided for @timerFinishedBody.
  ///
  /// In en, this message translates to:
  /// **'{recipeTitle}: A step is ready.'**
  String timerFinishedBody(String recipeTitle);

  /// No description provided for @pantryAlertTitle.
  ///
  /// In en, this message translates to:
  /// **'Pantry Alert'**
  String get pantryAlertTitle;

  /// No description provided for @pantryAlertExpiringSoonBody.
  ///
  /// In en, this message translates to:
  /// **'You have {count} items expiring soon!'**
  String pantryAlertExpiringSoonBody(int count);

  /// No description provided for @exportGroceryCartTitle.
  ///
  /// In en, this message translates to:
  /// **'Export Grocery Cart'**
  String get exportGroceryCartTitle;

  /// No description provided for @storeSayurboxDesc.
  ///
  /// In en, this message translates to:
  /// **'Fresh produce & organic groceries'**
  String get storeSayurboxDesc;

  /// No description provided for @storeAstroDesc.
  ///
  /// In en, this message translates to:
  /// **'15-minute instant delivery'**
  String get storeAstroDesc;

  /// No description provided for @storeTokopediaDesc.
  ///
  /// In en, this message translates to:
  /// **'Supermarket & official stores'**
  String get storeTokopediaDesc;

  /// No description provided for @storeShopeeDesc.
  ///
  /// In en, this message translates to:
  /// **'Daily deals & grocery cashback'**
  String get storeShopeeDesc;

  /// No description provided for @storeAmazonFreshDesc.
  ///
  /// In en, this message translates to:
  /// **'Same-day grocery delivery (US)'**
  String get storeAmazonFreshDesc;

  /// No description provided for @storeInstacartDesc.
  ///
  /// In en, this message translates to:
  /// **'Local store grocery handoff'**
  String get storeInstacartDesc;

  /// No description provided for @storeClipboardDesc.
  ///
  /// In en, this message translates to:
  /// **'Formatted cart text for ordering'**
  String get storeClipboardDesc;

  /// No description provided for @sendToChatAction.
  ///
  /// In en, this message translates to:
  /// **'Send to Chat'**
  String get sendToChatAction;

  /// No description provided for @shareListToChat.
  ///
  /// In en, this message translates to:
  /// **'Share List to Chat'**
  String get shareListToChat;

  /// No description provided for @householdShoppingListTitle.
  ///
  /// In en, this message translates to:
  /// **'Household Shopping List'**
  String get householdShoppingListTitle;

  /// No description provided for @cookWithAiChefTooltip.
  ///
  /// In en, this message translates to:
  /// **'Cook with AI Chef'**
  String get cookWithAiChefTooltip;

  /// No description provided for @autoReplenishStaplesTooltip.
  ///
  /// In en, this message translates to:
  /// **'Auto Replenish Staples'**
  String get autoReplenishStaplesTooltip;

  /// No description provided for @autoReplenishingStaplesTitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-Replenishing Staples'**
  String get autoReplenishingStaplesTitle;

  /// No description provided for @pantryChefCreatorTitle.
  ///
  /// In en, this message translates to:
  /// **'Chef Slera — Pantry Recipe Creator'**
  String get pantryChefCreatorTitle;

  /// No description provided for @pantryFilterStrict.
  ///
  /// In en, this message translates to:
  /// **'Strict (Pantry Only)'**
  String get pantryFilterStrict;

  /// No description provided for @pantryFilterFlexible.
  ///
  /// In en, this message translates to:
  /// **'Flexible (+Extras)'**
  String get pantryFilterFlexible;

  /// No description provided for @pantryChefCrafting.
  ///
  /// In en, this message translates to:
  /// **'Chef Slera is crafting recipes...'**
  String get pantryChefCrafting;

  /// No description provided for @cookAction.
  ///
  /// In en, this message translates to:
  /// **'Cook'**
  String get cookAction;

  /// No description provided for @prevMonthTooltip.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get prevMonthTooltip;

  /// No description provided for @nextMonthTooltip.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonthTooltip;

  /// No description provided for @sendToSleraChat.
  ///
  /// In en, this message translates to:
  /// **'Send to Slera Chat'**
  String get sendToSleraChat;

  /// No description provided for @plannedForDate.
  ///
  /// In en, this message translates to:
  /// **'Planned for {date}'**
  String plannedForDate(String date);

  /// No description provided for @todayAction.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayAction;

  /// No description provided for @totalMonthlyOutlay.
  ///
  /// In en, this message translates to:
  /// **'Total Monthly Outlay'**
  String get totalMonthlyOutlay;

  /// No description provided for @shoppingPercentageLabel.
  ///
  /// In en, this message translates to:
  /// **'Shopping ({pct}%)'**
  String shoppingPercentageLabel(String pct);

  /// No description provided for @cookingPercentageLabel.
  ///
  /// In en, this message translates to:
  /// **'Cooking ({pct}%)'**
  String cookingPercentageLabel(String pct);

  /// No description provided for @collectionNameLabel.
  ///
  /// In en, this message translates to:
  /// **'List Name'**
  String get collectionNameLabel;

  /// No description provided for @collectionDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get collectionDescriptionLabel;

  /// No description provided for @collectionSaveLabel.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get collectionSaveLabel;

  /// No description provided for @collectionNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'List Not Found'**
  String get collectionNotFoundTitle;

  /// No description provided for @collaboratorsTitle.
  ///
  /// In en, this message translates to:
  /// **'Collaborators'**
  String get collaboratorsTitle;

  /// No description provided for @deleteCollectionPrompt.
  ///
  /// In en, this message translates to:
  /// **'Delete List?'**
  String get deleteCollectionPrompt;

  /// No description provided for @editDetailsAction.
  ///
  /// In en, this message translates to:
  /// **'Edit Details'**
  String get editDetailsAction;

  /// No description provided for @manageCollaboratorsAction.
  ///
  /// In en, this message translates to:
  /// **'Manage Collaborators'**
  String get manageCollaboratorsAction;

  /// No description provided for @noItemsInFilter.
  ///
  /// In en, this message translates to:
  /// **'No items in this filter'**
  String get noItemsInFilter;

  /// No description provided for @collectionNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Sunday Meal Prep, Quick Bites'**
  String get collectionNameHint;

  /// No description provided for @collectionDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'What is this list for?'**
  String get collectionDescriptionHint;

  /// No description provided for @collaborativeCollectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Collaborative List'**
  String get collaborativeCollectionTitle;

  /// No description provided for @shareWithHouseholdTitle.
  ///
  /// In en, this message translates to:
  /// **'Share with Household Kitchen'**
  String get shareWithHouseholdTitle;

  /// No description provided for @errorCreatingCollection.
  ///
  /// In en, this message translates to:
  /// **'Error creating list: {error}'**
  String errorCreatingCollection(String error);

  /// No description provided for @createdCollectionAndSaved.
  ///
  /// In en, this message translates to:
  /// **'Created list and saved item!'**
  String get createdCollectionAndSaved;

  /// No description provided for @newCollectionAction.
  ///
  /// In en, this message translates to:
  /// **'New List'**
  String get newCollectionAction;

  /// No description provided for @tasteRescueTooltip.
  ///
  /// In en, this message translates to:
  /// **'Taste Rescue'**
  String get tasteRescueTooltip;

  /// No description provided for @openCookingModeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Open Cooking Mode'**
  String get openCookingModeTooltip;

  /// No description provided for @prevStepAction.
  ///
  /// In en, this message translates to:
  /// **'Prev'**
  String get prevStepAction;

  /// No description provided for @fullViewAction.
  ///
  /// In en, this message translates to:
  /// **'Full View'**
  String get fullViewAction;

  /// No description provided for @voiceStepNav.
  ///
  /// In en, this message translates to:
  /// **'Step Navigation'**
  String get voiceStepNav;

  /// No description provided for @voiceIngredientsView.
  ///
  /// In en, this message translates to:
  /// **'Ingredients View'**
  String get voiceIngredientsView;

  /// No description provided for @voiceKitchenTimers.
  ///
  /// In en, this message translates to:
  /// **'Kitchen Timers'**
  String get voiceKitchenTimers;

  /// No description provided for @tasteRescueSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Taste Rescue & Kitchen First Aid'**
  String get tasteRescueSheetTitle;

  /// No description provided for @saveToCollectionEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Save to List...'**
  String get saveToCollectionEllipsis;

  /// No description provided for @scheduleMealPrepEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Schedule Meal Prep...'**
  String get scheduleMealPrepEllipsis;

  /// No description provided for @claimAsCreator.
  ///
  /// In en, this message translates to:
  /// **'Claim as Creator'**
  String get claimAsCreator;

  /// No description provided for @claimRecipeAuthorship.
  ///
  /// In en, this message translates to:
  /// **'Claim Recipe Authorship'**
  String get claimRecipeAuthorship;

  /// No description provided for @verifiedSocialHandle.
  ///
  /// In en, this message translates to:
  /// **'Your Verified Social Handle'**
  String get verifiedSocialHandle;

  /// No description provided for @verifyAndClaimRecipe.
  ///
  /// In en, this message translates to:
  /// **'Verify & Claim Recipe'**
  String get verifyAndClaimRecipe;

  /// No description provided for @swapIngredientTitle.
  ///
  /// In en, this message translates to:
  /// **'Swap {ingredient}'**
  String swapIngredientTitle(String ingredient);

  /// No description provided for @noReviewsYet.
  ///
  /// In en, this message translates to:
  /// **'No reviews yet'**
  String get noReviewsYet;

  /// No description provided for @costPerServing.
  ///
  /// In en, this message translates to:
  /// **'Cost / Serving'**
  String get costPerServing;

  /// No description provided for @totalCostEstimate.
  ///
  /// In en, this message translates to:
  /// **'Total Cost: {amount}'**
  String totalCostEstimate(String amount);

  /// No description provided for @grossMarginPercent.
  ///
  /// In en, this message translates to:
  /// **'Margin: {margin}%'**
  String grossMarginPercent(String margin);

  /// No description provided for @yieldServingsCount.
  ///
  /// In en, this message translates to:
  /// **'Yield {servings} servings'**
  String yieldServingsCount(int servings);

  /// No description provided for @addVideoToBite.
  ///
  /// In en, this message translates to:
  /// **'Add Video to Bite'**
  String get addVideoToBite;

  /// No description provided for @createBiteTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Bite'**
  String get createBiteTitle;

  /// No description provided for @biteTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 5-Minute Crispy Garlic Fried Rice'**
  String get biteTitleHint;

  /// No description provided for @publishingBite.
  ///
  /// In en, this message translates to:
  /// **'Publishing Bite...'**
  String get publishingBite;

  /// No description provided for @publishBite.
  ///
  /// In en, this message translates to:
  /// **'Publish Bite'**
  String get publishBite;

  /// No description provided for @changeVideo.
  ///
  /// In en, this message translates to:
  /// **'Change Video'**
  String get changeVideo;

  /// No description provided for @removeAction.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeAction;

  /// No description provided for @changeAction.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get changeAction;

  /// No description provided for @shareBiteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Share Bite'**
  String get shareBiteTooltip;

  /// No description provided for @biteSubmittedForReview.
  ///
  /// In en, this message translates to:
  /// **'Bite submitted for review! It will appear once approved.'**
  String get biteSubmittedForReview;

  /// No description provided for @enterCaptionHint.
  ///
  /// In en, this message translates to:
  /// **'Enter caption...'**
  String get enterCaptionHint;

  /// No description provided for @categoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get categoryLabel;

  /// No description provided for @linkToRecipeOptional.
  ///
  /// In en, this message translates to:
  /// **'Link to Recipe (Optional)'**
  String get linkToRecipeOptional;

  /// No description provided for @noneOption.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get noneOption;

  /// No description provided for @uploadingEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Uploading...'**
  String get uploadingEllipsis;

  /// No description provided for @selectRecipeTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Recipe'**
  String get selectRecipeTitle;

  /// No description provided for @errorLoadingRecipes.
  ///
  /// In en, this message translates to:
  /// **'Error loading recipes: {error}'**
  String errorLoadingRecipes(String error);

  /// No description provided for @filtersTooltip.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filtersTooltip;

  /// No description provided for @noSleraBitesFound.
  ///
  /// In en, this message translates to:
  /// **'No Slera Bites Found'**
  String get noSleraBitesFound;

  /// No description provided for @couldNotLoadBites.
  ///
  /// In en, this message translates to:
  /// **'Could not load Slera Bites'**
  String get couldNotLoadBites;

  /// No description provided for @loadingProfile.
  ///
  /// In en, this message translates to:
  /// **'Loading profile...'**
  String get loadingProfile;

  /// No description provided for @errorLoadingUser.
  ///
  /// In en, this message translates to:
  /// **'Error loading user'**
  String get errorLoadingUser;

  /// No description provided for @errorTitle.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get errorTitle;

  /// No description provided for @instagramLabel.
  ///
  /// In en, this message translates to:
  /// **'Instagram'**
  String get instagramLabel;

  /// No description provided for @tiktokLabel.
  ///
  /// In en, this message translates to:
  /// **'TikTok'**
  String get tiktokLabel;

  /// No description provided for @youtubeLabel.
  ///
  /// In en, this message translates to:
  /// **'YouTube'**
  String get youtubeLabel;

  /// No description provided for @profilePhotoTooltip.
  ///
  /// In en, this message translates to:
  /// **'Profile Photo'**
  String get profilePhotoTooltip;

  /// No description provided for @shareInviteLink.
  ///
  /// In en, this message translates to:
  /// **'Share Invite Link'**
  String get shareInviteLink;

  /// No description provided for @copyInviteCode.
  ///
  /// In en, this message translates to:
  /// **'Copy Invite Code'**
  String get copyInviteCode;

  /// No description provided for @privacyPolicyTitle.
  ///
  /// In en, this message translates to:
  /// **'Slera Privacy Policy'**
  String get privacyPolicyTitle;

  /// No description provided for @privacyAudienceEveryone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get privacyAudienceEveryone;

  /// No description provided for @privacyAudienceFollowers.
  ///
  /// In en, this message translates to:
  /// **'People you follow'**
  String get privacyAudienceFollowers;

  /// No description provided for @failedToClearCache.
  ///
  /// In en, this message translates to:
  /// **'Failed to clear {label}: {error}'**
  String failedToClearCache(String label, String error);

  /// No description provided for @clearAllCachesConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear All Caches?'**
  String get clearAllCachesConfirm;

  /// No description provided for @storageAndDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Storage & Data'**
  String get storageAndDataTitle;

  /// No description provided for @refreshAction.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refreshAction;

  /// No description provided for @failedToCalcStorage.
  ///
  /// In en, this message translates to:
  /// **'Failed to calculate storage usage: {error}'**
  String failedToCalcStorage(String error);

  /// No description provided for @retryAction.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retryAction;

  /// No description provided for @cachedImagesAndRecipes.
  ///
  /// In en, this message translates to:
  /// **'Cached Images & Recipes'**
  String get cachedImagesAndRecipes;

  /// No description provided for @cachedImagesDesc.
  ///
  /// In en, this message translates to:
  /// **'Recipe photos, avatars, ingredient pictures'**
  String get cachedImagesDesc;

  /// No description provided for @audioAndVideoClips.
  ///
  /// In en, this message translates to:
  /// **'Audio & Video Clips'**
  String get audioAndVideoClips;

  /// No description provided for @audioAndVideoDesc.
  ///
  /// In en, this message translates to:
  /// **'Voice notes, recipe step audio, bites videos'**
  String get audioAndVideoDesc;

  /// No description provided for @chatMediaAndPreviews.
  ///
  /// In en, this message translates to:
  /// **'Chat Media & Previews'**
  String get chatMediaAndPreviews;

  /// No description provided for @chatMediaDesc.
  ///
  /// In en, this message translates to:
  /// **'Edited chat photos, voice note recordings'**
  String get chatMediaDesc;

  /// No description provided for @tempFilesAndCache.
  ///
  /// In en, this message translates to:
  /// **'Temporary Files & Cache'**
  String get tempFilesAndCache;

  /// No description provided for @tempFilesDesc.
  ///
  /// In en, this message translates to:
  /// **'App scratch files, offline cache records'**
  String get tempFilesDesc;

  /// No description provided for @youHaveBlockedUser.
  ///
  /// In en, this message translates to:
  /// **'You have blocked this user.'**
  String get youHaveBlockedUser;

  /// No description provided for @messagesRestricted.
  ///
  /// In en, this message translates to:
  /// **'Messages Restricted'**
  String get messagesRestricted;

  /// No description provided for @shareProfile.
  ///
  /// In en, this message translates to:
  /// **'Share Profile'**
  String get shareProfile;

  /// No description provided for @profileLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Profile link copied to clipboard'**
  String get profileLinkCopied;

  /// No description provided for @notificationsUnmuted.
  ///
  /// In en, this message translates to:
  /// **'Notifications unmuted'**
  String get notificationsUnmuted;

  /// No description provided for @notificationsMuted.
  ///
  /// In en, this message translates to:
  /// **'Notifications muted'**
  String get notificationsMuted;

  /// No description provided for @failedToDeleteChat.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete chat'**
  String get failedToDeleteChat;

  /// No description provided for @failedToStartCall.
  ///
  /// In en, this message translates to:
  /// **'Failed to start call: {error}'**
  String failedToStartCall(String error);

  /// No description provided for @failedToStartGroupCall.
  ///
  /// In en, this message translates to:
  /// **'Failed to start group call: {error}'**
  String failedToStartGroupCall(String error);

  /// No description provided for @callMicrophonePermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Microphone Permission Required'**
  String get callMicrophonePermissionRequired;

  /// No description provided for @callMicrophonePermissionExplanation.
  ///
  /// In en, this message translates to:
  /// **'Slera requires microphone access to make audio and video calls. Please enable microphone permission in device settings.'**
  String get callMicrophonePermissionExplanation;

  /// No description provided for @callCameraPermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Camera Permission Required'**
  String get callCameraPermissionRequired;

  /// No description provided for @callCameraPermissionExplanation.
  ///
  /// In en, this message translates to:
  /// **'Slera requires camera access for video calls. Please enable camera permission in device settings.'**
  String get callCameraPermissionExplanation;

  /// No description provided for @noSharedDocuments.
  ///
  /// In en, this message translates to:
  /// **'No shared documents'**
  String get noSharedDocuments;

  /// No description provided for @noInteractiveItems.
  ///
  /// In en, this message translates to:
  /// **'No interactive items'**
  String get noInteractiveItems;

  /// No description provided for @goToMessage.
  ///
  /// In en, this message translates to:
  /// **'Go to message'**
  String get goToMessage;

  /// No description provided for @clearedHistoryForCount.
  ///
  /// In en, this message translates to:
  /// **'Cleared history for {count} chats'**
  String clearedHistoryForCount(int count);

  /// No description provided for @pinUnpinAction.
  ///
  /// In en, this message translates to:
  /// **'Pin / Unpin'**
  String get pinUnpinAction;

  /// No description provided for @muteAction.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get muteAction;

  /// No description provided for @markReadUnread.
  ///
  /// In en, this message translates to:
  /// **'Mark read / unread'**
  String get markReadUnread;

  /// No description provided for @pinnedLabel.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get pinnedLabel;

  /// No description provided for @mutedLabel.
  ///
  /// In en, this message translates to:
  /// **'Muted'**
  String get mutedLabel;

  /// No description provided for @markAsUnreadAction.
  ///
  /// In en, this message translates to:
  /// **'Mark as unread'**
  String get markAsUnreadAction;

  /// No description provided for @selectAction.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get selectAction;

  /// No description provided for @leaveGroupAction.
  ///
  /// In en, this message translates to:
  /// **'Leave group'**
  String get leaveGroupAction;

  /// No description provided for @deleteGroupAction.
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get deleteGroupAction;

  /// No description provided for @leftGroupSuccess.
  ///
  /// In en, this message translates to:
  /// **'Left group'**
  String get leftGroupSuccess;

  /// No description provided for @groupDeletedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Group deleted'**
  String get groupDeletedSuccess;

  /// No description provided for @imageAttachedFromClipboard.
  ///
  /// In en, this message translates to:
  /// **'Image attached from clipboard'**
  String get imageAttachedFromClipboard;

  /// No description provided for @failedToEditMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to edit message: {error}'**
  String failedToEditMessage(String error);

  /// No description provided for @failedToUploadMedia.
  ///
  /// In en, this message translates to:
  /// **'Failed to upload media: {error}'**
  String failedToUploadMedia(String error);

  /// No description provided for @failedToForwardMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to forward message: {error}'**
  String failedToForwardMessage(String error);

  /// No description provided for @activeGroupCall.
  ///
  /// In en, this message translates to:
  /// **'Active Group Call'**
  String get activeGroupCall;

  /// No description provided for @callInProgressTapToJoin.
  ///
  /// In en, this message translates to:
  /// **'Call in progress · Tap to join'**
  String get callInProgressTapToJoin;

  /// No description provided for @joinCallAction.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get joinCallAction;

  /// No description provided for @restrictedMessagesFollowersOnly.
  ///
  /// In en, this message translates to:
  /// **'You cannot message this user because they only accept messages from accounts they follow.'**
  String get restrictedMessagesFollowersOnly;

  /// No description provided for @failedToSendVoiceNote.
  ///
  /// In en, this message translates to:
  /// **'Failed to send voice note'**
  String get failedToSendVoiceNote;

  /// No description provided for @failedToLoadImageForEditing.
  ///
  /// In en, this message translates to:
  /// **'Failed to load image for editing: {error}'**
  String failedToLoadImageForEditing(String error);

  /// No description provided for @savingToGalleryWait.
  ///
  /// In en, this message translates to:
  /// **'Saving to gallery...'**
  String get savingToGalleryWait;

  /// No description provided for @storagePermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Storage permission denied'**
  String get storagePermissionDenied;

  /// No description provided for @savedToPhotos.
  ///
  /// In en, this message translates to:
  /// **'Saved to Photos'**
  String get savedToPhotos;

  /// No description provided for @failedToSaveMedia.
  ///
  /// In en, this message translates to:
  /// **'Failed to save: {error}'**
  String failedToSaveMedia(String error);

  /// No description provided for @imageCopied.
  ///
  /// In en, this message translates to:
  /// **'Image copied'**
  String get imageCopied;

  /// No description provided for @imageLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Image link copied'**
  String get imageLinkCopied;

  /// No description provided for @messageCopied.
  ///
  /// In en, this message translates to:
  /// **'Message copied'**
  String get messageCopied;

  /// No description provided for @editingMessage.
  ///
  /// In en, this message translates to:
  /// **'Editing Message'**
  String get editingMessage;

  /// No description provided for @chatOptions.
  ///
  /// In en, this message translates to:
  /// **'Chat options'**
  String get chatOptions;

  /// No description provided for @forwardAction.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get forwardAction;

  /// No description provided for @shareAction.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareAction;

  /// No description provided for @failedToUpdateGroupImage.
  ///
  /// In en, this message translates to:
  /// **'Failed to update group image: {error}'**
  String failedToUpdateGroupImage(String error);

  /// No description provided for @failedToRemoveGroupImage.
  ///
  /// In en, this message translates to:
  /// **'Failed to remove group image: {error}'**
  String failedToRemoveGroupImage(String error);

  /// No description provided for @editGroupName.
  ///
  /// In en, this message translates to:
  /// **'Edit Group Name'**
  String get editGroupName;

  /// No description provided for @groupNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Group Name'**
  String get groupNameLabel;

  /// No description provided for @editGroupDescription.
  ///
  /// In en, this message translates to:
  /// **'Edit Group Description'**
  String get editGroupDescription;

  /// No description provided for @addGroupDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Add group topic or description...'**
  String get addGroupDescriptionHint;

  /// No description provided for @removeMemberAction.
  ///
  /// In en, this message translates to:
  /// **'Remove Member'**
  String get removeMemberAction;

  /// No description provided for @groupInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Group Info'**
  String get groupInfoTitle;

  /// No description provided for @filterParticipantsHint.
  ///
  /// In en, this message translates to:
  /// **'Filter participants...'**
  String get filterParticipantsHint;

  /// No description provided for @addGroupMembersTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Members'**
  String get addGroupMembersTitle;

  /// No description provided for @addedMembersCount.
  ///
  /// In en, this message translates to:
  /// **'Added {count} member(s) to the group'**
  String addedMembersCount(int count);

  /// No description provided for @failedToAddMembers.
  ///
  /// In en, this message translates to:
  /// **'Failed to add members: {error}'**
  String failedToAddMembers(String error);

  /// No description provided for @searchFriendsToAdd.
  ///
  /// In en, this message translates to:
  /// **'Search friends to add...'**
  String get searchFriendsToAdd;

  /// No description provided for @createGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Group'**
  String get createGroupTitle;

  /// No description provided for @groupPhotoLabel.
  ///
  /// In en, this message translates to:
  /// **'Group Photo'**
  String get groupPhotoLabel;

  /// No description provided for @groupDescriptionOptional.
  ///
  /// In en, this message translates to:
  /// **'Group topic or description (optional)'**
  String get groupDescriptionOptional;

  /// No description provided for @searchFriendsHint.
  ///
  /// In en, this message translates to:
  /// **'Search friends by name or @username...'**
  String get searchFriendsHint;

  /// No description provided for @viewProfileAction.
  ///
  /// In en, this message translates to:
  /// **'View Profile'**
  String get viewProfileAction;

  /// No description provided for @messageUserAction.
  ///
  /// In en, this message translates to:
  /// **'Message {username}'**
  String messageUserAction(String username);

  /// No description provided for @removeFromGroupAction.
  ///
  /// In en, this message translates to:
  /// **'Remove from Group'**
  String get removeFromGroupAction;

  /// No description provided for @addMembersButton.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addMembersButton;

  /// No description provided for @addAnnotationText.
  ///
  /// In en, this message translates to:
  /// **'Add Text'**
  String get addAnnotationText;

  /// No description provided for @enterAnnotationHint.
  ///
  /// In en, this message translates to:
  /// **'Enter annotation text...'**
  String get enterAnnotationHint;

  /// No description provided for @applyAction.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get applyAction;

  /// No description provided for @chooseAppToOpen.
  ///
  /// In en, this message translates to:
  /// **'Choose App to Open...'**
  String get chooseAppToOpen;

  /// No description provided for @choosePhotosVideos.
  ///
  /// In en, this message translates to:
  /// **'Choose Photos / Videos'**
  String get choosePhotosVideos;

  /// No description provided for @openAppSettings.
  ///
  /// In en, this message translates to:
  /// **'Open App Settings'**
  String get openAppSettings;

  /// No description provided for @disappearingMediaTitle.
  ///
  /// In en, this message translates to:
  /// **'Disappearing Media'**
  String get disappearingMediaTitle;

  /// No description provided for @disappearingOff.
  ///
  /// In en, this message translates to:
  /// **'Off (Keep Permanent)'**
  String get disappearingOff;

  /// No description provided for @disappearingOffDesc.
  ///
  /// In en, this message translates to:
  /// **'Recipient can view and replay anytime'**
  String get disappearingOffDesc;

  /// No description provided for @disappearsImmediately.
  ///
  /// In en, this message translates to:
  /// **'Disappears immediately after opening'**
  String get disappearsImmediately;

  /// No description provided for @disappearsAfterSeconds.
  ///
  /// In en, this message translates to:
  /// **'Disappears {seconds}s after opening'**
  String disappearsAfterSeconds(int seconds);

  /// No description provided for @forwardToTitle.
  ///
  /// In en, this message translates to:
  /// **'Forward to...'**
  String get forwardToTitle;

  /// No description provided for @searchChatsPeople.
  ///
  /// In en, this message translates to:
  /// **'Search chats or people...'**
  String get searchChatsPeople;

  /// No description provided for @viewActivityAction.
  ///
  /// In en, this message translates to:
  /// **'View Activity'**
  String get viewActivityAction;

  /// No description provided for @openInMapsAction.
  ///
  /// In en, this message translates to:
  /// **'Open in Maps'**
  String get openInMapsAction;

  /// No description provided for @reactTooltip.
  ///
  /// In en, this message translates to:
  /// **'React'**
  String get reactTooltip;

  /// No description provided for @moreOptionsTooltip.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptionsTooltip;

  /// No description provided for @failedToLoadVideo.
  ///
  /// In en, this message translates to:
  /// **'Failed to load video'**
  String get failedToLoadVideo;

  /// No description provided for @addedItemToPantryToast.
  ///
  /// In en, this message translates to:
  /// **'Added {name} to your pantry!'**
  String addedItemToPantryToast(String name);

  /// No description provided for @addedItemToShoppingToast.
  ///
  /// In en, this message translates to:
  /// **'Added {name} to shopping list!'**
  String addedItemToShoppingToast(String name);

  /// No description provided for @closePollAction.
  ///
  /// In en, this message translates to:
  /// **'Close Poll'**
  String get closePollAction;

  /// No description provided for @sentToRoomToast.
  ///
  /// In en, this message translates to:
  /// **'Sent to {roomName}!'**
  String sentToRoomToast(String roomName);

  /// No description provided for @startingRecording.
  ///
  /// In en, this message translates to:
  /// **'Starting recording...'**
  String get startingRecording;

  /// No description provided for @continueRecordingTooltip.
  ///
  /// In en, this message translates to:
  /// **'Continue recording'**
  String get continueRecordingTooltip;

  /// No description provided for @pauseAndPreviewTooltip.
  ///
  /// In en, this message translates to:
  /// **'Pause & Preview'**
  String get pauseAndPreviewTooltip;

  /// No description provided for @pleaseEnterPollQuestion.
  ///
  /// In en, this message translates to:
  /// **'Please enter a poll question'**
  String get pleaseEnterPollQuestion;

  /// No description provided for @pleaseProvideAtLeastTwoOptions.
  ///
  /// In en, this message translates to:
  /// **'Please provide at least 2 options'**
  String get pleaseProvideAtLeastTwoOptions;

  /// No description provided for @failedToCreatePoll.
  ///
  /// In en, this message translates to:
  /// **'Failed to create poll: {error}'**
  String failedToCreatePoll(String error);

  /// No description provided for @tabLists.
  ///
  /// In en, this message translates to:
  /// **'Lists'**
  String get tabLists;

  /// No description provided for @searchCollectionsPrompt.
  ///
  /// In en, this message translates to:
  /// **'Explore curated recipe lists and cookbooks'**
  String get searchCollectionsPrompt;

  /// No description provided for @sortQuickest.
  ///
  /// In en, this message translates to:
  /// **'Quickest'**
  String get sortQuickest;

  /// No description provided for @sortRating.
  ///
  /// In en, this message translates to:
  /// **'Highest Rated'**
  String get sortRating;

  /// No description provided for @sortPantryMatch.
  ///
  /// In en, this message translates to:
  /// **'Pantry Match'**
  String get sortPantryMatch;

  /// No description provided for @sortExpiringSoon.
  ///
  /// In en, this message translates to:
  /// **'Expiring Soonest'**
  String get sortExpiringSoon;

  /// No description provided for @sortNameAz.
  ///
  /// In en, this message translates to:
  /// **'Name (A-Z)'**
  String get sortNameAz;

  /// No description provided for @sortQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get sortQuantity;

  /// No description provided for @sortCost.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get sortCost;

  /// No description provided for @sortDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get sortDefault;

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort By'**
  String get sortBy;

  /// No description provided for @sortToBuyFirst.
  ///
  /// In en, this message translates to:
  /// **'To Buy First'**
  String get sortToBuyFirst;

  /// No description provided for @filterDietary.
  ///
  /// In en, this message translates to:
  /// **'Dietary'**
  String get filterDietary;

  /// No description provided for @filterMealType.
  ///
  /// In en, this message translates to:
  /// **'Meal Type'**
  String get filterMealType;

  /// No description provided for @filterHalal.
  ///
  /// In en, this message translates to:
  /// **'Halal'**
  String get filterHalal;

  /// No description provided for @filterVegetarian.
  ///
  /// In en, this message translates to:
  /// **'Vegetarian'**
  String get filterVegetarian;

  /// No description provided for @filterVegan.
  ///
  /// In en, this message translates to:
  /// **'Vegan'**
  String get filterVegan;

  /// No description provided for @filterGlutenFree.
  ///
  /// In en, this message translates to:
  /// **'Gluten-Free'**
  String get filterGlutenFree;

  /// No description provided for @filterExpiringSoon.
  ///
  /// In en, this message translates to:
  /// **'Expiring Soon'**
  String get filterExpiringSoon;

  /// No description provided for @filterLowStock.
  ///
  /// In en, this message translates to:
  /// **'Low Stock'**
  String get filterLowStock;

  /// No description provided for @filterUnchecked.
  ///
  /// In en, this message translates to:
  /// **'To Buy'**
  String get filterUnchecked;

  /// No description provided for @filterChecked.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get filterChecked;

  /// No description provided for @kitchenActionHubTitle.
  ///
  /// In en, this message translates to:
  /// **'Kitchen Actions'**
  String get kitchenActionHubTitle;

  /// No description provided for @kitchenActionHubSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Scan, capture, or add items'**
  String get kitchenActionHubSubtitle;

  /// No description provided for @kitchenToolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Kitchen Tools'**
  String get kitchenToolsTitle;

  /// No description provided for @kitchenToolsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'AI chef, market radar, and smart integrations'**
  String get kitchenToolsSubtitle;

  /// No description provided for @kitchenInsightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Kitchen Insights'**
  String get kitchenInsightsTitle;

  /// No description provided for @kitchenInsightsExpand.
  ///
  /// In en, this message translates to:
  /// **'Show insights'**
  String get kitchenInsightsExpand;

  /// No description provided for @kitchenInsightsCollapse.
  ///
  /// In en, this message translates to:
  /// **'Hide insights'**
  String get kitchenInsightsCollapse;

  /// No description provided for @kitchenInsightsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} insights available'**
  String kitchenInsightsCount(int count);

  /// No description provided for @recipeTabCook.
  ///
  /// In en, this message translates to:
  /// **'Cook'**
  String get recipeTabCook;

  /// No description provided for @recipeTabCost.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get recipeTabCost;

  /// No description provided for @recipeTabVariations.
  ///
  /// In en, this message translates to:
  /// **'Variations'**
  String get recipeTabVariations;

  /// No description provided for @recipeTabReviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get recipeTabReviews;

  /// No description provided for @recipeAddMissingToShopping.
  ///
  /// In en, this message translates to:
  /// **'Add Missing ({count}) to Shopping'**
  String recipeAddMissingToShopping(int count);

  /// No description provided for @startCookingCta.
  ///
  /// In en, this message translates to:
  /// **'Start Cooking'**
  String get startCookingCta;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @homeGreetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning, {name}'**
  String homeGreetingMorning(String name);

  /// No description provided for @homeGreetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon, {name}'**
  String homeGreetingAfternoon(String name);

  /// No description provided for @homeGreetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening, {name}'**
  String homeGreetingEvening(String name);

  /// No description provided for @homeGreetingChef.
  ///
  /// In en, this message translates to:
  /// **'Chef'**
  String get homeGreetingChef;

  /// No description provided for @homeTodayPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Cooking Plan'**
  String get homeTodayPlanTitle;

  /// No description provided for @homeReadyToCookHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready to Cook Tonight'**
  String get homeReadyToCookHeroTitle;

  /// No description provided for @homeReadyToCookHeroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You have all ingredients in your pantry!'**
  String get homeReadyToCookHeroSubtitle;

  /// No description provided for @homeEmptyHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s cooking today?'**
  String get homeEmptyHeroTitle;

  /// No description provided for @homeEmptyHeroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Explore recipes matched to your pantry ingredients or generate a new dish with AI.'**
  String get homeEmptyHeroSubtitle;

  /// No description provided for @homeStartCooking.
  ///
  /// In en, this message translates to:
  /// **'Start Cooking'**
  String get homeStartCooking;

  /// No description provided for @homeExploreRecipes.
  ///
  /// In en, this message translates to:
  /// **'Explore Recipes'**
  String get homeExploreRecipes;

  /// No description provided for @homeQuickActionReadyToCook.
  ///
  /// In en, this message translates to:
  /// **'Ready to Cook'**
  String get homeQuickActionReadyToCook;

  /// No description provided for @homeQuickActionAiRecipe.
  ///
  /// In en, this message translates to:
  /// **'AI Recipe'**
  String get homeQuickActionAiRecipe;

  /// No description provided for @homeQuickActionMealPlan.
  ///
  /// In en, this message translates to:
  /// **'Meal Plan'**
  String get homeQuickActionMealPlan;

  /// No description provided for @homeQuickActionFoodReels.
  ///
  /// In en, this message translates to:
  /// **'Slera Bites'**
  String get homeQuickActionFoodReels;

  /// No description provided for @homeFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All Recipes'**
  String get homeFilterAll;

  /// No description provided for @homeFilterReadyToCook.
  ///
  /// In en, this message translates to:
  /// **'Ready to Cook ({count})'**
  String homeFilterReadyToCook(int count);

  /// No description provided for @homeFilterPantryMatch.
  ///
  /// In en, this message translates to:
  /// **'Pantry Match ({count})'**
  String homeFilterPantryMatch(int count);

  /// No description provided for @homeKitchenPulseInStock.
  ///
  /// In en, this message translates to:
  /// **'{count} in pantry'**
  String homeKitchenPulseInStock(int count);

  /// No description provided for @homeKitchenPulseToBuy.
  ///
  /// In en, this message translates to:
  /// **'{count} to buy'**
  String homeKitchenPulseToBuy(int count);

  /// No description provided for @homeKitchenPulseExpiring.
  ///
  /// In en, this message translates to:
  /// **'{count} expiring soon'**
  String homeKitchenPulseExpiring(int count);

  /// No description provided for @homeUpgradeNow.
  ///
  /// In en, this message translates to:
  /// **'Upgrade Now'**
  String get homeUpgradeNow;

  /// No description provided for @homeNoReelsFound.
  ///
  /// In en, this message translates to:
  /// **'No video bites yet'**
  String get homeNoReelsFound;

  /// No description provided for @homeDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{days}d left'**
  String homeDaysLeft(int days);

  /// No description provided for @homeExpiredBadge.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get homeExpiredBadge;

  /// No description provided for @foodIntelligenceActionLabel.
  ///
  /// In en, this message translates to:
  /// **'Food Intel'**
  String get foodIntelligenceActionLabel;

  /// No description provided for @foodIntelligenceCommercialServings.
  ///
  /// In en, this message translates to:
  /// **'{count} portions'**
  String foodIntelligenceCommercialServings(int count);

  /// No description provided for @cateringSellingPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Selling Price / Portion'**
  String get cateringSellingPriceLabel;

  /// No description provided for @cateringTotalQuotationLabel.
  ///
  /// In en, this message translates to:
  /// **'Total Quotation'**
  String get cateringTotalQuotationLabel;

  /// No description provided for @cateringInternalFinancialSummary.
  ///
  /// In en, this message translates to:
  /// **'Internal Financial Summary'**
  String get cateringInternalFinancialSummary;

  /// No description provided for @cateringFoodCostPctLabel.
  ///
  /// In en, this message translates to:
  /// **'Food Cost (COGS) %'**
  String get cateringFoodCostPctLabel;

  /// No description provided for @cateringTotalCogsLabel.
  ///
  /// In en, this message translates to:
  /// **'Total COGS'**
  String get cateringTotalCogsLabel;

  /// No description provided for @cateringGrossProfitLabel.
  ///
  /// In en, this message translates to:
  /// **'Estimated Gross Profit'**
  String get cateringGrossProfitLabel;

  /// No description provided for @cateringShareQuotationSubject.
  ///
  /// In en, this message translates to:
  /// **'Catering Quotation - {title}'**
  String cateringShareQuotationSubject(String title);

  /// No description provided for @tierActiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Active Tier'**
  String get tierActiveBadge;

  /// No description provided for @foodIntelligenceOpenHub.
  ///
  /// In en, this message translates to:
  /// **'Explore Food Intelligence Hub'**
  String get foodIntelligenceOpenHub;

  /// No description provided for @marketRadarMyBasketTab.
  ///
  /// In en, this message translates to:
  /// **'My Basket'**
  String get marketRadarMyBasketTab;

  /// No description provided for @marketRadarCommodityTab.
  ///
  /// In en, this message translates to:
  /// **'Market Index'**
  String get marketRadarCommodityTab;

  /// No description provided for @marketRadarCheapestOneStop.
  ///
  /// In en, this message translates to:
  /// **'Cheapest One-Stop Store'**
  String get marketRadarCheapestOneStop;

  /// No description provided for @marketRadarSaveAmount.
  ///
  /// In en, this message translates to:
  /// **'Save {amount}'**
  String marketRadarSaveAmount(String amount);

  /// No description provided for @marketRadarSmartBrandTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Brand Optimization'**
  String get marketRadarSmartBrandTitle;

  /// No description provided for @marketRadarSmartBrandSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Trade down to quality alternative brands & store labels'**
  String get marketRadarSmartBrandSubtitle;

  /// No description provided for @marketRadarSmartBrandSavings.
  ///
  /// In en, this message translates to:
  /// **'Save up to {amount} with smart brand choices'**
  String marketRadarSmartBrandSavings(String amount);

  /// No description provided for @marketRadarSplitTripTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Split-Trip Strategy'**
  String get marketRadarSplitTripTitle;

  /// No description provided for @marketRadarSplitTripSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Buy packaged staples at minimarket & fresh produce at traditional market'**
  String get marketRadarSplitTripSubtitle;

  /// No description provided for @marketRadarSplitTripSavings.
  ///
  /// In en, this message translates to:
  /// **'Save an extra {amount} by splitting your trip'**
  String marketRadarSplitTripSavings(String amount);

  /// No description provided for @marketRadarOriginalChoices.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get marketRadarOriginalChoices;

  /// No description provided for @marketRadarSmartChoices.
  ///
  /// In en, this message translates to:
  /// **'Smart Brands'**
  String get marketRadarSmartChoices;

  /// No description provided for @marketRadarPlusBadge.
  ///
  /// In en, this message translates to:
  /// **'Slera Plus'**
  String get marketRadarPlusBadge;

  /// No description provided for @marketRadarApplyAlternative.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get marketRadarApplyAlternative;

  /// No description provided for @marketRadarApplied.
  ///
  /// In en, this message translates to:
  /// **'Applied'**
  String get marketRadarApplied;

  /// No description provided for @marketRadarEmptyBasketPrompt.
  ///
  /// In en, this message translates to:
  /// **'Add items to your shopping list to see store & brand price comparisons.'**
  String get marketRadarEmptyBasketPrompt;

  /// No description provided for @marketRadarUpgradeForFullRoute.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to Slera Plus to unlock full item routing & maximum brand savings.'**
  String get marketRadarUpgradeForFullRoute;

  /// No description provided for @marketRadarSembakoTab.
  ///
  /// In en, this message translates to:
  /// **'9 Essential Staples'**
  String get marketRadarSembakoTab;

  /// No description provided for @marketRadarTopMovers.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Biggest Movers'**
  String get marketRadarTopMovers;

  /// No description provided for @marketRadarSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search rice, eggs, chili...'**
  String get marketRadarSearchHint;

  /// No description provided for @marketRadarCatAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get marketRadarCatAll;

  /// No description provided for @marketRadarCatStrategic.
  ///
  /// In en, this message translates to:
  /// **'Strategic Commodities'**
  String get marketRadarCatStrategic;

  /// No description provided for @marketRadarCatProtein.
  ///
  /// In en, this message translates to:
  /// **'Meat & Protein'**
  String get marketRadarCatProtein;

  /// No description provided for @marketRadarCatProduce.
  ///
  /// In en, this message translates to:
  /// **'Produce & Spices'**
  String get marketRadarCatProduce;

  /// No description provided for @marketRadarCatPantry.
  ///
  /// In en, this message translates to:
  /// **'Pantry & Oils'**
  String get marketRadarCatPantry;

  /// No description provided for @marketRadarEmptyCommodityTitle.
  ///
  /// In en, this message translates to:
  /// **'No Price Index Recorded'**
  String get marketRadarEmptyCommodityTitle;

  /// No description provided for @marketRadarEmptyCommodityMsg.
  ///
  /// In en, this message translates to:
  /// **'No regional price data has been recorded yet for this category or region. Community receipts will update this index.'**
  String get marketRadarEmptyCommodityMsg;

  /// No description provided for @marketRadarEmptySembakoTitle.
  ///
  /// In en, this message translates to:
  /// **'Staples Data Not Available'**
  String get marketRadarEmptySembakoTitle;

  /// No description provided for @marketRadarEmptySembakoMsg.
  ///
  /// In en, this message translates to:
  /// **'No aggregate staple survey data recorded for this region yet. Data updates automatically when transactions occur.'**
  String get marketRadarEmptySembakoMsg;

  /// No description provided for @marketRadarBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Food Price Trends & Index'**
  String get marketRadarBannerTitle;

  /// No description provided for @marketRadarBannerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Track staples price movements & cheapest stores near you'**
  String get marketRadarBannerSubtitle;

  /// No description provided for @marketRadarLiveBadge.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get marketRadarLiveBadge;

  /// No description provided for @marketRadarOfflineBadge.
  ///
  /// In en, this message translates to:
  /// **'Saved (Offline)'**
  String get marketRadarOfflineBadge;

  /// No description provided for @marketRadarStrategicBadge.
  ///
  /// In en, this message translates to:
  /// **'Strategic'**
  String get marketRadarStrategicBadge;

  /// No description provided for @marketRadarRangeLabel.
  ///
  /// In en, this message translates to:
  /// **'Range: {min} - {max} / {unit}'**
  String marketRadarRangeLabel(String min, String max, String unit);

  /// No description provided for @marketRadarRangeNoUnitLabel.
  ///
  /// In en, this message translates to:
  /// **'Range: {min} - {max}'**
  String marketRadarRangeNoUnitLabel(String min, String max);

  /// No description provided for @marketRadarStableBadge.
  ///
  /// In en, this message translates to:
  /// **'Stable'**
  String get marketRadarStableBadge;

  /// No description provided for @marketRadarTradMarket.
  ///
  /// In en, this message translates to:
  /// **'Traditional Market'**
  String get marketRadarTradMarket;

  /// No description provided for @marketRadarSupermarket.
  ///
  /// In en, this message translates to:
  /// **'Supermarket'**
  String get marketRadarSupermarket;

  /// No description provided for @marketRadarCheapestBadge.
  ///
  /// In en, this message translates to:
  /// **'Cheapest'**
  String get marketRadarCheapestBadge;

  /// No description provided for @marketRadarNational.
  ///
  /// In en, this message translates to:
  /// **'National'**
  String get marketRadarNational;

  /// No description provided for @marketRadarLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load commodity index: {error}'**
  String marketRadarLoadFailed(String error);

  /// No description provided for @marketRadarSembakoSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'9 Essential Staples (Sembako)'**
  String get marketRadarSembakoSectionTitle;

  /// No description provided for @settingsStorageManagementSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage caches & offline storage'**
  String get settingsStorageManagementSubtitle;

  /// No description provided for @settingsVoiceCommandsTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice Commands Guide'**
  String get settingsVoiceCommandsTitle;

  /// No description provided for @settingsVoiceCommandsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'View supported kitchen voice commands'**
  String get settingsVoiceCommandsSubtitle;

  /// No description provided for @settingsWhoCanMessageTitle.
  ///
  /// In en, this message translates to:
  /// **'Who can message you'**
  String get settingsWhoCanMessageTitle;

  /// No description provided for @settingsWhoCanMessageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose who is allowed to send you direct chat messages'**
  String get settingsWhoCanMessageSubtitle;

  /// No description provided for @storageAppCacheAndData.
  ///
  /// In en, this message translates to:
  /// **'App Cache & Data'**
  String get storageAppCacheAndData;

  /// No description provided for @storageLegendImages.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get storageLegendImages;

  /// No description provided for @storageLegendAudioVideo.
  ///
  /// In en, this message translates to:
  /// **'Audio / Video'**
  String get storageLegendAudioVideo;

  /// No description provided for @storageLegendChatMedia.
  ///
  /// In en, this message translates to:
  /// **'Chat Media'**
  String get storageLegendChatMedia;

  /// No description provided for @storageLegendTempFiles.
  ///
  /// In en, this message translates to:
  /// **'Temporary Files'**
  String get storageLegendTempFiles;

  /// No description provided for @storageCategoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Storage Categories'**
  String get storageCategoriesTitle;

  /// No description provided for @storageClearAllButton.
  ///
  /// In en, this message translates to:
  /// **'Clear All Cached Media'**
  String get storageClearAllButton;

  /// No description provided for @storageOfflineActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline Access Active'**
  String get storageOfflineActiveTitle;

  /// No description provided for @storageOfflineActiveDesc.
  ///
  /// In en, this message translates to:
  /// **'Recipes, Pantry, Shopping, and Cooking Mode work automatically offline using local disk cache.'**
  String get storageOfflineActiveDesc;

  /// No description provided for @storageClearedSuccess.
  ///
  /// In en, this message translates to:
  /// **'{label} cleared'**
  String storageClearedSuccess(String label);

  /// No description provided for @storageClearAllConfirmDesc.
  ///
  /// In en, this message translates to:
  /// **'This will remove all downloaded media, cached recipe images, voice notes, and temporary preview files from your device. Data stored on the server will not be deleted.'**
  String get storageClearAllConfirmDesc;

  /// No description provided for @storageClearAllConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Clear All'**
  String get storageClearAllConfirmAction;

  /// No description provided for @storageAllCachesLabel.
  ///
  /// In en, this message translates to:
  /// **'All caches'**
  String get storageAllCachesLabel;

  /// No description provided for @storageImageCacheLabel.
  ///
  /// In en, this message translates to:
  /// **'Image cache'**
  String get storageImageCacheLabel;

  /// No description provided for @storageAudioVideoCacheLabel.
  ///
  /// In en, this message translates to:
  /// **'Audio & video cache'**
  String get storageAudioVideoCacheLabel;

  /// No description provided for @storageChatMediaCacheLabel.
  ///
  /// In en, this message translates to:
  /// **'Chat media cache'**
  String get storageChatMediaCacheLabel;

  /// No description provided for @storageTempFilesLabel.
  ///
  /// In en, this message translates to:
  /// **'Temporary files'**
  String get storageTempFilesLabel;

  /// No description provided for @zeroWasteAlert.
  ///
  /// In en, this message translates to:
  /// **'Zero-Waste Alert: {count} Expiring Items'**
  String zeroWasteAlert(int count);

  /// No description provided for @zeroWastePointsBonus.
  ///
  /// In en, this message translates to:
  /// **'Prevent waste & earn +{points} Slera Points!'**
  String zeroWastePointsBonus(int points);

  /// No description provided for @pantryConsumedToast.
  ///
  /// In en, this message translates to:
  /// **'{name} consumed'**
  String pantryConsumedToast(String name);

  /// No description provided for @pantryChefIdeasPantryOnly.
  ///
  /// In en, this message translates to:
  /// **'Ask Chef Slera for pantry-only ideas...'**
  String get pantryChefIdeasPantryOnly;

  /// No description provided for @pantryChefIdeasExtras.
  ///
  /// In en, this message translates to:
  /// **'Ask Chef Slera (+extra ingredients allowed)...'**
  String get pantryChefIdeasExtras;

  /// No description provided for @recipeServingsAndIngredients.
  ///
  /// In en, this message translates to:
  /// **'{servings} Servings • {count} Ingredients'**
  String recipeServingsAndIngredients(num servings, int count);

  /// No description provided for @recipeMoreItemsCount.
  ///
  /// In en, this message translates to:
  /// **'+{count} more items'**
  String recipeMoreItemsCount(int count);

  /// No description provided for @pantryChefWelcomeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello! I\'m Chef Slera. Tell me what kind of dish you\'re in the mood for, or ask me for recipe ideas using your selected pantry ingredients!'**
  String get pantryChefWelcomeGreeting;

  /// No description provided for @pantryChefErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'I had a little trouble checking the recipe pantry instructions. Could you try asking me again?'**
  String get pantryChefErrorMessage;

  /// No description provided for @pantryChefBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Chef Slera — Cook from Pantry'**
  String get pantryChefBannerTitle;

  /// No description provided for @pantryChefBannerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Generate custom recipes with AI using your owned ingredients.'**
  String get pantryChefBannerSubtitle;

  /// No description provided for @minThresholdLabel.
  ///
  /// In en, this message translates to:
  /// **'Min Threshold (≤)'**
  String get minThresholdLabel;

  /// No description provided for @restockAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Restock Amount (+)'**
  String get restockAmountLabel;

  /// No description provided for @triggerWhenLow.
  ///
  /// In en, this message translates to:
  /// **'When Low'**
  String get triggerWhenLow;

  /// No description provided for @triggerWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get triggerWeekly;

  /// No description provided for @triggerBoth.
  ///
  /// In en, this message translates to:
  /// **'Both'**
  String get triggerBoth;

  /// No description provided for @substitutionsForIngredient.
  ///
  /// In en, this message translates to:
  /// **'Substitutions for \"{ingredient}\"'**
  String substitutionsForIngredient(String ingredient);

  /// No description provided for @noSubstitutionsFound.
  ///
  /// In en, this message translates to:
  /// **'No direct substitutions found.'**
  String get noSubstitutionsFound;

  /// No description provided for @inYourPantry.
  ///
  /// In en, this message translates to:
  /// **'In Your Pantry'**
  String get inYourPantry;

  /// No description provided for @estimatedSavings.
  ///
  /// In en, this message translates to:
  /// **'Save ~{percent}%'**
  String estimatedSavings(num percent);

  /// No description provided for @communityVerified.
  ///
  /// In en, this message translates to:
  /// **'{count} verified'**
  String communityVerified(int count);

  /// No description provided for @substitutionRatio.
  ///
  /// In en, this message translates to:
  /// **'Ratio: {ratio}'**
  String substitutionRatio(String ratio);

  /// No description provided for @useSubstitution.
  ///
  /// In en, this message translates to:
  /// **'Use {name}'**
  String useSubstitution(String name);

  /// No description provided for @failedToLoadSubstitutions.
  ///
  /// In en, this message translates to:
  /// **'Failed to load substitutions'**
  String get failedToLoadSubstitutions;

  /// No description provided for @enterCreatorHandlePrompt.
  ///
  /// In en, this message translates to:
  /// **'Please enter your creator handle'**
  String get enterCreatorHandlePrompt;

  /// No description provided for @recipeClaimedSuccess.
  ///
  /// In en, this message translates to:
  /// **'👑 Recipe successfully claimed! Authorship updated.'**
  String get recipeClaimedSuccess;

  /// No description provided for @claimVerificationFailed.
  ///
  /// In en, this message translates to:
  /// **'Claim verification failed.'**
  String get claimVerificationFailed;

  /// No description provided for @claimSubmissionFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to submit claim request.'**
  String get claimSubmissionFailed;

  /// No description provided for @unknownCreator.
  ///
  /// In en, this message translates to:
  /// **'Unknown Creator'**
  String get unknownCreator;

  /// No description provided for @originalImportedCreator.
  ///
  /// In en, this message translates to:
  /// **'Original imported creator: \"{creator}\"'**
  String originalImportedCreator(String creator);

  /// No description provided for @quotationSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'📋 *CATERING QUOTATION SUMMARY*'**
  String get quotationSummaryTitle;

  /// No description provided for @quotationMenuLabel.
  ///
  /// In en, this message translates to:
  /// **'Menu: {title}'**
  String quotationMenuLabel(String title);

  /// No description provided for @quotationVolumeLabel.
  ///
  /// In en, this message translates to:
  /// **'Volume: {servings} servings'**
  String quotationVolumeLabel(int servings);

  /// No description provided for @quotationSellingPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Selling Price: {price} / serving'**
  String quotationSellingPriceLabel(String price);

  /// No description provided for @quotationTotalValueLabel.
  ///
  /// In en, this message translates to:
  /// **'Total Quotation Value: {total}'**
  String quotationTotalValueLabel(String total);

  /// No description provided for @quotationFinancialAnalysisTitle.
  ///
  /// In en, this message translates to:
  /// **'📊 *COGS & MARGIN ANALYSIS (INTERNAL)*'**
  String get quotationFinancialAnalysisTitle;

  /// No description provided for @quotationEstimatedCogsLabel.
  ///
  /// In en, this message translates to:
  /// **'Estimated COGS: {cogs} / serving ({pct}%)'**
  String quotationEstimatedCogsLabel(String cogs, String pct);

  /// No description provided for @quotationTotalCogsLabel.
  ///
  /// In en, this message translates to:
  /// **'Total Material COGS: {cogs}'**
  String quotationTotalCogsLabel(String cogs);

  /// No description provided for @quotationProjectedProfitLabel.
  ///
  /// In en, this message translates to:
  /// **'Projected Gross Profit: {profit} ({pct}% Margin)'**
  String quotationProjectedProfitLabel(String profit, String pct);

  /// No description provided for @quotationTopDriversTitle.
  ///
  /// In en, this message translates to:
  /// **'🥩 *LARGEST COST DRIVERS (PARETO)*:'**
  String get quotationTopDriversTitle;

  /// No description provided for @quotationCreatedWithSlera.
  ///
  /// In en, this message translates to:
  /// **'Generated via Slera Food Intelligence ⚡'**
  String get quotationCreatedWithSlera;

  /// No description provided for @errorAppIntegrityFailed.
  ///
  /// In en, this message translates to:
  /// **'App integrity verification failed. This usually happens on release builds if App Check or Play Integrity is not fully configured.'**
  String get errorAppIntegrityFailed;

  /// No description provided for @errorTooManyAttemptsRateLimit.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. You have reached a temporary rate limit. Please wait a few minutes before trying to parse another recipe.'**
  String get errorTooManyAttemptsRateLimit;

  /// No description provided for @errorAiQuotaPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Permission denied. Ensure you are signed in and have sufficient quota for AI features.'**
  String get errorAiQuotaPermissionDenied;

  /// No description provided for @shoppingBoughtBy.
  ///
  /// In en, this message translates to:
  /// **'Bought by {shopperName}'**
  String shoppingBoughtBy(String shopperName);

  /// No description provided for @shoppingAddedBy.
  ///
  /// In en, this message translates to:
  /// **'Added by {addedByName}'**
  String shoppingAddedBy(String addedByName);

  /// No description provided for @shoppingExportCart.
  ///
  /// In en, this message translates to:
  /// **'Export Cart'**
  String get shoppingExportCart;

  /// No description provided for @shoppingStorePriceSpread.
  ///
  /// In en, this message translates to:
  /// **'Store Price Spread'**
  String get shoppingStorePriceSpread;

  /// No description provided for @shoppingSaveUpTo.
  ///
  /// In en, this message translates to:
  /// **'Save up to {percent}%'**
  String shoppingSaveUpTo(String percent);

  /// No description provided for @shoppingExportCartSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select your preferred grocery delivery store ({count} items)'**
  String shoppingExportCartSubtitle(int count);

  /// No description provided for @storeClipboardWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Clipboard / WhatsApp Text'**
  String get storeClipboardWhatsApp;

  /// No description provided for @shoppingCartCopiedOpening.
  ///
  /// In en, this message translates to:
  /// **'Cart list copied to clipboard & opening {store}!'**
  String shoppingCartCopiedOpening(String store);

  /// No description provided for @shoppingCartCopied.
  ///
  /// In en, this message translates to:
  /// **'Cart list copied to clipboard!'**
  String get shoppingCartCopied;

  /// No description provided for @stepNumberBadge.
  ///
  /// In en, this message translates to:
  /// **'STEP {number}'**
  String stepNumberBadge(int number);

  /// No description provided for @groupCookActive.
  ///
  /// In en, this message translates to:
  /// **'Group Cook ({count} active)'**
  String groupCookActive(int count);

  /// No description provided for @assignStep.
  ///
  /// In en, this message translates to:
  /// **'Assign Step'**
  String get assignStep;

  /// No description provided for @startGroupCook.
  ///
  /// In en, this message translates to:
  /// **'Start Group Cook'**
  String get startGroupCook;

  /// No description provided for @groupCookStarted.
  ///
  /// In en, this message translates to:
  /// **'Group cook session started!'**
  String get groupCookStarted;

  /// No description provided for @groupCookEnded.
  ///
  /// In en, this message translates to:
  /// **'Group cook session ended'**
  String get groupCookEnded;

  /// No description provided for @endGroupCook.
  ///
  /// In en, this message translates to:
  /// **'End Group Cook'**
  String get endGroupCook;

  /// No description provided for @leaveGroupCook.
  ///
  /// In en, this message translates to:
  /// **'Leave Group Cook'**
  String get leaveGroupCook;

  /// No description provided for @mealPrepBatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Meal Prep Batch & Order'**
  String get mealPrepBatchTitle;

  /// No description provided for @mealPrepBatchSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} Recipes Batching • ~{minutes} min'**
  String mealPrepBatchSummary(int count, int minutes);

  /// No description provided for @mealPrepCompletedTasks.
  ///
  /// In en, this message translates to:
  /// **'{done} / {total} done'**
  String mealPrepCompletedTasks(int done, int total);

  /// No description provided for @mealPrepTimeline.
  ///
  /// In en, this message translates to:
  /// **'Prep Timeline'**
  String get mealPrepTimeline;

  /// No description provided for @mealPrepCombinedGrocery.
  ///
  /// In en, this message translates to:
  /// **'Combined Grocery'**
  String get mealPrepCombinedGrocery;

  /// No description provided for @mealPrepStorageReheat.
  ///
  /// In en, this message translates to:
  /// **'Storage & Reheat'**
  String get mealPrepStorageReheat;

  /// No description provided for @instantFixes.
  ///
  /// In en, this message translates to:
  /// **'Instant Fixes'**
  String get instantFixes;

  /// No description provided for @askAiChef.
  ///
  /// In en, this message translates to:
  /// **'Ask AI Chef'**
  String get askAiChef;

  /// No description provided for @dishStyle.
  ///
  /// In en, this message translates to:
  /// **'Dish Style:'**
  String get dishStyle;

  /// No description provided for @dishStyleAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get dishStyleAll;

  /// No description provided for @dishStyleSoups.
  ///
  /// In en, this message translates to:
  /// **'Soups & Stews'**
  String get dishStyleSoups;

  /// No description provided for @dishStyleStirFry.
  ///
  /// In en, this message translates to:
  /// **'Stir-fry & Dry'**
  String get dishStyleStirFry;

  /// No description provided for @tasteTroubleshootingPrompt.
  ///
  /// In en, this message translates to:
  /// **'Still need custom troubleshooting?'**
  String get tasteTroubleshootingPrompt;

  /// No description provided for @tasteTroubleshootingDesc.
  ///
  /// In en, this message translates to:
  /// **'Templates above cover 90% of emergencies. For multi-factor compound taste issues, escalate to AI Chef.'**
  String get tasteTroubleshootingDesc;

  /// No description provided for @consultAiChef.
  ///
  /// In en, this message translates to:
  /// **'Consult AI Chef'**
  String get consultAiChef;

  /// No description provided for @inYourPantryItem.
  ///
  /// In en, this message translates to:
  /// **'In Your Pantry: {item}'**
  String inYourPantryItem(String item);

  /// No description provided for @aiChefDiagnosis.
  ///
  /// In en, this message translates to:
  /// **'AI Chef Diagnosis'**
  String get aiChefDiagnosis;

  /// No description provided for @actionSteps.
  ///
  /// In en, this message translates to:
  /// **'Action Steps:'**
  String get actionSteps;

  /// No description provided for @utilizingPantryStock.
  ///
  /// In en, this message translates to:
  /// **'Utilizing your pantry stock: {item}'**
  String utilizingPantryStock(String item);

  /// No description provided for @cookingFinishFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to finalize cooking and update pantry. Please try again.'**
  String get cookingFinishFailed;

  /// No description provided for @feedAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get feedAll;

  /// No description provided for @feedCookable.
  ///
  /// In en, this message translates to:
  /// **'Cookable'**
  String get feedCookable;

  /// No description provided for @noCookableVideos.
  ///
  /// In en, this message translates to:
  /// **'No Cookable Videos Found'**
  String get noCookableVideos;

  /// No description provided for @noVideosAvailable.
  ///
  /// In en, this message translates to:
  /// **'No videos available'**
  String get noVideosAvailable;

  /// No description provided for @noCookableVideosDesc.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have 100% of the required ingredients in your pantry for current videos.'**
  String get noCookableVideosDesc;

  /// No description provided for @checkBackLaterBites.
  ///
  /// In en, this message translates to:
  /// **'Check back later for new bites!'**
  String get checkBackLaterBites;

  /// No description provided for @goToPantry.
  ///
  /// In en, this message translates to:
  /// **'Go to Pantry'**
  String get goToPantry;

  /// No description provided for @savedAction.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedAction;

  /// No description provided for @saveAction.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveAction;

  /// No description provided for @reportBite.
  ///
  /// In en, this message translates to:
  /// **'Report Bite'**
  String get reportBite;

  /// No description provided for @shareViaOtherApps.
  ///
  /// In en, this message translates to:
  /// **'Share via other apps...'**
  String get shareViaOtherApps;

  /// No description provided for @uploadBiteVideo.
  ///
  /// In en, this message translates to:
  /// **'Upload Bite Video'**
  String get uploadBiteVideo;

  /// No description provided for @failedToLoadRecipes.
  ///
  /// In en, this message translates to:
  /// **'Failed to load recipes'**
  String get failedToLoadRecipes;

  /// No description provided for @notSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get notSignedIn;

  /// No description provided for @attachRecipeRequired.
  ///
  /// In en, this message translates to:
  /// **'Please attach a structured recipe to this Bite.'**
  String get attachRecipeRequired;

  /// No description provided for @selectVideoFileRequired.
  ///
  /// In en, this message translates to:
  /// **'Please select a video file.'**
  String get selectVideoFileRequired;

  /// No description provided for @enterBiteTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a title for your Bite.'**
  String get enterBiteTitleRequired;

  /// No description provided for @bitePublishedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Bite published! It is now submitted and ready for cooking.'**
  String get bitePublishedSuccess;

  /// No description provided for @categoryCookingHacks.
  ///
  /// In en, this message translates to:
  /// **'Cooking Hacks'**
  String get categoryCookingHacks;

  /// No description provided for @categoryQuickMeals.
  ///
  /// In en, this message translates to:
  /// **'Quick Meals'**
  String get categoryQuickMeals;

  /// No description provided for @categoryUrbanGarden.
  ///
  /// In en, this message translates to:
  /// **'Urban Garden'**
  String get categoryUrbanGarden;

  /// No description provided for @categoryHardwareReview.
  ///
  /// In en, this message translates to:
  /// **'Hardware Review'**
  String get categoryHardwareReview;

  /// No description provided for @categoryBakingPastry.
  ///
  /// In en, this message translates to:
  /// **'Baking & Pastry'**
  String get categoryBakingPastry;

  /// No description provided for @categoryStreetFood.
  ///
  /// In en, this message translates to:
  /// **'Street Food'**
  String get categoryStreetFood;

  /// No description provided for @messagesRestrictedFromUser.
  ///
  /// In en, this message translates to:
  /// **'{name} only accepts messages from accounts they follow.'**
  String messagesRestrictedFromUser(String name);

  /// No description provided for @likeBiteFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update like status. Please try again.'**
  String get likeBiteFailed;

  /// No description provided for @saveBiteFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to save bite. Please try again.'**
  String get saveBiteFailed;

  /// No description provided for @biteCommentsAttachedRecipe.
  ///
  /// In en, this message translates to:
  /// **'Comments on attached recipe'**
  String get biteCommentsAttachedRecipe;

  /// No description provided for @monthlyBilling.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get monthlyBilling;

  /// No description provided for @annualBilling.
  ///
  /// In en, this message translates to:
  /// **'Annual'**
  String get annualBilling;

  /// No description provided for @savePercent.
  ///
  /// In en, this message translates to:
  /// **'Save {percent}%'**
  String savePercent(String percent);

  /// No description provided for @mostPopularBadge.
  ///
  /// In en, this message translates to:
  /// **'MOST POPULAR'**
  String get mostPopularBadge;

  /// No description provided for @recentSearches.
  ///
  /// In en, this message translates to:
  /// **'Recent Searches'**
  String get recentSearches;

  /// No description provided for @clearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear History'**
  String get clearHistory;

  /// No description provided for @searchSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get searchSuggestions;

  /// No description provided for @popularSearches.
  ///
  /// In en, this message translates to:
  /// **'Popular Searches'**
  String get popularSearches;

  /// No description provided for @noSearchHistory.
  ///
  /// In en, this message translates to:
  /// **'No recent searches'**
  String get noSearchHistory;

  /// No description provided for @leaveGroupConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave Group'**
  String get leaveGroupConfirmTitle;

  /// No description provided for @leaveGroupConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to leave this group? You will no longer receive new messages.'**
  String get leaveGroupConfirmMessage;

  /// No description provided for @deleteGroupConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Group'**
  String get deleteGroupConfirmTitle;

  /// No description provided for @deleteGroupConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this group? All messages and media will be removed for everyone.'**
  String get deleteGroupConfirmMessage;

  /// No description provided for @sharingRestrictedToast.
  ///
  /// In en, this message translates to:
  /// **'Sharing restricted in this chat'**
  String get sharingRestrictedToast;

  /// No description provided for @sharingEnabledToast.
  ///
  /// In en, this message translates to:
  /// **'Sharing enabled for this chat'**
  String get sharingEnabledToast;

  /// No description provided for @householdCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Household code copied to clipboard'**
  String get householdCodeCopied;

  /// No description provided for @addFromHousehold.
  ///
  /// In en, this message translates to:
  /// **'Add from Household'**
  String get addFromHousehold;

  /// No description provided for @noBlockedUsers.
  ///
  /// In en, this message translates to:
  /// **'No blocked users'**
  String get noBlockedUsers;

  /// No description provided for @failedToLoadBlockedUsers.
  ///
  /// In en, this message translates to:
  /// **'Failed to load blocked users'**
  String get failedToLoadBlockedUsers;

  /// No description provided for @userUnblockSuccess.
  ///
  /// In en, this message translates to:
  /// **'{name} has been unblocked.'**
  String userUnblockSuccess(String name);

  /// No description provided for @failedToUnblockUser.
  ///
  /// In en, this message translates to:
  /// **'Failed to unblock user: {error}'**
  String failedToUnblockUser(String error);

  /// No description provided for @unblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get unblock;

  /// No description provided for @noReportsSubmitted.
  ///
  /// In en, this message translates to:
  /// **'No reports submitted'**
  String get noReportsSubmitted;

  /// No description provided for @failedToLoadReports.
  ///
  /// In en, this message translates to:
  /// **'Failed to load reports'**
  String get failedToLoadReports;

  /// No description provided for @reportReasonPrefix.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String reportReasonPrefix(String reason);

  /// No description provided for @soundAndHaptics.
  ///
  /// In en, this message translates to:
  /// **'Sound & Haptics'**
  String get soundAndHaptics;

  /// No description provided for @soundHapticsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Polite auditory feedback and tactile cues for shopping, pantry, cooking, and calling.'**
  String get soundHapticsSubtitle;

  /// No description provided for @soundEffectsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sound Effects'**
  String get soundEffectsTitle;

  /// No description provided for @soundEffectsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Play audio cues for taps, items, alarms, and messages'**
  String get soundEffectsSubtitle;

  /// No description provided for @hapticFeedbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Haptic Feedback'**
  String get hapticFeedbackTitle;

  /// No description provided for @hapticFeedbackSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Vibrate lightly on selections, toggles, and completed actions'**
  String get hapticFeedbackSubtitle;

  /// No description provided for @browseOtherAppsDesc.
  ///
  /// In en, this message translates to:
  /// **'Choose File Manager, Google Drive, Gallery...'**
  String get browseOtherAppsDesc;

  /// No description provided for @selectAlbum.
  ///
  /// In en, this message translates to:
  /// **'Select Album'**
  String get selectAlbum;

  /// No description provided for @ephemeralPickerDesc.
  ///
  /// In en, this message translates to:
  /// **'Choose how long the recipient can view or listen to this media.'**
  String get ephemeralPickerDesc;

  /// No description provided for @failedToPickImage.
  ///
  /// In en, this message translates to:
  /// **'Failed to pick image: {error}'**
  String failedToPickImage(String error);

  /// No description provided for @failedToCreateGroup.
  ///
  /// In en, this message translates to:
  /// **'Failed to create group: {error}'**
  String failedToCreateGroup(String error);

  /// No description provided for @collabListSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Allow others to add recipes and bites to this list.'**
  String get collabListSubtitle;

  /// No description provided for @householdListSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Household members will automatically get edit access.'**
  String get householdListSubtitle;

  /// No description provided for @noListsYet.
  ///
  /// In en, this message translates to:
  /// **'No lists yet. Create your first list above!'**
  String get noListsYet;

  /// No description provided for @creatingAction.
  ///
  /// In en, this message translates to:
  /// **'Creating...'**
  String get creatingAction;

  /// No description provided for @noFlexibleMealsQueued.
  ///
  /// In en, this message translates to:
  /// **'No flexible meals queued. Save recipes as flexible plans to cook anytime without setting a specific date.'**
  String get noFlexibleMealsQueued;

  /// No description provided for @specificDate.
  ///
  /// In en, this message translates to:
  /// **'Specific Date'**
  String get specificDate;

  /// No description provided for @addedToFlexibleQueue.
  ///
  /// In en, this message translates to:
  /// **'Added to flexible cook-anytime queue. You can schedule a specific date whenever you are ready.'**
  String get addedToFlexibleQueue;

  /// No description provided for @noPantryItemsInStock.
  ///
  /// In en, this message translates to:
  /// **'No pantry items in stock. Add items to your pantry to cook!'**
  String get noPantryItemsInStock;

  /// No description provided for @biteTitle.
  ///
  /// In en, this message translates to:
  /// **'Bite Title'**
  String get biteTitle;

  /// No description provided for @biteCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get biteCategory;

  /// No description provided for @captionAndKitchenTips.
  ///
  /// In en, this message translates to:
  /// **'Caption & Kitchen Tips'**
  String get captionAndKitchenTips;

  /// No description provided for @captionKitchenTipsHint.
  ///
  /// In en, this message translates to:
  /// **'Share the secret techniques, substitutions, or cooking tips for this Bite...'**
  String get captionKitchenTipsHint;

  /// No description provided for @uploadVideo.
  ///
  /// In en, this message translates to:
  /// **'Upload Video'**
  String get uploadVideo;

  /// No description provided for @uploadVideoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Record or select a video from gallery (Max 3 min)'**
  String get uploadVideoSubtitle;

  /// No description provided for @videoSelected.
  ///
  /// In en, this message translates to:
  /// **'Video Selected'**
  String get videoSelected;

  /// No description provided for @attachedRecipe.
  ///
  /// In en, this message translates to:
  /// **'Attached Recipe'**
  String get attachedRecipe;

  /// No description provided for @linkStructuredRecipe.
  ///
  /// In en, this message translates to:
  /// **'Link a Structured Recipe'**
  String get linkStructuredRecipe;

  /// No description provided for @linkRecipeExplanation.
  ///
  /// In en, this message translates to:
  /// **'Allows viewers to cook, shop ingredients, and follow steps'**
  String get linkRecipeExplanation;

  /// No description provided for @upgradeAdFree.
  ///
  /// In en, this message translates to:
  /// **'Upgrade for Ad-Free Experience'**
  String get upgradeAdFree;

  /// No description provided for @switchedBadge.
  ///
  /// In en, this message translates to:
  /// **'SWITCHED'**
  String get switchedBadge;

  /// No description provided for @swappableBadge.
  ///
  /// In en, this message translates to:
  /// **'SWAPPABLE'**
  String get swappableBadge;

  /// No description provided for @originallyWithIngredient.
  ///
  /// In en, this message translates to:
  /// **'Originally: {name}'**
  String originallyWithIngredient(String name);

  /// No description provided for @costDriversSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The following ingredients contribute most to the total cost. Negotiating or substituting these has the largest impact on margin.'**
  String get costDriversSubtitle;

  /// No description provided for @costDriversCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 ingredient} other{{count} ingredients}}'**
  String costDriversCount(int count);

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @noSearchResultsForQuery.
  ///
  /// In en, this message translates to:
  /// **'No results found for \"{query}\"'**
  String noSearchResultsForQuery(String query);

  /// No description provided for @noSearchResultsHint.
  ///
  /// In en, this message translates to:
  /// **'Check spelling or try searching with simpler keywords.'**
  String get noSearchResultsHint;

  /// No description provided for @searchBitesInitialTitle.
  ///
  /// In en, this message translates to:
  /// **'Explore Cooking Bites'**
  String get searchBitesInitialTitle;

  /// No description provided for @searchBitesInitialMessage.
  ///
  /// In en, this message translates to:
  /// **'Watch short cooking videos and kitchen tips from the community.'**
  String get searchBitesInitialMessage;

  /// No description provided for @searchCollectionsInitialTitle.
  ///
  /// In en, this message translates to:
  /// **'Explore Recipe Collections'**
  String get searchCollectionsInitialTitle;

  /// No description provided for @searchCollectionsInitialMessage.
  ///
  /// In en, this message translates to:
  /// **'Browse curated meal plans, party menus, and themed cookbooks.'**
  String get searchCollectionsInitialMessage;

  /// No description provided for @searchCreatorsInitialTitle.
  ///
  /// In en, this message translates to:
  /// **'Discover Creators & Foodies'**
  String get searchCreatorsInitialTitle;

  /// No description provided for @searchCreatorsInitialMessage.
  ///
  /// In en, this message translates to:
  /// **'Find home cooks, food bloggers, and chefs to follow.'**
  String get searchCreatorsInitialMessage;

  /// No description provided for @pantrySearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No pantry ingredients match \"{query}\"'**
  String pantrySearchEmpty(String query);

  /// No description provided for @shoppingSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No shopping items match \"{query}\"'**
  String shoppingSearchEmpty(String query);

  /// No description provided for @featureTemporarilyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'{feature} is temporarily unavailable.'**
  String featureTemporarilyUnavailable(String feature);

  /// No description provided for @subscriptionUpgradeSuccess.
  ///
  /// In en, this message translates to:
  /// **'Successfully upgraded to {tier}!'**
  String subscriptionUpgradeSuccess(String tier);

  /// No description provided for @errorMustAgreeTerms.
  ///
  /// In en, this message translates to:
  /// **'You must agree to the Terms of Service and Privacy Policy.'**
  String get errorMustAgreeTerms;

  /// No description provided for @savedToCollectionNamed.
  ///
  /// In en, this message translates to:
  /// **'Saved to \"{name}\"'**
  String savedToCollectionNamed(String name);

  /// No description provided for @receiptInboxAppliedToast.
  ///
  /// In en, this message translates to:
  /// **'{count} items from {storeName} added!'**
  String receiptInboxAppliedToast(int count, String storeName);

  /// No description provided for @openChat.
  ///
  /// In en, this message translates to:
  /// **'Open chat'**
  String get openChat;

  /// No description provided for @highQualitySendingEnabled.
  ///
  /// In en, this message translates to:
  /// **'High quality sending enabled'**
  String get highQualitySendingEnabled;

  /// No description provided for @standardCompressionEnabled.
  ///
  /// In en, this message translates to:
  /// **'Standard compression enabled'**
  String get standardCompressionEnabled;

  /// No description provided for @photoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Photo unavailable'**
  String get photoUnavailable;

  /// No description provided for @messageEdited.
  ///
  /// In en, this message translates to:
  /// **'edited'**
  String get messageEdited;

  /// No description provided for @noVoiceNotes.
  ///
  /// In en, this message translates to:
  /// **'No voice notes'**
  String get noVoiceNotes;

  /// No description provided for @adminRole.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get adminRole;

  /// No description provided for @selectedCount.
  ///
  /// In en, this message translates to:
  /// **'Selected ({count})'**
  String selectedCount(int count);

  /// No description provided for @reactions.
  ///
  /// In en, this message translates to:
  /// **'Reactions'**
  String get reactions;

  /// No description provided for @locating.
  ///
  /// In en, this message translates to:
  /// **'Locating...'**
  String get locating;

  /// No description provided for @noItemsYet.
  ///
  /// In en, this message translates to:
  /// **'No items yet'**
  String get noItemsYet;

  /// No description provided for @completedByName.
  ///
  /// In en, this message translates to:
  /// **'Completed by {name}'**
  String completedByName(String name);

  /// No description provided for @tasksAndItems.
  ///
  /// In en, this message translates to:
  /// **'Tasks & Items'**
  String get tasksAndItems;

  /// No description provided for @setGroupIcon.
  ///
  /// In en, this message translates to:
  /// **'Set Group Icon'**
  String get setGroupIcon;

  /// No description provided for @recentChats.
  ///
  /// In en, this message translates to:
  /// **'Recent Chats'**
  String get recentChats;

  /// No description provided for @contactsAndFollowing.
  ///
  /// In en, this message translates to:
  /// **'Contacts & Following'**
  String get contactsAndFollowing;

  /// No description provided for @pollAnonymous.
  ///
  /// In en, this message translates to:
  /// **'Anonymous'**
  String get pollAnonymous;

  /// No description provided for @pollClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get pollClosed;

  /// No description provided for @stepCurrentOfTotal.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String stepCurrentOfTotal(int current, int total);

  /// No description provided for @errorPlayingVideo.
  ///
  /// In en, this message translates to:
  /// **'Error playing video'**
  String get errorPlayingVideo;

  /// No description provided for @listCollaboratorsDescription.
  ///
  /// In en, this message translates to:
  /// **'People who can add and remove recipes & bites in this list.'**
  String get listCollaboratorsDescription;

  /// No description provided for @privateList.
  ///
  /// In en, this message translates to:
  /// **'Private List'**
  String get privateList;

  /// No description provided for @sharedLabel.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get sharedLabel;

  /// No description provided for @flexibleAnytime.
  ///
  /// In en, this message translates to:
  /// **'Flexible (Anytime)'**
  String get flexibleAnytime;

  /// No description provided for @flexiblePlansCookAnytime.
  ///
  /// In en, this message translates to:
  /// **'Flexible Plans (Cook Anytime)'**
  String get flexiblePlansCookAnytime;

  /// No description provided for @matchesYourRestrictions.
  ///
  /// In en, this message translates to:
  /// **'Matches your restrictions: {violations}'**
  String matchesYourRestrictions(String violations);

  /// No description provided for @commonAlternatives.
  ///
  /// In en, this message translates to:
  /// **'Common alternatives:'**
  String get commonAlternatives;

  /// No description provided for @presetBatchScale.
  ///
  /// In en, this message translates to:
  /// **'Batch Scale Presets:'**
  String get presetBatchScale;

  /// No description provided for @priceChangePercent.
  ///
  /// In en, this message translates to:
  /// **'Change: {percent}%'**
  String priceChangePercent(String percent);

  /// No description provided for @priceComparisonLabel.
  ///
  /// In en, this message translates to:
  /// **'Avg: {baseline} ➔ New: {entered} / {unit}'**
  String priceComparisonLabel(String baseline, String entered, String unit);

  /// No description provided for @unableToLoadReviews.
  ///
  /// In en, this message translates to:
  /// **'Unable to load reviews. Check console for index requirement.'**
  String get unableToLoadReviews;

  /// No description provided for @cookedCountTimes.
  ///
  /// In en, this message translates to:
  /// **'Cooked this {count} times'**
  String cookedCountTimes(int count);

  /// No description provided for @failedToLoadVideoFeed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load video feed'**
  String get failedToLoadVideoFeed;

  /// No description provided for @createRecipeOrSearchToLink.
  ///
  /// In en, this message translates to:
  /// **'Create a recipe first or search existing ones to link to your Bite.'**
  String get createRecipeOrSearchToLink;

  /// No description provided for @consumeAction.
  ///
  /// In en, this message translates to:
  /// **'Consume'**
  String get consumeAction;

  /// No description provided for @addToCartAction.
  ///
  /// In en, this message translates to:
  /// **'Add to Cart'**
  String get addToCartAction;

  /// No description provided for @regionalPriceAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Regional Price for {regionName} ({discount}% Purchasing Power Adjustment)'**
  String regionalPriceAdjustment(String regionName, int discount);

  /// No description provided for @everythingIncludedInTier.
  ///
  /// In en, this message translates to:
  /// **'Everything included in {tier}'**
  String everythingIncludedInTier(String tier);

  /// No description provided for @riskFreeCancelAnytime.
  ///
  /// In en, this message translates to:
  /// **'Risk-free. Cancel anytime in App Store or Google Play.'**
  String get riskFreeCancelAnytime;

  /// No description provided for @addedByAuthor.
  ///
  /// In en, this message translates to:
  /// **'Added by {authorName}'**
  String addedByAuthor(String authorName);

  /// No description provided for @errorDisplayingSection.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong displaying this section.'**
  String get errorDisplayingSection;

  /// No description provided for @attachMediaCount.
  ///
  /// In en, this message translates to:
  /// **'Attach {count} {mediaType}'**
  String attachMediaCount(int count, String mediaType);

  /// No description provided for @pantryContextCount.
  ///
  /// In en, this message translates to:
  /// **'Pantry Context ({count} items)'**
  String pantryContextCount(int count);

  /// No description provided for @totalAmount.
  ///
  /// In en, this message translates to:
  /// **'Total: {amount}'**
  String totalAmount(String amount);

  /// No description provided for @startTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Start: {time}'**
  String startTimeLabel(String time);

  /// No description provided for @endTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'End: {time}'**
  String endTimeLabel(String time);

  /// No description provided for @barcodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Barcode: {barcode}'**
  String barcodeLabel(String barcode);

  /// No description provided for @typeLabel.
  ///
  /// In en, this message translates to:
  /// **'Type: {type}'**
  String typeLabel(String type);

  /// No description provided for @errorWithDetails.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String errorWithDetails(String error);

  /// No description provided for @effectiveDatePrefix.
  ///
  /// In en, this message translates to:
  /// **'Effective Date: {date}'**
  String effectiveDatePrefix(String date);

  /// No description provided for @groupLabel.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get groupLabel;

  /// No description provided for @participantsCount.
  ///
  /// In en, this message translates to:
  /// **'Participants ({count})'**
  String participantsCount(int count);

  /// No description provided for @noRecipesAvailable.
  ///
  /// In en, this message translates to:
  /// **'No recipes available'**
  String get noRecipesAvailable;

  /// No description provided for @shoppingTripTitle.
  ///
  /// In en, this message translates to:
  /// **'Shopping Trip'**
  String get shoppingTripTitle;

  /// No description provided for @sendInHighQuality.
  ///
  /// In en, this message translates to:
  /// **'Send in High Quality'**
  String get sendInHighQuality;

  /// No description provided for @highQualityActive.
  ///
  /// In en, this message translates to:
  /// **'High Quality (Active)'**
  String get highQualityActive;

  /// No description provided for @enableSharing.
  ///
  /// In en, this message translates to:
  /// **'Enable sharing'**
  String get enableSharing;

  /// No description provided for @disableSharing.
  ///
  /// In en, this message translates to:
  /// **'Disable sharing'**
  String get disableSharing;

  /// No description provided for @paywallFeatureAiCredits.
  ///
  /// In en, this message translates to:
  /// **'⚡ Monthly Slera Sparks for Imports & Chef AI'**
  String get paywallFeatureAiCredits;

  /// No description provided for @paywallFeatureAdFree.
  ///
  /// In en, this message translates to:
  /// **'🚫 100% Ad-Free Feed & Cooking Guidance'**
  String get paywallFeatureAdFree;

  /// No description provided for @paywallFeatureHousehold.
  ///
  /// In en, this message translates to:
  /// **'👨‍👩‍👧 Shared Household Kitchen & Pooled Sparks'**
  String get paywallFeatureHousehold;

  /// No description provided for @paywallFeaturePriceRadar.
  ///
  /// In en, this message translates to:
  /// **'📊 Real-Time Grocery Basket Price Radar'**
  String get paywallFeaturePriceRadar;

  /// No description provided for @paywallFeatureVoicePantry.
  ///
  /// In en, this message translates to:
  /// **'🎙️ Hands-Free Voice Pantry & Shopping Assistant'**
  String get paywallFeatureVoicePantry;

  /// No description provided for @paywallFeatureOfflineCache.
  ///
  /// In en, this message translates to:
  /// **'📥 Unlimited Offline Recipe Saving'**
  String get paywallFeatureOfflineCache;

  /// No description provided for @attachSelectedItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Attach 1 item} other{Attach {count} items}}'**
  String attachSelectedItems(int count);

  /// No description provided for @privacyPolicyContact.
  ///
  /// In en, this message translates to:
  /// **'For questions, contact: {email}'**
  String privacyPolicyContact(String email);

  /// No description provided for @simulateScan.
  ///
  /// In en, this message translates to:
  /// **'Simulate Scan'**
  String get simulateScan;

  /// No description provided for @scannerActive.
  ///
  /// In en, this message translates to:
  /// **'SCANNER ACTIVE'**
  String get scannerActive;

  /// No description provided for @barcodeScannerSimulationMode.
  ///
  /// In en, this message translates to:
  /// **'Barcode Scanner (Simulation Mode)'**
  String get barcodeScannerSimulationMode;

  /// No description provided for @simulateScannedProduct.
  ///
  /// In en, this message translates to:
  /// **'Simulate Scanned Product'**
  String get simulateScannedProduct;

  /// No description provided for @viewOnceOption.
  ///
  /// In en, this message translates to:
  /// **'1x View Once'**
  String get viewOnceOption;

  /// No description provided for @secondsTimerOption.
  ///
  /// In en, this message translates to:
  /// **'{seconds} Seconds Timer'**
  String secondsTimerOption(int seconds);

  /// No description provided for @alarmFinishedBanner.
  ///
  /// In en, this message translates to:
  /// **'🔔 ALARM FINISHED!'**
  String get alarmFinishedBanner;

  /// No description provided for @addOneMinuteAction.
  ///
  /// In en, this message translates to:
  /// **'+1m'**
  String get addOneMinuteAction;

  /// No description provided for @addShoppingAction.
  ///
  /// In en, this message translates to:
  /// **'+ Shopping'**
  String get addShoppingAction;

  /// No description provided for @cookableNow100.
  ///
  /// In en, this message translates to:
  /// **'100% Cookable Now'**
  String get cookableNow100;

  /// No description provided for @pantryMatchNeedsItems.
  ///
  /// In en, this message translates to:
  /// **'{pct}% Match • Needs {count} items'**
  String pantryMatchNeedsItems(int pct, int count);

  /// No description provided for @searchEmoji.
  ///
  /// In en, this message translates to:
  /// **'Search emoji'**
  String get searchEmoji;

  /// No description provided for @stickers.
  ///
  /// In en, this message translates to:
  /// **'Stickers'**
  String get stickers;

  /// No description provided for @addSticker.
  ///
  /// In en, this message translates to:
  /// **'Add Sticker'**
  String get addSticker;

  /// No description provided for @customStickers.
  ///
  /// In en, this message translates to:
  /// **'Custom Stickers'**
  String get customStickers;

  /// No description provided for @searchStickers.
  ///
  /// In en, this message translates to:
  /// **'Search stickers'**
  String get searchStickers;

  /// No description provided for @gifs.
  ///
  /// In en, this message translates to:
  /// **'GIFs'**
  String get gifs;

  /// No description provided for @searchGifs.
  ///
  /// In en, this message translates to:
  /// **'Search GIFs'**
  String get searchGifs;

  /// No description provided for @savedGifs.
  ///
  /// In en, this message translates to:
  /// **'Saved GIFs'**
  String get savedGifs;

  /// No description provided for @emojiTab.
  ///
  /// In en, this message translates to:
  /// **'Emoji'**
  String get emojiTab;

  /// No description provided for @emojiCatRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get emojiCatRecent;

  /// No description provided for @emojiCatFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get emojiCatFavorites;

  /// No description provided for @emojiCatSmileys.
  ///
  /// In en, this message translates to:
  /// **'Smileys & People'**
  String get emojiCatSmileys;

  /// No description provided for @emojiCatGestures.
  ///
  /// In en, this message translates to:
  /// **'Gestures & Body'**
  String get emojiCatGestures;

  /// No description provided for @emojiCatFood.
  ///
  /// In en, this message translates to:
  /// **'Food & Drink'**
  String get emojiCatFood;

  /// No description provided for @emojiCatAnimals.
  ///
  /// In en, this message translates to:
  /// **'Animals & Nature'**
  String get emojiCatAnimals;

  /// No description provided for @emojiCatActivities.
  ///
  /// In en, this message translates to:
  /// **'Activities'**
  String get emojiCatActivities;

  /// No description provided for @emojiCatTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel & Places'**
  String get emojiCatTravel;

  /// No description provided for @emojiCatObjects.
  ///
  /// In en, this message translates to:
  /// **'Objects & Symbols'**
  String get emojiCatObjects;

  /// No description provided for @emojiEmptyFavorites.
  ///
  /// In en, this message translates to:
  /// **'Long-press any emoji to add to Favorites'**
  String get emojiEmptyFavorites;

  /// No description provided for @emojiEmptyRecent.
  ///
  /// In en, this message translates to:
  /// **'No recently used emojis'**
  String get emojiEmptyRecent;

  /// No description provided for @emojiNoResults.
  ///
  /// In en, this message translates to:
  /// **'No emojis found'**
  String get emojiNoResults;

  /// No description provided for @stickerAllPacks.
  ///
  /// In en, this message translates to:
  /// **'All Packs'**
  String get stickerAllPacks;

  /// No description provided for @stickerMyStickersCount.
  ///
  /// In en, this message translates to:
  /// **'My Stickers ({count})'**
  String stickerMyStickersCount(int count);

  /// No description provided for @stickerEmptyFavorites.
  ///
  /// In en, this message translates to:
  /// **'Long-press a sticker to favorite it'**
  String get stickerEmptyFavorites;

  /// No description provided for @stickerEmptyRecent.
  ///
  /// In en, this message translates to:
  /// **'No recent stickers'**
  String get stickerEmptyRecent;

  /// No description provided for @stickerNoResults.
  ///
  /// In en, this message translates to:
  /// **'No stickers found'**
  String get stickerNoResults;

  /// No description provided for @stickerAddedToast.
  ///
  /// In en, this message translates to:
  /// **'Custom sticker added'**
  String get stickerAddedToast;

  /// No description provided for @stickerRemovedFromFavorites.
  ///
  /// In en, this message translates to:
  /// **'Removed from Favorites'**
  String get stickerRemovedFromFavorites;

  /// No description provided for @stickerAddedToFavorites.
  ///
  /// In en, this message translates to:
  /// **'Added to Favorites'**
  String get stickerAddedToFavorites;

  /// No description provided for @stickerRemoveAction.
  ///
  /// In en, this message translates to:
  /// **'Remove from Favorites'**
  String get stickerRemoveAction;

  /// No description provided for @stickerAddFavoriteAction.
  ///
  /// In en, this message translates to:
  /// **'Add to Favorites'**
  String get stickerAddFavoriteAction;

  /// No description provided for @stickerDeleteCustomAction.
  ///
  /// In en, this message translates to:
  /// **'Delete Custom Sticker'**
  String get stickerDeleteCustomAction;

  /// No description provided for @stickerSendAction.
  ///
  /// In en, this message translates to:
  /// **'Send Sticker'**
  String get stickerSendAction;

  /// No description provided for @gifTrending.
  ///
  /// In en, this message translates to:
  /// **'Trending'**
  String get gifTrending;

  /// No description provided for @gifCatCooking.
  ///
  /// In en, this message translates to:
  /// **'Cooking'**
  String get gifCatCooking;

  /// No description provided for @gifCatFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get gifCatFood;

  /// No description provided for @gifCatReaction.
  ///
  /// In en, this message translates to:
  /// **'Reaction'**
  String get gifCatReaction;

  /// No description provided for @gifCatCelebration.
  ///
  /// In en, this message translates to:
  /// **'Celebration'**
  String get gifCatCelebration;

  /// No description provided for @gifEmptySaved.
  ///
  /// In en, this message translates to:
  /// **'Long-press a GIF to save it'**
  String get gifEmptySaved;

  /// No description provided for @gifEmptyRecent.
  ///
  /// In en, this message translates to:
  /// **'No recent GIFs'**
  String get gifEmptyRecent;

  /// No description provided for @gifNoResults.
  ///
  /// In en, this message translates to:
  /// **'No GIFs found'**
  String get gifNoResults;

  /// No description provided for @gifRemovedFromSaved.
  ///
  /// In en, this message translates to:
  /// **'Removed from Saved GIFs'**
  String get gifRemovedFromSaved;

  /// No description provided for @gifAddedToSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved to GIFs'**
  String get gifAddedToSaved;

  /// No description provided for @gifUnsaveAction.
  ///
  /// In en, this message translates to:
  /// **'Remove from Saved GIFs'**
  String get gifUnsaveAction;

  /// No description provided for @gifSaveAction.
  ///
  /// In en, this message translates to:
  /// **'Save GIF'**
  String get gifSaveAction;

  /// No description provided for @gifSendAction.
  ///
  /// In en, this message translates to:
  /// **'Send GIF'**
  String get gifSendAction;

  /// No description provided for @gifBadgeLabel.
  ///
  /// In en, this message translates to:
  /// **'GIF'**
  String get gifBadgeLabel;

  /// No description provided for @chatCookingActivity.
  ///
  /// In en, this message translates to:
  /// **'Cooking Activity'**
  String get chatCookingActivity;

  /// No description provided for @chatGroceryTrip.
  ///
  /// In en, this message translates to:
  /// **'Grocery Trip'**
  String get chatGroceryTrip;

  /// No description provided for @chatPollMultipleChoice.
  ///
  /// In en, this message translates to:
  /// **'Multiple choice'**
  String get chatPollMultipleChoice;

  /// No description provided for @chatPollSingleChoice.
  ///
  /// In en, this message translates to:
  /// **'Single choice'**
  String get chatPollSingleChoice;

  /// No description provided for @chatOpenInMaps.
  ///
  /// In en, this message translates to:
  /// **'Open in Maps'**
  String get chatOpenInMaps;

  /// No description provided for @chatSharedRecipe.
  ///
  /// In en, this message translates to:
  /// **'Shared Recipe'**
  String get chatSharedRecipe;

  /// No description provided for @chatViewRecipe.
  ///
  /// In en, this message translates to:
  /// **'View Recipe'**
  String get chatViewRecipe;

  /// No description provided for @chatVoiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Voice Message'**
  String get chatVoiceMessage;

  /// No description provided for @chatPantryLocation.
  ///
  /// In en, this message translates to:
  /// **'Location: {location}'**
  String chatPantryLocation(String location);

  /// No description provided for @chatExpiresOn.
  ///
  /// In en, this message translates to:
  /// **'Expires {date}'**
  String chatExpiresOn(String date);

  /// No description provided for @chatExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get chatExpired;

  /// No description provided for @chatExpiresInDay.
  ///
  /// In en, this message translates to:
  /// **'Expires in 1 day'**
  String get chatExpiresInDay;

  /// No description provided for @chatExpiresInDays.
  ///
  /// In en, this message translates to:
  /// **'Expires in {days} days'**
  String chatExpiresInDays(int days);

  /// No description provided for @pantryChefNewChat.
  ///
  /// In en, this message translates to:
  /// **'New Chat'**
  String get pantryChefNewChat;

  /// No description provided for @pantryChefSelectAll.
  ///
  /// In en, this message translates to:
  /// **'All ({count})'**
  String pantryChefSelectAll(int count);

  /// No description provided for @pantryChefSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{selected} of {total} selected'**
  String pantryChefSelectedCount(int selected, int total);

  /// No description provided for @pantryChefPersonalizationOn.
  ///
  /// In en, this message translates to:
  /// **'Profile active'**
  String get pantryChefPersonalizationOn;

  /// No description provided for @pantryChefPersonalizationOff.
  ///
  /// In en, this message translates to:
  /// **'Guest mode'**
  String get pantryChefPersonalizationOff;

  /// No description provided for @pantryChefPersonalizationSummary.
  ///
  /// In en, this message translates to:
  /// **'Respects {summary}'**
  String pantryChefPersonalizationSummary(String summary);

  /// No description provided for @pantryChefPersonalizationServings.
  ///
  /// In en, this message translates to:
  /// **'{count} servings'**
  String pantryChefPersonalizationServings(int count);

  /// No description provided for @pantryChefQuickQuickLabel.
  ///
  /// In en, this message translates to:
  /// **'Quick < 15m'**
  String get pantryChefQuickQuickLabel;

  /// No description provided for @pantryChefQuickQuickPrompt.
  ///
  /// In en, this message translates to:
  /// **'Suggest a fast recipe under 15 minutes using my ingredients.'**
  String get pantryChefQuickQuickPrompt;

  /// No description provided for @pantryChefQuickComfortLabel.
  ///
  /// In en, this message translates to:
  /// **'Comfort Food'**
  String get pantryChefQuickComfortLabel;

  /// No description provided for @pantryChefQuickComfortPrompt.
  ///
  /// In en, this message translates to:
  /// **'Create a cozy, comforting home-cooked recipe using my ingredients.'**
  String get pantryChefQuickComfortPrompt;

  /// No description provided for @pantryChefQuickProteinLabel.
  ///
  /// In en, this message translates to:
  /// **'High Protein'**
  String get pantryChefQuickProteinLabel;

  /// No description provided for @pantryChefQuickProteinPrompt.
  ///
  /// In en, this message translates to:
  /// **'Create a high-protein recipe prioritized for my ingredients.'**
  String get pantryChefQuickProteinPrompt;

  /// No description provided for @pantryChefQuickBreakfastLabel.
  ///
  /// In en, this message translates to:
  /// **'Breakfast'**
  String get pantryChefQuickBreakfastLabel;

  /// No description provided for @pantryChefQuickBreakfastPrompt.
  ///
  /// In en, this message translates to:
  /// **'Suggest a simple, tasty breakfast recipe using my ingredients.'**
  String get pantryChefQuickBreakfastPrompt;

  /// No description provided for @pantryChefTweakFaster.
  ///
  /// In en, this message translates to:
  /// **'Faster'**
  String get pantryChefTweakFaster;

  /// No description provided for @pantryChefTweakFasterPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tweak the current recipe to take less time and fewer steps.'**
  String get pantryChefTweakFasterPrompt;

  /// No description provided for @pantryChefTweakHealthier.
  ///
  /// In en, this message translates to:
  /// **'Healthier'**
  String get pantryChefTweakHealthier;

  /// No description provided for @pantryChefTweakHealthierPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tweak the current recipe to be lighter and healthier while keeping the flavor.'**
  String get pantryChefTweakHealthierPrompt;

  /// No description provided for @pantryChefTweakSpicier.
  ///
  /// In en, this message translates to:
  /// **'Spicier'**
  String get pantryChefTweakSpicier;

  /// No description provided for @pantryChefTweakSpicierPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tweak the current recipe to add a balanced spicy kick.'**
  String get pantryChefTweakSpicierPrompt;

  /// No description provided for @pantryChefTweakSimpler.
  ///
  /// In en, this message translates to:
  /// **'Simpler'**
  String get pantryChefTweakSimpler;

  /// No description provided for @pantryChefTweakSimplerPrompt.
  ///
  /// In en, this message translates to:
  /// **'Simplify the current recipe using fewer ingredients and minimal cookware.'**
  String get pantryChefTweakSimplerPrompt;

  /// No description provided for @pantryChefConfirmAndSave.
  ///
  /// In en, this message translates to:
  /// **'Confirm & Save Recipe'**
  String get pantryChefConfirmAndSave;

  /// No description provided for @pantryChefSavedPersonalBadge.
  ///
  /// In en, this message translates to:
  /// **'Personal Recipe Saved'**
  String get pantryChefSavedPersonalBadge;

  /// No description provided for @pantryChefSavedPersonalHint.
  ///
  /// In en, this message translates to:
  /// **'Saved privately to your recipes. Edit anytime or start cooking.'**
  String get pantryChefSavedPersonalHint;

  /// No description provided for @pantryChefReplyToTweakHint.
  ///
  /// In en, this message translates to:
  /// **'Reply to tweak this recipe (e.g. swap ingredient, servings)...'**
  String get pantryChefReplyToTweakHint;

  /// No description provided for @pantryChefEmptyPantryStrictHint.
  ///
  /// In en, this message translates to:
  /// **'Your pantry is empty. Add items or switch to Flexible mode for ideas.'**
  String get pantryChefEmptyPantryStrictHint;

  /// No description provided for @pantryChefExpiringTag.
  ///
  /// In en, this message translates to:
  /// **'Expiring'**
  String get pantryChefExpiringTag;

  /// No description provided for @recipeImportCreditHint.
  ///
  /// In en, this message translates to:
  /// **'Uses {cost, plural, =1{1 Spark} other{{cost} Sparks}} to extract ingredients and steps'**
  String recipeImportCreditHint(int cost);

  /// No description provided for @billingUnavailableError.
  ///
  /// In en, this message translates to:
  /// **'Store billing is unavailable on this device.'**
  String get billingUnavailableError;

  /// No description provided for @subscriptionVerifyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not verify your purchase. Please try again.'**
  String get subscriptionVerifyFailed;

  /// No description provided for @browseAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Browse as Guest'**
  String get browseAsGuest;

  /// No description provided for @guestSignInAction.
  ///
  /// In en, this message translates to:
  /// **'Sign In / Create Account'**
  String get guestSignInAction;

  /// No description provided for @guestProfileDescription.
  ///
  /// In en, this message translates to:
  /// **'Sign in free to save recipes, sync your pantry & shopping list, and unlock monthly Slera Sparks.'**
  String get guestProfileDescription;

  /// No description provided for @guestActionRequiresSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in free to save recipes, scan receipts, or use Slera Sparks.'**
  String get guestActionRequiresSignIn;

  /// No description provided for @recipeTabIngredients.
  ///
  /// In en, this message translates to:
  /// **'Ingredients'**
  String get recipeTabIngredients;

  /// No description provided for @recipeTabSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get recipeTabSteps;

  /// No description provided for @videoPlayTooltip.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get videoPlayTooltip;

  /// No description provided for @videoPauseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get videoPauseTooltip;

  /// No description provided for @videoReplayTooltip.
  ///
  /// In en, this message translates to:
  /// **'Replay'**
  String get videoReplayTooltip;

  /// No description provided for @videoLoopOnTooltip.
  ///
  /// In en, this message translates to:
  /// **'Repeat: On'**
  String get videoLoopOnTooltip;

  /// No description provided for @videoLoopOffTooltip.
  ///
  /// In en, this message translates to:
  /// **'Repeat: Off'**
  String get videoLoopOffTooltip;

  /// No description provided for @videoMuteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get videoMuteTooltip;

  /// No description provided for @videoUnmuteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get videoUnmuteTooltip;

  /// No description provided for @videoSeekBackTooltip.
  ///
  /// In en, this message translates to:
  /// **'Rewind 5 seconds'**
  String get videoSeekBackTooltip;

  /// No description provided for @videoSeekForwardTooltip.
  ///
  /// In en, this message translates to:
  /// **'Forward 5 seconds'**
  String get videoSeekForwardTooltip;

  /// No description provided for @pipExpandTooltip.
  ///
  /// In en, this message translates to:
  /// **'Enlarge video'**
  String get pipExpandTooltip;

  /// No description provided for @pipCollapseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Shrink video'**
  String get pipCollapseTooltip;

  /// No description provided for @cookingVideoExpandTooltip.
  ///
  /// In en, this message translates to:
  /// **'Larger video'**
  String get cookingVideoExpandTooltip;

  /// No description provided for @cookingVideoCollapseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Compact video'**
  String get cookingVideoCollapseTooltip;

  /// No description provided for @emptyListTitle.
  ///
  /// In en, this message translates to:
  /// **'No Items in This List'**
  String get emptyListTitle;

  /// No description provided for @emptyListSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add recipes or video bites to this list to see them here.'**
  String get emptyListSubtitle;

  /// No description provided for @profileUserNoRecipesTitle.
  ///
  /// In en, this message translates to:
  /// **'No recipes shared yet'**
  String get profileUserNoRecipesTitle;

  /// No description provided for @profileUserNoRecipesBody.
  ///
  /// In en, this message translates to:
  /// **'This chef hasn\'t published any recipes yet.'**
  String get profileUserNoRecipesBody;

  /// No description provided for @chatMediaTab.
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get chatMediaTab;

  /// No description provided for @chatFilesTab.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get chatFilesTab;

  /// No description provided for @pasteLink.
  ///
  /// In en, this message translates to:
  /// **'Paste link'**
  String get pasteLink;

  /// No description provided for @clipboardEmpty.
  ///
  /// In en, this message translates to:
  /// **'Clipboard is empty'**
  String get clipboardEmpty;

  /// No description provided for @multiRecipeFoundCount.
  ///
  /// In en, this message translates to:
  /// **'Found {count} recipes'**
  String multiRecipeFoundCount(int count);

  /// No description provided for @importAllRecipes.
  ///
  /// In en, this message translates to:
  /// **'Import All ({count})'**
  String importAllRecipes(int count);

  /// No description provided for @importedRecipesCount.
  ///
  /// In en, this message translates to:
  /// **'Imported {count} recipes'**
  String importedRecipesCount(int count);

  /// No description provided for @discardChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get discardChangesTitle;

  /// No description provided for @discardChangesMessage.
  ///
  /// In en, this message translates to:
  /// **'Your unsaved edits will be lost.'**
  String get discardChangesMessage;

  /// No description provided for @discardChangesAction.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discardChangesAction;

  /// No description provided for @clearDraftConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Clear your saved recipe draft?'**
  String get clearDraftConfirmation;

  /// No description provided for @visibilityLabel.
  ///
  /// In en, this message translates to:
  /// **'Visibility'**
  String get visibilityLabel;

  /// No description provided for @visibilityPublic.
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get visibilityPublic;

  /// No description provided for @visibilityPublicSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Visible to everyone on Slera'**
  String get visibilityPublicSubtitle;

  /// No description provided for @visibilityPrivate.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get visibilityPrivate;

  /// No description provided for @visibilityPrivateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Only visible to you'**
  String get visibilityPrivateSubtitle;

  /// No description provided for @visibilityDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get visibilityDraft;

  /// No description provided for @visibilityDraftSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Saved as a work-in-progress draft'**
  String get visibilityDraftSubtitle;

  /// No description provided for @visibilityShared.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get visibilityShared;

  /// No description provided for @visibilitySharedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Visible to you and collaborators'**
  String get visibilitySharedSubtitle;

  /// No description provided for @changeVisibility.
  ///
  /// In en, this message translates to:
  /// **'Change visibility'**
  String get changeVisibility;

  /// No description provided for @visibilityUpdated.
  ///
  /// In en, this message translates to:
  /// **'Visibility updated'**
  String get visibilityUpdated;

  /// No description provided for @importedRecipeVisibilityHint.
  ///
  /// In en, this message translates to:
  /// **'Imported recipes stay private or draft to respect original creators.'**
  String get importedRecipeVisibilityHint;

  /// No description provided for @publicList.
  ///
  /// In en, this message translates to:
  /// **'Public List'**
  String get publicList;

  /// No description provided for @viewRepliesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{View 1 reply} other{View {count} replies}}'**
  String viewRepliesCount(int count);

  /// No description provided for @textBatchAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Batch Add with Text'**
  String get textBatchAddTitle;

  /// No description provided for @textBatchAddSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Type or paste multiple items at once'**
  String get textBatchAddSubtitle;

  /// No description provided for @textBatchInputLabel.
  ///
  /// In en, this message translates to:
  /// **'Items list'**
  String get textBatchInputLabel;

  /// No description provided for @textBatchInputHint.
  ///
  /// In en, this message translates to:
  /// **'One item per line or separated by commas\ne.g. 2 kg rice, 12 eggs\n500g chicken breast'**
  String get textBatchInputHint;

  /// No description provided for @textBatchPasteClipboard.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get textBatchPasteClipboard;

  /// No description provided for @textBatchParsedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item detected} other{{count} items detected}}'**
  String textBatchParsedCount(int count);

  /// No description provided for @batchReviewSourceText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get batchReviewSourceText;

  /// No description provided for @guestKitchenDescription.
  ///
  /// In en, this message translates to:
  /// **'Sign in free to track your pantry, sync your shopping list, and unlock AI kitchen tools.'**
  String get guestKitchenDescription;

  /// No description provided for @guestActivityDescription.
  ///
  /// In en, this message translates to:
  /// **'Sign in free to track your cooking history, meal plans, and monthly kitchen stats.'**
  String get guestActivityDescription;

  /// No description provided for @guestChatDescription.
  ///
  /// In en, this message translates to:
  /// **'Sign in free to message other cooks, share recipes, and start group chats.'**
  String get guestChatDescription;

  /// No description provided for @paywallCurrentlySubscribed.
  ///
  /// In en, this message translates to:
  /// **'Currently Subscribed'**
  String get paywallCurrentlySubscribed;

  /// No description provided for @paywallSubscribeNow.
  ///
  /// In en, this message translates to:
  /// **'Subscribe Now'**
  String get paywallSubscribeNow;

  /// No description provided for @paywallStartFreeTrial.
  ///
  /// In en, this message translates to:
  /// **'Start {period} Free Trial'**
  String paywallStartFreeTrial(String period);

  /// No description provided for @paywallPerMonthEquivalent.
  ///
  /// In en, this message translates to:
  /// **'{price}/mo'**
  String paywallPerMonthEquivalent(String price);

  /// No description provided for @paywallStorePricingUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Live store pricing is unavailable on this device. Retry or verify your store account.'**
  String get paywallStorePricingUnavailable;

  /// No description provided for @paywallDebugPreviewPricesNotice.
  ///
  /// In en, this message translates to:
  /// **'Debug preview prices shown because store products are not loaded.'**
  String get paywallDebugPreviewPricesNotice;

  /// No description provided for @paywallCreditPacksTitle.
  ///
  /// In en, this message translates to:
  /// **'Need Extra Slera Sparks?'**
  String get paywallCreditPacksTitle;

  /// No description provided for @paywallCreditPacksSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One-time rollover Spark packs never expire and work on any plan.'**
  String get paywallCreditPacksSubtitle;

  /// No description provided for @paywallPopularPayAsYouGoBadge.
  ///
  /// In en, this message translates to:
  /// **'Pay as you go'**
  String get paywallPopularPayAsYouGoBadge;

  /// No description provided for @paywallCreditPackTitle.
  ///
  /// In en, this message translates to:
  /// **'+{credits} Slera Sparks'**
  String paywallCreditPackTitle(int credits);

  /// No description provided for @paywallCreditPackPurchased.
  ///
  /// In en, this message translates to:
  /// **'+{credits} rollover Slera Sparks added!'**
  String paywallCreditPackPurchased(int credits);

  /// No description provided for @paywallBuyPackAction.
  ///
  /// In en, this message translates to:
  /// **'Buy'**
  String get paywallBuyPackAction;

  /// No description provided for @paywallAutoRenewDisclosure.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions automatically renew unless canceled at least 24 hours before the end of the current period in App Store or Google Play settings.'**
  String get paywallAutoRenewDisclosure;

  /// No description provided for @aiCreditBonusRemaining.
  ///
  /// In en, this message translates to:
  /// **'{bonus} rollover bonus Sparks'**
  String aiCreditBonusRemaining(int bonus);

  /// No description provided for @subscriptionStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get subscriptionStatusActive;

  /// No description provided for @subscriptionStatusCanceled.
  ///
  /// In en, this message translates to:
  /// **'Canceled • active until {date}'**
  String subscriptionStatusCanceled(String date);

  /// No description provided for @subscriptionStatusGracePeriod.
  ///
  /// In en, this message translates to:
  /// **'Payment issue • update billing method to keep access'**
  String get subscriptionStatusGracePeriod;

  /// No description provided for @subscriptionStatusExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get subscriptionStatusExpired;

  /// No description provided for @subscriptionStatusRevoked.
  ///
  /// In en, this message translates to:
  /// **'Revoked / Refunded'**
  String get subscriptionStatusRevoked;

  /// No description provided for @billingBuyCreditPacksCta.
  ///
  /// In en, this message translates to:
  /// **'Buy Slera Spark Packs'**
  String get billingBuyCreditPacksCta;

  /// No description provided for @recipeImportSocialFallbackTitle.
  ///
  /// In en, this message translates to:
  /// **'This creator shared the recipe inside the video'**
  String get recipeImportSocialFallbackTitle;

  /// No description provided for @recipeImportSocialFallbackBody.
  ///
  /// In en, this message translates to:
  /// **'Attach the saved clip or screenshots — Slera extracts the ingredients and steps privately and deletes the media right after (no Sparks were used).'**
  String get recipeImportSocialFallbackBody;

  /// No description provided for @recipeImportUploadVideoAction.
  ///
  /// In en, this message translates to:
  /// **'Upload Video'**
  String get recipeImportUploadVideoAction;

  /// No description provided for @recipeImportUploadScreenshotsAction.
  ///
  /// In en, this message translates to:
  /// **'Upload Screenshots'**
  String get recipeImportUploadScreenshotsAction;

  /// No description provided for @recipeImportPasteCaptionAction.
  ///
  /// In en, this message translates to:
  /// **'Paste Caption'**
  String get recipeImportPasteCaptionAction;

  /// No description provided for @rewardedAdEarnCreditsCta.
  ///
  /// In en, this message translates to:
  /// **'Watch ad (+{credits, plural, =1{1 Spark} other{{credits} Sparks}})'**
  String rewardedAdEarnCreditsCta(int credits);

  /// No description provided for @rewardedAdRemainingToday.
  ///
  /// In en, this message translates to:
  /// **'{remaining} of {cap} bonus ads left today'**
  String rewardedAdRemainingToday(int remaining, int cap);

  /// No description provided for @rewardedAdDailyCapReached.
  ///
  /// In en, this message translates to:
  /// **'Daily bonus ad limit reached ({cap}/day). Resets 00:00 UTC.'**
  String rewardedAdDailyCapReached(int cap);

  /// No description provided for @rewardedAdMonthlyCapReached.
  ///
  /// In en, this message translates to:
  /// **'Monthly bonus ad limit reached ({cap}/month). Resets next month.'**
  String rewardedAdMonthlyCapReached(int cap);

  /// No description provided for @rewardedAdVerifyingReward.
  ///
  /// In en, this message translates to:
  /// **'Ad completed! Verifying +{credits, plural, =1{1 Spark} other{{credits} Sparks}}...'**
  String rewardedAdVerifyingReward(int credits);

  /// No description provided for @rewardedAdUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Rewarded ad isn\'t ready yet. Please try again in a moment.'**
  String get rewardedAdUnavailable;

  /// No description provided for @rewardedAdOptInHint.
  ///
  /// In en, this message translates to:
  /// **'Optional rewarded ads never interrupt cooking and add rollover bonus Sparks.'**
  String get rewardedAdOptInHint;

  /// No description provided for @watchOnTikTok.
  ///
  /// In en, this message translates to:
  /// **'Watch on TikTok'**
  String get watchOnTikTok;

  /// No description provided for @watchOnInstagram.
  ///
  /// In en, this message translates to:
  /// **'Watch on Instagram'**
  String get watchOnInstagram;

  /// No description provided for @openOriginalVideo.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get openOriginalVideo;

  /// No description provided for @socialEmbedFallbackHint.
  ///
  /// In en, this message translates to:
  /// **'This post cannot be embedded directly here. Open it on the original platform to follow along.'**
  String get socialEmbedFallbackHint;

  /// No description provided for @copyFullShoppingList.
  ///
  /// In en, this message translates to:
  /// **'Copy full list'**
  String get copyFullShoppingList;

  /// No description provided for @groceryStoreRegionalHint.
  ///
  /// In en, this message translates to:
  /// **'Stores shown for your region. You can always copy the full list.'**
  String get groceryStoreRegionalHint;

  /// No description provided for @measurementSystemAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get measurementSystemAuto;

  /// No description provided for @measurementSystemMetric.
  ///
  /// In en, this message translates to:
  /// **'Metric'**
  String get measurementSystemMetric;

  /// No description provided for @measurementSystemImperial.
  ///
  /// In en, this message translates to:
  /// **'US / Imperial'**
  String get measurementSystemImperial;

  /// No description provided for @onboardingKitchenStaplesTitle.
  ///
  /// In en, this message translates to:
  /// **'Stock your starter pantry'**
  String get onboardingKitchenStaplesTitle;

  /// No description provided for @onboardingKitchenStaplesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick the everyday staples you usually keep at home — we\'ll add them to your Pantry right away.'**
  String get onboardingKitchenStaplesSubtitle;

  /// No description provided for @onboardingShareTipTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick tip: Share recipes from anywhere'**
  String get onboardingShareTipTitle;

  /// No description provided for @onboardingShareTipBody.
  ///
  /// In en, this message translates to:
  /// **'Tap Share on TikTok, Instagram, or YouTube and choose Slera to import ingredients and cooking steps cleanly.'**
  String get onboardingShareTipBody;

  /// No description provided for @onboardingQuickSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Make Slera yours'**
  String get onboardingQuickSetupTitle;

  /// No description provided for @onboardingQuickSetupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick your region and any dietary preferences. You can fine-tune everything later in Settings.'**
  String get onboardingQuickSetupSubtitle;

  /// No description provided for @onboardingQuickRegionLabel.
  ///
  /// In en, this message translates to:
  /// **'Country / Region'**
  String get onboardingQuickRegionLabel;

  /// No description provided for @onboardingQuickDietaryLabel.
  ///
  /// In en, this message translates to:
  /// **'Dietary & Allergies (optional)'**
  String get onboardingQuickDietaryLabel;

  /// No description provided for @homeImportCta.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get homeImportCta;

  /// No description provided for @homePantryRescueTitle.
  ///
  /// In en, this message translates to:
  /// **'Use soon'**
  String get homePantryRescueTitle;

  /// No description provided for @homePantryRescueReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready to cook'**
  String get homePantryRescueReadyTitle;

  /// No description provided for @homePantryRescueExpiringHint.
  ///
  /// In en, this message translates to:
  /// **'{ingredient} expires soon'**
  String homePantryRescueExpiringHint(String ingredient);

  /// No description provided for @homePantryRescueAddMissing.
  ///
  /// In en, this message translates to:
  /// **'Add {count} missing'**
  String homePantryRescueAddMissing(int count);

  /// No description provided for @homePantryRescueCookNow.
  ///
  /// In en, this message translates to:
  /// **'Cook now'**
  String get homePantryRescueCookNow;

  /// No description provided for @ingredientMarkedInStock.
  ///
  /// In en, this message translates to:
  /// **'Marked {ingredient} as in pantry'**
  String ingredientMarkedInStock(String ingredient);

  /// No description provided for @ingredientMarkedOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'Marked {ingredient} as out of stock'**
  String ingredientMarkedOutOfStock(String ingredient);

  /// No description provided for @ingredientTogglePantryTooltip.
  ///
  /// In en, this message translates to:
  /// **'Tap to toggle pantry stock'**
  String get ingredientTogglePantryTooltip;

  /// No description provided for @receiptSourceSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan receipt'**
  String get receiptSourceSheetTitle;

  /// No description provided for @receiptSourceCameraTitle.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get receiptSourceCameraTitle;

  /// No description provided for @receiptSourceCameraSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Capture a paper grocery receipt'**
  String get receiptSourceCameraSubtitle;

  /// No description provided for @receiptSourceGalleryTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get receiptSourceGalleryTitle;

  /// No description provided for @receiptSourceGallerySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Import an e-receipt screenshot (Instacart, Astro, Tokopedia, etc.)'**
  String get receiptSourceGallerySubtitle;

  /// No description provided for @guestKitchenHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Your kitchen, on autopilot'**
  String get guestKitchenHeroTitle;

  /// No description provided for @guestKitchenFeaturePantryTitle.
  ///
  /// In en, this message translates to:
  /// **'Zero-spreadsheet Pantry'**
  String get guestKitchenFeaturePantryTitle;

  /// No description provided for @guestKitchenFeaturePantryDesc.
  ///
  /// In en, this message translates to:
  /// **'Track staples and get heads-up alerts before produce expires.'**
  String get guestKitchenFeaturePantryDesc;

  /// No description provided for @guestKitchenFeatureShoppingTitle.
  ///
  /// In en, this message translates to:
  /// **'1-tap Shopping Lists'**
  String get guestKitchenFeatureShoppingTitle;

  /// No description provided for @guestKitchenFeatureShoppingDesc.
  ///
  /// In en, this message translates to:
  /// **'Send missing recipe ingredients straight to your shared list.'**
  String get guestKitchenFeatureShoppingDesc;

  /// No description provided for @guestKitchenFeatureReceiptTitle.
  ///
  /// In en, this message translates to:
  /// **'Paper & E-Receipt Scanner'**
  String get guestKitchenFeatureReceiptTitle;

  /// No description provided for @guestKitchenFeatureReceiptDesc.
  ///
  /// In en, this message translates to:
  /// **'Snap a receipt or screenshot to log stock and personal prices.'**
  String get guestKitchenFeatureReceiptDesc;

  /// No description provided for @recipeImportVideoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Video file is too large (max {maxMb} MB). Please choose a shorter clip.'**
  String recipeImportVideoTooLarge(int maxMb);

  /// No description provided for @recipeCostPersonalPriceHint.
  ///
  /// In en, this message translates to:
  /// **'Prices use your logged receipts & pantry items. Scan a receipt or estimate in {currency} below.'**
  String recipeCostPersonalPriceHint(String currency);

  /// No description provided for @storeTescoDesc.
  ///
  /// In en, this message translates to:
  /// **'UK supermarket groceries'**
  String get storeTescoDesc;

  /// No description provided for @storeAmazonUkDesc.
  ///
  /// In en, this message translates to:
  /// **'Amazon Fresh UK groceries'**
  String get storeAmazonUkDesc;

  /// No description provided for @storeCarrefourDesc.
  ///
  /// In en, this message translates to:
  /// **'European supermarket groceries'**
  String get storeCarrefourDesc;

  /// No description provided for @storeAmazonEuDesc.
  ///
  /// In en, this message translates to:
  /// **'Amazon grocery delivery'**
  String get storeAmazonEuDesc;

  /// No description provided for @storeWoolworthsDesc.
  ///
  /// In en, this message translates to:
  /// **'Australian supermarket groceries'**
  String get storeWoolworthsDesc;

  /// No description provided for @storeColesDesc.
  ///
  /// In en, this message translates to:
  /// **'Australian supermarket groceries'**
  String get storeColesDesc;

  /// No description provided for @plates.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get plates;

  /// No description provided for @plateSingular.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get plateSingular;

  /// No description provided for @shareYourPlateTitle.
  ///
  /// In en, this message translates to:
  /// **'New Post'**
  String get shareYourPlateTitle;

  /// No description provided for @shareYourPlateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ask a recipe question, share a photo, or rate what you cooked.'**
  String get shareYourPlateSubtitle;

  /// No description provided for @plateCaptionHint.
  ///
  /// In en, this message translates to:
  /// **'How did it turn out?'**
  String get plateCaptionHint;

  /// No description provided for @plateTweakNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'What I tweaked (optional)'**
  String get plateTweakNoteLabel;

  /// No description provided for @plateTweakNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Less sugar, extra chili, used air fryer'**
  String get plateTweakNoteHint;

  /// No description provided for @plateVisibilityPublic.
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get plateVisibilityPublic;

  /// No description provided for @plateVisibilityPrivate.
  ///
  /// In en, this message translates to:
  /// **'Only me'**
  String get plateVisibilityPrivate;

  /// No description provided for @plateAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add dish photo'**
  String get plateAddPhoto;

  /// No description provided for @platePostAction.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get platePostAction;

  /// No description provided for @platePostedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Post shared!'**
  String get platePostedSuccess;

  /// No description provided for @plateDeletedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Post deleted'**
  String get plateDeletedSuccess;

  /// No description provided for @plateCookedRecipeLabel.
  ///
  /// In en, this message translates to:
  /// **'Cooked {recipeTitle}'**
  String plateCookedRecipeLabel(String recipeTitle);

  /// No description provided for @plateCookThisAction.
  ///
  /// In en, this message translates to:
  /// **'Cook this'**
  String get plateCookThisAction;

  /// No description provided for @plateTweakPrefix.
  ///
  /// In en, this message translates to:
  /// **'Tweak'**
  String get plateTweakPrefix;

  /// No description provided for @plateEmptySelfTitle.
  ///
  /// In en, this message translates to:
  /// **'No posts yet'**
  String get plateEmptySelfTitle;

  /// No description provided for @plateEmptySelfSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share what you cooked, ask for a recipe, or post a kitchen tip.'**
  String get plateEmptySelfSubtitle;

  /// No description provided for @plateEmptyOtherSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No public posts yet.'**
  String get plateEmptyOtherSubtitle;

  /// No description provided for @homeFeedForYou.
  ///
  /// In en, this message translates to:
  /// **'For You'**
  String get homeFeedForYou;

  /// No description provided for @homeFeedFollowing.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get homeFeedFollowing;

  /// No description provided for @homeFollowingEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No recipes or posts from followed cooks yet'**
  String get homeFollowingEmptyTitle;

  /// No description provided for @homeFollowingEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Follow home cooks and creators to see their recipes and posts here.'**
  String get homeFollowingEmptySubtitle;

  /// No description provided for @homeFollowingGuestSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to follow creators and friends and see what they are cooking.'**
  String get homeFollowingGuestSubtitle;

  /// No description provided for @homeFollowingDiscoverAction.
  ///
  /// In en, this message translates to:
  /// **'Explore For You'**
  String get homeFollowingDiscoverAction;

  /// No description provided for @homePlatesSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Cook Log & Friends\' Plates'**
  String get homePlatesSectionTitle;

  /// No description provided for @showMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get showMore;

  /// No description provided for @showLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get showLess;

  /// No description provided for @seeTranslation.
  ///
  /// In en, this message translates to:
  /// **'See translation'**
  String get seeTranslation;

  /// No description provided for @seeOriginal.
  ///
  /// In en, this message translates to:
  /// **'See original'**
  String get seeOriginal;

  /// No description provided for @translatingText.
  ///
  /// In en, this message translates to:
  /// **'Translating...'**
  String get translatingText;

  /// No description provided for @importFromPhoto.
  ///
  /// In en, this message translates to:
  /// **'From photo'**
  String get importFromPhoto;

  /// No description provided for @repostRecipeAction.
  ///
  /// In en, this message translates to:
  /// **'Repost'**
  String get repostRecipeAction;

  /// No description provided for @quoteWithPlateAction.
  ///
  /// In en, this message translates to:
  /// **'Quote in a Post'**
  String get quoteWithPlateAction;

  /// No description provided for @sharePlateAction.
  ///
  /// In en, this message translates to:
  /// **'Share post'**
  String get sharePlateAction;

  /// No description provided for @plateAddPhotos.
  ///
  /// In en, this message translates to:
  /// **'Add photos (optional)'**
  String get plateAddPhotos;

  /// No description provided for @plateEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Post'**
  String get plateEditTitle;

  /// No description provided for @plateRatingsAndPlates.
  ///
  /// In en, this message translates to:
  /// **'Posts & Ratings'**
  String get plateRatingsAndPlates;

  /// No description provided for @noPlatesYet.
  ///
  /// In en, this message translates to:
  /// **'No posts or ratings yet'**
  String get noPlatesYet;

  /// No description provided for @beFirstToPostPlate.
  ///
  /// In en, this message translates to:
  /// **'Be the first to share a post or rating for this recipe.'**
  String get beFirstToPostPlate;

  /// No description provided for @homeFilterRecipes.
  ///
  /// In en, this message translates to:
  /// **'Recipes'**
  String get homeFilterRecipes;

  /// No description provided for @homeFilterPosts.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get homeFilterPosts;

  /// No description provided for @createNewPost.
  ///
  /// In en, this message translates to:
  /// **'New Post'**
  String get createNewPost;

  /// No description provided for @postComposerHint.
  ///
  /// In en, this message translates to:
  /// **'Ask for a recipe, share what you cooked, or post a tip...'**
  String get postComposerHint;

  /// No description provided for @postAttachRecipe.
  ///
  /// In en, this message translates to:
  /// **'Attach recipe'**
  String get postAttachRecipe;

  /// No description provided for @postAddRating.
  ///
  /// In en, this message translates to:
  /// **'Add star rating'**
  String get postAddRating;

  /// No description provided for @commentAttachRecipe.
  ///
  /// In en, this message translates to:
  /// **'Attach recipe'**
  String get commentAttachRecipe;

  /// No description provided for @commentAttachPhoto.
  ///
  /// In en, this message translates to:
  /// **'Attach photo'**
  String get commentAttachPhoto;

  /// No description provided for @repostPostSuccess.
  ///
  /// In en, this message translates to:
  /// **'Post reposted'**
  String get repostPostSuccess;

  /// No description provided for @savedPostsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No saved posts yet'**
  String get savedPostsEmptyTitle;

  /// No description provided for @savedPostsEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Bookmark posts and Q&A threads to find them here later.'**
  String get savedPostsEmptySubtitle;

  /// No description provided for @homeNudgeTodayPlan.
  ///
  /// In en, this message translates to:
  /// **'Planned today: {title}'**
  String homeNudgeTodayPlan(String title);

  /// No description provided for @homeNudgeExpiring.
  ///
  /// In en, this message translates to:
  /// **'{item} expires soon — cook it today'**
  String homeNudgeExpiring(String item);

  /// No description provided for @ingredientCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} ingredients'**
  String ingredientCountLabel(int count);

  /// No description provided for @removeFromSaved.
  ///
  /// In en, this message translates to:
  /// **'Remove from Saved'**
  String get removeFromSaved;

  /// No description provided for @saveToPhotos.
  ///
  /// In en, this message translates to:
  /// **'Save to Photos'**
  String get saveToPhotos;

  /// No description provided for @copyImage.
  ///
  /// In en, this message translates to:
  /// **'Copy Image'**
  String get copyImage;

  /// No description provided for @subscriptionStatusTrialing.
  ///
  /// In en, this message translates to:
  /// **'14-Day Plus Trial'**
  String get subscriptionStatusTrialing;

  /// No description provided for @trialDaysRemainingBadge.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Trial ends today} =1{1 day left in trial} other{{days} days left in trial}}'**
  String trialDaysRemainingBadge(int days);

  /// No description provided for @paywallTrialBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re on your 14-day Plus Reverse Trial'**
  String get paywallTrialBannerTitle;

  /// No description provided for @paywallTrialBannerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Ends today — upgrade to keep Plus benefits.} =1{1 day left — upgrade anytime to keep Plus.} other{{days} days left — upgrade anytime to keep Plus.}}'**
  String paywallTrialBannerSubtitle(int days);

  /// No description provided for @paywallKeepPlusCta.
  ///
  /// In en, this message translates to:
  /// **'Keep Plus after trial'**
  String get paywallKeepPlusCta;

  /// No description provided for @planHighlightPlusFairUse.
  ///
  /// In en, this message translates to:
  /// **'120 Sparks / mo · 25 / day'**
  String get planHighlightPlusFairUse;

  /// No description provided for @planHighlightProFairUse.
  ///
  /// In en, this message translates to:
  /// **'300 Sparks / mo · 50 / day'**
  String get planHighlightProFairUse;

  /// No description provided for @homeSavedLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Recipe Box'**
  String get homeSavedLibraryTitle;

  /// No description provided for @homeSavedLibrarySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Saved & imported private recipes, always ready'**
  String get homeSavedLibrarySubtitle;

  /// No description provided for @homeSavedLibraryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Save or import your first recipe or Paprika backup to keep it here.'**
  String get homeSavedLibraryEmpty;

  /// No description provided for @homeSocialSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Cook Log & Friends\' Plates'**
  String get homeSocialSectionTitle;

  /// No description provided for @repeatCookBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You cooked this once} other{You cooked this {count} times}}'**
  String repeatCookBannerTitle(int count);

  /// No description provided for @repeatCookLastTweakLabel.
  ///
  /// In en, this message translates to:
  /// **'Last tweak note: {note}'**
  String repeatCookLastTweakLabel(String note);

  /// No description provided for @repeatCookNoTweakNote.
  ///
  /// In en, this message translates to:
  /// **'No tweak note saved yet — log your next adjustment when cooking again.'**
  String get repeatCookNoTweakNote;

  /// No description provided for @repeatCookRatingLabel.
  ///
  /// In en, this message translates to:
  /// **'Your rating: {rating}/5'**
  String repeatCookRatingLabel(String rating);

  /// No description provided for @repeatCookLogAgainAction.
  ///
  /// In en, this message translates to:
  /// **'Log Cook'**
  String get repeatCookLogAgainAction;

  /// No description provided for @importBackupButton.
  ///
  /// In en, this message translates to:
  /// **'Import Paprika / JSON Backup (0 Sparks)'**
  String get importBackupButton;

  /// No description provided for @importBackupHint.
  ///
  /// In en, this message translates to:
  /// **'Deterministic import for .paprikarecipes, .paprikarecipe, or Slera JSON files — saved privately with zero Sparks.'**
  String get importBackupHint;

  /// No description provided for @importBackupSuccess.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 private recipe with 0 Sparks} other{Imported {count} private recipes with 0 Sparks}}'**
  String importBackupSuccess(int count);

  /// No description provided for @importBackupEmptyError.
  ///
  /// In en, this message translates to:
  /// **'No valid recipes were found in that backup file.'**
  String get importBackupEmptyError;

  /// No description provided for @exportLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'1-Tap Recipe Backup & Export (0 Sparks)'**
  String get exportLibraryTitle;

  /// No description provided for @exportLibrarySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Export your authored, saved, and private imported recipes as portable JSON or Markdown.'**
  String get exportLibrarySubtitle;

  /// No description provided for @exportAsJsonAction.
  ///
  /// In en, this message translates to:
  /// **'Export JSON'**
  String get exportAsJsonAction;

  /// No description provided for @exportAsMarkdownAction.
  ///
  /// In en, this message translates to:
  /// **'Export Markdown'**
  String get exportAsMarkdownAction;

  /// No description provided for @exportRecipeAction.
  ///
  /// In en, this message translates to:
  /// **'Export Recipe (JSON / MD)'**
  String get exportRecipeAction;

  /// No description provided for @exportEmptyLibraryError.
  ///
  /// In en, this message translates to:
  /// **'Add or save at least one recipe before exporting.'**
  String get exportEmptyLibraryError;

  /// No description provided for @exportSuccessToast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Prepared 1 recipe export} other{Prepared {count} recipes export}}'**
  String exportSuccessToast(int count);

  /// No description provided for @storeInstacartMultiItemDesc.
  ///
  /// In en, this message translates to:
  /// **'Multi-item Instacart recipe cart'**
  String get storeInstacartMultiItemDesc;

  /// No description provided for @shoppingCartOpeningMultiItem.
  ///
  /// In en, this message translates to:
  /// **'Opening {platform} with your full list'**
  String shoppingCartOpeningMultiItem(String platform);

  /// No description provided for @shoppingInStoreMode.
  ///
  /// In en, this message translates to:
  /// **'In-Store'**
  String get shoppingInStoreMode;

  /// No description provided for @shoppingInCartSection.
  ///
  /// In en, this message translates to:
  /// **'In Cart'**
  String get shoppingInCartSection;

  /// No description provided for @shoppingLogPriceShort.
  ///
  /// In en, this message translates to:
  /// **'+ Price'**
  String get shoppingLogPriceShort;

  /// No description provided for @shoppingCapturePriceAction.
  ///
  /// In en, this message translates to:
  /// **'Log actual price'**
  String get shoppingCapturePriceAction;

  /// No description provided for @shoppingActualPriceTitle.
  ///
  /// In en, this message translates to:
  /// **'Log Actual Price'**
  String get shoppingActualPriceTitle;

  /// No description provided for @shoppingActualPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Actual price paid'**
  String get shoppingActualPriceLabel;

  /// No description provided for @shoppingActualPriceInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid price above 0'**
  String get shoppingActualPriceInvalid;

  /// No description provided for @shoppingStoreNameOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Store name (optional)'**
  String get shoppingStoreNameOptionalLabel;

  /// No description provided for @shoppingStoreNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Trader Joe\'s, Superindo'**
  String get shoppingStoreNameHint;

  /// No description provided for @shoppingSaveAndCheckOff.
  ///
  /// In en, this message translates to:
  /// **'Save & Check Off'**
  String get shoppingSaveAndCheckOff;

  /// No description provided for @shoppingPriceCapturedToast.
  ///
  /// In en, this message translates to:
  /// **'Saved price and checked off {item}'**
  String shoppingPriceCapturedToast(String item);

  /// No description provided for @shareCookCardAction.
  ///
  /// In en, this message translates to:
  /// **'Share 9:16 Cook Card'**
  String get shareCookCardAction;

  /// No description provided for @cookCardPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Slera Cook Card'**
  String get cookCardPreviewTitle;

  /// No description provided for @cookCardShareStoryAction.
  ///
  /// In en, this message translates to:
  /// **'Share Story Card'**
  String get cookCardShareStoryAction;

  /// No description provided for @cookCardShareLinkAction.
  ///
  /// In en, this message translates to:
  /// **'Share Link'**
  String get cookCardShareLinkAction;

  /// No description provided for @cookCardPerServingCost.
  ///
  /// In en, this message translates to:
  /// **'{cost}/serving'**
  String cookCardPerServingCost(String cost);

  /// No description provided for @cookCardSavingsEstimate.
  ///
  /// In en, this message translates to:
  /// **'Est. {savings} saved vs. takeout'**
  String cookCardSavingsEstimate(String savings);

  /// No description provided for @cookCardRescuedIngredients.
  ///
  /// In en, this message translates to:
  /// **'Rescued from pantry'**
  String get cookCardRescuedIngredients;

  /// No description provided for @cookCardFooterTagline.
  ///
  /// In en, this message translates to:
  /// **'See it. Cook it.'**
  String get cookCardFooterTagline;

  /// No description provided for @cookCardExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not generate Cook Card image'**
  String get cookCardExportFailed;

  /// No description provided for @cookCardDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Cook Card downloaded'**
  String get cookCardDownloaded;

  /// No description provided for @kitchenSavingsTitle.
  ///
  /// In en, this message translates to:
  /// **'This Month in Your Kitchen'**
  String get kitchenSavingsTitle;

  /// No description provided for @kitchenSavingsEstimateBadge.
  ///
  /// In en, this message translates to:
  /// **'Estimate'**
  String get kitchenSavingsEstimateBadge;

  /// No description provided for @kitchenSavingsWithEstimate.
  ///
  /// In en, this message translates to:
  /// **'This month: {meals} meals cooked · {rescued} items rescued · Est. {savings} saved vs. delivery'**
  String kitchenSavingsWithEstimate(int meals, int rescued, String savings);

  /// No description provided for @kitchenSavingsNoPriceSummary.
  ///
  /// In en, this message translates to:
  /// **'This month: {meals} meals cooked · {rescued} items rescued'**
  String kitchenSavingsNoPriceSummary(int meals, int rescued);

  /// No description provided for @kitchenSavingsTapPricesHint.
  ///
  /// In en, this message translates to:
  /// **'Tap prices while shopping to estimate delivery savings.'**
  String get kitchenSavingsTapPricesHint;

  /// No description provided for @notePasteIngredients.
  ///
  /// In en, this message translates to:
  /// **'Note / Paste Ingredients'**
  String get notePasteIngredients;

  /// No description provided for @notePasteSteps.
  ///
  /// In en, this message translates to:
  /// **'Note / Paste Steps'**
  String get notePasteSteps;

  /// No description provided for @pasteNoteAction.
  ///
  /// In en, this message translates to:
  /// **'Paste / Note'**
  String get pasteNoteAction;

  /// No description provided for @addedIngredientsFromNotes.
  ///
  /// In en, this message translates to:
  /// **'Added {count} ingredients from notes'**
  String addedIngredientsFromNotes(int count);

  /// No description provided for @addedStepsFromNotes.
  ///
  /// In en, this message translates to:
  /// **'Added {count} steps from notes'**
  String addedStepsFromNotes(int count);

  /// No description provided for @saveToMyRecipes.
  ///
  /// In en, this message translates to:
  /// **'Save to My Recipes'**
  String get saveToMyRecipes;

  /// No description provided for @recipeSavedPrivately.
  ///
  /// In en, this message translates to:
  /// **'Recipe saved privately to your collection'**
  String get recipeSavedPrivately;

  /// No description provided for @deletePostConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Delete this post permanently? This cannot be undone.'**
  String get deletePostConfirmation;

  /// No description provided for @homeForYouEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No community recipes yet'**
  String get homeForYouEmptyTitle;

  /// No description provided for @homeForYouEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Import your first recipe from a link or paste notes to start cooking.'**
  String get homeForYouEmptySubtitle;

  /// No description provided for @guestPantryTitle.
  ///
  /// In en, this message translates to:
  /// **'Track Your Pantry'**
  String get guestPantryTitle;

  /// No description provided for @guestShoppingTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Shopping Lists'**
  String get guestShoppingTitle;

  /// No description provided for @guestActivityTitle.
  ///
  /// In en, this message translates to:
  /// **'Meal Plans & Cook Stats'**
  String get guestActivityTitle;

  /// No description provided for @guestChatTitle.
  ///
  /// In en, this message translates to:
  /// **'Cook Together in Chat'**
  String get guestChatTitle;

  /// No description provided for @guestProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Cooking Profile'**
  String get guestProfileTitle;

  /// No description provided for @exploreTags.
  ///
  /// In en, this message translates to:
  /// **'Explore Tags'**
  String get exploreTags;

  /// No description provided for @quickActionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get quickActionsTitle;

  /// No description provided for @pantryReadySummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Pantry Ready'**
  String get pantryReadySummaryTitle;

  /// No description provided for @pantryReadySummarySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Filter feed by ingredients you already have'**
  String get pantryReadySummarySubtitle;

  /// No description provided for @kitchenSearchShort.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get kitchenSearchShort;

  /// No description provided for @kitchenAddShort.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get kitchenAddShort;

  /// No description provided for @kitchenAiChefShort.
  ///
  /// In en, this message translates to:
  /// **'AI Chef'**
  String get kitchenAiChefShort;

  /// No description provided for @kitchenToolsShort.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get kitchenToolsShort;

  /// No description provided for @chatSelectConversationTitle.
  ///
  /// In en, this message translates to:
  /// **'Select a conversation'**
  String get chatSelectConversationTitle;

  /// No description provided for @chatSelectConversationBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a chat on the left or start a new message.'**
  String get chatSelectConversationBody;

  /// No description provided for @landingNavHowItWorks.
  ///
  /// In en, this message translates to:
  /// **'How it works'**
  String get landingNavHowItWorks;

  /// No description provided for @landingNavKitchen.
  ///
  /// In en, this message translates to:
  /// **'Kitchen'**
  String get landingNavKitchen;

  /// No description provided for @landingNavPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get landingNavPrivacy;

  /// No description provided for @landingToggleTheme.
  ///
  /// In en, this message translates to:
  /// **'Toggle light or dark appearance'**
  String get landingToggleTheme;

  /// No description provided for @landingHeroLine1.
  ///
  /// In en, this message translates to:
  /// **'Save recipes from anywhere, match your pantry, and cook step by step.'**
  String get landingHeroLine1;

  /// No description provided for @landingHeroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Import web recipes free via Schema.org or Paprika, check what is already in your kitchen, build a missing-item grocery list with regional cost estimates, and cook ad-free with timers and household sync.'**
  String get landingHeroSubtitle;

  /// No description provided for @landingHeroTrust.
  ///
  /// In en, this message translates to:
  /// **'Browse as guest without an account · 14-day Plus Reverse Trial · No credit card needed'**
  String get landingHeroTrust;

  /// No description provided for @landingStageModeCapture.
  ///
  /// In en, this message translates to:
  /// **'Capture'**
  String get landingStageModeCapture;

  /// No description provided for @landingStageModePantry.
  ///
  /// In en, this message translates to:
  /// **'Pantry'**
  String get landingStageModePantry;

  /// No description provided for @landingStageModeCook.
  ///
  /// In en, this message translates to:
  /// **'Cook'**
  String get landingStageModeCook;

  /// No description provided for @landingLedgerKicker.
  ///
  /// In en, this message translates to:
  /// **'The Kitchen Loop'**
  String get landingLedgerKicker;

  /// No description provided for @landingLedgerTitle.
  ///
  /// In en, this message translates to:
  /// **'Four practical steps from finding a recipe to putting dinner away.'**
  String get landingLedgerTitle;

  /// No description provided for @landingLedgerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Built for real home kitchens—with partial stock, dietary checks, and full recipe portability.'**
  String get landingLedgerSubtitle;

  /// No description provided for @landingLedger1Title.
  ///
  /// In en, this message translates to:
  /// **'Capture recipes without lock-in'**
  String get landingLedger1Title;

  /// No description provided for @landingLedger1Body.
  ///
  /// In en, this message translates to:
  /// **'Import Schema.org web links, Paprika archives, or JSON backups at 0 Sparks, translate any recipe free, export your whole library to JSON or Markdown anytime, or parse videos, photos, and raw text with AI.'**
  String get landingLedger1Body;

  /// No description provided for @landingLedger2Title.
  ///
  /// In en, this message translates to:
  /// **'Pantry tracking that admits uncertainty'**
  String get landingLedger2Title;

  /// No description provided for @landingLedger2Body.
  ///
  /// In en, this message translates to:
  /// **'Fill your kitchen via onboarding staples, free voice capture, text paste, barcode scan, manual entry, or receipt OCR—showing freshness alerts, stock confidence, and allergy warnings before you cook.'**
  String get landingLedger2Body;

  /// No description provided for @landingLedger3Title.
  ///
  /// In en, this message translates to:
  /// **'Missing-item shopping & regional costing'**
  String get landingLedger3Title;

  /// No description provided for @landingLedger3Body.
  ///
  /// In en, this message translates to:
  /// **'Generate deduplicated grocery lists from planned meals, see estimates anchored to your own past prices first, export to clipboard or regional stores, and move bought groceries straight into pantry.'**
  String get landingLedger3Body;

  /// No description provided for @landingLedger4Title.
  ///
  /// In en, this message translates to:
  /// **'Ad-free Guided Cook Mode & household sync'**
  String get landingLedger4Title;

  /// No description provided for @landingLedger4Body.
  ///
  /// In en, this message translates to:
  /// **'Cook with step video embeds, timers, voice commands, Metric/Imperial scaling, repeat-cook tweak notes, pantry deduction review with Undo, Plates cook log, and shared household pantry, shopping, calendar, and recipe chat.'**
  String get landingLedger4Body;

  /// No description provided for @landingSparksKicker.
  ///
  /// In en, this message translates to:
  /// **'Transparent Slera Sparks'**
  String get landingSparksKicker;

  /// No description provided for @landingSparksTitle.
  ///
  /// In en, this message translates to:
  /// **'Core kitchen memory stays at 0 Sparks.'**
  String get landingSparksTitle;

  /// No description provided for @landingSparksSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sparks only meter heavy generative parsing—never holding your saved recipes, backups, or cooking mode hostage.'**
  String get landingSparksSubtitle;

  /// No description provided for @landingSparksFreeHeader.
  ///
  /// In en, this message translates to:
  /// **'Always 0 Sparks (Free forever)'**
  String get landingSparksFreeHeader;

  /// No description provided for @landingSparksFreeItems.
  ///
  /// In en, this message translates to:
  /// **'Manual recipes · Schema.org web import · Paprika & JSON import · 1-tap JSON/Markdown export · Recipe translation · Voice, barcode & manual pantry · Shopping lists · Ad-free Guided Cook Mode'**
  String get landingSparksFreeItems;

  /// No description provided for @landingSparksPaidHeader.
  ///
  /// In en, this message translates to:
  /// **'1–2 Sparks (AI parsing & OCR)'**
  String get landingSparksPaidHeader;

  /// No description provided for @landingSparksPaidItems.
  ///
  /// In en, this message translates to:
  /// **'1 Spark: unstructured web/text/photo import, receipt OCR, dietary adaptation, price estimate, pantry meal suggestions, taste rescue · 2 Sparks: TikTok/Reels/Shorts video import'**
  String get landingSparksPaidItems;

  /// No description provided for @landingTierFreeTitle.
  ///
  /// In en, this message translates to:
  /// **'Free + 14-day Plus Reverse Trial'**
  String get landingTierFreeTitle;

  /// No description provided for @landingTierFreeBody.
  ///
  /// In en, this message translates to:
  /// **'1 account · 1 kitchen · 15 monthly Sparks (5/day guardrail). Eligible new accounts start with 14 days of Plus automatically—no card required.'**
  String get landingTierFreeBody;

  /// No description provided for @landingTierPlusTitle.
  ///
  /// In en, this message translates to:
  /// **'Slera Plus'**
  String get landingTierPlusTitle;

  /// No description provided for @landingTierPlusBody.
  ///
  /// In en, this message translates to:
  /// **'2 accounts · 1 shared kitchen · 120 pooled monthly Sparks (25/day guardrail) · unlimited offline recipe cache · ad-free.'**
  String get landingTierPlusBody;

  /// No description provided for @landingTierProTitle.
  ///
  /// In en, this message translates to:
  /// **'Slera Pro'**
  String get landingTierProTitle;

  /// No description provided for @landingTierProBody.
  ///
  /// In en, this message translates to:
  /// **'6 accounts · 2 shared kitchens · 300 pooled monthly Sparks (50/day guardrail) · multi-cook household coordination · ad-free.'**
  String get landingTierProBody;

  /// No description provided for @landingTrustKicker.
  ///
  /// In en, this message translates to:
  /// **'Trust & Portability'**
  String get landingTrustKicker;

  /// No description provided for @landingTrustTitle.
  ///
  /// In en, this message translates to:
  /// **'You review every change before it touches your kitchen.'**
  String get landingTrustTitle;

  /// No description provided for @landingTrustPoint1.
  ///
  /// In en, this message translates to:
  /// **'AI and receipt OCR always show uncertainty and ask for review before changing pantry stock.'**
  String get landingTrustPoint1;

  /// No description provided for @landingTrustPoint2.
  ///
  /// In en, this message translates to:
  /// **'Allergy, dietary, and prohibition warnings appear as clear safety checks without spending Sparks.'**
  String get landingTrustPoint2;

  /// No description provided for @landingTrustPoint3.
  ///
  /// In en, this message translates to:
  /// **'Household pantry, shopping, and calendars stay private—public profiles never expose private email addresses.'**
  String get landingTrustPoint3;

  /// No description provided for @landingTrustPoint4.
  ///
  /// In en, this message translates to:
  /// **'Back up and export your entire recipe library in JSON or Markdown in one tap.'**
  String get landingTrustPoint4;

  /// No description provided for @landingClosingKicker.
  ///
  /// In en, this message translates to:
  /// **'Built for your kitchen'**
  String get landingClosingKicker;

  /// No description provided for @landingClosingTitle.
  ///
  /// In en, this message translates to:
  /// **'Your recipes, pantry, and table—under one roof.'**
  String get landingClosingTitle;

  /// No description provided for @landingClosingBody.
  ///
  /// In en, this message translates to:
  /// **'Start free with 15 monthly Sparks and a 14-day Plus Reverse Trial—no credit card required, and full JSON or Markdown backup anytime.'**
  String get landingClosingBody;

  /// No description provided for @landingClosingCta.
  ///
  /// In en, this message translates to:
  /// **'Create free account'**
  String get landingClosingCta;

  /// No description provided for @landingFaqKicker.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get landingFaqKicker;

  /// No description provided for @landingFaqTitle.
  ///
  /// In en, this message translates to:
  /// **'Frequently asked questions.'**
  String get landingFaqTitle;

  /// No description provided for @landingFaq1Q.
  ///
  /// In en, this message translates to:
  /// **'Can I try Slera before creating an account?'**
  String get landingFaq1Q;

  /// No description provided for @landingFaq1A.
  ///
  /// In en, this message translates to:
  /// **'Yes. Choose Browse as Guest to explore recipes, check ingredient breakdowns, and open Guided Cook Mode immediately without signing up.'**
  String get landingFaq1A;

  /// No description provided for @landingFaq2Q.
  ///
  /// In en, this message translates to:
  /// **'What happens after the 14-day Plus Reverse Trial ends?'**
  String get landingFaq2Q;

  /// No description provided for @landingFaq2A.
  ///
  /// In en, this message translates to:
  /// **'Nothing is billed because no card is requested. Your account moves cleanly to Free, keeping all saved recipes, pantry lists, shopping lists, Guided Cook Mode, and 15 monthly Sparks.'**
  String get landingFaq2A;

  /// No description provided for @landingFaq3Q.
  ///
  /// In en, this message translates to:
  /// **'Why are some imports 0 Sparks while others cost 1–2 Sparks?'**
  String get landingFaq3Q;

  /// No description provided for @landingFaq3A.
  ///
  /// In en, this message translates to:
  /// **'Structured Schema.org websites, Paprika files, translations, and exports run deterministically without generative AI calls, so they always cost 0 Sparks. Sparks only cover unstructured AI parsing, receipt OCR, and video extraction.'**
  String get landingFaq3A;

  /// No description provided for @landingFaq4Q.
  ///
  /// In en, this message translates to:
  /// **'How does household sharing work?'**
  String get landingFaq4Q;

  /// No description provided for @landingFaq4A.
  ///
  /// In en, this message translates to:
  /// **'Plus (up to 2 accounts) and Pro (up to 6 accounts) share a live kitchen pantry, shopping list, cooking calendar, scoped recipe-sharing chat, and pooled monthly Sparks.'**
  String get landingFaq4A;

  /// No description provided for @authReqMinLength.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get authReqMinLength;

  /// No description provided for @authReqUppercase.
  ///
  /// In en, this message translates to:
  /// **'Uppercase letter (A-Z)'**
  String get authReqUppercase;

  /// No description provided for @authReqNumber.
  ///
  /// In en, this message translates to:
  /// **'Number (0-9)'**
  String get authReqNumber;

  /// No description provided for @authReqSymbol.
  ///
  /// In en, this message translates to:
  /// **'Special symbol (@#\$...)'**
  String get authReqSymbol;

  /// No description provided for @authPasswordsMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords match'**
  String get authPasswordsMatch;

  /// No description provided for @authPasswordsMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get authPasswordsMismatch;

  /// No description provided for @authTermsAndWord.
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get authTermsAndWord;

  /// No description provided for @expiryExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get expiryExpired;

  /// No description provided for @expiryToday.
  ///
  /// In en, this message translates to:
  /// **'Expires Today'**
  String get expiryToday;

  /// No description provided for @expiryTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Expires Tomorrow'**
  String get expiryTomorrow;

  /// No description provided for @expiryInDays.
  ///
  /// In en, this message translates to:
  /// **'Expires in {days} days'**
  String expiryInDays(int days);

  /// No description provided for @priceFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get priceFree;

  /// No description provided for @perServingShort.
  ///
  /// In en, this message translates to:
  /// **'serv'**
  String get perServingShort;

  /// No description provided for @guestBannerShort.
  ///
  /// In en, this message translates to:
  /// **'Guest · 1 AI preview'**
  String get guestBannerShort;

  /// No description provided for @guestBannerFull.
  ///
  /// In en, this message translates to:
  /// **'Guest Session · 1 free AI preview included'**
  String get guestBannerFull;

  /// No description provided for @guestSaveProgressCta.
  ///
  /// In en, this message translates to:
  /// **'Save / Sign Up'**
  String get guestSaveProgressCta;

  /// No description provided for @guestUpgradeTitleBanner.
  ///
  /// In en, this message translates to:
  /// **'Save your progress'**
  String get guestUpgradeTitleBanner;

  /// No description provided for @guestUpgradeTitleLimit.
  ///
  /// In en, this message translates to:
  /// **'Guest AI preview used'**
  String get guestUpgradeTitleLimit;

  /// No description provided for @guestUpgradeTitleDisabled.
  ///
  /// In en, this message translates to:
  /// **'Create a free account'**
  String get guestUpgradeTitleDisabled;

  /// No description provided for @guestUpgradeTitleConflict.
  ///
  /// In en, this message translates to:
  /// **'Account already exists'**
  String get guestUpgradeTitleConflict;

  /// No description provided for @guestUpgradeBodyBanner.
  ///
  /// In en, this message translates to:
  /// **'Sign up free with Google or Email to keep your saved recipes and pantry items permanently.'**
  String get guestUpgradeBodyBanner;

  /// No description provided for @guestUpgradeBodyLimit.
  ///
  /// In en, this message translates to:
  /// **'You have used your 1 free guest AI preview. Sign up for free to keep all your saved recipes and pantry data with zero data loss.'**
  String get guestUpgradeBodyLimit;

  /// No description provided for @guestUpgradeBodyDisabled.
  ///
  /// In en, this message translates to:
  /// **'Guest AI preview is temporarily unavailable. Create a free account to continue.'**
  String get guestUpgradeBodyDisabled;

  /// No description provided for @guestUpgradeBodyConflict.
  ///
  /// In en, this message translates to:
  /// **'This account already exists in Slera. Choose whether to merge your guest recipes and data into it, sign in without merging, or use a different email.'**
  String get guestUpgradeBodyConflict;

  /// No description provided for @guestUpgradeContinueGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get guestUpgradeContinueGoogle;

  /// No description provided for @guestUpgradePasswordHint.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get guestUpgradePasswordHint;

  /// No description provided for @guestUpgradeSubmitCreate.
  ///
  /// In en, this message translates to:
  /// **'Sign up & keep my data'**
  String get guestUpgradeSubmitCreate;

  /// No description provided for @guestUpgradeSubmitSignin.
  ///
  /// In en, this message translates to:
  /// **'Sign in & merge guest data'**
  String get guestUpgradeSubmitSignin;

  /// No description provided for @guestConflictMerge.
  ///
  /// In en, this message translates to:
  /// **'Sign in & merge guest data'**
  String get guestConflictMerge;

  /// No description provided for @guestConflictSwitch.
  ///
  /// In en, this message translates to:
  /// **'Sign in without merging'**
  String get guestConflictSwitch;

  /// No description provided for @guestConflictCancel.
  ///
  /// In en, this message translates to:
  /// **'Use a different email / Cancel'**
  String get guestConflictCancel;

  /// No description provided for @guestAccountCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Guest Session Active'**
  String get guestAccountCardTitle;

  /// No description provided for @guestAccountCardBody.
  ///
  /// In en, this message translates to:
  /// **'Link Google or Email & Password to save your recipes, pantry, and lists permanently.'**
  String get guestAccountCardBody;

  /// No description provided for @guestLogoutWarning.
  ///
  /// In en, this message translates to:
  /// **'Signing out of an unlinked guest session will lose access to your unsaved data on this device. Continue?'**
  String get guestLogoutWarning;

  /// No description provided for @guestNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get guestNotNow;

  /// No description provided for @guestInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get guestInvalidEmail;

  /// No description provided for @guestWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Use a password of at least 8 characters.'**
  String get guestWeakPassword;

  /// No description provided for @imageContextCopyImage.
  ///
  /// In en, this message translates to:
  /// **'Copy image'**
  String get imageContextCopyImage;

  /// No description provided for @imageContextCopyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy image link'**
  String get imageContextCopyLink;

  /// No description provided for @imageContextOpenTab.
  ///
  /// In en, this message translates to:
  /// **'Open image in new tab'**
  String get imageContextOpenTab;

  /// No description provided for @imageCopiedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Image copied'**
  String get imageCopiedSuccess;

  /// No description provided for @imageLinkCopiedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Image link copied'**
  String get imageLinkCopiedSuccess;

  /// No description provided for @slugNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get slugNotFoundTitle;

  /// No description provided for @slugNotFoundSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find that user or recipe.'**
  String get slugNotFoundSubtitle;

  /// No description provided for @backToHome.
  ///
  /// In en, this message translates to:
  /// **'Back to Home'**
  String get backToHome;

  /// No description provided for @guestMergeOnSignInLabel.
  ///
  /// In en, this message translates to:
  /// **'Merge my guest session data into this account'**
  String get guestMergeOnSignInLabel;

  /// No description provided for @navigationMenu.
  ///
  /// In en, this message translates to:
  /// **'Navigation menu'**
  String get navigationMenu;

  /// No description provided for @continueAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue as Guest'**
  String get continueAsGuest;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en': return AppLocalizationsEn();
    case 'id': return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}
