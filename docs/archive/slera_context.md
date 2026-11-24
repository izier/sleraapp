> [!WARNING]
> **`[Status: Archived — Historical 2026-07-05 Audit Snapshot]`**
> This snapshot is retained only for historical reference (`FeaturePlaceholderPage` has been removed, `VideoFeedPage` is gated off in `remote_config.json`, official social video embeds & guided import fallback are implemented, and user-facing quotas are named **Slera Sparks**).
> Authoritative context lives in **[AI_CONTEXT.md](../AI_CONTEXT.md)** and **[MASTER_ROADMAP.md](../master/MASTER_ROADMAP.md)**.

# SLERA Context - Full-Codebase Audit And Current Plan

Last updated: 2026-07-05, Asia/Jakarta.

This file is the active working context for the next SLERA implementation pass. It replaces the older device-testing plan with the latest full-codebase audit findings, targeted bug risks, and a current implementation plan.

## 2026-07-05 Full-Codebase Audit Update: Real Status & Recommendations

### Project Health Status
- **Static Analysis**: `flutter analyze` runs successfully with zero warnings or errors.
- **Unit & Widget Tests**: All 303 tests are passing successfully.
- **Clean Architecture & Domain Cleanup**: Successfully resolved the 26 empty 1-byte stub files (deleted 25 unused use cases/entities, and populated `shopping_item.dart` with the `ShoppingListItem` domain model). `ShoppingListItem` is now imported from its proper domain entity package, restoring architectural integrity.

### Implemented Features (Recent Highlights)
- **UI Design & Physics Standardization**:
  - Aligned scroll physics to use Cupertino `BouncingScrollPhysics` across `ShoppingPage`, `ChatPage`, `NotificationPage`, and rating previews.
  - Centralized colors to `AppColors` token declarations (e.g. `AppColors.star` for RatingSheet stars, `AppColors.secondary` for cooking flame icon, and `AppColors.success`/`AppColors.warning` for user reports and blocking status badges).
- **Design & Layout Consistency updates**:
  - Centered and constrained settings pages (Account, Preferences, AI Credits, Slera Points, Privacy, Notification Settings, Blocked Users, Reports), household settings, profile settings menu, and chat room feeds on desktop/web/tablet views using `AdaptiveContentWidth`.
  - Replaced hardcoded paddings with scaling margins computed from `SleraBreakpoints.contentSidePaddingForWidth(width)`.
- **High-Accuracy Pantry Matching**:
  - Upgraded `RecipePantryMatcher` to match recipe ingredients using canonical Firestore `ingredientId` first, then local resolved IDs via `PantryIngredientIds.localFromDisplayName` (translating multilingual aliases like "telur" and "egg" to `chicken_egg` for offline/fallback stability), and lastly falling back to display name substring containment.
- **Advanced Voice-Addition & Parsing**:
  - Enhanced voice parsing (`UnitConverter`) to support English fractions ("half a", "quarter", "three quarters", etc.) and Indonesian fractions ("setengah", "seperempat", "tiga perempat", etc.).
  - Added support for parsing teen, tens, and hundred numbers in both languages (e.g. "twenty eggs", "dua belas butir telur", "seratus gram tepung").
- **Meal Planning Interactive Scheduler**:
  - Built a premium Cupertino-style scheduling sheet (`MealPlanSchedulingSheet`) that lets users customize dates, meal times (Breakfast, Lunch, Dinner, Snacks), servings, and leftovers settings.
  - Fully integrated across `RecipeDetailPage`, `ActivityPage` calendar/rescheduling, `RecipeCard` menus, and `SearchPage` results.
- **Wired Notification Settings Preferences**:
  - Connected the push notification switches in `NotificationSettingsPage` to the local database state, allowing users to toggle and persist preferences for recipe recommendations, pantry expiration warnings, social updates, and cooking timer alarms.

### Unimplemented Features & Pages
- **Placeholder Pages**:
  - `FeaturePlaceholderPage` (`lib/shared/widgets/feature_placeholder_page.dart`) exists as a generic "Coming Soon" screen for unimplemented features but is currently unused and not registered in `app_router.dart`.

### Social & Video Feed Integration
- `VideoFeedPage` is fully implemented using `video_player`. It fetches posts from the Firestore `video_posts` collection (automatically seeding default reels if empty), handles ad-interspersing (showing a mock Kecap Bango ad for Free-tier users), and links videos back to catalog recipes.

### Recommendations
1. **Additional Settings Details**:
   - Review remaining copy-only views (e.g., mock billing plan updates, block list verification, or reports list rendering).

## Product Direction

SLERA is a consumer kitchen companion and cooking ecosystem, not a generic recipe app or a flashy AI wrapper.

The core loop remains:

1. Capture or create recipes.
2. Import trusted recipe and ingredient data into the database automatically.
3. Understand what the household already has.
4. Turn gaps into a shopping list.
5. Guide cooking hands-free.
6. Learn from leftovers, depletion, prices, ratings, and corrections.

The app should feel calm, local, useful, honest, and kitchen-native. It should show uncertainty, source, confidence, privacy scope, currency, and reversible actions. Overstrict rules or hidden AI flows are not useful if they break basic cooking and shopping tasks.

## Validation Rules For Next Code Pass

- Do not loosen Firestore rules without emulator tests that reproduce the failing app action and deny cross-user/cross-household abuse.
- Prefer focused tests for each fixed flow before broader `flutter test`.
- For Flutter/Dart commands, follow `AGENTS.md`: run important commands with `sandbox_permissions: "require_escalated"`, short justification, and narrow prefix rule.
- After any substantive implementation, update this context with what changed, what passed, and what remains.

## Deferred

- B2B/commercial kitchen features.
- Video-source parsing from YouTube/TikTok/Reels.
- Heavy Slera Points gamification.
- Broad visual redesigns unrelated to the current reliability or adaptive-layout work. Adaptive layout is active product infrastructure, not deferred decoration.
- Cleanup-only refactors that do not reduce current user-visible risk.
