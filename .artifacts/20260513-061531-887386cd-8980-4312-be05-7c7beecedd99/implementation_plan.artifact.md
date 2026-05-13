# Advanced UI and Functional Enhancements for Bumbu

This plan covers font consistency in personalization, tightening chip layouts, manual editing for pantry/shopping items, and a flexible categorization system.

## User Review Required

- **Categorization Types**: I'll implement "Category" (Produce, Protein, etc.), "Storage" (Dry, Cold, Frozen), and "Status" (Ready, Low, Out). Are there other types you'd like?
- **Manual Editing UI**: I'll use a bottom sheet with fields for Name, Quantity, Unit, and Category when a tile is tapped (replacing or augmenting the existing menu).
- **Categorization UI**: I'll add a "Group By" selector at the top of both Pantry and Shopping tabs.

## Proposed Changes

### Theme & Styling

#### [app_theme_data.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/app/theme/app_theme_data.dart)

- Explicitly set `labelStyle` and `secondaryLabelStyle` in `chipTheme` to use the same font weight and family to ensure consistency between `ChoiceChip` and `FilterChip`.
- Set `padding: EdgeInsets.symmetric(horizontal: 12, vertical: 0)` (or near zero) to further reduce vertical spacing.

### Personalization Feature

#### [personalization_page.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/personalization/presentation/pages/personalization_page.dart)

- Reduce `runSpacing` in `Wrap` from `AppSpacing.sm` to `AppSpacing.xs` (4dp) to tighten the vertical layout of pills.

---

### Pantry & Shopping Functional Core

#### [pantry_line.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/pantry/domain/entities/pantry_line.dart)

- Add `category` and `storageType` fields to `PantryLine`.
- Update `fromJson` and `toJson`.

#### [shopping_list_provider.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/shopping/presentation/providers/shopping_list_provider.dart)

- Add `storageType` field to `ShoppingListItem`.
- Add `updateItem` method to the controller.

---

### UI: Manual Editing & Categorization

#### [pantry_list_content.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/pantry/presentation/widgets/pantry_list_content.dart)

- Implement a "Group By" dropdown or toggle.
- Create a `_showEditDialog` (bottom sheet) to manually edit item details (Name, Qty, Unit, Category, Storage).
- Update the list to render grouped sections based on the selected grouping type.

#### [shopping_list_tab_content.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/shopping/presentation/widgets/shopping_list_tab_content.dart)

- Similar to pantry, add "Group By" and manual edit capabilities.

## Verification Plan

### Automated Tests
- Run existing pantry and shopping provider tests to ensure no regressions in data flow.

### Manual Verification
1. **Personalization**: Compare fonts of "Eating Style" vs "Cooking Confidence" - they should match perfectly.
2. **Chip Layout**: Verify that vertical gaps between pills are smaller than or equal to horizontal gaps.
3. **Manual Edit**: Tap a pantry item, change its quantity from "2" to "5", and verify it updates in the list.
4. **Categorization**: Change "Group By" in Pantry to "Storage" and verify items are grouped into "Cold", "Frozen", etc.
