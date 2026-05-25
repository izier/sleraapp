# Recipe Polish and Enhancement

This plan addresses several UI and logic issues in the recipe detail and card components to improve usability and accuracy.

## Proposed Changes

### Recipe Presentation

#### [recipe_detail_page.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/recipe/presentation/pages/recipe_detail_page.dart)

- **Task 1: Halal Version Button**
    - Remove `_isHalalVariation` state and related logic.
    - Replace the `FilterChip` for Halal with a "Quick Adapt" chip (`ActionChip`) that appears if prohibitions (Pork/Alcohol) are matched.
    - This chip will trigger `_adaptRecipe(recipe, "Make it Halal")`.

- **Task 2: Swappable Ingredient**
    - Remove "SWAPPABLE" badge and `_showIngredientAlternatives` method.
    - The "Variations" feature is the primary way to adapt recipes.

- **Task 3: Unit Logic and Calculation**
    - Implement `_formatQuantity` helper to show fractions (e.g., `1/2`, `1/4`) instead of decimals (`0.5`, `0.25`).
    - Improve `displayName` logic in `displayRecipe` mapping to use this helper.

- **Task 4: Correct Estimated Cost**
    - Update `_RecipeCostSummary` to calculate scaled costs.
    - Calculation: `(pantryLine.lastPurchasePrice / pantryLine.quantityValue) * recipeIngredient.quantity`.
    - Implement basic unit conversion (g/kg, ml/l) to ensure unit price is calculated correctly when units differ within the same family.

#### [recipe_card.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/home/presentation/widgets/recipe_card.dart)

- **Task 5: More Tags on Recipe Card**
    - Increase `sortedTags.take(2)` to `take(4)` in the small `RecipeCard` layout.
    - Adjust `Wrap` spacing if necessary to maintain visual clarity.

## Verification Plan

### Manual Verification
- **Halal Adaptation**: Open a recipe with pork (e.g., "Pork Belly"), verify "Make it Halal" chip appears and triggers AI adaptation.
- **Unit Fractions**: Verify "0.5 cup" shows as "1/2 cup".
- **Cost Scaling**: Verify that if a recipe uses half a package, the estimated cost reflects half the purchase price.
- **Recipe Tags**: Verify the home feed shows more tags on each recipe card.
