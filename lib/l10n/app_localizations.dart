import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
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
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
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
  /// **'Logout'**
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
  /// **'A public policy link is not connected yet; current data boundaries are listed below.'**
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
  /// **'Plus is for frequent solo or couple cooking.'**
  String get billingPlusPromise;

  /// No description provided for @billingProPromise.
  ///
  /// In en, this message translates to:
  /// **'Pro is for coordinated households.'**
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
  /// **'Household data: shared pantry, shopping, plans, member access, and pooled credits.'**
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

  /// No description provided for @emailOrUsernameLogin.
  ///
  /// In en, this message translates to:
  /// **'Email or username'**
  String get emailOrUsernameLogin;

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
  /// **'Added {count} missing ingredients to your shopping list.'**
  String shoppingRecipeIngredientsAdded(Object count);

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
  /// **'Let SLERA speak during hands-free cooking.'**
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
  /// **'Say something like \"add two eggs\" or \"500 grams chicken\".'**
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
  /// **'Smart'**
  String get smart;

  /// No description provided for @smartHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 500g chicken'**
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
  /// **'Save to collection'**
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
  /// **'Saved to collection'**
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
  /// **'Make SLERA yours'**
  String get personalizationTitleOnboarding;

  /// No description provided for @personalizationSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get personalizationSkip;

  /// No description provided for @personalizationIntro.
  ///
  /// In en, this message translates to:
  /// **'Tell SLERA what fits your kitchen so recipes, shopping, and feed picks avoid the wrong ingredients.'**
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

  /// No description provided for @quantityDisplayTitle.
  ///
  /// In en, this message translates to:
  /// **'How should SLERA show quantities?'**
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
  /// **'{monthly} monthly credits'**
  String planOptionCredits(Object monthly);

  /// No description provided for @planOptionDaily.
  ///
  /// In en, this message translates to:
  /// **'{daily} daily guardrail'**
  String planOptionDaily(Object daily);

  /// No description provided for @planOptionAccounts.
  ///
  /// In en, this message translates to:
  /// **'{count} account(s)'**
  String planOptionAccounts(Object count);

  /// No description provided for @planOptionKitchens.
  ///
  /// In en, this message translates to:
  /// **'{count} kitchen(s)'**
  String planOptionKitchens(Object count);

  /// No description provided for @planOptionPooled.
  ///
  /// In en, this message translates to:
  /// **'Shared kitchen credits'**
  String get planOptionPooled;

  /// No description provided for @planOptionSolo.
  ///
  /// In en, this message translates to:
  /// **'Single account credits'**
  String get planOptionSolo;

  /// No description provided for @recipeParser.
  ///
  /// In en, this message translates to:
  /// **'Recipe Parser'**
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
  /// **'SLERA checks existing source links first, then parses supported recipe pages in the background.'**
  String get recipeImportHint;

  /// No description provided for @checkingExistingRecipe.
  ///
  /// In en, this message translates to:
  /// **'Checking whether this recipe is already in SLERA...'**
  String get checkingExistingRecipe;

  /// No description provided for @parsingInBackground.
  ///
  /// In en, this message translates to:
  /// **'Parsing in the background. You can minimize this and keep using SLERA.'**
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
  /// **'by {author}'**
  String byAuthor(Object author);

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

  /// No description provided for @chatAddToPantry.
  ///
  /// In en, this message translates to:
  /// **'Add to My Pantry'**
  String get chatAddToPantry;

  /// No description provided for @chatAddToShopping.
  ///
  /// In en, this message translates to:
  /// **'Add to My Shopping List'**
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
  /// **'Checking AI credits...'**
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
  /// **'Not enough AI credits for this action.'**
  String get aiCreditsInsufficient;

  /// No description provided for @aiCreditsDailyGuardrail.
  ///
  /// In en, this message translates to:
  /// **'Today\'s AI safety limit has been reached. Try again tomorrow.'**
  String get aiCreditsDailyGuardrail;

  /// No description provided for @aiCreditsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'AI credits are temporarily unavailable. Please try again soon.'**
  String get aiCreditsUnavailable;

  /// No description provided for @aiCreditConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Use AI credits?'**
  String get aiCreditConfirmTitle;

  /// No description provided for @aiCreditConfirmSummary.
  ///
  /// In en, this message translates to:
  /// **'Slera checks saved results first. If AI is needed for {action}, this uses {cost} credit.'**
  String aiCreditConfirmSummary(Object action, Object cost);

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
  /// **'{cost} credit'**
  String aiCreditConfirmCostLabel(Object cost);

  /// No description provided for @aiCreditConfirmUse.
  ///
  /// In en, this message translates to:
  /// **'Use {cost} credit'**
  String aiCreditConfirmUse(Object cost);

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
  /// **'Why this: {pricedCount} priced, {missingCount} missing · {scope} · confidence floor {confidencePercent}%'**
  String recipeCostTrustLine(Object confidencePercent, Object missingCount, Object pricedCount, Object scope);

  /// No description provided for @recipeCostMissingPrices.
  ///
  /// In en, this message translates to:
  /// **'{count} ingredient prices missing'**
  String recipeCostMissingPrices(Object count);

  /// No description provided for @recipeCostGenerateCreditHint.
  ///
  /// In en, this message translates to:
  /// **'Uses {cost} AI credit for national estimates'**
  String recipeCostGenerateCreditHint(Object cost);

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
  /// **'User blocked.'**
  String get userBlocked;

  /// No description provided for @unblockUser.
  ///
  /// In en, this message translates to:
  /// **'Unblock User'**
  String get unblockUser;

  /// No description provided for @userUnblocked.
  ///
  /// In en, this message translates to:
  /// **'User unblocked.'**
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
  /// **'AI credits'**
  String get aiCreditMeterTitle;

  /// No description provided for @aiCreditMeterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly credits, daily guardrails, and shared kitchen usage.'**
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
  /// **'{remaining} of {total} monthly credits left'**
  String aiCreditMonthlyRemaining(Object remaining, Object total);

  /// No description provided for @aiCreditDailyRemaining.
  ///
  /// In en, this message translates to:
  /// **'{remaining} of {total} daily guardrail left'**
  String aiCreditDailyRemaining(Object remaining, Object total);

  /// No description provided for @aiCreditResetDate.
  ///
  /// In en, this message translates to:
  /// **'Monthly credits reset on {date}.'**
  String aiCreditResetDate(Object date);

  /// No description provided for @aiCreditResetUtcNote.
  ///
  /// In en, this message translates to:
  /// **'Slera follows the backend UTC reset window; the time above is shown in your local time.'**
  String get aiCreditResetUtcNote;

  /// No description provided for @aiCreditPooled.
  ///
  /// In en, this message translates to:
  /// **'Plus and Pro credits are pooled across the shared kitchen.'**
  String get aiCreditPooled;

  /// No description provided for @aiCreditSolo.
  ///
  /// In en, this message translates to:
  /// **'Credits are reserved for this account.'**
  String get aiCreditSolo;

  /// No description provided for @aiCreditCostsTitle.
  ///
  /// In en, this message translates to:
  /// **'Typical costs'**
  String get aiCreditCostsTitle;

  /// No description provided for @aiCreditCostSummary.
  ///
  /// In en, this message translates to:
  /// **'Text, web imports, receipts, adaptations, and price estimates cost {basicCost} credit. Video and social imports cost {videoCost} credits.'**
  String aiCreditCostSummary(Object basicCost, Object videoCost);

  /// No description provided for @aiCreditUpgradeCta.
  ///
  /// In en, this message translates to:
  /// **'View plan options'**
  String get aiCreditUpgradeCta;

  /// No description provided for @aiCreditUsageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Credit usage could not be loaded right now.'**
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
  /// **'Accepted points can be redeemed for bonus AI credits after validation and anti-abuse checks are enabled.'**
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
  /// **'Keep stock of what you have at home. Reduce kitchen waste and cook with what\'s available.'**
  String get landingStepPantryDesc;

  /// No description provided for @landingStepShoppingTitle.
  ///
  /// In en, this message translates to:
  /// **'3. Auto-Generate List'**
  String get landingStepShoppingTitle;

  /// No description provided for @landingStepShoppingDesc.
  ///
  /// In en, this message translates to:
  /// **'Automatically compile a smart shopping list based on the gaps between your recipes and pantry.'**
  String get landingStepShoppingDesc;

  /// No description provided for @landingStepCookingTitle.
  ///
  /// In en, this message translates to:
  /// **'4. Hands-Free Cooking'**
  String get landingStepCookingTitle;

  /// No description provided for @landingStepCookingDesc.
  ///
  /// In en, this message translates to:
  /// **'Follow step-by-step guides using voice commands. Change steps and timers without touching the screen.'**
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
  /// **'Search Bites...'**
  String get searchBites;

  /// No description provided for @searchSavedBites.
  ///
  /// In en, this message translates to:
  /// **'Search saved bites...'**
  String get searchSavedBites;

  /// No description provided for @searchCollections.
  ///
  /// In en, this message translates to:
  /// **'Search collections...'**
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
  /// **'New Collection'**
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
  /// **'Collections'**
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
