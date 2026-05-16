# Bumbu UI/UX and Logic Refinement (Part 2)

This plan addresses 10 items including pantry automation, robust navigation, and UI consistency.

## User Review Required

- **Pantry Reduction Strategy**: I'm implementing a logic where unit matches subtract quantity, and unit mismatches reduce both `identityConfidence` and `quantityConfidence` by 20%. This handles edge cases where Bumbu can't precisely calculate the volume/mass difference.
- **Recipe Card Menus**: All recipe cards (Home, Search, Profile) will now show a standard menu with "Save/Unsave" and the cooking plans section.

## Proposed Changes

### 1. Pantry & Cooking Automation
- **Goal**: Automatically reduce pantry items after cooking.

#### [cooking_provider.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/cooking/presentation/providers/cooking_provider.dart)
- Update `finishCooking()` to iterate through recipe ingredients.
- For each ingredient, find the matching pantry line by canonical ID.
- Implement subtract/confidence reduction logic.
- Perform batch updates to Firestore.

---

### 2. Navigation & Stability
- **Goal**: Fix "deactivated widget" error and refine snackbar behavior.

#### [recipe_detail_page.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/recipe/presentation/pages/recipe_detail_page.dart)
- Capture `ScaffoldMessengerState` and `GoRouter` before async calls in `toggleSave` and `_showPlanOptions`.
- Don't add "Tap to View" to `toggleSave` snackbar if the recipe was just *unsaved*.

#### [cooking_pip_overlay.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/cooking/presentation/widgets/cooking_pip_overlay.dart)
- Ensure `onTap` uses `context.push(RouteNames.cooking, extra: state.recipe)` correctly.

#### [cooking_mode_page.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/cooking/presentation/pages/cooking_mode_page.dart)
- In `initState`, reset `cookingPipVisibleProvider` to `true`.

---

### 3. UI Consistency & Missing Elements
- **Goal**: Restore missing buttons, add loading indicators, and fix data display.

#### [profile_page.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/profile/presentation/pages/profile_page.dart)
- Move "Create Recipe" button in `_UserRecipeList` so it shows even when `recipes.isEmpty` (above the `AppStatePanel`).

#### [recipe_image.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/shared/widgets/media/recipe_image.dart)
- Replace static icon placeholder with a stack of the icon and a centered `AppleLoadingIndicator`.

#### [recipe_detail_page.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/recipe/presentation/pages/recipe_detail_page.dart)
- Update `displayRecipe` ingredient mapping. If `quantity == 0`, show only the name (and unit if applicable) without the "0" prefix.

---

### 4. Standardized Menus
- **Goal**: All recipe cards show plan options.

#### [recipe_card.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/home/presentation/widgets/recipe_card.dart)
- Create a reusable `_StandardRecipeMenu` widget (or internal private class).
- Update `RecipeCard` to use this menu if `trailing` is not provided.
- Ensure all screens (`home_page.dart`, `search_page.dart`, `user_profile_detail_page.dart`, `profile_page.dart`) use this consistent menu structure.

## Verification Plan

### Automated Tests
- Run `dart analyze lib` for syntax check.

### Manual Verification
1. **Pantry Sync**:
   - Before: Salt 100g.
   - Cook recipe with 20g salt.
   - After: Salt 80g.
   - Before: Milk 1L.
   - Cook recipe with 1 "cup" milk (assuming no converter link).
   - After: Milk confidence reduced by 20%.
2. **Snackbar**: Unsave recipe from detail page, verify snackbar message exists but has no "Tap to View" button.
3. **Navigation**: Add to plan, tap "Tap to View" immediately, verify no crash.
4. **PIP**: Close PIP, enter cooking mode, exit, verify PIP is visible again.
5. **Profile**: Go to profile with 0 recipes, verify "Create Recipe" button is visible.
6. **Images**: Refresh home feed, verify spinner shows while images load.
7. **Recipe Detail**: View recipe with "Secukupnya" ingredient, verify it doesn't say "0 Secukupnya".
8. **Canceling Cooking**: Cancel session from page or PIP, verify recipe is removed from "Active Cooking" (plans).
