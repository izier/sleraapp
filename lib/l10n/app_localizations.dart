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
  /// **'Bumbu'**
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

  /// No description provided for @cookingMode.
  ///
  /// In en, this message translates to:
  /// **'Cooking Mode'**
  String get cookingMode;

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

  /// No description provided for @recipeTitle.
  ///
  /// In en, this message translates to:
  /// **'Recipe Title'**
  String get recipeTitle;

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

  /// No description provided for @recipeBasics.
  ///
  /// In en, this message translates to:
  /// **'Recipe basics'**
  String get recipeBasics;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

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
  /// **'Add items manually or seed a simple essentials list for the next cook.'**
  String get shoppingEmptyMessage;

  /// No description provided for @shoppingAddEssentials.
  ///
  /// In en, this message translates to:
  /// **'Add essentials'**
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
  /// **'Out'**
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
  /// **'Make BUMBU yours'**
  String get personalizationTitleOnboarding;

  /// No description provided for @personalizationSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get personalizationSkip;

  /// No description provided for @personalizationIntro.
  ///
  /// In en, this message translates to:
  /// **'Tell BUMBU what fits your kitchen so recipes, shopping, and feed picks avoid the wrong ingredients.'**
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
  /// **'Paste TikTok/IG link or recipe text...'**
  String get pasteLinkOrText;

  /// No description provided for @aiParsedResult.
  ///
  /// In en, this message translates to:
  /// **'AI Parsed Result'**
  String get aiParsedResult;

  /// No description provided for @importToCommunity.
  ///
  /// In en, this message translates to:
  /// **'Import to Bumbu Community'**
  String get importToCommunity;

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
  /// **'BUMBU checks existing source links first, then parses in the background.'**
  String get recipeImportHint;

  /// No description provided for @checkingExistingRecipe.
  ///
  /// In en, this message translates to:
  /// **'Checking whether this recipe is already in BUMBU...'**
  String get checkingExistingRecipe;

  /// No description provided for @parsingInBackground.
  ///
  /// In en, this message translates to:
  /// **'Parsing in the background. You can minimize this and keep using BUMBU.'**
  String get parsingInBackground;

  /// No description provided for @existingRecipeFound.
  ///
  /// In en, this message translates to:
  /// **'This source was already imported'**
  String get existingRecipeFound;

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
