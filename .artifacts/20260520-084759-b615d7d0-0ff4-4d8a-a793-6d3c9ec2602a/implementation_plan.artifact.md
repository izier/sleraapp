# Fix Unified Item Sheet Add/Edit and Layout Issues

This plan addresses several bugs in the `UnifiedItemSheet` and `AppBottomSheet` that prevent users from successfully adding/editing items and cause UI elements to be obscured.

## User Review Required

- **Case Sensitivity**: Item names are forced to lowercase in `UnifiedItemSheet` for consistency. The UI components (`ProbabilisticPantryTile`, `ShoppingItemTile`) already handle capitalization for display using `.capitalizeAll()`.
- **Bottom Clearance**: The `navbarClearance` in `AppBottomSheet` will be adjusted to be more adaptive, ensuring it doesn't push content too far up when the keyboard is visible or when combined with `SafeArea`.

## Proposed Changes

### Core UI Framework

#### [app_bottom_sheet.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/shared/widgets/modals/app_bottom_sheet.dart)

- Adjust `navbarClearance` logic to ensure it doesn't push content too far up when combined with `SafeArea` and `viewInsets`.
- Ensure `SingleChildScrollView` properly interacts with the keyboard.
- Update the bottom padding of the content based on whether the keyboard is visible.

```diff
   @override
   Widget build(BuildContext context) {
-    final navbarClearance = useNavbarPadding
-        ? AppSpacing.xl + MediaQuery.of(context).padding.bottom
-        : 0.0;
+    final bottomPadding = MediaQuery.of(context).padding.bottom;
+    final navbarClearance = useNavbarPadding ? AppSpacing.xl + bottomPadding : 0.0;
     final viewInsets = MediaQuery.of(context).viewInsets;

     Widget sheetChild = child;
     if (scrollable) {
       sheetChild = Flexible(
         child: SingleChildScrollView(
+          // Ensure content is not covered by keyboard or navbar
+          padding: EdgeInsets.only(bottom: viewInsets.bottom > 0 ? 0 : navbarClearance),
           child: child,
         ),
       );
     }

     final content = Padding(
       padding: EdgeInsets.fromLTRB(
         AppSpacing.screenPadding,
         0,
         AppSpacing.screenPadding,
-        AppSpacing.screenPadding + navbarClearance,
+        viewInsets.bottom > 0 ? AppSpacing.md : AppSpacing.screenPadding + navbarClearance,
       ),
       child: Column(
```

### Shared Widgets

#### [unified_item_sheet.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/shared/widgets/inputs/unified_item_sheet.dart)

- Wrap the column in a `Form` widget so `_formKey` works.
- Fix `_onSmartChanged` to update the internal state properly.
- Improve `_submit` to handle the "Smart" input correctly by ensuring all fields are synchronized before popping the navigator.
- Add `AutofillHints` to name and quantity fields.

```diff
   @override
   Widget build(BuildContext context) {
     final t = AppLocalizations.of(context)!;
     final theme = Theme.of(context);

-    return Column(
-      crossAxisAlignment: CrossAxisAlignment.stretch,
-      children: [
+    return Form(
+      key: _formKey,
+      child: Column(
+        crossAxisAlignment: CrossAxisAlignment.stretch,
+        children: [
         if (!widget.isEditing) ...[
```

```diff
   void _submit() {
     if (_showSmart && _smartController.text.isNotEmpty) {
-      _onSmartChanged(_smartController.text);
+      // Manually trigger parsing to ensure latest values are in controllers/state
+      final parsed = UnitConverter.parseSmart(_smartController.text);
+      if (parsed.name.isNotEmpty) {
+        _nameController.text = parsed.name;
+        _qtyController.text = parsed.quantity == parsed.quantity.toInt()
+            ? parsed.quantity.toInt().toString()
+            : parsed.quantity.toString();
+        if (widget.unitOptions.isEmpty || widget.unitOptions.contains(parsed.unit)) {
+          _unit = parsed.unit;
+        }
+      }
     }

-    if (!(_formKey.currentState?.validate() ?? false)) return;
+    // If in smart mode and name is still empty after parsing, it's invalid
+    if (_showSmart && _nameController.text.isEmpty) {
+       return;
+    }
+
+    if (!_showSmart && !(_formKey.currentState?.validate() ?? false)) return;
```

---

## Verification Plan

### Manual Verification
- **Pantry Add**: Open Pantry, click Add, use Smart input (e.g., "500g Chicken"), click Save. Verify item appears in list as "Chicken" with "500 g".
- **Shopping Add**: Open Shopping List, click Add, use Detailed input, fill all fields, click Save. Verify item appears.
- **Recipe Ingredient Edit**: Open Recipe Editor, edit an ingredient. Change quantity and unit. Verify change persists in editor.
- **Layout Check**: Open Detailed sheet, trigger keyboard. Ensure "Save" button is still reachable and not covered by anything.
- **Case Sensitivity Check**: Add "CHICKEN". Verify it's saved as "chicken" but displayed as "Chicken" in the list.
