# Comprehensive Fixes and Enhancements (Update 1)

This updated plan incorporates detailed user feedback on UI bugs, feature gaps, and localization requirements.

## User Review Required

- **FCM Server Key**: To clarify, this is the key used by your backend (or a tool like Postman) to send push notifications to Firebase. It's found in **Firebase Console** > **Project Settings** > **Cloud Messaging**. (Legacy Cloud Messaging API must be enabled, or use the Firebase Admin SDK with a service account JSON).
- **Notification Icon**: I will update the code to look for `@drawable/notification_icon`. **You MUST** place your `logo.png` into `android/app/src/main/res/drawable/` and rename it to `notification_icon.png` (and ideally provide different sizes in the `mipmap` folders) for it to show up correctly.

## Proposed Changes

### 1. Stability & Bug Fixes

#### [pantry_list_content.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/pantry/presentation/widgets/pantry_list_content.dart)
- **Auto-close sheets**: Add `Navigator.pop(context)` in `_showEditMenu` (delete action) and `_showManualEditSheet` (after update).
- **Fix Black Screen**: Ensure all `context.mounted` checks are present and prevent double-popping of the navigator.

#### [shopping_list_tab_content.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/shopping/presentation/widgets/shopping_list_tab_content.dart)
- **Auto-close sheets**: Add `Navigator.pop(context)` in `_showOptions` (delete/toggle action) and `_showManualEditSheet`.
- **Fix Black Screen**: Add mounting checks and ensure correct navigator usage.

### 2. UI & Design Polish

#### [cooking_mode_page.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/cooking/presentation/pages/cooking_mode_page.dart)
- **Alarm Contrast**: Fix "red on red" issue. Use `Colors.white` or a very high-contrast on-error color for text and icons when `isAlarmActive` is true.
- **Timer Visibility**: Ensure the timer text in `timer_widget.dart` is readable during alarm.

#### [cooking_pip_overlay.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/cooking/presentation/widgets/cooking_pip_overlay.dart)
- **Performance**: Move PiP with finger position instantly by using a more direct update mechanism and removing accumulation lag.

#### [app_bottom_sheet.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/shared/widgets/modals/app_bottom_sheet.dart)
- **Contrast Audit**: Force `backgroundColor` to `theme.colorScheme.surface` and ensure text/icons use `theme.colorScheme.onSurface` for maximum visibility across all features.

### 3. Settings & Persistence

#### [app_settings_provider.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/shared/providers/app_settings_provider.dart)
- **Persistence**: Refactor to use `Notifier` and persist `ThemeMode` and `Locale` to Hive storage so they survive app restarts.

### 4. Notifications

#### [notification_service.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/services/firebase/notification_service.dart)
- **Icon Config**: Update `AndroidInitializationSettings` to use `'notification_icon'`.
- **Navigation**: Fully implement `onDidReceiveNotificationResponse` to handle taps and route to specific pages (Recipe, Chat, Pantry).

### 5. Localization Audit (unimplemented -> localized)

- **Variation Sheet**: Localize "Original", "Generate New with AI", "No variations yet", etc.
- **Recipe Detail**: Localize "Cook Ratings", "View All", "reviews", etc.
- **Rating Sheet**: Localize "You have cooked this recipe X times", "Clear Rating", "Failed to save rating".
- **Chat Page**: Localize "New Message".
- **Notification Item**: Ensure all types (pantry, cooking, etc.) use localized labels.

---

## Verification Plan

### Manual Verification
- **Settings Persistence**: Change language to Indonesian, restart app. Verify it remains Indonesian.
- **PiP Speed**: Drag PiP; verify zero lag.
- **Alarm UI**: Trigger a timer, wait for 0. Verify text is pure white on red background (not red on red).
- **Auto-Close**: Delete a shopping item. Verify the menu closes immediately.
- **Black Screen**: Perform multiple edits/deletes in a row. Verify the screen never goes black.
- **Localization**: Switch to Indonesian. Verify ALL text in Recipe Detail and Variation sheets is in Indonesian.
