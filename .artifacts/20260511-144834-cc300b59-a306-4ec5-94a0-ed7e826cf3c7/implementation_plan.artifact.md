# Kitchen, Recipe Parser, and Personalization Enhancements

This plan addresses a suite of UI/UX improvements across the Kitchen, Recipe Parser, and Personalization features, focusing on better visibility, usability, and AI accuracy.

## User Review Required

- **"Secukupnya" Logic**: I'll treat "secukupnya" as a quantity of `0.0` with a specific unit or note, rather than a hardcoded `1.0`. Is `0.0` a safe internal representation, or would you prefer a boolean flag `isAsNeeded`?
- **Pantry Expiration**: I'll implement a simple time-based decay for confidence if `expirationExpected` is near. Does this align with your "probabilistic" vision?

## Proposed Changes

### AI Recipe Parser

#### [gemini_recipe_parser.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/services/ai/gemini_recipe_parser.dart)
- Update the system prompt to explicitly handle "secukupnya" (as needed).
- Instruct the AI to set quantity to `null` or a specific string for "as needed" ingredients.

#### [recipe_parser_provider.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/recipe_parser/presentation/providers/recipe_parser_provider.dart)
- Update `_recipeFromResult` to handle null/string quantities for "secukupnya."

---

### Recipe Detail

#### [recipe_detail_page.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/recipe/presentation/pages/recipe_detail_page.dart)
- Add `url_launcher` logic to open `sourceUrl`.
- Display only the domain name (e.g., "Cookpad") using a URI helper.

---

### Kitchen & Pantry

#### [pantry_list_content.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/pantry/presentation/widgets/pantry_list_content.dart)
- Redesign `_PantrySummaryCard` to be more visually engaging (better padding, icons, and layout).
- Update `_showEditMenu` to include status change options (e.g., manually setting confidence to low/medium/high).

#### [shopping_list_tab_content.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/shopping/presentation/widgets/shopping_list_tab_content.dart)
- Redesign `_ShoppingSummary` to match the new Pantry summary style.
- Adjust list padding and spacing to match the Pantry list.

#### [ingredient_status_card.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/shared/widgets/list_items/ingredient_status_card.dart)
- Make the `Checkbox` bigger by wrapping it in a `Transform.scale` or using a larger `SizedBox`.

---

### Personalization

#### [personalization_page.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/personalization/presentation/pages/personalization_page.dart)
- Wrap the `SliverList` content or the `Column` in a way that minimizes extra vertical space (ensure no `SliverFillRemaining` is causing stretching).
- Adjust the theme/color for `ChoiceChip` to ensure consistent font color when selected.

---

## Verification Plan

### Automated Tests
- `flutter test test/services/ai/gemini_parser_test.dart` (ensure "secukupnya" parses correctly).

### Manual Verification
1. **Parser**: Paste "minyak goreng secukupnya" and verify it doesn't show as "1 minyak goreng".
2. **Links**: Open a recipe, click "Cookpad," and ensure it launches the browser.
3. **Kitchen**: Compare Pantry and Shopping list spacing; verify summary card looks.
4. **Personalization**: Check selected chip text color in both light and dark modes.
