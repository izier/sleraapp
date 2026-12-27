// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Slera';

  @override
  String get motto => 'Your kitchen. Your flow.';

  @override
  String get home => 'Home';

  @override
  String get kitchen => 'Kitchen';

  @override
  String get activity => 'Activity';

  @override
  String get chat => 'Chat';

  @override
  String get profile => 'Profile';

  @override
  String get discovery => 'Discovery';

  @override
  String get social => 'Social';

  @override
  String get recipes => 'Recipes';

  @override
  String get pantry => 'Pantry';

  @override
  String get shopping => 'Shopping';

  @override
  String get cooking => 'Cooking';

  @override
  String get personalization => 'Personalization';

  @override
  String get getStarted => 'Get Started';

  @override
  String get createANewAccount => 'Join our community of food lovers.';

  @override
  String get logInToYourAccount => 'Welcome back! Let\'s get cooking.';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get login => 'Login';

  @override
  String get createAccount => 'Create Account';

  @override
  String get orContinueWith => 'or continue with';

  @override
  String get alreadyHaveAnAccount => 'Already part of the family? Log in';

  @override
  String get dontHaveAnAccount => 'New here? Create an account';

  @override
  String get errorInvalidEmail => 'That doesn\'t look like a valid email address.';

  @override
  String get errorWrongPassword => 'The password you entered is incorrect.';

  @override
  String get errorUserNotFound => 'We couldn\'t find an account with that email or username.';

  @override
  String get errorEmailAlreadyUsed => 'An account with this email already exists.';

  @override
  String get errorWeakPassword => 'Your password should be at least 6 characters long.';

  @override
  String get errorNetwork => 'Connection error. Please check your internet.';

  @override
  String get errorCancelled => 'Sign-in was cancelled.';

  @override
  String get errorPopupClosed => 'The sign-in window was closed.';

  @override
  String get errorUnknown => 'Something went wrong on our end. Please try again.';

  @override
  String get errorEmailEmpty => 'Please enter your email.';

  @override
  String get errorPasswordEmpty => 'Please enter your password.';

  @override
  String get errorInvalidCredential => 'The email or password you entered is incorrect.';

  @override
  String get errorRequiresRecentLogin => 'This operation is sensitive and requires recent authentication. Please log in again to delete your account.';

  @override
  String get recipeTitle => 'Recipe Title';

  @override
  String get recipeTitleHint => 'e.g. Grandma\'s Secret Pasta';

  @override
  String get recipe => 'Recipe';

  @override
  String get createRecipe => 'Create Recipe';

  @override
  String get editRecipe => 'Edit recipe';

  @override
  String get deleteRecipe => 'Delete recipe';

  @override
  String get deleteRecipeConfirmation => 'Are you sure you want to delete this recipe?';

  @override
  String get delete => 'Delete';

  @override
  String get recipeDeleted => 'Recipe deleted';

  @override
  String inspiredBy(String recipeTitle) {
    return 'Inspired by $recipeTitle';
  }

  @override
  String get openRecipeDetail => 'Open recipe detail';

  @override
  String get recipeId => 'Recipe ID';

  @override
  String get description => 'Description';

  @override
  String get descriptionHint => 'A short story or tip about this dish...';

  @override
  String get servings => 'Servings';

  @override
  String get ingredients => 'Ingredients';

  @override
  String get ingredientName => 'Ingredient name';

  @override
  String get ingredientNameHint => 'e.g. Chicken breast';

  @override
  String get quantity => 'Quantity';

  @override
  String get unit => 'Unit';

  @override
  String get unitGram => 'g';

  @override
  String get unitKilogram => 'kg';

  @override
  String get unitMilliliter => 'ml';

  @override
  String get unitLiter => 'l';

  @override
  String get unitPiece => 'pcs';

  @override
  String get unitTablespoon => 'tbsp';

  @override
  String get unitTeaspoon => 'tsp';

  @override
  String get unitCup => 'cup';

  @override
  String get unitPound => 'lb';

  @override
  String get unitOunce => 'oz';

  @override
  String get unitOns => 'ons';

  @override
  String get unitPint => 'pt';

  @override
  String get unitQuart => 'qt';

  @override
  String get unitGallon => 'gal';

  @override
  String get unitPinch => 'pinch';

  @override
  String get unitDash => 'dash';

  @override
  String get unitHandful => 'handful';

  @override
  String get unitClove => 'clove';

  @override
  String get unitBunch => 'bunch';

  @override
  String get unitPack => 'pack';

  @override
  String get unitCan => 'can';

  @override
  String get unitJar => 'jar';

  @override
  String get unitBottle => 'bottle';

  @override
  String get unitSlice => 'slice';

  @override
  String get unitButir => 'butir';

  @override
  String get unitSiung => 'siung';

  @override
  String get unitIkat => 'ikat';

  @override
  String get unitBungkus => 'bungkus';

  @override
  String get unitPotong => 'potong';

  @override
  String get unitKaleng => 'kaleng';

  @override
  String get unitBotol => 'botol';

  @override
  String get unitCubit => 'cubit';

  @override
  String get unitGenggam => 'genggam';

  @override
  String get steps => 'Steps';

  @override
  String get instruction => 'Instruction';

  @override
  String get durationSeconds => 'Duration (seconds)';

  @override
  String get secondsShort => 'sec';

  @override
  String get addIngredient => 'Add ingredient';

  @override
  String get addStep => 'Add step';

  @override
  String get saveRecipe => 'Save recipe';

  @override
  String get cancel => 'Cancel';

  @override
  String get remove => 'Remove';

  @override
  String get removeIngredient => 'Remove ingredient';

  @override
  String get removeStep => 'Remove step';

  @override
  String batchReviewItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items ready for review',
      one: '1 item ready for review',
      zero: 'No items ready for review',
    );
    return '$_temp0';
  }

  @override
  String get batchReviewAddAction => 'Add';

  @override
  String get batchReviewRemoveAction => 'Remove';

  @override
  String get batchReviewReady => 'Ready';

  @override
  String get batchReviewNeedsReview => 'Review';

  @override
  String get batchReviewSourceVoice => 'Voice';

  @override
  String get noIngredients => 'No ingredients yet';

  @override
  String get noSteps => 'No steps yet';

  @override
  String get notAuthenticated => 'Not authenticated';

  @override
  String get recipeSaved => 'Recipe saved';

  @override
  String get recipeUpdated => 'Recipe updated';

  @override
  String get editIngredient => 'Edit ingredient';

  @override
  String get editStep => 'Edit step';

  @override
  String get saveIngredient => 'Save ingredient';

  @override
  String get saveStep => 'Save step';

  @override
  String get menu => 'Menu';

  @override
  String get logout => 'Log Out';

  @override
  String get settings => 'Settings';

  @override
  String get accountSettingsTitle => 'Account';

  @override
  String get preferencesSettingsTitle => 'Preferences';

  @override
  String get privacySafetySettingsTitle => 'Privacy & safety';

  @override
  String get billingPlansSettingsTitle => 'Billing & plans';

  @override
  String get settingsSharedKitchen => 'Shared kitchen';

  @override
  String get settingsEmailVerified => 'Verified email';

  @override
  String get settingsNotificationSubtitle => 'Inbox, unread counts, and notification actions';

  @override
  String get settingsPrivacySubtitle => 'Blocked users, reports, and data boundaries';

  @override
  String get settingsBillingSubtitle => 'Plan status and billing provider state';

  @override
  String get blockedUsers => 'Blocked users';

  @override
  String get blockedUsersSubtitle => 'Blocked accounts are hidden from community surfaces.';

  @override
  String blockedUsersCount(Object count) {
    return '$count blocked';
  }

  @override
  String get reports => 'Reports';

  @override
  String get reportsSubtitle => 'Reports you send are saved for moderation review.';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get privacyPolicySubtitle => 'View how Slera handles your public profile and private kitchen data.';

  @override
  String get privacyRulesSummary => 'Your public profile, private kitchen data, and household data use separate access rules.';

  @override
  String get notificationSettingsSubtitle => 'Open your notification inbox and notification actions.';

  @override
  String get notificationSettingsFutureControls => 'Device push preference switches are not connected yet; inbox actions above are live.';

  @override
  String notificationActivityUnread(Object count) {
    return '$count activity unread';
  }

  @override
  String notificationChatUnread(Object count) {
    return '$count chat unread';
  }

  @override
  String get notificationOpenInbox => 'Open notification inbox';

  @override
  String get notificationMarkActivityRead => 'Mark activity read';

  @override
  String get notificationMarkChatRead => 'Mark chat read';

  @override
  String get notificationClearActivity => 'Clear activity notifications';

  @override
  String get billingPlanStatus => 'Plan status';

  @override
  String get billingCurrentPlan => 'Current plan';

  @override
  String get billingPlanComparison => 'Plan comparison';

  @override
  String get billingPlanIncluded => 'Included now';

  @override
  String get billingFreePromise => 'Free keeps the core kitchen loop usable.';

  @override
  String get billingPlusPromise => 'Plus gives solo cooks and couples plenty of daily AI and shared kitchen sync.';

  @override
  String get billingProPromise => 'Pro gives larger households more monthly Sparks and up to 2 kitchens.';

  @override
  String get settingsDataBoundaries => 'Data boundaries';

  @override
  String get settingsPublicProfileBoundary => 'Public profile: username, display name, avatar, bio, public recipes, and social counts.';

  @override
  String get settingsPrivateKitchenBoundary => 'Private kitchen: pantry, shopping, receipt, cooking, and preference data.';

  @override
  String get settingsHouseholdBoundary => 'Household data: shared pantry, shopping, plans, member access, and shared Sparks.';

  @override
  String get settingsOpenAccountControls => 'Open account controls';

  @override
  String get settingsOpenPublicProfile => 'Open public profile';

  @override
  String get language => 'Language';

  @override
  String get theme => 'Theme';

  @override
  String get systemTheme => 'System';

  @override
  String get lightTheme => 'Light';

  @override
  String get darkTheme => 'Dark';

  @override
  String get english => 'English';

  @override
  String get indonesian => 'Indonesian';

  @override
  String get searchLoadedRecipes => 'Explore a world of flavors by searching recipes.';

  @override
  String get noRecipesFound => 'No recipes found matching your search.';

  @override
  String get tryAnotherSearchOrAddRecipe => 'Try a different keyword or create your own recipe to share!';

  @override
  String get couldNotLoadRecipes => 'We couldn\'t fetch recipes right now.';

  @override
  String get couldNotLoadYourRecipes => 'Could not load your recipes';

  @override
  String get tryAgain => 'Try again';

  @override
  String get loadTenMore => 'Load 10 more';

  @override
  String get pullUpToLoadTenMore => 'Pull up to load 10 more';

  @override
  String get allCaughtUp => 'You\'re all caught up on the latest!';

  @override
  String get yourRecipesWillAppearHere => 'Your culinary masterpieces will show up here.';

  @override
  String get profileNoRecipesYetTitle => 'Ready to share your first recipe?';

  @override
  String get profileNoRecipesYetBody => 'You haven\'t shared any recipes yet. Start your journey by adding your first creation!';

  @override
  String get loadingRecipes => 'Loading recipes';

  @override
  String get servingCountOne => '1 serving';

  @override
  String servingCountOther(Object count) {
    return '$count servings';
  }

  @override
  String get itemCountOne => '1 item';

  @override
  String itemCountOther(Object count) {
    return '$count items';
  }

  @override
  String get ingredientCountOne => '1 ingredient';

  @override
  String ingredientCountOther(Object count) {
    return '$count ingredients';
  }

  @override
  String get secondCountOne => '1 sec';

  @override
  String secondCountOther(Object count) {
    return '$count sec';
  }

  @override
  String get minuteCountOne => '1 min';

  @override
  String minuteCountOther(Object count) {
    return '$count min';
  }

  @override
  String get hourCountOne => '1 hr';

  @override
  String hourCountOther(Object count) {
    return '$count hr';
  }

  @override
  String get dayCountOne => '1 day';

  @override
  String dayCountOther(Object count) {
    return '$count days';
  }

  @override
  String get edit => 'Edit';

  @override
  String get searchForRecipe => 'Search for recipe';

  @override
  String get errorEmptyTitle => 'Give your recipe a catchy title!';

  @override
  String get errorEmptyIngredientName => 'What\'s the name of this ingredient?';

  @override
  String get errorInvalidQuantity => 'Please enter a valid amount.';

  @override
  String get errorEmptyInstruction => 'Don\'t forget the instructions for this step!';

  @override
  String get errorInvalidDuration => 'How long does this step take?';

  @override
  String get errorEmptyIngredients => 'Your recipe needs at least one ingredient.';

  @override
  String get errorEmptySteps => 'Your recipe needs at least one step.';

  @override
  String get loading => 'Loading...';

  @override
  String get errorSomethingWentWrong => 'Something went wrong';

  @override
  String get username => 'Username';

  @override
  String get claimUsernameTitle => 'Choose your Slera username';

  @override
  String get claimUsernameSubtitle => 'This is how other cooks find and recognize you.';

  @override
  String get displayName => 'Display name';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get errorPasswordMismatch => 'Passwords do not match.';

  @override
  String get errorUsernameMinLength => 'Username must be at least 3 characters.';

  @override
  String get errorUsernameAlreadyUsed => 'That username is already taken.';

  @override
  String get searchTitle => 'Search';

  @override
  String get searchPeopleAndRecipes => 'Discover foodies and trending recipes.';

  @override
  String get tabAccounts => 'Creators';

  @override
  String get tabRecipes => 'Recipes';

  @override
  String get follow => 'Follow';

  @override
  String get following => 'Following';

  @override
  String get statRecipes => 'Recipes';

  @override
  String get statFollowers => 'Followers';

  @override
  String get followerCountOne => '1 follower';

  @override
  String followerCountOther(Object count) {
    return '$count followers';
  }

  @override
  String get statFollowing => 'Following';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get save => 'Save';

  @override
  String get profileUpdated => 'Profile updated';

  @override
  String get featureComingSoon => 'Coming soon';

  @override
  String get loadingApp => 'Loading';

  @override
  String get brandGoogle => 'Google';

  @override
  String get brandApple => 'Apple';

  @override
  String get noSearchResults => 'No creators found.';

  @override
  String get publicProfileNoRecipes => 'This creator hasn\'t shared any recipes yet.';

  @override
  String get publicProfileNoRecipesDetail => 'Follow them to stay updated when they post their first masterpiece!';

  @override
  String get searchCreatorsEngage => 'Discover new creators and fellow foodies.';

  @override
  String get searchRecipesEngage => 'Find your next favorite meal or explore trending flavors.';

  @override
  String get searchPermissionDenied => 'You do not have permission to load these results. Sign in again and retry.';

  @override
  String get searchOfflineMessage => 'You appear to be offline. Check your connection and retry.';

  @override
  String get searchIndexPreparing => 'Search is preparing its index. Try again in a moment.';

  @override
  String get searchPartialFailureTitle => 'Some results could not load';

  @override
  String get searchPartialFailureMessage => 'The results already shown are safe to browse. Retry to continue loading.';

  @override
  String get addMissingToShoppingTooltip => 'Add missing ingredients to shopping';

  @override
  String get shoppingRecipeAlreadyCovered => 'Nice, your pantry and shopping list already cover this recipe.';

  @override
  String shoppingRecipeIngredientsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count missing ingredients to your shopping list.',
      one: 'Added 1 missing ingredient to your shopping list.',
    );
    return '$_temp0';
  }

  @override
  String shoppingAddMissingIngredientsPrompt(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count missing ingredients to your shopping list.',
      one: 'Add 1 missing ingredient to your shopping list.',
    );
    return '$_temp0';
  }

  @override
  String shoppingRecipeCoverage(Object quantity) {
    return 'Covers $quantity';
  }

  @override
  String shoppingBoughtAddedToPantry(Object name) {
    return '$name is stocked in your pantry now.';
  }

  @override
  String get shoppingQuickAddTitle => 'Quick add';

  @override
  String get shoppingItemHint => 'Ingredient';

  @override
  String get shoppingQuantityHint => 'Qty';

  @override
  String get shoppingAddItem => 'Add item';

  @override
  String get shoppingEmptyTitle => 'Start a grocery run';

  @override
  String get shoppingEmptyMessage => 'Build your list from recipe ingredients, add items manually, or let Slera suggest what this kitchen may need next.';

  @override
  String get shoppingAddEssentials => 'Suggest restock';

  @override
  String get shoppingToBuy => 'To buy';

  @override
  String get shoppingDone => 'Done';

  @override
  String shoppingRemainingCount(Object count) {
    return '$count left to buy';
  }

  @override
  String get shoppingStatusToBuy => 'To buy';

  @override
  String get shoppingStatusBought => 'Bought';

  @override
  String get shoppingPutAwayBought => 'Put away bought';

  @override
  String get shoppingPutAwayHint => 'Bought items go to your pantry only when you put them away.';

  @override
  String shoppingBoughtClearedToPantry(Object count) {
    return '$count bought items moved to pantry.';
  }

  @override
  String shoppingBoughtPartiallyClearedToPantry(Object kept, Object moved) {
    return '$moved bought items moved to pantry. $kept items stayed in your shopping list so you can retry.';
  }

  @override
  String get shoppingPutAwayFailedBadge => 'Retry put away';

  @override
  String get pantryInStock => 'In stock';

  @override
  String get pantryMightBeOut => 'Might be out';

  @override
  String get pantrySmartAddHint => 'e.g. 500 g yogurt, 2 cups flour…';

  @override
  String get pantryQuickAddTitle => 'Quick add';

  @override
  String get pantryAddItem => 'Add to pantry';

  @override
  String get pantryStatusReady => 'Ready';

  @override
  String get pantryStatusUnsure => 'Unsure';

  @override
  String get pantryStatusOut => 'Out of Stock';

  @override
  String get pantryConfirmAvailability => 'Confirm availability';

  @override
  String pantryUnsureSubtitle(Object amount) {
    return 'Might be in stock ($amount)';
  }

  @override
  String get pantryExpiringSoon => 'Expiring soon';

  @override
  String get pantryShelfLifeDays => 'Shelf Life (Days)';

  @override
  String get pantryShelfLifeHint => 'e.g. 7';

  @override
  String get requiredHardware => 'Required Hardware';

  @override
  String missingHardwareWarning(Object hardware) {
    return 'You are missing some required hardware: $hardware';
  }

  @override
  String get pantryGroupBy => 'Group by';

  @override
  String get pantryGroupStatus => 'Status';

  @override
  String get pantryGroupCategory => 'Category';

  @override
  String get pantryGroupStorage => 'Storage';

  @override
  String get categoryProduce => 'Produce';

  @override
  String get categoryProtein => 'Protein';

  @override
  String get categoryPantry => 'Pantry';

  @override
  String get categoryDairy => 'Dairy';

  @override
  String get categoryFrozen => 'Frozen';

  @override
  String get categoryBeverages => 'Beverages';

  @override
  String get categoryOther => 'Other';

  @override
  String get storagePantry => 'Pantry';

  @override
  String get storageFridge => 'Fridge';

  @override
  String get storageFrozen => 'Frozen';

  @override
  String get storageDry => 'Dry';

  @override
  String get storageOther => 'Other';

  @override
  String pantrySummary(Object ready, Object total, Object unsure) {
    return '$total pantry items - $ready ready - $unsure unsure';
  }

  @override
  String get pantryAddSheetTitle => 'Add to pantry';

  @override
  String get pantryItemAdded => 'Added to pantry';

  @override
  String get pantryScanComingSoon => 'Scanning is coming soon';

  @override
  String get pantryEmptyTitle => 'Stock your pantry';

  @override
  String get pantryEmptyMessage => 'Add ingredients you keep at home so Slera can track what is ready, what might be low, and what belongs on your shopping list.';

  @override
  String get pantryEmptyInStock => 'Add something above to track what you have on hand.';

  @override
  String get pantryEmptyUncertain => 'When we are less sure, items will show up here.';

  @override
  String get pantryEmptyOut => 'Items you are out of will appear here.';

  @override
  String get dismissAlarm => 'Dismiss Alarm';

  @override
  String get cancelCooking => 'Cancel Cooking?';

  @override
  String get cancelCookingProgressLost => 'Your current progress will be lost.';

  @override
  String get cookingHandsFreeMode => 'Hands-free mode';

  @override
  String get cookingLargeTypeMode => 'Large type mode';

  @override
  String get cookingShowIngredients => 'Ingredients';

  @override
  String get cookingPauseTimers => 'Pause timers';

  @override
  String get cookingResumeTimers => 'Resume timers';

  @override
  String get voiceControlPermissionDenied => 'Mic blocked. Tap to allow in Settings.';

  @override
  String get voiceControlInitializing => 'Preparing voice control...';

  @override
  String get voiceControlListening => 'Listening for kitchen commands';

  @override
  String get voiceControlTapToResume => 'Voice paused. Tap to resume.';

  @override
  String get voiceGuideSettingsTitle => 'Voice guide';

  @override
  String get voiceGuideSettingsSubtitle => 'Spoken cooking steps, confirmations, timers, and language';

  @override
  String get voiceGuideEnabled => 'Voice guide';

  @override
  String get voiceGuideEnabledSubtitle => 'Let Slera speak during hands-free cooking.';

  @override
  String get voiceAutoReadNextStep => 'Auto-read next step';

  @override
  String get voiceAutoReadNextStepSubtitle => 'Read the new step after next or previous commands.';

  @override
  String get voiceConfirmActions => 'Confirm actions aloud';

  @override
  String get voiceConfirmActionsSubtitle => 'Speak short confirmations for drawer and recovery commands.';

  @override
  String get voiceTimerAnnouncements => 'Timer announcements';

  @override
  String get voiceTimerAnnouncementsSubtitle => 'Speak timer starts, pauses, stops, remaining time, and added time.';

  @override
  String get voiceGuideLanguage => 'Voice language';

  @override
  String get voiceGuideLanguageApp => 'App';

  @override
  String get voiceGuideSpeechRate => 'Speech rate';

  @override
  String voiceGuideSpeechRateValue(String rate) {
    return '${rate}x';
  }

  @override
  String get voiceItemTitle => 'Add by voice';

  @override
  String get voiceItemListening => 'Listening for an item...';

  @override
  String get voiceItemTapToStart => 'Tap the mic and say one pantry or shopping item.';

  @override
  String get voiceItemTranscriptLabel => 'Heard';

  @override
  String get voiceItemEmptyTranscript => 'Say something like \"two eggs\" or \"500 grams chicken\".';

  @override
  String get voiceItemReview => 'Review item';

  @override
  String get voiceItemTryAgain => 'Try again';

  @override
  String get voiceItemPermissionDenied => 'Microphone is blocked. Enable it in Settings to add items by voice.';

  @override
  String get voiceItemUnavailable => 'Voice recognition is not available right now.';

  @override
  String voiceItemExample(Object example) {
    return 'Example: $example';
  }

  @override
  String voiceItemAddCount(Object count) {
    return 'Add $count';
  }

  @override
  String get confirm => 'Confirm';

  @override
  String get portionSize => 'Portion size';

  @override
  String get notes => 'Notes';

  @override
  String get recipeNotes => 'Recipe notes';

  @override
  String get detailed => 'Detailed';

  @override
  String get smart => 'Simple';

  @override
  String get smartHint => 'e.g. 500g chicken, or one item per line';

  @override
  String get recipeBasics => 'Recipe basics';

  @override
  String get tagsAndCategories => 'Tags & Categories';

  @override
  String get addTag => 'Add tag';

  @override
  String get clearDraft => 'Clear draft';

  @override
  String get upload => 'Upload';

  @override
  String get allIngredientsInStock => 'All ingredients in stock';

  @override
  String get pantryOnly => 'Pantry Only';

  @override
  String get zeroSpend => 'Zero Spend';

  @override
  String get pantryOnlyDescription => 'Show recipes you can cook with what you already have';

  @override
  String get filterReadyToCook => 'Ready to Cook';

  @override
  String get filterMissingOneOrTwo => 'Missing 1-2 items';

  @override
  String get readyToCook => 'Ready to cook';

  @override
  String get recipeTrustCreator => 'Creator recipe';

  @override
  String get recipeTrustImported => 'Imported source';

  @override
  String get recipeTrustAiVariation => 'AI variation';

  @override
  String get recipeTrustSourceLinked => 'Source linked';

  @override
  String get recipeTrustPublic => 'Public recipe';

  @override
  String get inStock => 'In Stock';

  @override
  String get ingredientNote => 'Note';

  @override
  String get ingredientNoteHint => 'e.g. finely chopped';

  @override
  String get portionSizeHint => 'e.g. 250g / bowl';

  @override
  String get recipeNotesHint => 'Any special instructions or variations...';

  @override
  String get tagHint => 'e.g. Budget, Quick';

  @override
  String get finish => 'Finish';

  @override
  String get back => 'Back';

  @override
  String get nextStep => 'Next Step';

  @override
  String get enjoyYourMeal => 'Enjoy your meal!';

  @override
  String get addTimer => 'Add timer';

  @override
  String get addImage => 'Add image';

  @override
  String get addPhoto => 'Add photo';

  @override
  String get minutes => 'minutes';

  @override
  String get customTimer => 'Custom timer';

  @override
  String get stepVideoUrl => 'Step video URL';

  @override
  String get likes => 'Likes';

  @override
  String get comments => 'Comments';

  @override
  String get share => 'Share';

  @override
  String get saveToCollection => 'Save to list';

  @override
  String get addToPlan => 'Add to plan';

  @override
  String get planToCook => 'Plan to cook';

  @override
  String get cookingPlans => 'Cooking Plans';

  @override
  String get activeCooking => 'Active cooking';

  @override
  String get cookAsap => 'Cook ASAP';

  @override
  String get planned => 'Planned';

  @override
  String get plan => 'Plan';

  @override
  String get calendar => 'Calendar';

  @override
  String get history => 'History';

  @override
  String get notifications => 'Notifications';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get lastWeek => 'Last week';

  @override
  String get longTimeAgo => 'A long time ago';

  @override
  String get activityStatsThisMonth => 'This month';

  @override
  String get activityStatsShoppingSpend => 'Shopping spend';

  @override
  String get activityStatsCookingCost => 'Cooking cost';

  @override
  String get activityStatsCooked => 'Cooked';

  @override
  String activityStatsCookedCount(Object count) {
    return '$count cooked';
  }

  @override
  String get activityStatsAverageServing => 'Avg / serving';

  @override
  String get activityStatsNoPriceData => 'No price yet';

  @override
  String activityStatsMissingPrices(Object count) {
    return '$count ingredient prices still missing from cooked recipes.';
  }

  @override
  String get shoppingHistory => 'Shopping History';

  @override
  String get cookingHistory => 'Cooking History';

  @override
  String get noSavedRecipes => 'No saved recipes yet';

  @override
  String get savedRecipes => 'Saved Recipes';

  @override
  String get noPlansYet => 'No plans yet';

  @override
  String get noPlansYetMessage => 'Plan recipes you want to cook soon and Slera will keep them organized by active cooking, ASAP, and planned meals.';

  @override
  String get noHistoryYet => 'No history yet';

  @override
  String get noHistoryYetMessage => 'Completed shopping trips and cooking sessions will appear here, so you can revisit what you bought or cooked before.';

  @override
  String get customServings => 'Custom...';

  @override
  String get enterServings => 'Enter number of servings';

  @override
  String viewOriginalOn(Object source) {
    return 'View original on $source';
  }

  @override
  String get personalizeWithAi => 'Personalize with AI';

  @override
  String get customGoal => 'Custom goal...';

  @override
  String get enterCustomGoal => 'What do you want to change?';

  @override
  String get lowerCalorie => 'Lower calorie';

  @override
  String get budgetFriendly => 'Budget friendly';

  @override
  String get halalVersion => 'Halal version';

  @override
  String get veganVersion => 'Vegan version';

  @override
  String get variations => 'Variations';

  @override
  String get addAComment => 'Add a comment...';

  @override
  String get post => 'Post';

  @override
  String get noCommentsYet => 'No comments yet';

  @override
  String replyingTo(Object name) {
    return 'Replying to $name';
  }

  @override
  String get hideReplies => 'Hide replies';

  @override
  String viewCountReplies(Object count) {
    return 'View $count replies';
  }

  @override
  String get justNow => 'Just now';

  @override
  String minuteShort(Object count) {
    return '${count}m';
  }

  @override
  String hourShort(Object count) {
    return '${count}h';
  }

  @override
  String dayShort(Object count) {
    return '${count}d';
  }

  @override
  String get reply => 'Reply';

  @override
  String get like => 'Like';

  @override
  String get noFollowersYet => 'No followers yet';

  @override
  String get noFollowingYet => 'No following yet';

  @override
  String get userHasNoFollowers => 'This user hasn\'t been followed by anyone yet.';

  @override
  String get userFollowsNoOne => 'This user hasn\'t followed anyone yet.';

  @override
  String get missingIngredients => 'Missing ingredients';

  @override
  String get movedToActiveCooking => 'Moved to Active Cooking';

  @override
  String get addedToMealPlan => 'Added to meal plan';

  @override
  String get markedAsCookAsap => 'Marked as Cook ASAP';

  @override
  String get removedFromPlan => 'Removed from plan';

  @override
  String get removedFromSaved => 'Removed from saved';

  @override
  String get savedToCollection => 'Saved to list';

  @override
  String get finishCooking => 'Finish cooking';

  @override
  String get cookingFinished => 'Cooking finished! Recipe moved to history.';

  @override
  String get leftoversSaveTitle => 'Save leftovers?';

  @override
  String get leftoversSaveMessage => 'Add leftovers to pantry with a 2-day fridge reminder.';

  @override
  String get leftoversNone => 'No leftovers';

  @override
  String get leftoversSaveFailed => 'Could not save leftovers. Add them from Pantry when you are ready.';

  @override
  String get tapToView => 'Tap to view';

  @override
  String get listAnd => 'and';

  @override
  String get listMore => 'more';

  @override
  String get pantryRecommendationMatch => 'Pantry match';

  @override
  String get pantryRecommendationReady => 'Ready from pantry.';

  @override
  String get pantryRecommendationConfirmMatches => 'Some pantry matches need confirmation.';

  @override
  String get pantryRecommendationHiddenVegan => 'Hidden for vegan preference';

  @override
  String get pantryRecommendationHiddenVegetarian => 'Hidden for vegetarian preference';

  @override
  String pantryRecommendationConfidenceWarning(Object confidencePercent, Object name) {
    return 'Check $name; pantry confidence is $confidencePercent%.';
  }

  @override
  String pantryRecommendationBudgetWarning(Object currency) {
    return 'Missing ingredients may exceed the $currency budget target.';
  }

  @override
  String pantryRecommendationUsesSoon(Object ingredients) {
    return 'Uses $ingredients, which should be cooked soon.';
  }

  @override
  String pantryRecommendationNeedsIngredients(Object count) {
    return 'Needs $count ingredient(s) before cooking.';
  }

  @override
  String pantryRecommendationMissingCost(Object amount, Object currency) {
    return 'Missing ingredients are estimated at $currency $amount.';
  }

  @override
  String pantryRecommendationMatchesIngredients(Object count) {
    return 'Matches $count pantry ingredient(s).';
  }

  @override
  String pantryRecommendationContainsAllergy(Object allergy) {
    return 'Contains allergy: $allergy';
  }

  @override
  String pantryRecommendationConflictsFoodRule(Object prohibition) {
    return 'Conflicts with food rule: $prohibition';
  }

  @override
  String get cookingDeductionTitle => 'Confirm Ingredients Used';

  @override
  String get cookingDeductionMessage => 'Adjust what you actually used to keep your pantry accurate.';

  @override
  String get cookingDeductionUsed => 'Used';

  @override
  String get cookingDeductionSkip => 'Skip pantry update';

  @override
  String get undo => 'Undo';

  @override
  String get pantryChangesRestored => 'Pantry changes restored.';

  @override
  String get pantryUpdateConflict => 'This pantry item changed on another device. Review the latest stock and try again.';

  @override
  String get shoppingUpdateConflict => 'Your shopping list changed on another device. Review the latest list and try again.';

  @override
  String get groupByRecipe => 'Group by recipe';

  @override
  String get makeHalal => 'Make it halal';

  @override
  String get alternativeIngredient => 'Alternative ingredient';

  @override
  String servingsScaled(Object count) {
    return 'Scaled for $count servings';
  }

  @override
  String servingsScaledFrom(Object count) {
    return 'scaled from $count';
  }

  @override
  String get personalizationLoadError => 'Could not load your kitchen profile.';

  @override
  String get personalizationTitleSettings => 'Personalization';

  @override
  String get personalizationTitleOnboarding => 'Make Slera yours';

  @override
  String get personalizationSkip => 'Skip';

  @override
  String get personalizationIntro => 'Tell Slera what fits your kitchen so recipes, shopping, and feed picks avoid the wrong ingredients.';

  @override
  String get personalizationEatingStyle => 'Eating style';

  @override
  String get personalizationFoodProhibitions => 'Food prohibitions';

  @override
  String get personalizationAllergies => 'Allergies';

  @override
  String get personalizationFavoriteLanes => 'Favorite lanes';

  @override
  String get personalizationCookingConfidence => 'Cooking confidence';

  @override
  String get personalizationShoppingBudget => 'Shopping budget';

  @override
  String get favoriteStaples => 'Favorite staples';

  @override
  String get essentialShoppingItems => 'Essential shopping items';

  @override
  String get dislikedIngredients => 'Disliked ingredients';

  @override
  String get personalizationStapleLabel => 'Your kitchen staple';

  @override
  String get personalizationSaveChanges => 'Save changes';

  @override
  String get personalizationStartCooking => 'Start cooking';

  @override
  String onboardingStepProgress(Object current, Object total) {
    return 'Step $current of $total';
  }

  @override
  String get continueAction => 'Continue';

  @override
  String get complete => 'Complete';

  @override
  String personalizationSaveFailed(Object error) {
    return 'Failed to save: $error';
  }

  @override
  String personalizationSkipFailed(Object error) {
    return 'Failed to skip: $error';
  }

  @override
  String get personalizationRegionTitle => 'Where do you live?';

  @override
  String get personalizationRegionSubtitle => 'This auto-sets your currency, unit system, and local staples.';

  @override
  String get personalizationCityTitle => 'City or Municipality';

  @override
  String get personalizationCitySubtitle => 'Enables hyper-local ingredient prices and market intelligence.';

  @override
  String get personalizationCityCustomHint => 'Type custom city or district...';

  @override
  String get personalizationDetailedLocationTitle => 'Detailed Location (Optional)';

  @override
  String get personalizationDetailedLocationSubtitle => 'District, subdistrict, or address for precise local market intelligence.';

  @override
  String get personalizationDistrictLabel => 'District / Kecamatan';

  @override
  String get personalizationDistrictHint => 'e.g. Kebayoran Baru, Gubeng, Brooklyn';

  @override
  String get personalizationSubdistrictLabel => 'Subdistrict / Kelurahan';

  @override
  String get personalizationSubdistrictHint => 'e.g. Gandaria Utara, Baratajaya';

  @override
  String get personalizationAddressLabel => 'Street / Venue Address';

  @override
  String get personalizationAddressHint => 'e.g. Jl. Senopati No. 12, Apt 4B';

  @override
  String get quantityDisplayTitle => 'How should Slera show quantities?';

  @override
  String get quantityDisplaySubtitle => 'Choose the style that feels easiest while cooking.';

  @override
  String get quantityDisplayFraction => 'Fractions (1 1/2 cups)';

  @override
  String get quantityDisplayDecimal => 'Decimals (1.50 cups)';

  @override
  String get regionIndonesia => 'Indonesia';

  @override
  String get regionUsa => 'USA';

  @override
  String get regionUk => 'UK';

  @override
  String get regionEurope => 'Europe';

  @override
  String get regionAustralia => 'Australia';

  @override
  String get regionJapan => 'Japan';

  @override
  String get regionKorea => 'Korea';

  @override
  String get regionMexico => 'Mexico';

  @override
  String get regionIndia => 'India';

  @override
  String get regionOther => 'Other';

  @override
  String get householdSizeTitle => 'Household size';

  @override
  String get householdSizeSubtitle => 'Slera uses this to auto-scale recipe portions.';

  @override
  String get personSingular => 'Person';

  @override
  String get personPlural => 'People';

  @override
  String get hardwareTitle => 'Kitchen hardware';

  @override
  String get hardwareSubtitle => 'Recipes requiring missing gear will be deprioritized or adapted.';

  @override
  String get hardwareCustomHint => 'Add custom hardware';

  @override
  String get shoppingHabitsTitle => 'Shopping habits';

  @override
  String get shoppingHabitsSubtitle => 'How do you usually get your groceries?';

  @override
  String get dietaryCustomHint => 'Add custom eating style';

  @override
  String get restrictionsTitle => 'Restrictions';

  @override
  String get restrictionsSubtitle => 'What should Slera never show you?';

  @override
  String get prohibitions => 'Prohibitions';

  @override
  String get prohibitionsSubtitle => 'Which ingredients should Slera avoid for you?';

  @override
  String get allergies => 'Allergies';

  @override
  String get allergiesSubtitle => 'Which allergies should Slera watch for?';

  @override
  String get prohibitionCustomHint => 'Add other prohibition';

  @override
  String get allergyCustomHint => 'Add other allergy';

  @override
  String get cuisineGoalsTitle => 'Flavors and goals';

  @override
  String get cuisineGoalsSubtitle => 'Tell us what you love and what you want to achieve.';

  @override
  String get favoriteCuisines => 'Favorite cuisines';

  @override
  String get favoriteCuisinesSubtitle => 'Which cuisines should shape your recommendations?';

  @override
  String get primaryGoals => 'Primary goals';

  @override
  String get primaryGoalsSubtitle => 'What do you want Slera to help with most?';

  @override
  String get cuisineCustomHint => 'Add other cuisine';

  @override
  String get mealFocusTitle => 'Meal focus';

  @override
  String get mealFocusSubtitle => 'Which meals do you cook most often?';

  @override
  String verificationInstruction(Object email) {
    return 'Please check $email and click the verification link to continue.';
  }

  @override
  String get verificationCheckingStatus => 'Checking status...';

  @override
  String get verificationWaitingStatus => 'Waiting for verification...';

  @override
  String get checkVerificationStatus => 'Check verification status';

  @override
  String resendEmailCountdown(Object seconds) {
    return 'Resend email in ${seconds}s';
  }

  @override
  String get resendVerificationEmail => 'Resend verification email';

  @override
  String get authLoginSubtitle => 'Enter your details and get back to your kitchen.';

  @override
  String get authRegisterSubtitle => 'Create your Slera profile and start cooking with AI.';

  @override
  String get planOptionsTitle => 'Available plans';

  @override
  String planOptionCredits(Object monthly) {
    return '$monthly monthly Sparks';
  }

  @override
  String planOptionDaily(Object daily) {
    return '$daily daily limit';
  }

  @override
  String planOptionAccounts(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count accounts',
      one: '$count account',
    );
    return '$_temp0';
  }

  @override
  String planOptionKitchens(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kitchens',
      one: '$count kitchen',
    );
    return '$_temp0';
  }

  @override
  String get planOptionPooled => 'Shared kitchen Sparks';

  @override
  String get planOptionSolo => 'Single account Sparks';

  @override
  String get recipeParser => 'Import Recipe';

  @override
  String get magicAiParser => 'Magic AI Parser';

  @override
  String get pasteLinkOrText => 'Paste a recipe link...';

  @override
  String get aiParsedResult => 'AI Parsed Result';

  @override
  String get importToCommunity => 'Import to Slera Community';

  @override
  String get errorRecipeEvidenceMissing => 'Slera could not read enough recipe evidence from this URL. Try another recipe link.';

  @override
  String get errorLinkUnavailable => 'This recipe link is not supported yet. Try another recipe URL.';

  @override
  String get errorRecipeUrlRequired => 'Paste only one recipe URL to import.';

  @override
  String get errorNoRecipeContent => 'No recipe content found at this link. Make sure it points to a recipe with ingredients and steps.';

  @override
  String get recipeImported => 'Recipe imported to community collection';

  @override
  String get failedToParse => 'Failed to parse recipe';

  @override
  String get minimize => 'Minimize';

  @override
  String get openRecipe => 'Open recipe';

  @override
  String get recipeImportHint => 'Slera checks existing source links first, then parses supported recipe pages in the background.';

  @override
  String get checkingExistingRecipe => 'Checking whether this recipe is already in Slera...';

  @override
  String get parsingInBackground => 'Parsing in the background. You can minimize this and keep using Slera.';

  @override
  String get existingRecipeFound => 'This source was already imported';

  @override
  String get recipeImportPriceCoverageTitle => 'Ingredient price preview';

  @override
  String recipeImportPriceCoverageSummary(Object amount, Object count, Object total) {
    return '$count of $total ingredients estimated. Priced subtotal: $amount';
  }

  @override
  String get translateRecipe => 'Translate recipe';

  @override
  String get showOriginalRecipe => 'Show original';

  @override
  String get translatingRecipe => 'Translating recipe...';

  @override
  String byAuthor(String authorName) {
    return 'by $authorName';
  }

  @override
  String get personalizationSubtitle => 'Preferences, prohibitions, allergies';

  @override
  String get dietaryBalanced => 'Balanced';

  @override
  String get dietaryVegetarian => 'Vegetarian';

  @override
  String get dietaryVegan => 'Vegan';

  @override
  String get dietaryHighProtein => 'High protein';

  @override
  String get dietaryLowCarb => 'Low carb';

  @override
  String get dietaryHalal => 'Halal';

  @override
  String get dietaryKeto => 'Keto';

  @override
  String get dietaryPaleo => 'Paleo';

  @override
  String get dietaryMediterranean => 'Mediterranean';

  @override
  String get dietaryKosher => 'Kosher';

  @override
  String get dietaryJain => 'Jain';

  @override
  String get dietaryPescetarian => 'Pescetarian';

  @override
  String get prohibitionPork => 'Pork';

  @override
  String get prohibitionAlcohol => 'Alcohol';

  @override
  String get prohibitionBeef => 'Beef';

  @override
  String get prohibitionShellfish => 'Shellfish';

  @override
  String get prohibitionDairy => 'Dairy';

  @override
  String get prohibitionGluten => 'Gluten';

  @override
  String get prohibitionMeat => 'Meat';

  @override
  String get prohibitionPoultry => 'Poultry';

  @override
  String get prohibitionSugar => 'Added Sugar';

  @override
  String get allergyPeanuts => 'Peanuts';

  @override
  String get allergyTreeNuts => 'Tree nuts';

  @override
  String get allergyEgg => 'Egg';

  @override
  String get allergySoy => 'Soy';

  @override
  String get allergySeafood => 'Seafood';

  @override
  String get allergySesame => 'Sesame';

  @override
  String get allergyMustard => 'Mustard';

  @override
  String get allergyCelery => 'Celery';

  @override
  String get allergyLupin => 'Lupin';

  @override
  String get allergySulphites => 'Sulphites';

  @override
  String get cuisineIndonesian => 'Indonesian';

  @override
  String get cuisineJapanese => 'Japanese';

  @override
  String get cuisineKorean => 'Korean';

  @override
  String get cuisineItalian => 'Italian';

  @override
  String get cuisineMiddleEastern => 'Middle Eastern';

  @override
  String get cuisineMexican => 'Mexican';

  @override
  String get cuisineIndian => 'Indian';

  @override
  String get cuisineFrench => 'French';

  @override
  String get cuisineChinese => 'Chinese';

  @override
  String get cuisineThai => 'Thai';

  @override
  String get cuisineVietnamese => 'Vietnamese';

  @override
  String get cuisineMediterranean => 'Mediterranean';

  @override
  String get cuisineAfrican => 'African';

  @override
  String get cuisineAmerican => 'American';

  @override
  String get cuisineQuickMeals => 'Quick meals';

  @override
  String get hardwareOven => 'Oven';

  @override
  String get hardwareAirFryer => 'Air fryer';

  @override
  String get hardwareSlowCooker => 'Slow cooker';

  @override
  String get hardwareInstantPot => 'Instant Pot';

  @override
  String get hardwareMicrowave => 'Microwave';

  @override
  String get hardwareBlender => 'Blender';

  @override
  String get hardwareFoodProcessor => 'Food processor';

  @override
  String get hardwareRiceCooker => 'Rice cooker';

  @override
  String get hardwareToaster => 'Toaster';

  @override
  String get hardwareGrill => 'Grill';

  @override
  String get hardwareSteamer => 'Steamer';

  @override
  String get hardwareKettle => 'Kettle';

  @override
  String get hardwareImmersionBlender => 'Immersion blender';

  @override
  String get hardwarePressureCooker => 'Pressure cooker';

  @override
  String get hardwareKitchenScale => 'Kitchen scale';

  @override
  String get hardwareMeatThermometer => 'Meat thermometer';

  @override
  String get hardwareWok => 'Wok';

  @override
  String get hardwareCastIronSkillet => 'Cast iron skillet';

  @override
  String get shoppingDailyFresh => 'Daily fresh';

  @override
  String get shoppingWeekly => 'Weekly shopping';

  @override
  String get shoppingBiweekly => 'Bi-weekly';

  @override
  String get shoppingMonthlyBulk => 'Monthly bulk';

  @override
  String get shoppingOnlineDelivery => 'Online delivery';

  @override
  String get shoppingFarmersMarket => 'Farmer\'s market';

  @override
  String get shoppingBulk => 'Bulk shopping';

  @override
  String get shoppingPrepBatches => 'Prep in batches';

  @override
  String get shoppingBudgetConscious => 'Budget conscious';

  @override
  String get shoppingOrganicPreferred => 'Organic preferred';

  @override
  String get dietaryGlutenFree => 'Gluten-free';

  @override
  String get dietaryDairyFree => 'Dairy-free';

  @override
  String get dietaryLowFodmap => 'Low-FODMAP';

  @override
  String get dietaryPescatarian => 'Pescatarian';

  @override
  String get dietaryHighFiber => 'High fiber';

  @override
  String get dietaryLowSodium => 'Low sodium';

  @override
  String get prohibitionCaffeine => 'Caffeine';

  @override
  String get prohibitionArtificialSweeteners => 'Artificial sweeteners';

  @override
  String get allergyCorianderCilantro => 'Coriander / cilantro';

  @override
  String get cuisineSpanish => 'Spanish';

  @override
  String get cuisineGreek => 'Greek';

  @override
  String get cuisineTurkish => 'Turkish';

  @override
  String get cuisineBrazilian => 'Brazilian';

  @override
  String get goalSaveMoney => 'Save money';

  @override
  String get goalSaveTime => 'Save time';

  @override
  String get goalLearnToCook => 'Learn to cook';

  @override
  String get goalHealthyLiving => 'Healthy living';

  @override
  String get goalMealPrep => 'Meal prep';

  @override
  String get goalTryNewFlavors => 'Try new flavors';

  @override
  String get goalReduceWaste => 'Reduce waste';

  @override
  String get goalCookingForKids => 'Cooking for kids';

  @override
  String get goalEatMoreVeggies => 'Eat more veggies';

  @override
  String get goalBuildMuscle => 'Build muscle';

  @override
  String get goalReduceSugar => 'Reduce sugar';

  @override
  String get goalMasterTechniques => 'Master techniques';

  @override
  String get mealBreakfast => 'Breakfast';

  @override
  String get mealBrunch => 'Brunch';

  @override
  String get mealLunch => 'Lunch';

  @override
  String get mealDinner => 'Dinner';

  @override
  String get mealSnacks => 'Snacks';

  @override
  String get mealDesserts => 'Desserts';

  @override
  String get mealAppetizers => 'Appetizers';

  @override
  String get mealDrinks => 'Drinks';

  @override
  String get mealBaking => 'Baking';

  @override
  String get mealMidnightSnack => 'Midnight snack';

  @override
  String get mealPreWorkout => 'Pre-workout';

  @override
  String get mealPostWorkout => 'Post-workout';

  @override
  String get skillBeginner => 'Beginner';

  @override
  String get skillComfortable => 'Comfortable';

  @override
  String get skillAdvanced => 'Advanced';

  @override
  String get budgetBudget => 'Budget';

  @override
  String get budgetFlexible => 'Flexible';

  @override
  String get budgetPremium => 'Premium';

  @override
  String get retry => 'Retry';

  @override
  String get personalizationWarningTitle => 'Personalization Alert';

  @override
  String containsAllergen(Object allergens) {
    return 'This recipe may contain ingredients you are allergic to: $allergens';
  }

  @override
  String containsProhibition(Object prohibitions) {
    return 'This recipe may contain prohibited ingredients: $prohibitions';
  }

  @override
  String pantryAllergenWarning(Object name) {
    return 'Allergy Alert: $name';
  }

  @override
  String get pantryPersonalizedStaple => 'Your kitchen staple';

  @override
  String get shoppingPersonalizedEssential => 'Recommended essential based on your preferences';

  @override
  String shoppingAllergenWarning(Object name) {
    return 'Warning: $name matches your allergies';
  }

  @override
  String get deleteAccount => 'Delete Account';

  @override
  String get deleteAccountConfirmation => 'Are you sure you want to delete your account? This action is permanent and all your data (recipes, pantry, history) will be lost forever.';

  @override
  String get deleteAccountSuccess => 'Your account has been successfully deleted.';

  @override
  String get forgotPassword => 'Forgot password';

  @override
  String get forgotPasswordInstruction => 'Enter your email address and we\'ll send you a link to reset your password.';

  @override
  String get sendResetLink => 'Send reset link';

  @override
  String get resetLinkSent => 'Password reset link sent! Please check your email inbox.';

  @override
  String get resetLinkSentDetail => 'We sent reset instructions to your email address. Please check your spam inbox if you do not receive it shortly.';

  @override
  String get backToLogin => 'Back to login';

  @override
  String get bio => 'Bio';

  @override
  String get tellUsAboutYourself => 'Tell us about yourself...';

  @override
  String get location => 'Location';

  @override
  String get price => 'Price';

  @override
  String get city => 'City';

  @override
  String get district => 'District';

  @override
  String get subdistrict => 'Subdistrict';

  @override
  String get totalPrice => 'Total Price';

  @override
  String get shoppingRegionalEstimate => 'Regional estimate';

  @override
  String get shoppingGeneratedNationalEstimate => 'AI national estimate';

  @override
  String get shoppingEstimatedRange => 'Estimated range';

  @override
  String get shoppingRegionalPriceCoverage => 'items estimated from local prices';

  @override
  String get shoppingEstimatedPriceCoverage => 'items estimated';

  @override
  String get shoppingBudgetWatch => 'Budget watch: store prices may vary';

  @override
  String shoppingPriceTrustLine(Object generatedCount, Object indexedCount, Object missingCount, Object scope, Object userCount) {
    return 'Why this: $userCount saved, $indexedCount indexed, $generatedCount AI, $missingCount unpriced · $scope';
  }

  @override
  String get shoppingPreferredStoreEstimate => 'Preferred-store estimate';

  @override
  String get detailedLocation => 'Detailed Location';

  @override
  String get website => 'Website';

  @override
  String get socialLinks => 'Social Links';

  @override
  String get changePassword => 'Change password';

  @override
  String get verifyEmail => 'Verify email';

  @override
  String get verificationEmailSent => 'Verification email sent! Please check your inbox.';

  @override
  String get chatNoMessagesYet => 'No messages yet.';

  @override
  String get chatNoMessagesYetMessage => 'Start a conversation with another cook to share recipes, photos, and meal ideas in one place.';

  @override
  String get householdNoHousehold => 'No household found';

  @override
  String get householdNoHouseholdMessage => 'Your kitchen profile is being set up. If this takes too long, please try logging in again.';

  @override
  String get chatStartConversation => 'Start a conversation.';

  @override
  String get chatSearchUsersHint => 'Search for users...';

  @override
  String get chatSearchUsersEmpty => 'Start typing to find users';

  @override
  String get chatNoUsersFound => 'No users found';

  @override
  String get chatMessageHint => 'Write a message...';

  @override
  String get chatSearchMessages => 'Search messages';

  @override
  String get chatSearchMessagesHint => 'Search for messages...';

  @override
  String get chatNoMessagesFound => 'No messages found';

  @override
  String get chatDeleteForMe => 'Delete for Me';

  @override
  String get chatDeleteForEveryone => 'Delete for Everyone';

  @override
  String get chatForward => 'Forward';

  @override
  String get chatSelect => 'Select';

  @override
  String chatSelected(Object count) {
    return '$count selected';
  }

  @override
  String get chatShareToSlera => 'Share to Slera Chat';

  @override
  String get chatShareToOther => 'Share to other apps';

  @override
  String get chatSharedToChat => 'Recipe shared to chat';

  @override
  String get chatSendTo => 'Send to...';

  @override
  String get chatAttach => 'Attach';

  @override
  String get chatAttachPhoto => 'Photo';

  @override
  String get chatAttachRecipe => 'Recipe';

  @override
  String get chatPhotoMessage => 'Photo';

  @override
  String get chatChooseRecipeToSend => 'Choose a recipe to send';

  @override
  String get chatCopyMessage => 'Copy';

  @override
  String get chatDeleteMessage => 'Delete';

  @override
  String get chatMessageCopied => 'Message copied.';

  @override
  String get chatImageSendFailed => 'Could not send photo.';

  @override
  String get chatRecipeSendSoon => 'Recipe sharing needs recipe selection next.';

  @override
  String get chatNewGroup => 'New Group';

  @override
  String get chatGroupChat => 'Group Chat';

  @override
  String get chatUnpinChat => 'Unpin Chat';

  @override
  String get chatPinToTop => 'Pin to Top';

  @override
  String get chatUnmuteNotifications => 'Unmute Notifications';

  @override
  String get chatMuteNotifications => 'Mute Notifications';

  @override
  String get chatMarkAsRead => 'Mark as Read';

  @override
  String get chatClearHistory => 'Clear History';

  @override
  String get chatClearHistoryConfirm => 'Are you sure you want to clear the chat history? All messages and shared media will be deleted.';

  @override
  String get chatDeleteChat => 'Delete Chat';

  @override
  String get chatDeleteChatConfirm => 'Are you sure you want to delete this chat conversation?';

  @override
  String get chatTyping => 'typing...';

  @override
  String chatMembersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return '$_temp0';
  }

  @override
  String get chatSearchInChat => 'Search in Chat';

  @override
  String get chatAudioCall => 'Audio Call';

  @override
  String get chatVideoCall => 'Video Call';

  @override
  String get chatDetails => 'Chat Details';

  @override
  String get chatSearchConversationHint => 'Search in conversation...';

  @override
  String get chatPinnedMessage => 'Pinned message';

  @override
  String get chatUnpin => 'Unpin';

  @override
  String get chatPin => 'Pin';

  @override
  String get chatStar => 'Star';

  @override
  String get chatUnstar => 'Unstar';

  @override
  String get chatReply => 'Reply';

  @override
  String get chatEdit => 'Edit';

  @override
  String get chatCall => 'Call';

  @override
  String get chatVideo => 'Video';

  @override
  String get chatMute => 'Mute';

  @override
  String get chatMuted => 'Muted';

  @override
  String chatTabMedia(int count) {
    return 'Media ($count)';
  }

  @override
  String chatTabRecipes(int count) {
    return 'Recipes ($count)';
  }

  @override
  String chatTabAudio(int count) {
    return 'Audio ($count)';
  }

  @override
  String chatTabLinks(int count) {
    return 'Links ($count)';
  }

  @override
  String chatTabStarred(int count) {
    return 'Starred ($count)';
  }

  @override
  String get chatNoSharedMedia => 'No shared media yet';

  @override
  String get chatNoSharedRecipes => 'No shared recipes yet';

  @override
  String get chatNoSharedAudio => 'No audio messages yet';

  @override
  String get chatNoSharedLinks => 'No links shared yet';

  @override
  String get chatNoStarredMessages => 'No starred messages yet';

  @override
  String get chatCalling => 'Calling...';

  @override
  String get chatCallConnected => 'Connected';

  @override
  String get chatCallEnded => 'Call Ended';

  @override
  String get chatSpeaker => 'Speaker';

  @override
  String get chatEndCall => 'End Call';

  @override
  String get chatCamera => 'Camera';

  @override
  String get callAnswer => 'Answer';

  @override
  String get callDecline => 'Decline';

  @override
  String get callMute => 'Mute';

  @override
  String get callUnmute => 'Unmute';

  @override
  String get callSpeaker => 'Speaker';

  @override
  String get callEarpiece => 'Earpiece';

  @override
  String get callFlipCamera => 'Flip';

  @override
  String get callMinimize => 'Minimize';

  @override
  String get callIncomingAudio => 'Incoming audio call...';

  @override
  String get callIncomingVideo => 'Incoming video call...';

  @override
  String get callIncoming => 'Incoming call...';

  @override
  String get callGroupAudio => 'Group Audio Call';

  @override
  String get callGroupVideo => 'Group Video Call';

  @override
  String callParticipantsConnected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count participants connected',
      one: '1 participant connected',
    );
    return '$_temp0';
  }

  @override
  String get callAlreadyActive => 'You are already on another call.';

  @override
  String get callMissed => 'Missed Call';

  @override
  String get callDeclined => 'Declined Call';

  @override
  String get callEnded => 'Call Ended';

  @override
  String get callBack => 'Call Back';

  @override
  String callDuration(String duration) {
    return 'Duration: $duration';
  }

  @override
  String get chatGroupName => 'Group Name';

  @override
  String get chatGroupNameHint => 'e.g. Weekend Cooking Club';

  @override
  String get chatSelectParticipants => 'Select Participants';

  @override
  String get chatCreateGroup => 'Create Group';

  @override
  String get chatCreatePoll => 'Create Poll';

  @override
  String get chatPollQuestionHint => 'Ask a question...';

  @override
  String chatPollOption(int number) {
    return 'Option $number';
  }

  @override
  String get chatPollAddOption => 'Add Option';

  @override
  String get chatPollMultipleAnswers => 'Allow multiple answers';

  @override
  String get chatShareLocation => 'Share Location';

  @override
  String get chatCurrentLocation => 'Current Location';

  @override
  String get chatSearchLocationHint => 'Search city, place, or address...';

  @override
  String get chatLocationNoGpsHint => 'GPS disabled. Drag map or search to pick any location.';

  @override
  String get chatLocationSearching => 'Searching locations...';

  @override
  String get chatLocationNoResults => 'No locations found';

  @override
  String get chatLocationPinName => 'Location Name';

  @override
  String get chatLocationAddress => 'Address';

  @override
  String get chatLocatingGps => 'Locating via GPS...';

  @override
  String get chatZoomIn => 'Zoom In';

  @override
  String get chatZoomOut => 'Zoom Out';

  @override
  String get chatPhotosAndVideos => 'Photos & Videos';

  @override
  String get chatLocation => 'Location';

  @override
  String get chatPoll => 'Poll';

  @override
  String get chatBiteVideo => 'Bite Video';

  @override
  String get chatWatchBite => 'Watch Bite';

  @override
  String get chatCookingSessionLive => 'Live Cooking Session';

  @override
  String get chatJoinCooking => 'Join Cooking';

  @override
  String get chatSharedPantryItem => 'Shared Pantry Item';

  @override
  String get chatSharedShoppingList => 'Shared Shopping List';

  @override
  String get chatChecklist => 'Checklist';

  @override
  String get chatCreateChecklist => 'Create Checklist';

  @override
  String get chatChecklistTitleHint => 'Checklist title (e.g. Dinner Party Prep)';

  @override
  String get chatChecklistAddItem => 'Add Task';

  @override
  String get chatChecklistShare => 'Share Checklist';

  @override
  String chatChecklistCompletedCount(int completed, int total) {
    return '$completed of $total completed';
  }

  @override
  String get chatChecklistAllCompleted => 'All tasks completed!';

  @override
  String get chatChecklistTaskHint => 'Task item';

  @override
  String chatShoppingShareAll(int count) {
    return 'Share All ($count items)';
  }

  @override
  String chatImportedShoppingList(int count) {
    return 'Imported $count items to your shopping list';
  }

  @override
  String chatItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String chatMoreItemsCount(int count) {
    return '+$count more items';
  }

  @override
  String chatEstTotal(String total) {
    return 'Est. Total: $total';
  }

  @override
  String get chatAddToPantry => '+ Pantry';

  @override
  String get chatAddToShopping => '+ Shopping List';

  @override
  String get chatVote => 'Vote';

  @override
  String chatVotesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count votes',
      one: '1 vote',
    );
    return '$_temp0';
  }

  @override
  String get chatSlideToCancel => 'Slide to cancel';

  @override
  String get chatReleaseToSend => 'Release to send';

  @override
  String get chatCrop => 'Crop';

  @override
  String get chatDraw => 'Draw';

  @override
  String get chatText => 'Text';

  @override
  String get chatFilters => 'Filters';

  @override
  String get chatTrimVideo => 'Trim Video';

  @override
  String chatStepsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count steps',
      one: '1 step',
    );
    return '$_temp0';
  }

  @override
  String get chatEmptyShoppingList => 'Your shopping list is empty.';

  @override
  String get chatRecordVoiceNote => 'Record Voice Note';

  @override
  String get unknownUser => 'Unknown';

  @override
  String deleteSelectedItemsConfirmation(Object count) {
    return 'Delete $count items?';
  }

  @override
  String get storageErrorEmptyRecipeImage => 'Cannot upload recipe image: filePath is empty';

  @override
  String get storageErrorEmptyAvatar => 'Cannot upload avatar: filePath is empty';

  @override
  String get storageErrorEmptyChatImage => 'Cannot upload chat image: filePath is empty';

  @override
  String get aiErrorEmptyTranslation => 'Empty translation response from Gemini';

  @override
  String get aiErrorEmptyAdaptation => 'Empty adaptation response from Gemini';

  @override
  String get aiErrorEmptyResponse => 'Empty response from AI';

  @override
  String get recipeNotFound => 'Recipe not found';

  @override
  String get shelfLocationHint => 'e.g. Shelf A, Top Drawer';

  @override
  String get newest => 'Newest';

  @override
  String get popular => 'Popular';

  @override
  String get clearRating => 'Clear Rating';

  @override
  String ratingSaveFailed(Object error) {
    return 'Failed to save rating: $error';
  }

  @override
  String get noRatingsYet => 'No ratings yet.';

  @override
  String translationFailed(Object error) {
    return 'Translation failed: $error';
  }

  @override
  String adaptationFailed(Object error) {
    return 'Adaptation failed: $error';
  }

  @override
  String switchedToVariation(Object name) {
    return 'Switched to $name';
  }

  @override
  String get aiVariationActive => 'AI Variation Active';

  @override
  String replyingToName(Object name) {
    return 'Replying to $name';
  }

  @override
  String get viewAll => 'View All';

  @override
  String get noNotificationsYet => 'No notifications yet';

  @override
  String get noNotificationsYetMessage => 'Likes, comments, follows, chat updates, and cooking reminders will show up here when there is something new.';

  @override
  String get clearAllNotificationsTitle => 'Clear all notifications?';

  @override
  String get clearAllNotificationsBody => 'This action cannot be undone.';

  @override
  String get clearAll => 'Clear All';

  @override
  String get markAllNotificationsRead => 'Mark all as read';

  @override
  String get loadingImportStatus => 'Loading import status...';

  @override
  String get original => 'Original';

  @override
  String get backToOriginalRecipeContent => 'Back to the original recipe content.';

  @override
  String get generateNewWithAi => 'Generate New with AI';

  @override
  String get review => 'review';

  @override
  String get reviews => 'reviews';

  @override
  String get cookRatings => 'Cook Ratings';

  @override
  String get cachedVariations => 'Cached Variations';

  @override
  String get noVariationsYet => 'No variations yet';

  @override
  String get noVariationsYetSubtitle => 'Use AI to create a personalized version of this recipe!';

  @override
  String get variationPeanutFree => 'Peanut-free';

  @override
  String get variationSeafoodFree => 'Seafood-free';

  @override
  String get variationEggFree => 'Egg-free';

  @override
  String get variationPorkFree => 'Pork-free';

  @override
  String get variationAlcoholFree => 'Alcohol-free';

  @override
  String get variationFaster => 'Faster';

  @override
  String get variationBeginnerFriendly => 'Beginner friendly';

  @override
  String get variationKidFriendly => 'Kid friendly';

  @override
  String get variationUseLeftovers => 'Use leftovers';

  @override
  String get variationPantryFriendly => 'Pantry friendly';

  @override
  String get variationAirFryer => 'Air fryer';

  @override
  String get variationRiceCooker => 'Rice cooker';

  @override
  String get variationOvenFree => 'Oven-free';

  @override
  String get variationNoBlender => 'No blender';

  @override
  String get variationForOne => 'For one';

  @override
  String get variationFamilySize => 'Family size';

  @override
  String get variationLocalPantrySwap => 'Local pantry swap';

  @override
  String variationCuisineStyle(Object cuisine) {
    return '$cuisine style';
  }

  @override
  String variationGoalDietary(Object label) {
    return 'Adapt this recipe for $label while preserving the dish identity.';
  }

  @override
  String variationGoalFreeFrom(Object label) {
    return 'Adapt this recipe to be $label while preserving the dish identity.';
  }

  @override
  String variationGoalEquipment(Object label) {
    return 'Adapt this recipe for $label cooking while preserving the dish identity.';
  }

  @override
  String variationGoalHousehold(Object label) {
    return 'Adapt this recipe for $label while preserving the dish identity.';
  }

  @override
  String variationGoalCuisine(Object label) {
    return 'Adapt this recipe into a $label version while preserving the dish identity.';
  }

  @override
  String variationGoalLocalPantry(Object region) {
    return 'Adapt this recipe for a local pantry in $region while preserving the dish identity.';
  }

  @override
  String variationGoalGeneral(Object label) {
    return 'Adapt this recipe to be $label while preserving the dish identity.';
  }

  @override
  String get variationGoalPersonalizedProfile => 'Personalize this recipe based on my dietary profile and kitchen preferences.';

  @override
  String variationGoalReplaceUnsafeIngredient(Object ingredient, Object restriction) {
    return 'Make this recipe safe for $restriction by replacing $ingredient.';
  }

  @override
  String get variationGenerationStarted => 'Generating a variation...';

  @override
  String variationGenerationFinished(Object title) {
    return 'Generated $title';
  }

  @override
  String get noIngredientAlternativesFound => 'No specific alternatives found yet.';

  @override
  String get newMessage => 'New Message';

  @override
  String get recipeParsingFinished => 'Recipe Parsing Finished';

  @override
  String recipeParsingFinishedBody(Object title) {
    return 'Your recipe \'$title\' has been successfully parsed and is ready for review.';
  }

  @override
  String youHaveCookedThisRecipe(Object count) {
    return 'You have cooked this recipe $count times';
  }

  @override
  String failedToSaveRating(Object error) {
    return 'Failed to save rating: $error';
  }

  @override
  String get videoParsingFailed => 'Video recipe links are not supported yet. Try a recipe page URL.';

  @override
  String get parsingVideoReceipt => 'Analyzing cooking video with Magic AI...';

  @override
  String get videoInputTitle => 'Cooking Video Link';

  @override
  String get startConversationAboutRecipe => 'Start the conversation about this recipe!';

  @override
  String get scanBarcode => 'Scan Barcode';

  @override
  String get scanReceipt => 'Scan Receipt';

  @override
  String lookingUpProduct(Object barcode) {
    return 'Looking up product: $barcode...';
  }

  @override
  String get analyzingReceiptWithAi => 'Analyzing receipt with AI...';

  @override
  String get receiptStageOptimizing => 'Preparing receipt image...';

  @override
  String get receiptStageCharging => 'Checking Slera Sparks...';

  @override
  String get receiptStageReading => 'Reading visible receipt lines...';

  @override
  String get receiptStageReviewing => 'Reviewing extracted items...';

  @override
  String get receiptStageAdding => 'Adding receipt items...';

  @override
  String receiptItemsAdded(Object count) {
    return '$count grocery items added from receipt.';
  }

  @override
  String get quickPlan => 'Quick Plan';

  @override
  String get scheduleMeal => 'Schedule Meal';

  @override
  String get mealTime => 'Meal Time';

  @override
  String get planLeftovers => 'Plan Leftovers';

  @override
  String get leftoverServingsLabel => 'Leftover Servings';

  @override
  String get savePlan => 'Save Plan';

  @override
  String get notificationPreferences => 'Notification Preferences';

  @override
  String get notificationRecommendations => 'Recipe Recommendations';

  @override
  String get notificationRecommendationsSubtitle => 'Get suggestions and personalized recipe recommendations.';

  @override
  String get notificationPantry => 'Pantry Reminders';

  @override
  String get notificationPantrySubtitle => 'Get alerted when ingredients in your pantry are expiring soon.';

  @override
  String get notificationSocial => 'Social Updates';

  @override
  String get notificationSocialSubtitle => 'Get notified about comments, likes, and follows.';

  @override
  String get notificationTimers => 'Cooking Timers';

  @override
  String get notificationTimersSubtitle => 'Get alerts when cooking steps or timers are finished.';

  @override
  String get receiptNoItemsFound => 'Could not extract grocery items from this receipt. Try a clearer image or add items manually.';

  @override
  String receiptProcessingError(Object error) {
    return 'Receipt scan failed: $error';
  }

  @override
  String get aiCreditsInsufficient => 'Not enough Slera Sparks for this action.';

  @override
  String get aiCreditsDailyGuardrail => 'Today\'s daily Spark limit has been reached. Try again tomorrow.';

  @override
  String get aiCreditsUnavailable => 'Slera Sparks are temporarily unavailable. Please try again soon.';

  @override
  String get aiCreditConfirmTitle => 'Use Slera Sparks?';

  @override
  String aiCreditConfirmSummary(Object action, num cost) {
    String _temp0 = intl.Intl.pluralLogic(
      cost,
      locale: localeName,
      other: '$cost Sparks',
      one: '1 Spark',
    );
    return 'Slera checks saved results first. If Chef AI is needed for $action, this uses $_temp0.';
  }

  @override
  String get aiCreditConfirmTrustTitle => 'Before Slera spends';

  @override
  String get aiCreditConfirmCacheNote => 'Cached or saved results are used first.';

  @override
  String get aiCreditConfirmRefundNote => 'Failed generation is refunded automatically.';

  @override
  String aiCreditConfirmCostLabel(num cost) {
    String _temp0 = intl.Intl.pluralLogic(
      cost,
      locale: localeName,
      other: '$cost Sparks',
      one: '1 Spark',
    );
    return '$_temp0';
  }

  @override
  String aiCreditConfirmUse(num cost) {
    String _temp0 = intl.Intl.pluralLogic(
      cost,
      locale: localeName,
      other: '$cost Sparks',
      one: '1 Spark',
    );
    return 'Use $_temp0';
  }

  @override
  String get itemsAddedFromReceipt => 'Items added from receipt!';

  @override
  String get resolveMappingTitle => 'Resolve Mapping';

  @override
  String get productMappingTitle => 'Product Mapping';

  @override
  String get shoppingMapToGenericIngredient => 'Map to generic ingredient';

  @override
  String get shoppingNeedsMapping => 'Needs mapping';

  @override
  String resolveMappingMessage(Object name) {
    return 'Help Slera identify this brand item. Map \"$name\" to a generic ingredient to register it globally and submit points for review.';
  }

  @override
  String get resolveMappingSuccess => 'Mapping submitted. Contribution points are pending validation.';

  @override
  String resolveMappingError(Object error) {
    return 'Failed to map product: $error';
  }

  @override
  String get productNotFoundTryManual => 'Product not found. Try adding manually.';

  @override
  String get contributePriceTooltip => 'Contribute price for review';

  @override
  String get priceContributionTitle => 'Contribute Price';

  @override
  String priceContributionHelp(Object name) {
    return 'Help the community by sharing the price of $name in your area.';
  }

  @override
  String priceContributionPriceLabel(Object currency) {
    return 'Price ($currency)';
  }

  @override
  String get priceContributionPriceHint => 'e.g. 15000';

  @override
  String priceContributionUnitLabel(Object unit) {
    return 'per $unit';
  }

  @override
  String get priceContributionStoreLabel => 'Store Name (Optional)';

  @override
  String get priceContributionStoreHint => 'e.g. Indomaret, Superindo';

  @override
  String get priceContributionStoreTypeLabel => 'Store type';

  @override
  String get priceContributionStoreTypeUnknown => 'Not sure';

  @override
  String get priceContributionStoreTypeTraditionalMarket => 'Traditional market';

  @override
  String get priceContributionStoreTypeSupermarket => 'Supermarket';

  @override
  String get priceContributionStoreTypeSpecialty => 'Specialty shop';

  @override
  String get priceContributionStoreTypeOnline => 'Online delivery';

  @override
  String get priceContributionStoreTypeWholesale => 'Wholesale';

  @override
  String get priceContributionSubmit => 'Submit for Review';

  @override
  String get priceContributionThanksPending => 'Thank you. Contribution points are pending validation.';

  @override
  String priceContributionError(Object error) {
    return 'Price contribution failed: $error';
  }

  @override
  String get storeWritingFormatDetected => 'Store Writing Format Detected';

  @override
  String get confirmStoreFormat => 'Confirm Store Format';

  @override
  String get confirmStoreFormatSubtitle => 'Saving this receipt format helps Slera instantly recognize it for everyone.';

  @override
  String get storeChainLabel => 'Store Chain';

  @override
  String get suggestedSkuMatch => 'Suggested Match';

  @override
  String get confirmAndSavePrice => 'Confirm & Save Price';

  @override
  String get storeFormatSavedSuccess => 'Store writing format and price saved to Slera intelligence!';

  @override
  String get newStoreFormatBadge => 'New Store Format';

  @override
  String get totalEstimatedCost => 'Total Estimated Cost:';

  @override
  String get recipeCostAiEstimated => 'AI Estimated for your region';

  @override
  String recipeCostBasedOnHistory(Object count) {
    return 'Based on your history ($count ingredients)';
  }

  @override
  String get recipeCostLoadError => 'Could not load recipe cost estimates. You can populate ingredient prices manually by tapping the tag icon next to ingredients below.';

  @override
  String recipeCostPerServing(Object amount) {
    return '$amount / serving';
  }

  @override
  String get recipeCostSourcePantry => 'Local pantry price';

  @override
  String get recipeCostSourceManual => 'Manual shopping price';

  @override
  String get recipeCostSourceLocalIndex => 'Local price';

  @override
  String get recipeCostSourceRegionalIndex => 'Regional price';

  @override
  String get recipeCostSourceGeneratedNational => 'AI national estimate';

  @override
  String get recipeCostSourceMixed => 'Mixed price sources';

  @override
  String recipeCostTrustLine(Object confidencePercent, Object missingCount, Object pricedCount, Object scope) {
    return '$pricedCount priced · $missingCount unpriced · $scope · $confidencePercent% confidence';
  }

  @override
  String recipeCostMissingPrices(Object count) {
    return '$count ingredient prices missing';
  }

  @override
  String recipeCostGenerateCreditHint(num cost) {
    String _temp0 = intl.Intl.pluralLogic(
      cost,
      locale: localeName,
      other: '$cost Sparks',
      one: '1 Spark',
    );
    return 'Uses $_temp0 for national estimates';
  }

  @override
  String get recipeCostGenerateMissing => 'Estimate missing prices';

  @override
  String get recipeCostGeneratingMissing => 'Estimating prices...';

  @override
  String recipeCostGeneratedMissing(Object count) {
    return 'Estimated $count missing prices';
  }

  @override
  String get recipeCostNoGeneratedPrices => 'No new prices were generated. Add local prices manually or try again later.';

  @override
  String addedProductToPantry(Object name) {
    return 'Added $name to pantry';
  }

  @override
  String get householdSettings => 'Household Settings';

  @override
  String get householdName => 'Household Name';

  @override
  String get members => 'Members';

  @override
  String get inviteMember => 'Invite Member';

  @override
  String get inviteHint => 'Enter user ID or email';

  @override
  String get invite => 'Invite';

  @override
  String get memberAdded => 'Member added!';

  @override
  String householdMemberLimitReached(Object count) {
    return 'Your current plan supports up to $count accounts in this kitchen.';
  }

  @override
  String get owner => 'Owner';

  @override
  String get leaveHousehold => 'Leave Household';

  @override
  String get leaveHouseholdConfirmTitle => 'Leave this household?';

  @override
  String get leaveHouseholdConfirmMessage => 'You will return to your own private kitchen.';

  @override
  String get leaveHouseholdSuccess => 'Left household';

  @override
  String get renameHousehold => 'Rename Kitchen';

  @override
  String get renameHouseholdHint => 'Enter kitchen name';

  @override
  String get renameHouseholdSuccess => 'Kitchen renamed successfully';

  @override
  String get joinHousehold => 'Join a Kitchen';

  @override
  String get joinHouseholdCodeHint => 'Enter household code';

  @override
  String get joinHouseholdSuccess => 'Joined kitchen successfully!';

  @override
  String get pendingInvitations => 'Pending Invitations';

  @override
  String invitedBy(String name) {
    return 'Invited by $name';
  }

  @override
  String get acceptInvite => 'Accept';

  @override
  String get declineInvite => 'Decline';

  @override
  String get cancelInvite => 'Cancel';

  @override
  String get inviteSent => 'Invitation sent!';

  @override
  String inviteAccepted(String name) {
    return 'Joined $name successfully!';
  }

  @override
  String get inviteDeclined => 'Invitation declined';

  @override
  String get inviteCancelled => 'Invitation cancelled';

  @override
  String get kitchenInviteBannerTitle => 'Kitchen Invitation';

  @override
  String kitchenInviteBannerBody(String name, String household) {
    return '$name invited you to join \"$household\"';
  }

  @override
  String get alreadyMember => 'User is already a member';

  @override
  String get switchKitchen => 'Switch Kitchen';

  @override
  String get yourKitchens => 'Your Kitchens';

  @override
  String get createKitchen => 'Create New Kitchen';

  @override
  String get createKitchenHint => 'Enter kitchen name (e.g. Vacation Home)';

  @override
  String get createKitchenSuccess => 'Kitchen created successfully!';

  @override
  String get deleteKitchen => 'Delete Kitchen';

  @override
  String get deleteKitchenConfirmTitle => 'Delete this Kitchen?';

  @override
  String get deleteKitchenConfirmBody => 'This will permanently remove this kitchen and its separate inventory. This action cannot be undone.';

  @override
  String get deleteKitchenSuccess => 'Kitchen deleted successfully';

  @override
  String get cannotDeleteSoleKitchen => 'You cannot delete your only kitchen';

  @override
  String get multiKitchenProTitle => 'Manage Multiple Kitchens';

  @override
  String get multiKitchenProDescription => 'Pro includes up to 2 kitchens (e.g. Home & Studio) with separate pantries and pooled Slera Sparks.';

  @override
  String get upgradeToPro => 'Upgrade to Pro';

  @override
  String get activeKitchen => 'Active';

  @override
  String get kitchenLimitReached => 'Kitchen limit reached for your plan';

  @override
  String get cameraPermissionRequired => 'Camera Access Needed';

  @override
  String get cameraPermissionExplanation => 'Slera uses your camera to scan barcodes and receipts. Please enable camera access in your device settings to continue.';

  @override
  String get openSettings => 'Open Settings';

  @override
  String get grantPermission => 'Grant Permission';

  @override
  String get cameraNoAvailableDescription => 'No camera hardware was detected on this device.';

  @override
  String cameraErrorOccurred(Object error) {
    return 'Camera initialization failed: $error';
  }

  @override
  String get barcodeScannerInstructions => 'Align the barcode inside the frame to scan';

  @override
  String get reportContent => 'Report Content';

  @override
  String get reportReasonSpam => 'Spam';

  @override
  String get reportReasonInappropriate => 'Inappropriate Content';

  @override
  String get reportReasonHarassment => 'Harassment';

  @override
  String get reportReasonHateSpeech => 'Hate Speech';

  @override
  String get reportReasonFalseInfo => 'False Information';

  @override
  String get reportReasonOther => 'Other';

  @override
  String get reportReasonPrompt => 'Why are you reporting this?';

  @override
  String get reportDetailsHint => 'Please provide more details...';

  @override
  String get reportSubmit => 'Submit Report';

  @override
  String get reportThankYou => 'Thank you for reporting. We will review it shortly.';

  @override
  String get blockUser => 'Block User';

  @override
  String get userBlocked => 'User blocked';

  @override
  String get unblockUser => 'Unblock User';

  @override
  String get userUnblocked => 'User unblocked';

  @override
  String get reportRecipe => 'Report Recipe';

  @override
  String get reportUser => 'Report User';

  @override
  String get deleteComment => 'Delete Comment';

  @override
  String get deleteCommentConfirmation => 'Are you sure you want to delete your comment?';

  @override
  String get deleteRating => 'Delete Rating';

  @override
  String get deleteRatingConfirmation => 'Are you sure you want to delete your rating?';

  @override
  String get aiCreditMeterTitle => 'Slera Sparks';

  @override
  String get aiCreditMeterSubtitle => 'Monthly Sparks, daily limits, and shared kitchen usage.';

  @override
  String get subscriptionFree => 'Free';

  @override
  String get subscriptionPlus => 'Plus';

  @override
  String get subscriptionPro => 'Pro';

  @override
  String get userTierBadgePlus => 'Plus verified';

  @override
  String get userTierBadgePro => 'Pro verified';

  @override
  String subscriptionTierLabel(Object tier) {
    return '$tier plan';
  }

  @override
  String get aiCreditEstimated => 'Estimated';

  @override
  String aiCreditMonthlyRemaining(Object remaining, Object total) {
    return '$remaining of $total monthly Sparks left';
  }

  @override
  String aiCreditDailyRemaining(Object remaining, Object total) {
    return '$remaining of $total daily limit left';
  }

  @override
  String aiCreditResetDate(Object date) {
    return 'Monthly Sparks reset on $date.';
  }

  @override
  String get aiCreditResetUtcNote => 'Slera follows the backend UTC reset window; the time above is shown in your local time.';

  @override
  String get aiCreditPooled => 'Plus and Pro Sparks are shared across the household kitchen.';

  @override
  String get aiCreditSolo => 'Sparks are reserved for this account.';

  @override
  String get aiCreditCostsTitle => 'Typical Spark usage';

  @override
  String aiCreditCostSummary(num basicCost, num videoCost) {
    String _temp0 = intl.Intl.pluralLogic(
      basicCost,
      locale: localeName,
      other: '$basicCost Sparks',
      one: '1 Spark',
    );
    String _temp1 = intl.Intl.pluralLogic(
      videoCost,
      locale: localeName,
      other: '$videoCost Sparks',
      one: '1 Spark',
    );
    return 'Schema.org web links and backups use 0 Sparks. Unstructured text, web, receipts, adaptations, and price estimates use $_temp0. Video imports use $_temp1.';
  }

  @override
  String get aiCreditUpgradeCta => 'View plan options';

  @override
  String get aiCreditUsageUnavailable => 'Spark usage could not be loaded right now.';

  @override
  String get billingProviderNotConfigured => 'Localized billing prices will appear after App Store and Play Store products are connected.';

  @override
  String get rewardsTitle => 'Slera Points';

  @override
  String get rewardsSubtitle => 'Contribution points stay pending until a submission is validated.';

  @override
  String rewardPendingPoints(Object points) {
    return '$points pending points';
  }

  @override
  String rewardAcceptedPoints(Object points) {
    return '$points accepted points';
  }

  @override
  String rewardRejectedSubmissions(Object count) {
    return '$count rejected submissions';
  }

  @override
  String rewardTrustLevel(Object level) {
    return 'Trust level: $level';
  }

  @override
  String get rewardTrustNew => 'New contributor';

  @override
  String get rewardTrustGrowing => 'Growing contributor';

  @override
  String get rewardTrustTrusted => 'Trusted contributor';

  @override
  String get rewardRedemptionTitle => 'Redemption';

  @override
  String get rewardRedemptionBody => 'Accepted points can be redeemed for bonus Slera Sparks after validation and anti-abuse checks are enabled.';

  @override
  String rewardMonthlyCap(Object cap, Object used) {
    return '$used of $cap monthly reward points counted';
  }

  @override
  String get rewardNoEventsYet => 'Submit price mappings or product mappings to start earning pending points.';

  @override
  String get rewardLoadError => 'Reward activity could not be loaded right now.';

  @override
  String get noIngredientsSeededYet => 'No ingredients have been seeded yet.';

  @override
  String get recipeVideoUrl => 'Recipe video URL';

  @override
  String get addVideo => 'Add video';

  @override
  String get videoLink => 'Link';

  @override
  String get videoFile => 'File';

  @override
  String get videoUrlHint => 'e.g. https://...';

  @override
  String get pickFromGallery => 'Pick from Gallery';

  @override
  String get addVideoLink => 'Add Video Link';

  @override
  String get you => 'You';

  @override
  String get chatMessageNotFound => 'Message not found';

  @override
  String get landingStepCaptureTitle => '1. Capture & Import';

  @override
  String get landingStepCaptureDesc => 'Paste any recipe link or text. AI parses ingredients, steps, and estimated costs instantly.';

  @override
  String get landingStepPantryTitle => '2. Track Pantry';

  @override
  String get landingStepPantryDesc => 'Track pantry stock at home easily. Reduce kitchen waste and cook with what is available.';

  @override
  String get landingStepShoppingTitle => '3. Auto-Generate List';

  @override
  String get landingStepShoppingDesc => 'Generate smart shopping lists quickly based on missing items between recipes and pantry.';

  @override
  String get landingStepCookingTitle => '4. Hands-Free Cooking';

  @override
  String get landingStepCookingDesc => 'Follow step-by-step guided instructions using voice commands for seamless cooking time.';

  @override
  String get landingTryImportBtn => 'Import with AI';

  @override
  String get landingMockUrlPlaceholder => 'https://recipe-blog.com/ramen-recipe';

  @override
  String get landingParsedResultTitle => 'Spicy Garlic Ramen';

  @override
  String get landingPantryGarlic => 'Garlic';

  @override
  String get landingPantryEgg => 'Egg';

  @override
  String get landingPantryNoodles => 'Noodles';

  @override
  String get landingShopEgg => 'Egg';

  @override
  String get landingShopSpringOnion => 'Spring Onion';

  @override
  String landingShopBudgetSummary(String total) {
    return 'Total Budget: $total';
  }

  @override
  String get landingCookVoiceStatus => 'Listening... Try saying \'Next step\'';

  @override
  String get landingCookStepText => 'Step 2: Boil ramen noodles for 3 minutes until al dente.';

  @override
  String get landingCookNextCommand => 'Next Step';

  @override
  String get landingCookPrevCommand => 'Back Step';

  @override
  String get landingMockScraperPreview => 'AI Scraper Preview';

  @override
  String get landingMockCabinetInventory => 'Cabinet Inventory';

  @override
  String landingMockAiEstimate(String amount) {
    return 'AI National Estimate: $amount';
  }

  @override
  String landingMockPurchasedCount(String progress) {
    return '$progress purchased';
  }

  @override
  String get landingCookStep1 => 'Step 1: Prep ingredients (chop garlic, soft-boil eggs).';

  @override
  String get landingCookStep3 => 'Step 3: Simmer ramen broth with spices and garlic.';

  @override
  String get landingCookStep4 => 'Step 4: Serve ramen topped with egg and spring onion.';

  @override
  String get kitchenGlance => 'Kitchen Glance';

  @override
  String get toBuy => 'To Buy';

  @override
  String get yourCookingPlan => 'Your Cooking Plan';

  @override
  String get foodReels => 'Slera Bites';

  @override
  String get recommendedRecipes => 'Recommended Recipes';

  @override
  String get seeMore => 'See More';

  @override
  String get addMore => 'Add More';

  @override
  String get cookNow => 'Cook Now';

  @override
  String get recipeOfTheMonth => 'Recipe of the Month';

  @override
  String get noMealsPlannedToday => 'No meals planned for today.';

  @override
  String get noIngredientsInPantry => 'Pantry is empty.';

  @override
  String get unscheduledShelf => 'Cook ASAP / Unscheduled';

  @override
  String get todaySchedule => 'Today\'s Schedule';

  @override
  String get shoppingAddSheetTitle => 'Add to shopping list';

  @override
  String get shoppingItemAdded => 'Added to shopping list';

  @override
  String get posts => 'Posts';

  @override
  String get bites => 'Bites';

  @override
  String get uploadBite => 'Upload Bite';

  @override
  String get searchBites => 'Search for bites by creator, caption, or category';

  @override
  String get searchSavedBites => 'Search saved bites...';

  @override
  String get searchCollections => 'Search lists...';

  @override
  String get noBitesFound => 'No Bites Found';

  @override
  String noBitesFoundQuery(String query) {
    return 'No video bites matched \"$query\".';
  }

  @override
  String get noBitesYet => 'No Bites Yet';

  @override
  String get noBitesYetMe => 'Record or upload your first cooking bite linked to a structured recipe!';

  @override
  String get noBitesYetCreator => 'This creator has not posted any video bites yet.';

  @override
  String get noSavedBitesFound => 'No Saved Bites Found';

  @override
  String noSavedBitesFoundQuery(String query) {
    return 'No saved bites matched \"$query\".';
  }

  @override
  String get noSavedBites => 'No Saved Bites';

  @override
  String get noSavedBitesDesc => 'Video bites you bookmark while watching will appear here.';

  @override
  String get newCollection => 'New List';

  @override
  String get curateRecipesBites => 'Curate recipes & bites';

  @override
  String get termsOfService => 'Terms of Service';

  @override
  String get logOut => 'Log Out';

  @override
  String get logOutConfirmation => 'Are you sure you want to log out of Slera?';

  @override
  String get editImage => 'Edit Image';

  @override
  String get crop => 'Crop';

  @override
  String get freeCrop => 'Freeform';

  @override
  String get rotate => 'Rotate';

  @override
  String get flipHorizontal => 'Flip Horizontal';

  @override
  String get flipVertical => 'Flip Vertical';

  @override
  String get draw => 'Draw';

  @override
  String get pen => 'Pen';

  @override
  String get pencil => 'Pencil';

  @override
  String get brush => 'Brush';

  @override
  String get highlighter => 'Highlighter';

  @override
  String get addText => 'Add Text';

  @override
  String get adjustments => 'Adjustments';

  @override
  String get exposure => 'Exposure';

  @override
  String get contrast => 'Contrast';

  @override
  String get saturation => 'Saturation';

  @override
  String get warmth => 'Warmth';

  @override
  String get redo => 'Redo';

  @override
  String get reset => 'Reset';

  @override
  String get viewOnce => 'View Once';

  @override
  String get timedMedia => 'Timed Media';

  @override
  String get voiceNotePreview => 'Voice Note Preview';

  @override
  String get sendVoiceNote => 'Send Voice Note';

  @override
  String get discardRecording => 'Discard Recording';

  @override
  String get editAnnotate => 'Edit / Annotate';

  @override
  String get openedMedia => 'Opened';

  @override
  String get viewOncePhoto => 'Photo (View Once)';

  @override
  String get viewOnceVideo => 'Video (View Once)';

  @override
  String get viewOnceVoice => 'Voice Note (View Once)';

  @override
  String timedPhoto(int seconds) {
    return 'Photo (${seconds}s)';
  }

  @override
  String timedVideo(int seconds) {
    return 'Video (${seconds}s)';
  }

  @override
  String timedVoice(int seconds) {
    return 'Voice Note (${seconds}s)';
  }

  @override
  String get create => 'Create';

  @override
  String get saved => 'Saved';

  @override
  String get collections => 'Lists';

  @override
  String get editPhoto => 'Edit / Annotate Photo';

  @override
  String get nutrition => 'Nutrition';

  @override
  String get nutritionFacts => 'Nutrition Facts';

  @override
  String get nutritionBreakdown => 'Nutrition Breakdown';

  @override
  String get calories => 'Calories';

  @override
  String get protein => 'Protein';

  @override
  String get carbs => 'Carbs';

  @override
  String get fat => 'Fat';

  @override
  String get saturatedFat => 'Saturated Fat';

  @override
  String get fiber => 'Dietary Fiber';

  @override
  String get sugar => 'Sugar';

  @override
  String get sodium => 'Sodium';

  @override
  String get perServing => 'Per Serving';

  @override
  String get totalRecipe => 'Total Recipe';

  @override
  String get nutriScore => 'Nutri-Score';

  @override
  String get novaScore => 'NOVA Group';

  @override
  String get openFoodFacts => 'OpenFoodFacts';

  @override
  String get openFoodFactsSearch => 'Search OpenFoodFacts';

  @override
  String get openFoodFactsSearchHint => 'Search grocery products, snacks, ingredients...';

  @override
  String get scannedProduct => 'Scanned Product';

  @override
  String get cookWithThis => 'Cook With This';

  @override
  String get recipesUsingThis => 'Find Recipes';

  @override
  String get allergenWarning => 'Allergen Warning';

  @override
  String containsAllergens(String allergens) {
    return 'Contains allergens matching your profile: $allergens';
  }

  @override
  String get noNutritionData => 'Nutrition data not available';

  @override
  String get highProtein => 'High Protein';

  @override
  String get lowCarb => 'Low Carb';

  @override
  String get lowCalorie => 'Low Calorie';

  @override
  String get highFiber => 'High Fiber';

  @override
  String get lowSodium => 'Low Sodium';

  @override
  String get ketoFriendly => 'Keto Friendly';

  @override
  String get ultraProcessed => 'Ultra-processed';

  @override
  String get processedFood => 'Processed';

  @override
  String get unprocessedFood => 'Unprocessed / Natural';

  @override
  String get lookupNutrition => 'Lookup Nutrition';

  @override
  String get scanBarcodePrompt => 'Scan food barcode to inspect nutrition and allergens';

  @override
  String get brand => 'Brand';

  @override
  String get ingredientsList => 'Ingredients';

  @override
  String get ecoScore => 'Eco-Score';

  @override
  String get reposts => 'Reposts';

  @override
  String get repost => 'Repost';

  @override
  String get reposted => 'Reposted';

  @override
  String get removeRepost => 'Remove Repost';

  @override
  String repostedBy(String name) {
    return 'Reposted by $name';
  }

  @override
  String get repostRecipeSuccess => 'Recipe reposted to your profile';

  @override
  String get repostBiteSuccess => 'Bite reposted to your profile';

  @override
  String get repostRemoved => 'Repost removed';

  @override
  String get noRepostsTitle => 'No Reposts Yet';

  @override
  String get noRepostsSelfSubtitle => 'Recipes and bites you repost will appear here.';

  @override
  String noRepostsOtherSubtitle(String name) {
    return '$name hasn\'t reposted anything yet.';
  }

  @override
  String get searchRecipes => 'Search recipes...';

  @override
  String get searchReposts => 'Search reposts...';

  @override
  String get searchSaved => 'Search saved items...';

  @override
  String get tabMedia => 'Media';

  @override
  String get tabDocs => 'Docs';

  @override
  String get tabLinks => 'Links';

  @override
  String get tabAudio => 'Audio';

  @override
  String get tabMisc => 'Misc';

  @override
  String chatTabDocs(int count) {
    return 'Docs ($count)';
  }

  @override
  String chatTabMisc(int count) {
    return 'Misc ($count)';
  }

  @override
  String get chatNoSharedDocs => 'No documents shared yet';

  @override
  String get chatNoSharedMisc => 'No shared activities yet';

  @override
  String get publicCollections => 'Public Lists';

  @override
  String get noPublicCollectionsFound => 'No public lists found';

  @override
  String get all => 'All';

  @override
  String get filterRecipes => 'Filter Recipes';

  @override
  String get filterDifficulty => 'Difficulty';

  @override
  String get filterAll => 'All';

  @override
  String get filterEasy => 'Easy';

  @override
  String get filterMedium => 'Medium';

  @override
  String get filterHard => 'Hard';

  @override
  String get filterMaxCookingTime => 'Max Cooking Time';

  @override
  String get filterAnyTime => 'Any';

  @override
  String get filterUnder15m => '< 15m';

  @override
  String get filterUnder30m => '< 30m';

  @override
  String get filterUnder60m => '< 60m';

  @override
  String get filterPantryMatch => 'Pantry Inventory Match';

  @override
  String get filterAllRecipes => 'All Recipes';

  @override
  String get filterMax2Missing => 'Max 2 Missing';

  @override
  String get filterHideAllergens => 'Hide recipes containing my allergens';

  @override
  String get filterReset => 'Reset All';

  @override
  String get filterApply => 'Apply Filters';

  @override
  String get activityStatsTitle => 'Activity Statistics';

  @override
  String get activityStatsMonthSummary => 'Monthly Summary';

  @override
  String get activityStatsSpendingBreakdown => 'Spending Breakdown';

  @override
  String get activityStatsCookingHistory => 'Cooking History';

  @override
  String get activityStatsShoppingHistory => 'Shopping History';

  @override
  String get activityStatsNoData => 'No activity data recorded for this month.';

  @override
  String get pantryPulseTitle => 'Pantry Pulse';

  @override
  String pantryPulsePrompt(String item) {
    return 'Still have $item in stock?';
  }

  @override
  String get pantryPulseStillHave => 'In Stock';

  @override
  String get pantryPulseLow => 'Running Low';

  @override
  String get pantryPulseDepleted => 'All Gone';

  @override
  String get pantryPulseLater => 'Later';

  @override
  String get pantryPulseConfirmedToast => 'Pantry inventory updated!';

  @override
  String get pantryLeftoversShelfTitle => 'Ready to Eat (Leftovers)';

  @override
  String pantryLeftoversExpiresIn(int hours) {
    return 'Expires in ${hours}h';
  }

  @override
  String get pantryLeftoversExpiresSoon => 'Expires today!';

  @override
  String get pantryLeftoversEatOne => 'Eat 1 Serving';

  @override
  String get pantryLeftoversEatAll => 'Finished All';

  @override
  String get pantryLeftoversDiscard => 'Discard';

  @override
  String pantryLeftoversRescuedToast(String servings) {
    return 'Great! You enjoyed $servings serving(s) and prevented food waste.';
  }

  @override
  String get cogsSimulatorTab => 'Margin & Profit';

  @override
  String get cogsIngredientsTab => 'Ingredient Costs';

  @override
  String get cogsSimulatorTitle => 'COGS & Profit Margin Simulator';

  @override
  String get sellingPricePerServing => 'Selling Price / Portion';

  @override
  String get foodCostPercentage => 'Food Cost';

  @override
  String get grossMargin => 'Gross Margin';

  @override
  String get grossProfitPerServing => 'Profit / Portion';

  @override
  String get batchGrossProfit => 'Batch Profit';

  @override
  String get healthyFoodCost => 'Healthy (< 30%)';

  @override
  String get standardFoodCost => 'Standard (30-35%)';

  @override
  String get thinFoodCost => 'Thin Margin (> 35%)';

  @override
  String get recommendedMenuPrice => 'Recommended Menu Price (30% target)';

  @override
  String get costDriversTitle => 'Top Cost Drivers (80/20)';

  @override
  String get marketRadarTitle => 'Slera Market Radar';

  @override
  String get marketRadarSubtitle => 'Regional commodity prices & inflation index';

  @override
  String get trendRising => 'Rising';

  @override
  String get trendFalling => 'Falling';

  @override
  String get trendStable => 'Stable';

  @override
  String get scalingPresetFamily => 'Family (4)';

  @override
  String get scalingPresetGathering => 'Party (10)';

  @override
  String get scalingPresetEvent => 'Event (25)';

  @override
  String get scalingPresetCatering => 'Catering (50)';

  @override
  String get scalingPresetBulk => 'Commercial (100)';

  @override
  String marketRadarCoverage(int covered, int total) {
    return '$covered of $total staples tracked';
  }

  @override
  String marketRadarTradVsSupermarket(String percent) {
    return 'Traditional markets are ~$percent% cheaper than supermarkets in your region.';
  }

  @override
  String get exportQuotationTitle => 'Catering Quotation Summary';

  @override
  String get exportQuotationButton => 'Share Quotation';

  @override
  String get costOptimizationTitle => 'Cost Optimization';

  @override
  String get costOptimizationSubtitle => 'Lower your COGS with smart culinary substitutes';

  @override
  String get copyQuotationText => 'Copy Summary';

  @override
  String get quotationCopiedToast => 'Quotation summary copied to clipboard!';

  @override
  String get readyToCookTitle => 'Ready to Cook Today';

  @override
  String get readyToCookSubtitle => 'Cook immediately with what is in your kitchen';

  @override
  String get perfectPantryMatch => '100% Ready';

  @override
  String missingItemsCount(int count) {
    return 'Missing $count';
  }

  @override
  String zeroWasteRescueBadge(String ingredient) {
    return 'Rescues $ingredient';
  }

  @override
  String get addMissingToShopping => '+ Add to List';

  @override
  String get cookNowAction => 'Cook Now';

  @override
  String get emptyReadyToCook => 'Add more pantry items to unlock instant recipe matches';

  @override
  String readyToCookShelfBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Recipes',
      one: '1 Recipe',
    );
    return '$_temp0';
  }

  @override
  String get pantryEconomyTitle => 'Kitchen Food Economy';

  @override
  String get pantryAssetValuation => 'Estimated Stock Value';

  @override
  String pantryAssetItemsCount(int count) {
    return '$count items';
  }

  @override
  String get foodWasteRescuedValue => 'Waste Rescued';

  @override
  String rescuedMealsCount(int count) {
    return '$count meals saved';
  }

  @override
  String get staplesHealthTitle => 'Essential Staples';

  @override
  String get stapleRice => 'Rice';

  @override
  String get stapleEggs => 'Eggs';

  @override
  String get stapleCookingBase => 'Oil & Alliums';

  @override
  String get stapleStatusSecure => 'Secure';

  @override
  String get stapleStatusLow => 'Low';

  @override
  String get stapleStatusEmpty => 'Empty';

  @override
  String get stapleAddToShopping => '+ Buy';

  @override
  String stapleAddedToast(String name) {
    return '$name added to shopping list';
  }

  @override
  String get receiptInboxTitle => 'Incoming Receipts';

  @override
  String receiptInboxBannerText(String channel, String storeName, int count) {
    return 'New receipt from $channel: $storeName ($count items)';
  }

  @override
  String get receiptInboxReviewAction => 'Review & Put Away';

  @override
  String get receiptInboxDismiss => 'Dismiss';

  @override
  String get receiptForwarderTitle => 'WhatsApp & Telegram Forwarder';

  @override
  String get receiptForwarderSubtitle => 'Forward receipts directly without opening the app';

  @override
  String receiptForwarderLinkCode(String code) {
    return 'Your Link Code: $code';
  }

  @override
  String get receiptForwarderCopyCode => 'Copy Code';

  @override
  String get receiptForwarderOpenWhatsApp => 'Open WhatsApp';

  @override
  String get receiptForwarderOpenTelegram => 'Open Telegram';

  @override
  String get receiptForwarderCodeCopied => 'Link code copied to clipboard';

  @override
  String get receiptForwarderInstructions => 'Send photos or PDFs of receipts to the bot. Send \'PAIR <code>\' first to connect your household.';

  @override
  String get cookingDepletionStatus => 'Remaining Stock';

  @override
  String get depletionStatusPlenty => 'Still Have';

  @override
  String get depletionStatusLow => 'Running Low';

  @override
  String get depletionStatusEmpty => 'All Gone';

  @override
  String depletionCalibratedToast(String name, String status) {
    return '$name updated: $status';
  }

  @override
  String pulseProgressIndicator(int current, int total) {
    return '$current of $total to check';
  }

  @override
  String get sleraPremiumTitle => 'Slera Premium';

  @override
  String get sleraPlusTitle => 'Slera Plus';

  @override
  String get sleraPlusSubtitle => 'Regular Home Cook';

  @override
  String get sleraProTitle => 'Slera Pro';

  @override
  String get sleraProSubtitle => 'Family & Multi-Cook';

  @override
  String billedYearly(String price) {
    return 'Billed $price/yr';
  }

  @override
  String get billedMonthly => 'Billed monthly';

  @override
  String get planHighlightPlusCredits => 'Everyday AI Tools';

  @override
  String get planHighlightPlusAccounts => '2 Household Accounts';

  @override
  String get planHighlightAdFree => '100% Ad-Free Cooking';

  @override
  String get planHighlightRecipeAdapt => 'Recipe Adaptation & OCR';

  @override
  String get planHighlightProCredits => 'Max Household AI';

  @override
  String get planHighlightProAccounts => '6 Accounts & 2 Kitchens';

  @override
  String get planHighlightPrioritySupport => 'Priority Support & History';

  @override
  String get storeBillingNotAvailable => 'Store billing is not available on this device.';

  @override
  String get restoringPurchasesWait => 'Restoring purchases... Please wait.';

  @override
  String get restorePurchasesAction => 'Restore Purchases';

  @override
  String get recordVideo => 'Record Video';

  @override
  String get takePhoto => 'Take Photo';

  @override
  String get removePhoto => 'Remove Photo';

  @override
  String get clearAction => 'Clear';

  @override
  String get barcodeSimulationEmulatorHint => 'You can still simulate barcode scanning by typing a barcode number below (perfect for emulators):';

  @override
  String get barcodeNumberFieldLabel => 'Barcode Number (e.g. 3017620422003)';

  @override
  String get desktopWebBarcodeSimulation => 'Desktop / Web Simulation';

  @override
  String get cameraSupportedPhysicalDevicesOnly => 'Camera scanning is supported only on physical Android & iOS devices. Enter a barcode manually to simulate scanning:';

  @override
  String earnedBonusCredits(int amount) {
    return 'Earned +$amount Bonus Sparks!';
  }

  @override
  String get watchAdForBonusCredits => 'Watch Ad to Earn Bonus Sparks';

  @override
  String get timerFinishedTitle => 'Timer Finished!';

  @override
  String timerFinishedBody(String recipeTitle) {
    return '$recipeTitle: A step is ready.';
  }

  @override
  String get pantryAlertTitle => 'Pantry Alert';

  @override
  String pantryAlertExpiringSoonBody(int count) {
    return 'You have $count items expiring soon!';
  }

  @override
  String get exportGroceryCartTitle => 'Export Grocery Cart';

  @override
  String get storeSayurboxDesc => 'Fresh produce & organic groceries';

  @override
  String get storeAstroDesc => '15-minute instant delivery';

  @override
  String get storeTokopediaDesc => 'Supermarket & official stores';

  @override
  String get storeShopeeDesc => 'Daily deals & grocery cashback';

  @override
  String get storeAmazonFreshDesc => 'Same-day grocery delivery (US)';

  @override
  String get storeInstacartDesc => 'Local store grocery handoff';

  @override
  String get storeClipboardDesc => 'Formatted cart text for ordering';

  @override
  String get sendToChatAction => 'Send to Chat';

  @override
  String get shareListToChat => 'Share List to Chat';

  @override
  String get householdShoppingListTitle => 'Household Shopping List';

  @override
  String get cookWithAiChefTooltip => 'Cook with AI Chef';

  @override
  String get autoReplenishStaplesTooltip => 'Auto Replenish Staples';

  @override
  String get autoReplenishingStaplesTitle => 'Auto-Replenishing Staples';

  @override
  String get pantryChefCreatorTitle => 'Chef Slera — Pantry Recipe Creator';

  @override
  String get pantryFilterStrict => 'Strict (Pantry Only)';

  @override
  String get pantryFilterFlexible => 'Flexible (+Extras)';

  @override
  String get pantryChefCrafting => 'Chef Slera is crafting recipes...';

  @override
  String get cookAction => 'Cook';

  @override
  String get prevMonthTooltip => 'Previous month';

  @override
  String get nextMonthTooltip => 'Next month';

  @override
  String get sendToSleraChat => 'Send to Slera Chat';

  @override
  String plannedForDate(String date) {
    return 'Planned for $date';
  }

  @override
  String get todayAction => 'Today';

  @override
  String get totalMonthlyOutlay => 'Total Monthly Outlay';

  @override
  String shoppingPercentageLabel(String pct) {
    return 'Shopping ($pct%)';
  }

  @override
  String cookingPercentageLabel(String pct) {
    return 'Cooking ($pct%)';
  }

  @override
  String get collectionNameLabel => 'List Name';

  @override
  String get collectionDescriptionLabel => 'Description';

  @override
  String get collectionSaveLabel => 'Save Changes';

  @override
  String get collectionNotFoundTitle => 'List Not Found';

  @override
  String get collaboratorsTitle => 'Collaborators';

  @override
  String get deleteCollectionPrompt => 'Delete List?';

  @override
  String get editDetailsAction => 'Edit Details';

  @override
  String get manageCollaboratorsAction => 'Manage Collaborators';

  @override
  String get noItemsInFilter => 'No items in this filter';

  @override
  String get collectionNameHint => 'e.g. Sunday Meal Prep, Quick Bites';

  @override
  String get collectionDescriptionHint => 'What is this list for?';

  @override
  String get collaborativeCollectionTitle => 'Collaborative List';

  @override
  String get shareWithHouseholdTitle => 'Share with Household Kitchen';

  @override
  String errorCreatingCollection(String error) {
    return 'Error creating list: $error';
  }

  @override
  String get createdCollectionAndSaved => 'Created list and saved item!';

  @override
  String get newCollectionAction => 'New List';

  @override
  String get tasteRescueTooltip => 'Taste Rescue';

  @override
  String get openCookingModeTooltip => 'Open Cooking Mode';

  @override
  String get prevStepAction => 'Prev';

  @override
  String get fullViewAction => 'Full View';

  @override
  String get voiceStepNav => 'Step Navigation';

  @override
  String get voiceIngredientsView => 'Ingredients View';

  @override
  String get voiceKitchenTimers => 'Kitchen Timers';

  @override
  String get tasteRescueSheetTitle => 'Taste Rescue & Kitchen First Aid';

  @override
  String get saveToCollectionEllipsis => 'Save to List...';

  @override
  String get scheduleMealPrepEllipsis => 'Schedule Meal Prep...';

  @override
  String get claimAsCreator => 'Claim as Creator';

  @override
  String get claimRecipeAuthorship => 'Claim Recipe Authorship';

  @override
  String get verifiedSocialHandle => 'Your Verified Social Handle';

  @override
  String get verifyAndClaimRecipe => 'Verify & Claim Recipe';

  @override
  String swapIngredientTitle(String ingredient) {
    return 'Swap $ingredient';
  }

  @override
  String get noReviewsYet => 'No reviews yet';

  @override
  String get costPerServing => 'Cost / Serving';

  @override
  String totalCostEstimate(String amount) {
    return 'Total Cost: $amount';
  }

  @override
  String grossMarginPercent(String margin) {
    return 'Margin: $margin%';
  }

  @override
  String yieldServingsCount(int servings) {
    return 'Yield $servings servings';
  }

  @override
  String get addVideoToBite => 'Add Video to Bite';

  @override
  String get createBiteTitle => 'Create Bite';

  @override
  String get biteTitleHint => 'e.g. 5-Minute Crispy Garlic Fried Rice';

  @override
  String get publishingBite => 'Publishing Bite...';

  @override
  String get publishBite => 'Publish Bite';

  @override
  String get changeVideo => 'Change Video';

  @override
  String get removeAction => 'Remove';

  @override
  String get changeAction => 'Change';

  @override
  String get shareBiteTooltip => 'Share Bite';

  @override
  String get biteSubmittedForReview => 'Bite submitted for review! It will appear once approved.';

  @override
  String get enterCaptionHint => 'Enter caption...';

  @override
  String get categoryLabel => 'Category';

  @override
  String get linkToRecipeOptional => 'Link to Recipe (Optional)';

  @override
  String get noneOption => 'None';

  @override
  String get uploadingEllipsis => 'Uploading...';

  @override
  String get selectRecipeTitle => 'Select Recipe';

  @override
  String errorLoadingRecipes(String error) {
    return 'Error loading recipes: $error';
  }

  @override
  String get filtersTooltip => 'Filters';

  @override
  String get noSleraBitesFound => 'No Slera Bites Found';

  @override
  String get couldNotLoadBites => 'Could not load Slera Bites';

  @override
  String get loadingProfile => 'Loading profile...';

  @override
  String get errorLoadingUser => 'Error loading user';

  @override
  String get errorTitle => 'Error';

  @override
  String get instagramLabel => 'Instagram';

  @override
  String get tiktokLabel => 'TikTok';

  @override
  String get youtubeLabel => 'YouTube';

  @override
  String get profilePhotoTooltip => 'Profile Photo';

  @override
  String get shareInviteLink => 'Share Invite Link';

  @override
  String get copyInviteCode => 'Copy Invite Code';

  @override
  String get privacyPolicyTitle => 'Slera Privacy Policy';

  @override
  String get privacyAudienceEveryone => 'Everyone';

  @override
  String get privacyAudienceFollowers => 'People you follow';

  @override
  String failedToClearCache(String label, String error) {
    return 'Failed to clear $label: $error';
  }

  @override
  String get clearAllCachesConfirm => 'Clear All Caches?';

  @override
  String get storageAndDataTitle => 'Storage & Data';

  @override
  String get refreshAction => 'Refresh';

  @override
  String failedToCalcStorage(String error) {
    return 'Failed to calculate storage usage: $error';
  }

  @override
  String get retryAction => 'Retry';

  @override
  String get cachedImagesAndRecipes => 'Cached Images & Recipes';

  @override
  String get cachedImagesDesc => 'Recipe photos, avatars, ingredient pictures';

  @override
  String get audioAndVideoClips => 'Audio & Video Clips';

  @override
  String get audioAndVideoDesc => 'Voice notes, recipe step audio, bites videos';

  @override
  String get chatMediaAndPreviews => 'Chat Media & Previews';

  @override
  String get chatMediaDesc => 'Edited chat photos, voice note recordings';

  @override
  String get tempFilesAndCache => 'Temporary Files & Cache';

  @override
  String get tempFilesDesc => 'App scratch files, offline cache records';

  @override
  String get youHaveBlockedUser => 'You have blocked this user.';

  @override
  String get messagesRestricted => 'Messages Restricted';

  @override
  String get shareProfile => 'Share Profile';

  @override
  String get profileLinkCopied => 'Profile link copied to clipboard';

  @override
  String get notificationsUnmuted => 'Notifications unmuted';

  @override
  String get notificationsMuted => 'Notifications muted';

  @override
  String get failedToDeleteChat => 'Failed to delete chat';

  @override
  String failedToStartCall(String error) {
    return 'Failed to start call: $error';
  }

  @override
  String failedToStartGroupCall(String error) {
    return 'Failed to start group call: $error';
  }

  @override
  String get callMicrophonePermissionRequired => 'Microphone Permission Required';

  @override
  String get callMicrophonePermissionExplanation => 'Slera requires microphone access to make audio and video calls. Please enable microphone permission in device settings.';

  @override
  String get callCameraPermissionRequired => 'Camera Permission Required';

  @override
  String get callCameraPermissionExplanation => 'Slera requires camera access for video calls. Please enable camera permission in device settings.';

  @override
  String get noSharedDocuments => 'No shared documents';

  @override
  String get noInteractiveItems => 'No interactive items';

  @override
  String get goToMessage => 'Go to message';

  @override
  String clearedHistoryForCount(int count) {
    return 'Cleared history for $count chats';
  }

  @override
  String get pinUnpinAction => 'Pin / Unpin';

  @override
  String get muteAction => 'Mute';

  @override
  String get markReadUnread => 'Mark read / unread';

  @override
  String get pinnedLabel => 'Pinned';

  @override
  String get mutedLabel => 'Muted';

  @override
  String get markAsUnreadAction => 'Mark as unread';

  @override
  String get selectAction => 'Select';

  @override
  String get leaveGroupAction => 'Leave group';

  @override
  String get deleteGroupAction => 'Delete group';

  @override
  String get leftGroupSuccess => 'Left group';

  @override
  String get groupDeletedSuccess => 'Group deleted';

  @override
  String get imageAttachedFromClipboard => 'Image attached from clipboard';

  @override
  String failedToEditMessage(String error) {
    return 'Failed to edit message: $error';
  }

  @override
  String failedToUploadMedia(String error) {
    return 'Failed to upload media: $error';
  }

  @override
  String failedToForwardMessage(String error) {
    return 'Failed to forward message: $error';
  }

  @override
  String get activeGroupCall => 'Active Group Call';

  @override
  String get callInProgressTapToJoin => 'Call in progress · Tap to join';

  @override
  String get joinCallAction => 'Join';

  @override
  String get restrictedMessagesFollowersOnly => 'You cannot message this user because they only accept messages from accounts they follow.';

  @override
  String get failedToSendVoiceNote => 'Failed to send voice note';

  @override
  String failedToLoadImageForEditing(String error) {
    return 'Failed to load image for editing: $error';
  }

  @override
  String get savingToGalleryWait => 'Saving to gallery...';

  @override
  String get storagePermissionDenied => 'Storage permission denied';

  @override
  String get savedToPhotos => 'Saved to Photos';

  @override
  String failedToSaveMedia(String error) {
    return 'Failed to save: $error';
  }

  @override
  String get imageCopied => 'Image copied';

  @override
  String get imageLinkCopied => 'Image link copied';

  @override
  String get messageCopied => 'Message copied';

  @override
  String get editingMessage => 'Editing Message';

  @override
  String get chatOptions => 'Chat options';

  @override
  String get forwardAction => 'Forward';

  @override
  String get shareAction => 'Share';

  @override
  String failedToUpdateGroupImage(String error) {
    return 'Failed to update group image: $error';
  }

  @override
  String failedToRemoveGroupImage(String error) {
    return 'Failed to remove group image: $error';
  }

  @override
  String get editGroupName => 'Edit Group Name';

  @override
  String get groupNameLabel => 'Group Name';

  @override
  String get editGroupDescription => 'Edit Group Description';

  @override
  String get addGroupDescriptionHint => 'Add group topic or description...';

  @override
  String get removeMemberAction => 'Remove Member';

  @override
  String get groupInfoTitle => 'Group Info';

  @override
  String get filterParticipantsHint => 'Filter participants...';

  @override
  String get addGroupMembersTitle => 'Add Members';

  @override
  String addedMembersCount(int count) {
    return 'Added $count member(s) to the group';
  }

  @override
  String failedToAddMembers(String error) {
    return 'Failed to add members: $error';
  }

  @override
  String get searchFriendsToAdd => 'Search friends to add...';

  @override
  String get createGroupTitle => 'Create Group';

  @override
  String get groupPhotoLabel => 'Group Photo';

  @override
  String get groupDescriptionOptional => 'Group topic or description (optional)';

  @override
  String get searchFriendsHint => 'Search friends by name or @username...';

  @override
  String get viewProfileAction => 'View Profile';

  @override
  String messageUserAction(String username) {
    return 'Message $username';
  }

  @override
  String get removeFromGroupAction => 'Remove from Group';

  @override
  String get addMembersButton => 'Add';

  @override
  String get addAnnotationText => 'Add Text';

  @override
  String get enterAnnotationHint => 'Enter annotation text...';

  @override
  String get applyAction => 'Apply';

  @override
  String get chooseAppToOpen => 'Choose App to Open...';

  @override
  String get choosePhotosVideos => 'Choose Photos / Videos';

  @override
  String get openAppSettings => 'Open App Settings';

  @override
  String get disappearingMediaTitle => 'Disappearing Media';

  @override
  String get disappearingOff => 'Off (Keep Permanent)';

  @override
  String get disappearingOffDesc => 'Recipient can view and replay anytime';

  @override
  String get disappearsImmediately => 'Disappears immediately after opening';

  @override
  String disappearsAfterSeconds(int seconds) {
    return 'Disappears ${seconds}s after opening';
  }

  @override
  String get forwardToTitle => 'Forward to...';

  @override
  String get searchChatsPeople => 'Search chats or people...';

  @override
  String get viewActivityAction => 'View Activity';

  @override
  String get openInMapsAction => 'Open in Maps';

  @override
  String get reactTooltip => 'React';

  @override
  String get moreOptionsTooltip => 'More options';

  @override
  String get failedToLoadVideo => 'Failed to load video';

  @override
  String addedItemToPantryToast(String name) {
    return 'Added $name to your pantry!';
  }

  @override
  String addedItemToShoppingToast(String name) {
    return 'Added $name to shopping list!';
  }

  @override
  String get closePollAction => 'Close Poll';

  @override
  String sentToRoomToast(String roomName) {
    return 'Sent to $roomName!';
  }

  @override
  String get startingRecording => 'Starting recording...';

  @override
  String get continueRecordingTooltip => 'Continue recording';

  @override
  String get pauseAndPreviewTooltip => 'Pause & Preview';

  @override
  String get pleaseEnterPollQuestion => 'Please enter a poll question';

  @override
  String get pleaseProvideAtLeastTwoOptions => 'Please provide at least 2 options';

  @override
  String failedToCreatePoll(String error) {
    return 'Failed to create poll: $error';
  }

  @override
  String get tabLists => 'Lists';

  @override
  String get searchCollectionsPrompt => 'Explore curated recipe lists and cookbooks';

  @override
  String get sortQuickest => 'Quickest';

  @override
  String get sortRating => 'Highest Rated';

  @override
  String get sortPantryMatch => 'Pantry Match';

  @override
  String get sortExpiringSoon => 'Expiring Soonest';

  @override
  String get sortNameAz => 'Name (A-Z)';

  @override
  String get sortQuantity => 'Quantity';

  @override
  String get sortCost => 'Budget';

  @override
  String get sortDefault => 'Default';

  @override
  String get sortBy => 'Sort By';

  @override
  String get sortToBuyFirst => 'To Buy First';

  @override
  String get filterDietary => 'Dietary';

  @override
  String get filterMealType => 'Meal Type';

  @override
  String get filterHalal => 'Halal';

  @override
  String get filterVegetarian => 'Vegetarian';

  @override
  String get filterVegan => 'Vegan';

  @override
  String get filterGlutenFree => 'Gluten-Free';

  @override
  String get filterExpiringSoon => 'Expiring Soon';

  @override
  String get filterLowStock => 'Low Stock';

  @override
  String get filterUnchecked => 'To Buy';

  @override
  String get filterChecked => 'Completed';

  @override
  String get kitchenActionHubTitle => 'Kitchen Actions';

  @override
  String get kitchenActionHubSubtitle => 'Scan, capture, or add items';

  @override
  String get kitchenToolsTitle => 'Kitchen Tools';

  @override
  String get kitchenToolsSubtitle => 'AI chef, market radar, and smart integrations';

  @override
  String get kitchenInsightsTitle => 'Kitchen Insights';

  @override
  String get kitchenInsightsExpand => 'Show insights';

  @override
  String get kitchenInsightsCollapse => 'Hide insights';

  @override
  String kitchenInsightsCount(int count) {
    return '$count insights available';
  }

  @override
  String get recipeTabCook => 'Cook';

  @override
  String get recipeTabCost => 'Cost';

  @override
  String get recipeTabVariations => 'Variations';

  @override
  String get recipeTabReviews => 'Reviews';

  @override
  String recipeAddMissingToShopping(int count) {
    return 'Add Missing ($count) to Shopping';
  }

  @override
  String get startCookingCta => 'Start Cooking';

  @override
  String get add => 'Add';

  @override
  String homeGreetingMorning(String name) {
    return 'Good morning, $name';
  }

  @override
  String homeGreetingAfternoon(String name) {
    return 'Good afternoon, $name';
  }

  @override
  String homeGreetingEvening(String name) {
    return 'Good evening, $name';
  }

  @override
  String get homeGreetingChef => 'Chef';

  @override
  String get homeTodayPlanTitle => 'Today\'s Cooking Plan';

  @override
  String get homeReadyToCookHeroTitle => 'Ready to Cook Tonight';

  @override
  String get homeReadyToCookHeroSubtitle => 'You have all ingredients in your pantry!';

  @override
  String get homeEmptyHeroTitle => 'What\'s cooking today?';

  @override
  String get homeEmptyHeroSubtitle => 'Explore recipes matched to your pantry ingredients or generate a new dish with AI.';

  @override
  String get homeStartCooking => 'Start Cooking';

  @override
  String get homeExploreRecipes => 'Explore Recipes';

  @override
  String get homeQuickActionReadyToCook => 'Ready to Cook';

  @override
  String get homeQuickActionAiRecipe => 'AI Recipe';

  @override
  String get homeQuickActionMealPlan => 'Meal Plan';

  @override
  String get homeQuickActionFoodReels => 'Slera Bites';

  @override
  String get homeFilterAll => 'All Recipes';

  @override
  String homeFilterReadyToCook(int count) {
    return 'Ready to Cook ($count)';
  }

  @override
  String homeFilterPantryMatch(int count) {
    return 'Pantry Match ($count)';
  }

  @override
  String homeKitchenPulseInStock(int count) {
    return '$count in pantry';
  }

  @override
  String homeKitchenPulseToBuy(int count) {
    return '$count to buy';
  }

  @override
  String homeKitchenPulseExpiring(int count) {
    return '$count expiring soon';
  }

  @override
  String get homeUpgradeNow => 'Upgrade Now';

  @override
  String get homeNoReelsFound => 'No video bites yet';

  @override
  String homeDaysLeft(int days) {
    return '${days}d left';
  }

  @override
  String get homeExpiredBadge => 'Expired';

  @override
  String get foodIntelligenceActionLabel => 'Food Intel';

  @override
  String foodIntelligenceCommercialServings(int count) {
    return '$count portions';
  }

  @override
  String get cateringSellingPriceLabel => 'Selling Price / Portion';

  @override
  String get cateringTotalQuotationLabel => 'Total Quotation';

  @override
  String get cateringInternalFinancialSummary => 'Internal Financial Summary';

  @override
  String get cateringFoodCostPctLabel => 'Food Cost (COGS) %';

  @override
  String get cateringTotalCogsLabel => 'Total COGS';

  @override
  String get cateringGrossProfitLabel => 'Estimated Gross Profit';

  @override
  String cateringShareQuotationSubject(String title) {
    return 'Catering Quotation - $title';
  }

  @override
  String get tierActiveBadge => 'Active Tier';

  @override
  String get foodIntelligenceOpenHub => 'Explore Food Intelligence Hub';

  @override
  String get marketRadarMyBasketTab => 'My Basket';

  @override
  String get marketRadarCommodityTab => 'Market Index';

  @override
  String get marketRadarCheapestOneStop => 'Cheapest One-Stop Store';

  @override
  String marketRadarSaveAmount(String amount) {
    return 'Save $amount';
  }

  @override
  String get marketRadarSmartBrandTitle => 'Smart Brand Optimization';

  @override
  String get marketRadarSmartBrandSubtitle => 'Trade down to quality alternative brands & store labels';

  @override
  String marketRadarSmartBrandSavings(String amount) {
    return 'Save up to $amount with smart brand choices';
  }

  @override
  String get marketRadarSplitTripTitle => 'Smart Split-Trip Strategy';

  @override
  String get marketRadarSplitTripSubtitle => 'Buy packaged staples at minimarket & fresh produce at traditional market';

  @override
  String marketRadarSplitTripSavings(String amount) {
    return 'Save an extra $amount by splitting your trip';
  }

  @override
  String get marketRadarOriginalChoices => 'Original';

  @override
  String get marketRadarSmartChoices => 'Smart Brands';

  @override
  String get marketRadarPlusBadge => 'Slera Plus';

  @override
  String get marketRadarApplyAlternative => 'Apply';

  @override
  String get marketRadarApplied => 'Applied';

  @override
  String get marketRadarEmptyBasketPrompt => 'Add items to your shopping list to see store & brand price comparisons.';

  @override
  String get marketRadarUpgradeForFullRoute => 'Upgrade to Slera Plus to unlock full item routing & maximum brand savings.';

  @override
  String get marketRadarSembakoTab => '9 Essential Staples';

  @override
  String get marketRadarTopMovers => 'Today\'s Biggest Movers';

  @override
  String get marketRadarSearchHint => 'Search rice, eggs, chili...';

  @override
  String get marketRadarCatAll => 'All';

  @override
  String get marketRadarCatStrategic => 'Strategic Commodities';

  @override
  String get marketRadarCatProtein => 'Meat & Protein';

  @override
  String get marketRadarCatProduce => 'Produce & Spices';

  @override
  String get marketRadarCatPantry => 'Pantry & Oils';

  @override
  String get marketRadarEmptyCommodityTitle => 'No Price Index Recorded';

  @override
  String get marketRadarEmptyCommodityMsg => 'No regional price data has been recorded yet for this category or region. Community receipts will update this index.';

  @override
  String get marketRadarEmptySembakoTitle => 'Staples Data Not Available';

  @override
  String get marketRadarEmptySembakoMsg => 'No aggregate staple survey data recorded for this region yet. Data updates automatically when transactions occur.';

  @override
  String get marketRadarBannerTitle => 'Food Price Trends & Index';

  @override
  String get marketRadarBannerSubtitle => 'Track staples price movements & cheapest stores near you';

  @override
  String get marketRadarLiveBadge => 'LIVE';

  @override
  String get marketRadarOfflineBadge => 'Saved (Offline)';

  @override
  String get marketRadarStrategicBadge => 'Strategic';

  @override
  String marketRadarRangeLabel(String min, String max, String unit) {
    return 'Range: $min - $max / $unit';
  }

  @override
  String marketRadarRangeNoUnitLabel(String min, String max) {
    return 'Range: $min - $max';
  }

  @override
  String get marketRadarStableBadge => 'Stable';

  @override
  String get marketRadarTradMarket => 'Traditional Market';

  @override
  String get marketRadarSupermarket => 'Supermarket';

  @override
  String get marketRadarCheapestBadge => 'Cheapest';

  @override
  String get marketRadarNational => 'National';

  @override
  String marketRadarLoadFailed(String error) {
    return 'Failed to load commodity index: $error';
  }

  @override
  String get marketRadarSembakoSectionTitle => '9 Essential Staples (Sembako)';

  @override
  String get settingsStorageManagementSubtitle => 'Manage caches & offline storage';

  @override
  String get settingsVoiceCommandsTitle => 'Voice Commands Guide';

  @override
  String get settingsVoiceCommandsSubtitle => 'View supported kitchen voice commands';

  @override
  String get settingsWhoCanMessageTitle => 'Who can message you';

  @override
  String get settingsWhoCanMessageSubtitle => 'Choose who is allowed to send you direct chat messages';

  @override
  String get storageAppCacheAndData => 'App Cache & Data';

  @override
  String get storageLegendImages => 'Images';

  @override
  String get storageLegendAudioVideo => 'Audio / Video';

  @override
  String get storageLegendChatMedia => 'Chat Media';

  @override
  String get storageLegendTempFiles => 'Temporary Files';

  @override
  String get storageCategoriesTitle => 'Storage Categories';

  @override
  String get storageClearAllButton => 'Clear All Cached Media';

  @override
  String get storageOfflineActiveTitle => 'Offline Access Active';

  @override
  String get storageOfflineActiveDesc => 'Recipes, Pantry, Shopping, and Cooking Mode work automatically offline using local disk cache.';

  @override
  String storageClearedSuccess(String label) {
    return '$label cleared';
  }

  @override
  String get storageClearAllConfirmDesc => 'This will remove all downloaded media, cached recipe images, voice notes, and temporary preview files from your device. Data stored on the server will not be deleted.';

  @override
  String get storageClearAllConfirmAction => 'Clear All';

  @override
  String get storageAllCachesLabel => 'All caches';

  @override
  String get storageImageCacheLabel => 'Image cache';

  @override
  String get storageAudioVideoCacheLabel => 'Audio & video cache';

  @override
  String get storageChatMediaCacheLabel => 'Chat media cache';

  @override
  String get storageTempFilesLabel => 'Temporary files';

  @override
  String zeroWasteAlert(int count) {
    return 'Zero-Waste Alert: $count Expiring Items';
  }

  @override
  String zeroWastePointsBonus(int points) {
    return 'Prevent waste & earn +$points Slera Points!';
  }

  @override
  String pantryConsumedToast(String name) {
    return '$name consumed';
  }

  @override
  String get pantryChefIdeasPantryOnly => 'Ask Chef Slera for pantry-only ideas...';

  @override
  String get pantryChefIdeasExtras => 'Ask Chef Slera (+extra ingredients allowed)...';

  @override
  String recipeServingsAndIngredients(num servings, int count) {
    return '$servings Servings • $count Ingredients';
  }

  @override
  String recipeMoreItemsCount(int count) {
    return '+$count more items';
  }

  @override
  String get pantryChefWelcomeGreeting => 'Hello! I\'m Chef Slera. Tell me what kind of dish you\'re in the mood for, or ask me for recipe ideas using your selected pantry ingredients!';

  @override
  String get pantryChefErrorMessage => 'I had a little trouble checking the recipe pantry instructions. Could you try asking me again?';

  @override
  String get pantryChefBannerTitle => 'Chef Slera — Cook from Pantry';

  @override
  String get pantryChefBannerSubtitle => 'Generate custom recipes with AI using your owned ingredients.';

  @override
  String get minThresholdLabel => 'Min Threshold (≤)';

  @override
  String get restockAmountLabel => 'Restock Amount (+)';

  @override
  String get triggerWhenLow => 'When Low';

  @override
  String get triggerWeekly => 'Weekly';

  @override
  String get triggerBoth => 'Both';

  @override
  String substitutionsForIngredient(String ingredient) {
    return 'Substitutions for \"$ingredient\"';
  }

  @override
  String get noSubstitutionsFound => 'No direct substitutions found.';

  @override
  String get inYourPantry => 'In Your Pantry';

  @override
  String estimatedSavings(num percent) {
    return 'Save ~$percent%';
  }

  @override
  String communityVerified(int count) {
    return '$count verified';
  }

  @override
  String substitutionRatio(String ratio) {
    return 'Ratio: $ratio';
  }

  @override
  String useSubstitution(String name) {
    return 'Use $name';
  }

  @override
  String get failedToLoadSubstitutions => 'Failed to load substitutions';

  @override
  String get enterCreatorHandlePrompt => 'Please enter your creator handle';

  @override
  String get recipeClaimedSuccess => '👑 Recipe successfully claimed! Authorship updated.';

  @override
  String get claimVerificationFailed => 'Claim verification failed.';

  @override
  String get claimSubmissionFailed => 'Failed to submit claim request.';

  @override
  String get unknownCreator => 'Unknown Creator';

  @override
  String originalImportedCreator(String creator) {
    return 'Original imported creator: \"$creator\"';
  }

  @override
  String get quotationSummaryTitle => '📋 *CATERING QUOTATION SUMMARY*';

  @override
  String quotationMenuLabel(String title) {
    return 'Menu: $title';
  }

  @override
  String quotationVolumeLabel(int servings) {
    return 'Volume: $servings servings';
  }

  @override
  String quotationSellingPriceLabel(String price) {
    return 'Selling Price: $price / serving';
  }

  @override
  String quotationTotalValueLabel(String total) {
    return 'Total Quotation Value: $total';
  }

  @override
  String get quotationFinancialAnalysisTitle => '📊 *COGS & MARGIN ANALYSIS (INTERNAL)*';

  @override
  String quotationEstimatedCogsLabel(String cogs, String pct) {
    return 'Estimated COGS: $cogs / serving ($pct%)';
  }

  @override
  String quotationTotalCogsLabel(String cogs) {
    return 'Total Material COGS: $cogs';
  }

  @override
  String quotationProjectedProfitLabel(String profit, String pct) {
    return 'Projected Gross Profit: $profit ($pct% Margin)';
  }

  @override
  String get quotationTopDriversTitle => '🥩 *LARGEST COST DRIVERS (PARETO)*:';

  @override
  String get quotationCreatedWithSlera => 'Generated via Slera Food Intelligence ⚡';

  @override
  String get errorAppIntegrityFailed => 'App integrity verification failed. This usually happens on release builds if App Check or Play Integrity is not fully configured.';

  @override
  String get errorTooManyAttemptsRateLimit => 'Too many attempts. You have reached a temporary rate limit. Please wait a few minutes before trying to parse another recipe.';

  @override
  String get errorAiQuotaPermissionDenied => 'Permission denied. Ensure you are signed in and have sufficient quota for AI features.';

  @override
  String shoppingBoughtBy(String shopperName) {
    return 'Bought by $shopperName';
  }

  @override
  String shoppingAddedBy(String addedByName) {
    return 'Added by $addedByName';
  }

  @override
  String get shoppingExportCart => 'Export Cart';

  @override
  String get shoppingStorePriceSpread => 'Store Price Spread';

  @override
  String shoppingSaveUpTo(String percent) {
    return 'Save up to $percent%';
  }

  @override
  String shoppingExportCartSubtitle(int count) {
    return 'Select your preferred grocery delivery store ($count items)';
  }

  @override
  String get storeClipboardWhatsApp => 'Clipboard / WhatsApp Text';

  @override
  String shoppingCartCopiedOpening(String store) {
    return 'Cart list copied to clipboard & opening $store!';
  }

  @override
  String get shoppingCartCopied => 'Cart list copied to clipboard!';

  @override
  String stepNumberBadge(int number) {
    return 'STEP $number';
  }

  @override
  String groupCookActive(int count) {
    return 'Group Cook ($count active)';
  }

  @override
  String get assignStep => 'Assign Step';

  @override
  String get startGroupCook => 'Start Group Cook';

  @override
  String get groupCookStarted => 'Group cook session started!';

  @override
  String get groupCookEnded => 'Group cook session ended';

  @override
  String get endGroupCook => 'End Group Cook';

  @override
  String get leaveGroupCook => 'Leave Group Cook';

  @override
  String get mealPrepBatchTitle => 'Meal Prep Batch & Order';

  @override
  String mealPrepBatchSummary(int count, int minutes) {
    return '$count Recipes Batching • ~$minutes min';
  }

  @override
  String mealPrepCompletedTasks(int done, int total) {
    return '$done / $total done';
  }

  @override
  String get mealPrepTimeline => 'Prep Timeline';

  @override
  String get mealPrepCombinedGrocery => 'Combined Grocery';

  @override
  String get mealPrepStorageReheat => 'Storage & Reheat';

  @override
  String get instantFixes => 'Instant Fixes';

  @override
  String get askAiChef => 'Ask AI Chef';

  @override
  String get dishStyle => 'Dish Style:';

  @override
  String get dishStyleAll => 'All';

  @override
  String get dishStyleSoups => 'Soups & Stews';

  @override
  String get dishStyleStirFry => 'Stir-fry & Dry';

  @override
  String get tasteTroubleshootingPrompt => 'Still need custom troubleshooting?';

  @override
  String get tasteTroubleshootingDesc => 'Templates above cover 90% of emergencies. For multi-factor compound taste issues, escalate to AI Chef.';

  @override
  String get consultAiChef => 'Consult AI Chef';

  @override
  String inYourPantryItem(String item) {
    return 'In Your Pantry: $item';
  }

  @override
  String get aiChefDiagnosis => 'AI Chef Diagnosis';

  @override
  String get actionSteps => 'Action Steps:';

  @override
  String utilizingPantryStock(String item) {
    return 'Utilizing your pantry stock: $item';
  }

  @override
  String get cookingFinishFailed => 'Failed to finalize cooking and update pantry. Please try again.';

  @override
  String get feedAll => 'All';

  @override
  String get feedCookable => 'Cookable';

  @override
  String get noCookableVideos => 'No Cookable Videos Found';

  @override
  String get noVideosAvailable => 'No videos available';

  @override
  String get noCookableVideosDesc => 'You don\'t have 100% of the required ingredients in your pantry for current videos.';

  @override
  String get checkBackLaterBites => 'Check back later for new bites!';

  @override
  String get goToPantry => 'Go to Pantry';

  @override
  String get savedAction => 'Saved';

  @override
  String get saveAction => 'Save';

  @override
  String get reportBite => 'Report Bite';

  @override
  String get shareViaOtherApps => 'Share via other apps...';

  @override
  String get uploadBiteVideo => 'Upload Bite Video';

  @override
  String get failedToLoadRecipes => 'Failed to load recipes';

  @override
  String get notSignedIn => 'Not signed in';

  @override
  String get attachRecipeRequired => 'Please attach a structured recipe to this Bite.';

  @override
  String get selectVideoFileRequired => 'Please select a video file.';

  @override
  String get enterBiteTitleRequired => 'Please enter a title for your Bite.';

  @override
  String get bitePublishedSuccess => 'Bite published! It is now submitted and ready for cooking.';

  @override
  String get categoryCookingHacks => 'Cooking Hacks';

  @override
  String get categoryQuickMeals => 'Quick Meals';

  @override
  String get categoryUrbanGarden => 'Urban Garden';

  @override
  String get categoryHardwareReview => 'Hardware Review';

  @override
  String get categoryBakingPastry => 'Baking & Pastry';

  @override
  String get categoryStreetFood => 'Street Food';

  @override
  String messagesRestrictedFromUser(String name) {
    return '$name only accepts messages from accounts they follow.';
  }

  @override
  String get likeBiteFailed => 'Failed to update like status. Please try again.';

  @override
  String get saveBiteFailed => 'Failed to save bite. Please try again.';

  @override
  String get biteCommentsAttachedRecipe => 'Comments on attached recipe';

  @override
  String get monthlyBilling => 'Monthly';

  @override
  String get annualBilling => 'Annual';

  @override
  String savePercent(String percent) {
    return 'Save $percent%';
  }

  @override
  String get mostPopularBadge => 'MOST POPULAR';

  @override
  String get recentSearches => 'Recent Searches';

  @override
  String get clearHistory => 'Clear History';

  @override
  String get searchSuggestions => 'Suggestions';

  @override
  String get popularSearches => 'Popular Searches';

  @override
  String get noSearchHistory => 'No recent searches';

  @override
  String get leaveGroupConfirmTitle => 'Leave Group';

  @override
  String get leaveGroupConfirmMessage => 'Are you sure you want to leave this group? You will no longer receive new messages.';

  @override
  String get deleteGroupConfirmTitle => 'Delete Group';

  @override
  String get deleteGroupConfirmMessage => 'Are you sure you want to delete this group? All messages and media will be removed for everyone.';

  @override
  String get sharingRestrictedToast => 'Sharing restricted in this chat';

  @override
  String get sharingEnabledToast => 'Sharing enabled for this chat';

  @override
  String get householdCodeCopied => 'Household code copied to clipboard';

  @override
  String get addFromHousehold => 'Add from Household';

  @override
  String get noBlockedUsers => 'No blocked users';

  @override
  String get failedToLoadBlockedUsers => 'Failed to load blocked users';

  @override
  String userUnblockSuccess(String name) {
    return '$name has been unblocked.';
  }

  @override
  String failedToUnblockUser(String error) {
    return 'Failed to unblock user: $error';
  }

  @override
  String get unblock => 'Unblock';

  @override
  String get noReportsSubmitted => 'No reports submitted';

  @override
  String get failedToLoadReports => 'Failed to load reports';

  @override
  String reportReasonPrefix(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get soundAndHaptics => 'Sound & Haptics';

  @override
  String get soundHapticsSubtitle => 'Polite auditory feedback and tactile cues for shopping, pantry, cooking, and calling.';

  @override
  String get soundEffectsTitle => 'Sound Effects';

  @override
  String get soundEffectsSubtitle => 'Play audio cues for taps, items, alarms, and messages';

  @override
  String get hapticFeedbackTitle => 'Haptic Feedback';

  @override
  String get hapticFeedbackSubtitle => 'Vibrate lightly on selections, toggles, and completed actions';

  @override
  String get browseOtherAppsDesc => 'Choose File Manager, Google Drive, Gallery...';

  @override
  String get selectAlbum => 'Select Album';

  @override
  String get ephemeralPickerDesc => 'Choose how long the recipient can view or listen to this media.';

  @override
  String failedToPickImage(String error) {
    return 'Failed to pick image: $error';
  }

  @override
  String failedToCreateGroup(String error) {
    return 'Failed to create group: $error';
  }

  @override
  String get collabListSubtitle => 'Allow others to add recipes and bites to this list.';

  @override
  String get householdListSubtitle => 'Household members will automatically get edit access.';

  @override
  String get noListsYet => 'No lists yet. Create your first list above!';

  @override
  String get creatingAction => 'Creating...';

  @override
  String get noFlexibleMealsQueued => 'No flexible meals queued. Save recipes as flexible plans to cook anytime without setting a specific date.';

  @override
  String get specificDate => 'Specific Date';

  @override
  String get addedToFlexibleQueue => 'Added to flexible cook-anytime queue. You can schedule a specific date whenever you are ready.';

  @override
  String get noPantryItemsInStock => 'No pantry items in stock. Add items to your pantry to cook!';

  @override
  String get biteTitle => 'Bite Title';

  @override
  String get biteCategory => 'Category';

  @override
  String get captionAndKitchenTips => 'Caption & Kitchen Tips';

  @override
  String get captionKitchenTipsHint => 'Share the secret techniques, substitutions, or cooking tips for this Bite...';

  @override
  String get uploadVideo => 'Upload Video';

  @override
  String get uploadVideoSubtitle => 'Record or select a video from gallery (Max 3 min)';

  @override
  String get videoSelected => 'Video Selected';

  @override
  String get attachedRecipe => 'Attached Recipe';

  @override
  String get linkStructuredRecipe => 'Link a Structured Recipe';

  @override
  String get linkRecipeExplanation => 'Allows viewers to cook, shop ingredients, and follow steps';

  @override
  String get upgradeAdFree => 'Upgrade for Ad-Free Experience';

  @override
  String get switchedBadge => 'SWITCHED';

  @override
  String get swappableBadge => 'SWAPPABLE';

  @override
  String originallyWithIngredient(String name) {
    return 'Originally: $name';
  }

  @override
  String get costDriversSubtitle => 'The following ingredients contribute most to the total cost. Negotiating or substituting these has the largest impact on margin.';

  @override
  String costDriversCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ingredients',
      one: '1 ingredient',
    );
    return '$_temp0';
  }

  @override
  String get clearSearch => 'Clear search';

  @override
  String noSearchResultsForQuery(String query) {
    return 'No results found for \"$query\"';
  }

  @override
  String get noSearchResultsHint => 'Check spelling or try searching with simpler keywords.';

  @override
  String get searchBitesInitialTitle => 'Explore Cooking Bites';

  @override
  String get searchBitesInitialMessage => 'Watch short cooking videos and kitchen tips from the community.';

  @override
  String get searchCollectionsInitialTitle => 'Explore Recipe Collections';

  @override
  String get searchCollectionsInitialMessage => 'Browse curated meal plans, party menus, and themed cookbooks.';

  @override
  String get searchCreatorsInitialTitle => 'Discover Creators & Foodies';

  @override
  String get searchCreatorsInitialMessage => 'Find home cooks, food bloggers, and chefs to follow.';

  @override
  String pantrySearchEmpty(String query) {
    return 'No pantry ingredients match \"$query\"';
  }

  @override
  String shoppingSearchEmpty(String query) {
    return 'No shopping items match \"$query\"';
  }

  @override
  String featureTemporarilyUnavailable(String feature) {
    return '$feature is temporarily unavailable.';
  }

  @override
  String subscriptionUpgradeSuccess(String tier) {
    return 'Successfully upgraded to $tier!';
  }

  @override
  String get errorMustAgreeTerms => 'You must agree to the Terms of Service and Privacy Policy.';

  @override
  String savedToCollectionNamed(String name) {
    return 'Saved to \"$name\"';
  }

  @override
  String receiptInboxAppliedToast(int count, String storeName) {
    return '$count items from $storeName added!';
  }

  @override
  String get openChat => 'Open chat';

  @override
  String get highQualitySendingEnabled => 'High quality sending enabled';

  @override
  String get standardCompressionEnabled => 'Standard compression enabled';

  @override
  String get photoUnavailable => 'Photo unavailable';

  @override
  String get messageEdited => 'edited';

  @override
  String get noVoiceNotes => 'No voice notes';

  @override
  String get adminRole => 'Admin';

  @override
  String selectedCount(int count) {
    return 'Selected ($count)';
  }

  @override
  String get reactions => 'Reactions';

  @override
  String get locating => 'Locating...';

  @override
  String get noItemsYet => 'No items yet';

  @override
  String completedByName(String name) {
    return 'Completed by $name';
  }

  @override
  String get tasksAndItems => 'Tasks & Items';

  @override
  String get setGroupIcon => 'Set Group Icon';

  @override
  String get recentChats => 'Recent Chats';

  @override
  String get contactsAndFollowing => 'Contacts & Following';

  @override
  String get pollAnonymous => 'Anonymous';

  @override
  String get pollClosed => 'Closed';

  @override
  String stepCurrentOfTotal(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get errorPlayingVideo => 'Error playing video';

  @override
  String get listCollaboratorsDescription => 'People who can add and remove recipes & bites in this list.';

  @override
  String get privateList => 'Private List';

  @override
  String get sharedLabel => 'Shared';

  @override
  String get flexibleAnytime => 'Flexible (Anytime)';

  @override
  String get flexiblePlansCookAnytime => 'Flexible Plans (Cook Anytime)';

  @override
  String matchesYourRestrictions(String violations) {
    return 'Matches your restrictions: $violations';
  }

  @override
  String get commonAlternatives => 'Common alternatives:';

  @override
  String get presetBatchScale => 'Batch Scale Presets:';

  @override
  String priceChangePercent(String percent) {
    return 'Change: $percent%';
  }

  @override
  String priceComparisonLabel(String baseline, String entered, String unit) {
    return 'Avg: $baseline ➔ New: $entered / $unit';
  }

  @override
  String get unableToLoadReviews => 'Unable to load reviews. Check console for index requirement.';

  @override
  String cookedCountTimes(int count) {
    return 'Cooked this $count times';
  }

  @override
  String get failedToLoadVideoFeed => 'Failed to load video feed';

  @override
  String get createRecipeOrSearchToLink => 'Create a recipe first or search existing ones to link to your Bite.';

  @override
  String get consumeAction => 'Consume';

  @override
  String get addToCartAction => 'Add to Cart';

  @override
  String regionalPriceAdjustment(String regionName, int discount) {
    return 'Regional Price for $regionName ($discount% Purchasing Power Adjustment)';
  }

  @override
  String everythingIncludedInTier(String tier) {
    return 'Everything included in $tier';
  }

  @override
  String get riskFreeCancelAnytime => 'Risk-free. Cancel anytime in App Store or Google Play.';

  @override
  String addedByAuthor(String authorName) {
    return 'Added by $authorName';
  }

  @override
  String get errorDisplayingSection => 'Something went wrong displaying this section.';

  @override
  String attachMediaCount(int count, String mediaType) {
    return 'Attach $count $mediaType';
  }

  @override
  String pantryContextCount(int count) {
    return 'Pantry Context ($count items)';
  }

  @override
  String totalAmount(String amount) {
    return 'Total: $amount';
  }

  @override
  String startTimeLabel(String time) {
    return 'Start: $time';
  }

  @override
  String endTimeLabel(String time) {
    return 'End: $time';
  }

  @override
  String barcodeLabel(String barcode) {
    return 'Barcode: $barcode';
  }

  @override
  String typeLabel(String type) {
    return 'Type: $type';
  }

  @override
  String errorWithDetails(String error) {
    return 'Error: $error';
  }

  @override
  String effectiveDatePrefix(String date) {
    return 'Effective Date: $date';
  }

  @override
  String get groupLabel => 'Group';

  @override
  String participantsCount(int count) {
    return 'Participants ($count)';
  }

  @override
  String get noRecipesAvailable => 'No recipes available';

  @override
  String get shoppingTripTitle => 'Shopping Trip';

  @override
  String get sendInHighQuality => 'Send in High Quality';

  @override
  String get highQualityActive => 'High Quality (Active)';

  @override
  String get enableSharing => 'Enable sharing';

  @override
  String get disableSharing => 'Disable sharing';

  @override
  String get paywallFeatureAiCredits => '⚡ Monthly Slera Sparks for Imports & Chef AI';

  @override
  String get paywallFeatureAdFree => '🚫 100% Ad-Free Feed & Cooking Guidance';

  @override
  String get paywallFeatureHousehold => '👨‍👩‍👧 Shared Household Kitchen & Pooled Sparks';

  @override
  String get paywallFeaturePriceRadar => '📊 Real-Time Grocery Basket Price Radar';

  @override
  String get paywallFeatureVoicePantry => '🎙️ Hands-Free Voice Pantry & Shopping Assistant';

  @override
  String get paywallFeatureOfflineCache => '📥 Unlimited Offline Recipe Saving';

  @override
  String attachSelectedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Attach $count items',
      one: 'Attach 1 item',
    );
    return '$_temp0';
  }

  @override
  String privacyPolicyContact(String email) {
    return 'For questions, contact: $email';
  }

  @override
  String get simulateScan => 'Simulate Scan';

  @override
  String get scannerActive => 'SCANNER ACTIVE';

  @override
  String get barcodeScannerSimulationMode => 'Barcode Scanner (Simulation Mode)';

  @override
  String get simulateScannedProduct => 'Simulate Scanned Product';

  @override
  String get viewOnceOption => '1x View Once';

  @override
  String secondsTimerOption(int seconds) {
    return '$seconds Seconds Timer';
  }

  @override
  String get alarmFinishedBanner => '🔔 ALARM FINISHED!';

  @override
  String get addOneMinuteAction => '+1m';

  @override
  String get addShoppingAction => '+ Shopping';

  @override
  String get cookableNow100 => '100% Cookable Now';

  @override
  String pantryMatchNeedsItems(int pct, int count) {
    return '$pct% Match • Needs $count items';
  }

  @override
  String get searchEmoji => 'Search emoji';

  @override
  String get stickers => 'Stickers';

  @override
  String get addSticker => 'Add Sticker';

  @override
  String get customStickers => 'Custom Stickers';

  @override
  String get searchStickers => 'Search stickers';

  @override
  String get gifs => 'GIFs';

  @override
  String get searchGifs => 'Search GIFs';

  @override
  String get savedGifs => 'Saved GIFs';

  @override
  String get emojiTab => 'Emoji';

  @override
  String get emojiCatRecent => 'Recent';

  @override
  String get emojiCatFavorites => 'Favorites';

  @override
  String get emojiCatSmileys => 'Smileys & People';

  @override
  String get emojiCatGestures => 'Gestures & Body';

  @override
  String get emojiCatFood => 'Food & Drink';

  @override
  String get emojiCatAnimals => 'Animals & Nature';

  @override
  String get emojiCatActivities => 'Activities';

  @override
  String get emojiCatTravel => 'Travel & Places';

  @override
  String get emojiCatObjects => 'Objects & Symbols';

  @override
  String get emojiEmptyFavorites => 'Long-press any emoji to add to Favorites';

  @override
  String get emojiEmptyRecent => 'No recently used emojis';

  @override
  String get emojiNoResults => 'No emojis found';

  @override
  String get stickerAllPacks => 'All Packs';

  @override
  String stickerMyStickersCount(int count) {
    return 'My Stickers ($count)';
  }

  @override
  String get stickerEmptyFavorites => 'Long-press a sticker to favorite it';

  @override
  String get stickerEmptyRecent => 'No recent stickers';

  @override
  String get stickerNoResults => 'No stickers found';

  @override
  String get stickerAddedToast => 'Custom sticker added';

  @override
  String get stickerRemovedFromFavorites => 'Removed from Favorites';

  @override
  String get stickerAddedToFavorites => 'Added to Favorites';

  @override
  String get stickerRemoveAction => 'Remove from Favorites';

  @override
  String get stickerAddFavoriteAction => 'Add to Favorites';

  @override
  String get stickerDeleteCustomAction => 'Delete Custom Sticker';

  @override
  String get stickerSendAction => 'Send Sticker';

  @override
  String get gifTrending => 'Trending';

  @override
  String get gifCatCooking => 'Cooking';

  @override
  String get gifCatFood => 'Food';

  @override
  String get gifCatReaction => 'Reaction';

  @override
  String get gifCatCelebration => 'Celebration';

  @override
  String get gifEmptySaved => 'Long-press a GIF to save it';

  @override
  String get gifEmptyRecent => 'No recent GIFs';

  @override
  String get gifNoResults => 'No GIFs found';

  @override
  String get gifRemovedFromSaved => 'Removed from Saved GIFs';

  @override
  String get gifAddedToSaved => 'Saved to GIFs';

  @override
  String get gifUnsaveAction => 'Remove from Saved GIFs';

  @override
  String get gifSaveAction => 'Save GIF';

  @override
  String get gifSendAction => 'Send GIF';

  @override
  String get gifBadgeLabel => 'GIF';

  @override
  String get chatCookingActivity => 'Cooking Activity';

  @override
  String get chatGroceryTrip => 'Grocery Trip';

  @override
  String get chatPollMultipleChoice => 'Multiple choice';

  @override
  String get chatPollSingleChoice => 'Single choice';

  @override
  String get chatOpenInMaps => 'Open in Maps';

  @override
  String get chatSharedRecipe => 'Shared Recipe';

  @override
  String get chatViewRecipe => 'View Recipe';

  @override
  String get chatVoiceMessage => 'Voice Message';

  @override
  String chatPantryLocation(String location) {
    return 'Location: $location';
  }

  @override
  String chatExpiresOn(String date) {
    return 'Expires $date';
  }

  @override
  String get chatExpired => 'Expired';

  @override
  String get chatExpiresInDay => 'Expires in 1 day';

  @override
  String chatExpiresInDays(int days) {
    return 'Expires in $days days';
  }

  @override
  String get pantryChefNewChat => 'New Chat';

  @override
  String pantryChefSelectAll(int count) {
    return 'All ($count)';
  }

  @override
  String pantryChefSelectedCount(int selected, int total) {
    return '$selected of $total selected';
  }

  @override
  String get pantryChefPersonalizationOn => 'Profile active';

  @override
  String get pantryChefPersonalizationOff => 'Guest mode';

  @override
  String pantryChefPersonalizationSummary(String summary) {
    return 'Respects $summary';
  }

  @override
  String pantryChefPersonalizationServings(int count) {
    return '$count servings';
  }

  @override
  String get pantryChefQuickQuickLabel => 'Quick < 15m';

  @override
  String get pantryChefQuickQuickPrompt => 'Suggest a fast recipe under 15 minutes using my ingredients.';

  @override
  String get pantryChefQuickComfortLabel => 'Comfort Food';

  @override
  String get pantryChefQuickComfortPrompt => 'Create a cozy, comforting home-cooked recipe using my ingredients.';

  @override
  String get pantryChefQuickProteinLabel => 'High Protein';

  @override
  String get pantryChefQuickProteinPrompt => 'Create a high-protein recipe prioritized for my ingredients.';

  @override
  String get pantryChefQuickBreakfastLabel => 'Breakfast';

  @override
  String get pantryChefQuickBreakfastPrompt => 'Suggest a simple, tasty breakfast recipe using my ingredients.';

  @override
  String get pantryChefTweakFaster => 'Faster';

  @override
  String get pantryChefTweakFasterPrompt => 'Tweak the current recipe to take less time and fewer steps.';

  @override
  String get pantryChefTweakHealthier => 'Healthier';

  @override
  String get pantryChefTweakHealthierPrompt => 'Tweak the current recipe to be lighter and healthier while keeping the flavor.';

  @override
  String get pantryChefTweakSpicier => 'Spicier';

  @override
  String get pantryChefTweakSpicierPrompt => 'Tweak the current recipe to add a balanced spicy kick.';

  @override
  String get pantryChefTweakSimpler => 'Simpler';

  @override
  String get pantryChefTweakSimplerPrompt => 'Simplify the current recipe using fewer ingredients and minimal cookware.';

  @override
  String get pantryChefConfirmAndSave => 'Confirm & Save Recipe';

  @override
  String get pantryChefSavedPersonalBadge => 'Personal Recipe Saved';

  @override
  String get pantryChefSavedPersonalHint => 'Saved privately to your recipes. Edit anytime or start cooking.';

  @override
  String get pantryChefReplyToTweakHint => 'Reply to tweak this recipe (e.g. swap ingredient, servings)...';

  @override
  String get pantryChefEmptyPantryStrictHint => 'Your pantry is empty. Add items or switch to Flexible mode for ideas.';

  @override
  String get pantryChefExpiringTag => 'Expiring';

  @override
  String recipeImportCreditHint(int cost) {
    String _temp0 = intl.Intl.pluralLogic(
      cost,
      locale: localeName,
      other: '$cost Sparks',
      one: '1 Spark',
    );
    return 'Uses $_temp0 to extract ingredients and steps';
  }

  @override
  String get billingUnavailableError => 'Store billing is unavailable on this device.';

  @override
  String get subscriptionVerifyFailed => 'Could not verify your purchase. Please try again.';

  @override
  String get browseAsGuest => 'Browse as Guest';

  @override
  String get guestSignInAction => 'Sign In / Create Account';

  @override
  String get guestProfileDescription => 'Sign in free to save recipes, sync your pantry & shopping list, and unlock monthly Slera Sparks.';

  @override
  String get guestActionRequiresSignIn => 'Sign in free to save recipes, scan receipts, or use Slera Sparks.';

  @override
  String get recipeTabIngredients => 'Ingredients';

  @override
  String get recipeTabSteps => 'Steps';

  @override
  String get videoPlayTooltip => 'Play';

  @override
  String get videoPauseTooltip => 'Pause';

  @override
  String get videoReplayTooltip => 'Replay';

  @override
  String get videoLoopOnTooltip => 'Repeat: On';

  @override
  String get videoLoopOffTooltip => 'Repeat: Off';

  @override
  String get videoMuteTooltip => 'Mute';

  @override
  String get videoUnmuteTooltip => 'Unmute';

  @override
  String get videoSeekBackTooltip => 'Rewind 5 seconds';

  @override
  String get videoSeekForwardTooltip => 'Forward 5 seconds';

  @override
  String get pipExpandTooltip => 'Enlarge video';

  @override
  String get pipCollapseTooltip => 'Shrink video';

  @override
  String get cookingVideoExpandTooltip => 'Larger video';

  @override
  String get cookingVideoCollapseTooltip => 'Compact video';

  @override
  String get emptyListTitle => 'No Items in This List';

  @override
  String get emptyListSubtitle => 'Add recipes or video bites to this list to see them here.';

  @override
  String get profileUserNoRecipesTitle => 'No recipes shared yet';

  @override
  String get profileUserNoRecipesBody => 'This chef hasn\'t published any recipes yet.';

  @override
  String get chatMediaTab => 'Media';

  @override
  String get chatFilesTab => 'Files';

  @override
  String get pasteLink => 'Paste link';

  @override
  String get clipboardEmpty => 'Clipboard is empty';

  @override
  String multiRecipeFoundCount(int count) {
    return 'Found $count recipes';
  }

  @override
  String importAllRecipes(int count) {
    return 'Import All ($count)';
  }

  @override
  String importedRecipesCount(int count) {
    return 'Imported $count recipes';
  }

  @override
  String get discardChangesTitle => 'Discard changes?';

  @override
  String get discardChangesMessage => 'Your unsaved edits will be lost.';

  @override
  String get discardChangesAction => 'Discard';

  @override
  String get clearDraftConfirmation => 'Clear your saved recipe draft?';

  @override
  String get visibilityLabel => 'Visibility';

  @override
  String get visibilityPublic => 'Public';

  @override
  String get visibilityPublicSubtitle => 'Visible to everyone on Slera';

  @override
  String get visibilityPrivate => 'Private';

  @override
  String get visibilityPrivateSubtitle => 'Only visible to you';

  @override
  String get visibilityDraft => 'Draft';

  @override
  String get visibilityDraftSubtitle => 'Saved as a work-in-progress draft';

  @override
  String get visibilityShared => 'Shared';

  @override
  String get visibilitySharedSubtitle => 'Visible to you and collaborators';

  @override
  String get changeVisibility => 'Change visibility';

  @override
  String get visibilityUpdated => 'Visibility updated';

  @override
  String get importedRecipeVisibilityHint => 'Imported recipes stay private or draft to respect original creators.';

  @override
  String get publicList => 'Public List';

  @override
  String viewRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'View $count replies',
      one: 'View 1 reply',
    );
    return '$_temp0';
  }

  @override
  String get textBatchAddTitle => 'Batch Add with Text';

  @override
  String get textBatchAddSubtitle => 'Type or paste multiple items at once';

  @override
  String get textBatchInputLabel => 'Items list';

  @override
  String get textBatchInputHint => 'One item per line or separated by commas\ne.g. 2 kg rice, 12 eggs\n500g chicken breast';

  @override
  String get textBatchPasteClipboard => 'Paste';

  @override
  String textBatchParsedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items detected',
      one: '1 item detected',
    );
    return '$_temp0';
  }

  @override
  String get batchReviewSourceText => 'Text';

  @override
  String get guestKitchenDescription => 'Sign in free to track your pantry, sync your shopping list, and unlock AI kitchen tools.';

  @override
  String get guestActivityDescription => 'Sign in free to track your cooking history, meal plans, and monthly kitchen stats.';

  @override
  String get guestChatDescription => 'Sign in free to message other cooks, share recipes, and start group chats.';

  @override
  String get paywallCurrentlySubscribed => 'Currently Subscribed';

  @override
  String get paywallSubscribeNow => 'Subscribe Now';

  @override
  String paywallStartFreeTrial(String period) {
    return 'Start $period Free Trial';
  }

  @override
  String paywallPerMonthEquivalent(String price) {
    return '$price/mo';
  }

  @override
  String get paywallStorePricingUnavailable => 'Live store pricing is unavailable on this device. Retry or verify your store account.';

  @override
  String get paywallDebugPreviewPricesNotice => 'Debug preview prices shown because store products are not loaded.';

  @override
  String get paywallCreditPacksTitle => 'Need Extra Slera Sparks?';

  @override
  String get paywallCreditPacksSubtitle => 'One-time rollover Spark packs never expire and work on any plan.';

  @override
  String get paywallPopularPayAsYouGoBadge => 'Pay as you go';

  @override
  String paywallCreditPackTitle(int credits) {
    return '+$credits Slera Sparks';
  }

  @override
  String paywallCreditPackPurchased(int credits) {
    return '+$credits rollover Slera Sparks added!';
  }

  @override
  String get paywallBuyPackAction => 'Buy';

  @override
  String get paywallAutoRenewDisclosure => 'Subscriptions automatically renew unless canceled at least 24 hours before the end of the current period in App Store or Google Play settings.';

  @override
  String aiCreditBonusRemaining(int bonus) {
    return '$bonus rollover bonus Sparks';
  }

  @override
  String get subscriptionStatusActive => 'Active';

  @override
  String subscriptionStatusCanceled(String date) {
    return 'Canceled • active until $date';
  }

  @override
  String get subscriptionStatusGracePeriod => 'Payment issue • update billing method to keep access';

  @override
  String get subscriptionStatusExpired => 'Expired';

  @override
  String get subscriptionStatusRevoked => 'Revoked / Refunded';

  @override
  String get billingBuyCreditPacksCta => 'Buy Slera Spark Packs';

  @override
  String get recipeImportSocialFallbackTitle => 'This creator shared the recipe inside the video';

  @override
  String get recipeImportSocialFallbackBody => 'Attach the saved clip or screenshots — Slera extracts the ingredients and steps privately and deletes the media right after (no Sparks were used).';

  @override
  String get recipeImportUploadVideoAction => 'Upload Video';

  @override
  String get recipeImportUploadScreenshotsAction => 'Upload Screenshots';

  @override
  String get recipeImportPasteCaptionAction => 'Paste Caption';

  @override
  String rewardedAdEarnCreditsCta(int credits) {
    String _temp0 = intl.Intl.pluralLogic(
      credits,
      locale: localeName,
      other: '$credits Sparks',
      one: '1 Spark',
    );
    return 'Watch ad (+$_temp0)';
  }

  @override
  String rewardedAdRemainingToday(int remaining, int cap) {
    return '$remaining of $cap bonus ads left today';
  }

  @override
  String rewardedAdDailyCapReached(int cap) {
    return 'Daily bonus ad limit reached ($cap/day). Resets 00:00 UTC.';
  }

  @override
  String rewardedAdMonthlyCapReached(int cap) {
    return 'Monthly bonus ad limit reached ($cap/month). Resets next month.';
  }

  @override
  String rewardedAdVerifyingReward(int credits) {
    String _temp0 = intl.Intl.pluralLogic(
      credits,
      locale: localeName,
      other: '$credits Sparks',
      one: '1 Spark',
    );
    return 'Ad completed! Verifying +$_temp0...';
  }

  @override
  String get rewardedAdUnavailable => 'Rewarded ad isn\'t ready yet. Please try again in a moment.';

  @override
  String get rewardedAdOptInHint => 'Optional rewarded ads never interrupt cooking and add rollover bonus Sparks.';

  @override
  String get watchOnTikTok => 'Watch on TikTok';

  @override
  String get watchOnInstagram => 'Watch on Instagram';

  @override
  String get openOriginalVideo => 'Original';

  @override
  String get socialEmbedFallbackHint => 'This post cannot be embedded directly here. Open it on the original platform to follow along.';

  @override
  String get copyFullShoppingList => 'Copy full list';

  @override
  String get groceryStoreRegionalHint => 'Stores shown for your region. You can always copy the full list.';

  @override
  String get measurementSystemAuto => 'Auto';

  @override
  String get measurementSystemMetric => 'Metric';

  @override
  String get measurementSystemImperial => 'US / Imperial';

  @override
  String get onboardingKitchenStaplesTitle => 'Stock your starter pantry';

  @override
  String get onboardingKitchenStaplesSubtitle => 'Pick the everyday staples you usually keep at home — we\'ll add them to your Pantry right away.';

  @override
  String get onboardingShareTipTitle => 'Quick tip: Share recipes from anywhere';

  @override
  String get onboardingShareTipBody => 'Tap Share on TikTok, Instagram, or YouTube and choose Slera to import ingredients and cooking steps cleanly.';

  @override
  String get onboardingQuickSetupTitle => 'Make Slera yours';

  @override
  String get onboardingQuickSetupSubtitle => 'Pick your region and any dietary preferences. You can fine-tune everything later in Settings.';

  @override
  String get onboardingQuickRegionLabel => 'Country / Region';

  @override
  String get onboardingQuickDietaryLabel => 'Dietary & Allergies (optional)';

  @override
  String get homeImportCta => 'Import';

  @override
  String get homePantryRescueTitle => 'Use soon';

  @override
  String get homePantryRescueReadyTitle => 'Ready to cook';

  @override
  String homePantryRescueExpiringHint(String ingredient) {
    return '$ingredient expires soon';
  }

  @override
  String homePantryRescueAddMissing(int count) {
    return 'Add $count missing';
  }

  @override
  String get homePantryRescueCookNow => 'Cook now';

  @override
  String ingredientMarkedInStock(String ingredient) {
    return 'Marked $ingredient as in pantry';
  }

  @override
  String ingredientMarkedOutOfStock(String ingredient) {
    return 'Marked $ingredient as out of stock';
  }

  @override
  String get ingredientTogglePantryTooltip => 'Tap to toggle pantry stock';

  @override
  String get receiptSourceSheetTitle => 'Scan receipt';

  @override
  String get receiptSourceCameraTitle => 'Take photo';

  @override
  String get receiptSourceCameraSubtitle => 'Capture a paper grocery receipt';

  @override
  String get receiptSourceGalleryTitle => 'Choose from gallery';

  @override
  String get receiptSourceGallerySubtitle => 'Import an e-receipt screenshot (Instacart, Astro, Tokopedia, etc.)';

  @override
  String get guestKitchenHeroTitle => 'Your kitchen, on autopilot';

  @override
  String get guestKitchenFeaturePantryTitle => 'Zero-spreadsheet Pantry';

  @override
  String get guestKitchenFeaturePantryDesc => 'Track staples and get heads-up alerts before produce expires.';

  @override
  String get guestKitchenFeatureShoppingTitle => '1-tap Shopping Lists';

  @override
  String get guestKitchenFeatureShoppingDesc => 'Send missing recipe ingredients straight to your shared list.';

  @override
  String get guestKitchenFeatureReceiptTitle => 'Paper & E-Receipt Scanner';

  @override
  String get guestKitchenFeatureReceiptDesc => 'Snap a receipt or screenshot to log stock and personal prices.';

  @override
  String recipeImportVideoTooLarge(int maxMb) {
    return 'Video file is too large (max $maxMb MB). Please choose a shorter clip.';
  }

  @override
  String recipeCostPersonalPriceHint(String currency) {
    return 'Prices use your logged receipts & pantry items. Scan a receipt or estimate in $currency below.';
  }

  @override
  String get storeTescoDesc => 'UK supermarket groceries';

  @override
  String get storeAmazonUkDesc => 'Amazon Fresh UK groceries';

  @override
  String get storeCarrefourDesc => 'European supermarket groceries';

  @override
  String get storeAmazonEuDesc => 'Amazon grocery delivery';

  @override
  String get storeWoolworthsDesc => 'Australian supermarket groceries';

  @override
  String get storeColesDesc => 'Australian supermarket groceries';

  @override
  String get plates => 'Posts';

  @override
  String get plateSingular => 'Post';

  @override
  String get shareYourPlateTitle => 'New Post';

  @override
  String get shareYourPlateSubtitle => 'Ask a recipe question, share a photo, or rate what you cooked.';

  @override
  String get plateCaptionHint => 'How did it turn out?';

  @override
  String get plateTweakNoteLabel => 'What I tweaked (optional)';

  @override
  String get plateTweakNoteHint => 'e.g. Less sugar, extra chili, used air fryer';

  @override
  String get plateVisibilityPublic => 'Public';

  @override
  String get plateVisibilityPrivate => 'Only me';

  @override
  String get plateAddPhoto => 'Add dish photo';

  @override
  String get platePostAction => 'Post';

  @override
  String get platePostedSuccess => 'Post shared!';

  @override
  String get plateDeletedSuccess => 'Post deleted';

  @override
  String plateCookedRecipeLabel(String recipeTitle) {
    return 'Cooked $recipeTitle';
  }

  @override
  String get plateCookThisAction => 'Cook this';

  @override
  String get plateTweakPrefix => 'Tweak';

  @override
  String get plateEmptySelfTitle => 'No posts yet';

  @override
  String get plateEmptySelfSubtitle => 'Share what you cooked, ask for a recipe, or post a kitchen tip.';

  @override
  String get plateEmptyOtherSubtitle => 'No public posts yet.';

  @override
  String get homeFeedForYou => 'For You';

  @override
  String get homeFeedFollowing => 'Following';

  @override
  String get homeFollowingEmptyTitle => 'No recipes or posts from followed cooks yet';

  @override
  String get homeFollowingEmptySubtitle => 'Follow home cooks and creators to see their recipes and posts here.';

  @override
  String get homeFollowingGuestSubtitle => 'Sign in to follow creators and friends and see what they are cooking.';

  @override
  String get homeFollowingDiscoverAction => 'Explore For You';

  @override
  String get homePlatesSectionTitle => 'Your Cook Log & Friends\' Plates';

  @override
  String get showMore => 'Show more';

  @override
  String get showLess => 'Show less';

  @override
  String get seeTranslation => 'See translation';

  @override
  String get seeOriginal => 'See original';

  @override
  String get translatingText => 'Translating...';

  @override
  String get importFromPhoto => 'From photo';

  @override
  String get repostRecipeAction => 'Repost';

  @override
  String get quoteWithPlateAction => 'Quote in a Post';

  @override
  String get sharePlateAction => 'Share post';

  @override
  String get plateAddPhotos => 'Add photos (optional)';

  @override
  String get plateEditTitle => 'Edit Post';

  @override
  String get plateRatingsAndPlates => 'Posts & Ratings';

  @override
  String get noPlatesYet => 'No posts or ratings yet';

  @override
  String get beFirstToPostPlate => 'Be the first to share a post or rating for this recipe.';

  @override
  String get homeFilterRecipes => 'Recipes';

  @override
  String get homeFilterPosts => 'Posts';

  @override
  String get createNewPost => 'New Post';

  @override
  String get postComposerHint => 'Ask for a recipe, share what you cooked, or post a tip...';

  @override
  String get postAttachRecipe => 'Attach recipe';

  @override
  String get postAddRating => 'Add star rating';

  @override
  String get commentAttachRecipe => 'Attach recipe';

  @override
  String get commentAttachPhoto => 'Attach photo';

  @override
  String get repostPostSuccess => 'Post reposted';

  @override
  String get savedPostsEmptyTitle => 'No saved posts yet';

  @override
  String get savedPostsEmptySubtitle => 'Bookmark posts and Q&A threads to find them here later.';

  @override
  String homeNudgeTodayPlan(String title) {
    return 'Planned today: $title';
  }

  @override
  String homeNudgeExpiring(String item) {
    return '$item expires soon — cook it today';
  }

  @override
  String ingredientCountLabel(int count) {
    return '$count ingredients';
  }

  @override
  String get removeFromSaved => 'Remove from Saved';

  @override
  String get saveToPhotos => 'Save to Photos';

  @override
  String get copyImage => 'Copy Image';

  @override
  String get subscriptionStatusTrialing => '14-Day Plus Trial';

  @override
  String trialDaysRemainingBadge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days left in trial',
      one: '1 day left in trial',
      zero: 'Trial ends today',
    );
    return '$_temp0';
  }

  @override
  String get paywallTrialBannerTitle => 'You\'re on your 14-day Plus Reverse Trial';

  @override
  String paywallTrialBannerSubtitle(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days left — upgrade anytime to keep Plus.',
      one: '1 day left — upgrade anytime to keep Plus.',
      zero: 'Ends today — upgrade to keep Plus benefits.',
    );
    return '$_temp0';
  }

  @override
  String get paywallKeepPlusCta => 'Keep Plus after trial';

  @override
  String get planHighlightPlusFairUse => '120 Sparks / mo · 25 / day';

  @override
  String get planHighlightProFairUse => '300 Sparks / mo · 50 / day';

  @override
  String get homeSavedLibraryTitle => 'Your Recipe Box';

  @override
  String get homeSavedLibrarySubtitle => 'Saved & imported private recipes, always ready';

  @override
  String get homeSavedLibraryEmpty => 'Save or import your first recipe or Paprika backup to keep it here.';

  @override
  String get homeSocialSectionTitle => 'Your Cook Log & Friends\' Plates';

  @override
  String repeatCookBannerTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You cooked this $count times',
      one: 'You cooked this once',
    );
    return '$_temp0';
  }

  @override
  String repeatCookLastTweakLabel(String note) {
    return 'Last tweak note: $note';
  }

  @override
  String get repeatCookNoTweakNote => 'No tweak note saved yet — log your next adjustment when cooking again.';

  @override
  String repeatCookRatingLabel(String rating) {
    return 'Your rating: $rating/5';
  }

  @override
  String get repeatCookLogAgainAction => 'Log Cook';

  @override
  String get importBackupButton => 'Import Paprika / JSON Backup (0 Sparks)';

  @override
  String get importBackupHint => 'Deterministic import for .paprikarecipes, .paprikarecipe, or Slera JSON files — saved privately with zero Sparks.';

  @override
  String importBackupSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count private recipes with 0 Sparks',
      one: 'Imported 1 private recipe with 0 Sparks',
    );
    return '$_temp0';
  }

  @override
  String get importBackupEmptyError => 'No valid recipes were found in that backup file.';

  @override
  String get exportLibraryTitle => '1-Tap Recipe Backup & Export (0 Sparks)';

  @override
  String get exportLibrarySubtitle => 'Export your authored, saved, and private imported recipes as portable JSON or Markdown.';

  @override
  String get exportAsJsonAction => 'Export JSON';

  @override
  String get exportAsMarkdownAction => 'Export Markdown';

  @override
  String get exportRecipeAction => 'Export Recipe (JSON / MD)';

  @override
  String get exportEmptyLibraryError => 'Add or save at least one recipe before exporting.';

  @override
  String exportSuccessToast(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Prepared $count recipes export',
      one: 'Prepared 1 recipe export',
    );
    return '$_temp0';
  }

  @override
  String get storeInstacartMultiItemDesc => 'Multi-item Instacart recipe cart';

  @override
  String shoppingCartOpeningMultiItem(String platform) {
    return 'Opening $platform with your full list';
  }

  @override
  String get shoppingInStoreMode => 'In-Store';

  @override
  String get shoppingInCartSection => 'In Cart';

  @override
  String get shoppingLogPriceShort => '+ Price';

  @override
  String get shoppingCapturePriceAction => 'Log actual price';

  @override
  String get shoppingActualPriceTitle => 'Log Actual Price';

  @override
  String get shoppingActualPriceLabel => 'Actual price paid';

  @override
  String get shoppingActualPriceInvalid => 'Enter a valid price above 0';

  @override
  String get shoppingStoreNameOptionalLabel => 'Store name (optional)';

  @override
  String get shoppingStoreNameHint => 'e.g. Trader Joe\'s, Superindo';

  @override
  String get shoppingSaveAndCheckOff => 'Save & Check Off';

  @override
  String shoppingPriceCapturedToast(String item) {
    return 'Saved price and checked off $item';
  }

  @override
  String get shareCookCardAction => 'Share 9:16 Cook Card';

  @override
  String get cookCardPreviewTitle => 'Slera Cook Card';

  @override
  String get cookCardShareStoryAction => 'Share Story Card';

  @override
  String get cookCardShareLinkAction => 'Share Link';

  @override
  String cookCardPerServingCost(String cost) {
    return '$cost/serving';
  }

  @override
  String cookCardSavingsEstimate(String savings) {
    return 'Est. $savings saved vs. takeout';
  }

  @override
  String get cookCardRescuedIngredients => 'Rescued from pantry';

  @override
  String get cookCardFooterTagline => 'See it. Cook it.';

  @override
  String get cookCardExportFailed => 'Could not generate Cook Card image';

  @override
  String get cookCardDownloaded => 'Cook Card downloaded';

  @override
  String get kitchenSavingsTitle => 'This Month in Your Kitchen';

  @override
  String get kitchenSavingsEstimateBadge => 'Estimate';

  @override
  String kitchenSavingsWithEstimate(int meals, int rescued, String savings) {
    return 'This month: $meals meals cooked · $rescued items rescued · Est. $savings saved vs. delivery';
  }

  @override
  String kitchenSavingsNoPriceSummary(int meals, int rescued) {
    return 'This month: $meals meals cooked · $rescued items rescued';
  }

  @override
  String get kitchenSavingsTapPricesHint => 'Tap prices while shopping to estimate delivery savings.';

  @override
  String get notePasteIngredients => 'Note / Paste Ingredients';

  @override
  String get notePasteSteps => 'Note / Paste Steps';

  @override
  String get pasteNoteAction => 'Paste / Note';

  @override
  String addedIngredientsFromNotes(int count) {
    return 'Added $count ingredients from notes';
  }

  @override
  String addedStepsFromNotes(int count) {
    return 'Added $count steps from notes';
  }

  @override
  String get saveToMyRecipes => 'Save to My Recipes';

  @override
  String get recipeSavedPrivately => 'Recipe saved privately to your collection';

  @override
  String get deletePostConfirmation => 'Delete this post permanently? This cannot be undone.';

  @override
  String get homeForYouEmptyTitle => 'No community recipes yet';

  @override
  String get homeForYouEmptySubtitle => 'Import your first recipe from a link or paste notes to start cooking.';

  @override
  String get guestPantryTitle => 'Track Your Pantry';

  @override
  String get guestShoppingTitle => 'Smart Shopping Lists';

  @override
  String get guestActivityTitle => 'Meal Plans & Cook Stats';

  @override
  String get guestChatTitle => 'Cook Together in Chat';

  @override
  String get guestProfileTitle => 'Your Cooking Profile';

  @override
  String get exploreTags => 'Explore Tags';

  @override
  String get quickActionsTitle => 'Quick Actions';

  @override
  String get pantryReadySummaryTitle => 'Pantry Ready';

  @override
  String get pantryReadySummarySubtitle => 'Filter feed by ingredients you already have';

  @override
  String get kitchenSearchShort => 'Search';

  @override
  String get kitchenAddShort => 'Add';

  @override
  String get kitchenAiChefShort => 'AI Chef';

  @override
  String get kitchenToolsShort => 'Tools';

  @override
  String get chatSelectConversationTitle => 'Select a conversation';

  @override
  String get chatSelectConversationBody => 'Choose a chat on the left or start a new message.';

  @override
  String get landingNavHowItWorks => 'How it works';

  @override
  String get landingNavKitchen => 'Kitchen';

  @override
  String get landingNavPrivacy => 'Privacy';

  @override
  String get landingToggleTheme => 'Toggle light or dark appearance';

  @override
  String get landingHeroLine1 => 'Save recipes from anywhere, match your pantry, and cook step by step.';

  @override
  String get landingHeroSubtitle => 'Import web recipes free via Schema.org or Paprika, check what is already in your kitchen, build a missing-item grocery list with regional cost estimates, and cook ad-free with timers and household sync.';

  @override
  String get landingHeroTrust => 'Browse as guest without an account · 14-day Plus Reverse Trial · No credit card needed';

  @override
  String get landingStageModeCapture => 'Capture';

  @override
  String get landingStageModePantry => 'Pantry';

  @override
  String get landingStageModeCook => 'Cook';

  @override
  String get landingLedgerKicker => 'The Kitchen Loop';

  @override
  String get landingLedgerTitle => 'Four practical steps from finding a recipe to putting dinner away.';

  @override
  String get landingLedgerSubtitle => 'Built for real home kitchens—with partial stock, dietary checks, and full recipe portability.';

  @override
  String get landingLedger1Title => 'Capture recipes without lock-in';

  @override
  String get landingLedger1Body => 'Import Schema.org web links, Paprika archives, or JSON backups at 0 Sparks, translate any recipe free, export your whole library to JSON or Markdown anytime, or parse videos, photos, and raw text with AI.';

  @override
  String get landingLedger2Title => 'Pantry tracking that admits uncertainty';

  @override
  String get landingLedger2Body => 'Fill your kitchen via onboarding staples, free voice capture, text paste, barcode scan, manual entry, or receipt OCR—showing freshness alerts, stock confidence, and allergy warnings before you cook.';

  @override
  String get landingLedger3Title => 'Missing-item shopping & regional costing';

  @override
  String get landingLedger3Body => 'Generate deduplicated grocery lists from planned meals, see estimates anchored to your own past prices first, export to clipboard or regional stores, and move bought groceries straight into pantry.';

  @override
  String get landingLedger4Title => 'Ad-free Guided Cook Mode & household sync';

  @override
  String get landingLedger4Body => 'Cook with step video embeds, timers, voice commands, Metric/Imperial scaling, repeat-cook tweak notes, pantry deduction review with Undo, Plates cook log, and shared household pantry, shopping, calendar, and recipe chat.';

  @override
  String get landingSparksKicker => 'Transparent Slera Sparks';

  @override
  String get landingSparksTitle => 'Core kitchen memory stays at 0 Sparks.';

  @override
  String get landingSparksSubtitle => 'Sparks only meter heavy generative parsing—never holding your saved recipes, backups, or cooking mode hostage.';

  @override
  String get landingSparksFreeHeader => 'Always 0 Sparks (Free forever)';

  @override
  String get landingSparksFreeItems => 'Manual recipes · Schema.org web import · Paprika & JSON import · 1-tap JSON/Markdown export · Recipe translation · Voice, barcode & manual pantry · Shopping lists · Ad-free Guided Cook Mode';

  @override
  String get landingSparksPaidHeader => '1–2 Sparks (AI parsing & OCR)';

  @override
  String get landingSparksPaidItems => '1 Spark: unstructured web/text/photo import, receipt OCR, dietary adaptation, price estimate, pantry meal suggestions, taste rescue · 2 Sparks: TikTok/Reels/Shorts video import';

  @override
  String get landingTierFreeTitle => 'Free + 14-day Plus Reverse Trial';

  @override
  String get landingTierFreeBody => '1 account · 1 kitchen · 15 monthly Sparks (5/day guardrail). Eligible new accounts start with 14 days of Plus automatically—no card required.';

  @override
  String get landingTierPlusTitle => 'Slera Plus';

  @override
  String get landingTierPlusBody => '2 accounts · 1 shared kitchen · 120 pooled monthly Sparks (25/day guardrail) · unlimited offline recipe cache · ad-free.';

  @override
  String get landingTierProTitle => 'Slera Pro';

  @override
  String get landingTierProBody => '6 accounts · 2 shared kitchens · 300 pooled monthly Sparks (50/day guardrail) · multi-cook household coordination · ad-free.';

  @override
  String get landingTrustKicker => 'Trust & Portability';

  @override
  String get landingTrustTitle => 'You review every change before it touches your kitchen.';

  @override
  String get landingTrustPoint1 => 'AI and receipt OCR always show uncertainty and ask for review before changing pantry stock.';

  @override
  String get landingTrustPoint2 => 'Allergy, dietary, and prohibition warnings appear as clear safety checks without spending Sparks.';

  @override
  String get landingTrustPoint3 => 'Household pantry, shopping, and calendars stay private—public profiles never expose private email addresses.';

  @override
  String get landingTrustPoint4 => 'Back up and export your entire recipe library in JSON or Markdown in one tap.';

  @override
  String get landingClosingKicker => 'Built for your kitchen';

  @override
  String get landingClosingTitle => 'Your recipes, pantry, and table—under one roof.';

  @override
  String get landingClosingBody => 'Start free with 15 monthly Sparks and a 14-day Plus Reverse Trial—no credit card required, and full JSON or Markdown backup anytime.';

  @override
  String get landingClosingCta => 'Create free account';

  @override
  String get landingFaqKicker => 'Questions';

  @override
  String get landingFaqTitle => 'Frequently asked questions.';

  @override
  String get landingFaq1Q => 'Can I try Slera before creating an account?';

  @override
  String get landingFaq1A => 'Yes. Choose Browse as Guest to explore recipes, check ingredient breakdowns, and open Guided Cook Mode immediately without signing up.';

  @override
  String get landingFaq2Q => 'What happens after the 14-day Plus Reverse Trial ends?';

  @override
  String get landingFaq2A => 'Nothing is billed because no card is requested. Your account moves cleanly to Free, keeping all saved recipes, pantry lists, shopping lists, Guided Cook Mode, and 15 monthly Sparks.';

  @override
  String get landingFaq3Q => 'Why are some imports 0 Sparks while others cost 1–2 Sparks?';

  @override
  String get landingFaq3A => 'Structured Schema.org websites, Paprika files, translations, and exports run deterministically without generative AI calls, so they always cost 0 Sparks. Sparks only cover unstructured AI parsing, receipt OCR, and video extraction.';

  @override
  String get landingFaq4Q => 'How does household sharing work?';

  @override
  String get landingFaq4A => 'Plus (up to 2 accounts) and Pro (up to 6 accounts) share a live kitchen pantry, shopping list, cooking calendar, scoped recipe-sharing chat, and pooled monthly Sparks.';

  @override
  String get authReqMinLength => 'At least 8 characters';

  @override
  String get authReqUppercase => 'Uppercase letter (A-Z)';

  @override
  String get authReqNumber => 'Number (0-9)';

  @override
  String get authReqSymbol => 'Special symbol (@#\$...)';

  @override
  String get authPasswordsMatch => 'Passwords match';

  @override
  String get authPasswordsMismatch => 'Passwords do not match';

  @override
  String get authTermsAndWord => ' and ';

  @override
  String get expiryExpired => 'Expired';

  @override
  String get expiryToday => 'Expires Today';

  @override
  String get expiryTomorrow => 'Expires Tomorrow';

  @override
  String expiryInDays(int days) {
    return 'Expires in $days days';
  }

  @override
  String get priceFree => 'Free';

  @override
  String get perServingShort => 'serv';

  @override
  String get guestBannerShort => 'Guest · 1 AI preview';

  @override
  String get guestBannerFull => 'Guest Session · 1 free AI preview included';

  @override
  String get guestSaveProgressCta => 'Save / Sign Up';

  @override
  String get guestUpgradeTitleBanner => 'Save your progress';

  @override
  String get guestUpgradeTitleLimit => 'Guest AI preview used';

  @override
  String get guestUpgradeTitleDisabled => 'Create a free account';

  @override
  String get guestUpgradeTitleConflict => 'Account already exists';

  @override
  String get guestUpgradeBodyBanner => 'Sign up free with Google or Email to keep your saved recipes and pantry items permanently.';

  @override
  String get guestUpgradeBodyLimit => 'You have used your 1 free guest AI preview. Sign up for free to keep all your saved recipes and pantry data with zero data loss.';

  @override
  String get guestUpgradeBodyDisabled => 'Guest AI preview is temporarily unavailable. Create a free account to continue.';

  @override
  String get guestUpgradeBodyConflict => 'This account already exists in Slera. Choose whether to merge your guest recipes and data into it, sign in without merging, or use a different email.';

  @override
  String get guestUpgradeContinueGoogle => 'Continue with Google';

  @override
  String get guestUpgradePasswordHint => 'At least 8 characters';

  @override
  String get guestUpgradeSubmitCreate => 'Sign up & keep my data';

  @override
  String get guestUpgradeSubmitSignin => 'Sign in & merge guest data';

  @override
  String get guestConflictMerge => 'Sign in & merge guest data';

  @override
  String get guestConflictSwitch => 'Sign in without merging';

  @override
  String get guestConflictCancel => 'Use a different email / Cancel';

  @override
  String get guestAccountCardTitle => 'Guest Session Active';

  @override
  String get guestAccountCardBody => 'Link Google or Email & Password to save your recipes, pantry, and lists permanently.';

  @override
  String get guestLogoutWarning => 'Signing out of an unlinked guest session will lose access to your unsaved data on this device. Continue?';

  @override
  String get guestNotNow => 'Not now';

  @override
  String get guestInvalidEmail => 'Enter a valid email address.';

  @override
  String get guestWeakPassword => 'Use a password of at least 8 characters.';

  @override
  String get imageContextCopyImage => 'Copy image';

  @override
  String get imageContextCopyLink => 'Copy image link';

  @override
  String get imageContextOpenTab => 'Open image in new tab';

  @override
  String get imageCopiedSuccess => 'Image copied';

  @override
  String get imageLinkCopiedSuccess => 'Image link copied';

  @override
  String get slugNotFoundTitle => 'Page not found';

  @override
  String get slugNotFoundSubtitle => 'We couldn\'t find that user or recipe.';

  @override
  String get backToHome => 'Back to Home';

  @override
  String get guestMergeOnSignInLabel => 'Merge my guest session data into this account';

  @override
  String get navigationMenu => 'Navigation menu';

  @override
  String get continueAsGuest => 'Continue as Guest';
}
