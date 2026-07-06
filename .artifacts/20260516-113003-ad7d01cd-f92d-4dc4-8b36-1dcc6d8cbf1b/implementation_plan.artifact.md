# Implementation Plan - Slera Project Improvements

This plan addresses 16 specific improvements and fixes for the Slera app, ranging from UI/UX refinements to state persistence and new feature implementations (Ratings).

## User Review Required

> [!IMPORTANT]
> - **Cooking State Persistence**: I propose using a Firestore collection `active_cooking_sessions` to preserve timer states and current steps across app restarts.
> - **Ratings Implementation**: I will create a new top-level collection `recipe_ratings` to store detailed reviews (stars, notes, images) separate from the general comments.
> - **Avatar Fix**: The current `UserAvatar` has direct imports of `dart:ui_web` which might cause issues on mobile. I will refactor this to be platform-safe.

## Proposed Changes

### Core UI & Navigation Improvements

#### [recipe_detail_page.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/recipe/presentation/pages/recipe_detail_page.dart)

- **Item 1**: Display `username` for comments. Wrap avatar/username in `InkWell` to navigate to user profile using `RouteNames.userProfilePath`.
- **Item 2**: Fix serving scaling logic. Ensure that if `servings * scale` rounds to the same integer, we pick the scale closest to 1.0 (or specifically 1.0 if it rounds to original servings).
- **Item 3**: Fix non-numeric ingredient display. If unit is "secukupnya" or "menyesuaikan", ensure it's displayed along with the name.
- **Item 8**: Add "Resume Cooking" button if `recipe.isPlanned` and type is `cooking`. This will link directly to `CookingPage`.
- **Item 15**: Update snackbar navigation to use `context.go('${RouteNames.kitchen}?tab=shopping')`.

#### [cooking_mode_page.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/cooking/presentation/pages/cooking_mode_page.dart)

- **Item 4**: Fix gesture exception by ensuring `context` usage after `pop()` is safe (using `ref.read(appRouterProvider)` or checking `mounted` on the parent context).
- **Item 5**: Add `ScaffoldMessenger.of(context).hideCurrentSnackBar()` before showing new ones to ensure clean transition.
- **Item 10**: Enhance `RatingSheet.show` call to happen after a successful cooking finish.

#### [kitchen_page.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/kitchen/presentation/pages/kitchen_page.dart)

- **Item 15**: Update `KitchenPage` to read `tab` query parameter and set initial `TabController` index.

---

### Cooking & State Persistence

#### [cooking_provider.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/cooking/presentation/providers/cooking_provider.dart)

- **Item 7**: Implement Firestore-backed state persistence for `CookingNotifier`.
- **Item 7**: Add `resetTimer(String id)` and `updateTimerDuration(String id, int seconds)` for custom timing.
- **Item 12**: Add `cookCountProvider(String recipeId)` to count occurrences in `cooking_history`.

---

### Ratings System

#### [recipe_rating.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/recipe/domain/entities/recipe_rating.dart) [NEW]

- Define `RecipeRating` entity: `id`, `recipeId`, `userId`, `username`, `avatarUrl`, `rating` (double), `comment`, `notes`, `imageUrls`, `createdAt`, `cookCountAtTime`.

#### [rating_sheet.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/recipe/presentation/widgets/rating_sheet.dart)

- **Item 9-11**: Redesign rating sheet to include:
    - 5-star selector.
    - Description/Comment text field.
    - Personal Notes text field.
    - Image picker for the cooked result.
    - Display "You have cooked this recipe X times".

---

### Bug Fixes & Refinement

#### [user_avatar.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/shared/widgets/media/user_avatar.dart)

- **Item 13**: Refactor to use conditional imports for `dart:ui_web` or remove direct web dependencies to fix mobile display issues.

#### [shopping_list_provider.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/shopping/presentation/providers/shopping_list_provider.dart)

- **Item 14**: Fix "add missing ingredients" logic to better handle scaled quantities and ensure non-numeric ingredients are added as "1 pack" or similar instead of being skipped.

---

### Recommendations for Future Development (Item 16)

1. **AI Meal Planner**: Generate weekly plans based on expiring pantry items.
2. **Social Cooking Challenges**: Weekly themes with rewards or badges.
3. **Voice-Guided Cooking**: Real hands-free mode using Speech-to-Text for navigation ("Next step", "Timer 5 minutes").
4. **AR Ingredient Overlay**: Use camera to identify ingredients and show quantity needed for the active recipe.

## Verification Plan

### Automated Tests
- Run `flutter test` for existing tests.
- Add unit tests for:
    - Serving scaling logic in `RecipeDetailPage`.
    - `IntegratedIngredient` parsing for non-numeric units.
    - `CookingNotifier` persistence logic (mock Firestore).

### Manual Verification
1. **Serving Fix**: Load a 1-serving recipe, select "1 serving" in menu, verify ingredients are NOT halved.
2. **Non-numeric Fix**: Add recipe with "Garam secukupnya", verify it shows as "Garam secukupnya" (not "Garam 0" or just "Garam").
3. **Ratings**: Finish a recipe, fill out rating sheet with photo, verify it appears in the (new) ratings list.
4. **Persistence**: Start cooking, start a timer, close app, reopen, verify timer is still running and correct step is shown.
5. **Shopping Navigation**: Tap "tap to view" on shopping snackbar, verify it opens Kitchen page on Shopping tab.
6. **Avatar**: Verify avatars show up in search results and user profiles on a real device/emulator.
