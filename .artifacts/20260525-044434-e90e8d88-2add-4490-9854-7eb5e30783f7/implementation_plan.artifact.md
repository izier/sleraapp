# Implementation Plan - "Zero Spend" Pantry-Only Feature

Add a "Pantry-Only" (Zero Spend) filter to the discovery feed to help users find recipes they can cook with existing ingredients.

## User Review Required

> [!NOTE]
> Local filtering is used for the MVP to maintain cost-efficiency (zero extra Firestore reads). If the user has a very small number of recipes loaded, the "Zero Spend" filter might show fewer results until more recipes are scrolled/loaded.

## Proposed Changes

### [Recipe Intelligence]

#### [NEW] [recipe_pantry_matcher.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/recipe/domain/services/recipe_pantry_matcher.dart)
- Unified service to calculate how many ingredients are missing from a recipe based on the current pantry state.
- Uses normalized name matching and confidence thresholding (effectiveConfidence >= 0.5).

### [Home Feature]

#### [NEW] [home_filter_provider.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/home/presentation/providers/home_filter_provider.dart)
- State management for home feed filters (All, Pantry-Only).

#### [home_page.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/home/presentation/pages/home_page.dart)
- Add a horizontal filter chip bar below the "Recipes" header.
- Implement filtering logic in the `_recipes` list display.
- Add "Zero Spend" as a high-visibility filter option.

#### [recipe_card.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/home/presentation/widgets/recipe_card.dart)
- Update `_countMissing` to use the new `RecipePantryMatcher` service for consistency.
- Ensure "Ready to Cook" badge uses design tokens.

### [Localization]

#### [app_en.arb](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/l10n/app_en.arb)
- Add strings for `pantryOnly`, `zeroSpend`, `pantryOnlyDescription`, `filterReadyToCook`, `filterMissingOneOrTwo`.

#### [app_id.arb](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/l10n/app_id.arb)
- Add Indonesian translations for the new strings.

---

## Verification Plan

### Automated Tests
- No new automated tests requested, but I will manually verify via the UI.

### Manual Verification
1.  **Open Bumbu** and navigate to the Home tab.
2.  **Add items to Pantry** (e.g., "Chicken", "Rice").
3.  **Toggle "Pantry-Only"** filter on the Home tab.
4.  **Verify** that only recipes where you have most/all ingredients are shown (or prioritized).
5.  **Toggle "Zero Spend"** and verify only 100% ready recipes are shown.
6.  **Switch Languages** to verify "Hanya Stok Dapur" and "Tanpa Belanja" appear correctly.
