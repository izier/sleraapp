# Slera Manual Smoke Test Checklist

Use this checklist to manually verify all features and capabilities of the Slera app. You can copy this Markdown content or check the boxes directly in your viewer.

---

## 1. Onboarding, Authentication, & Route Gating
Verify that auth state transitions and personalization gates behave correctly on fresh logins and app restarts.

- [ ] **First-Time Login Gate**
  - Sign in with a new, unconfigured user account.
  - Verify you are redirected to the **Username Setup** page.
  - Verify that skipping or entering an empty username is blocked.
- [ ] **Email Verification Screen**
  - Verify that users without verified emails are directed to the **Verification Waiting Page** after setting their username.
- [ ] **Personalization / Onboarding Gating**
  - Verify that a newly verified user is automatically redirected to the **Onboarding Flow** (`/onboarding`).
  - Verify that the app stays on the Splash screen while personalization data is loading (no flashing of onboarding or Home pages).
  - Complete the personalization steps and save. Verify immediate redirection to **Home** (`/home`).
- [ ] **Returning User Flow**
  - Log out and log back in with the configured user.
  - Verify you go straight to **Home** without seeing the onboarding screens again.
- [ ] **Settings Personalization Override**
  - Open Personalization from the Settings menu.
  - Verify you can edit and save settings without trigger-redirecting or getting stuck on the first-run onboarding screen.

---

## 2. Recipe Capture, Parsing, & Price Persistence
Verify the robustness of recipe parsing, caching, and regional cost sidecars.

- [ ] **Recipe Import (via Web URL)**
  - Open the **Recipes** tab and trigger a recipe import using a URL (e.g., from Cookpad).
  - Verify that parsing displays stages and successfully imports structured text.
  - Verify that relationship fields (such as `parentRecipeId`, `variationKind`, `goalKey`) are sanitized during cache writes so that Firestore cache writes do not log `permission-denied` errors.
- [ ] **Multi-Region Price Sidecars**
  - Verify that the backend generates separate price estimates for both the user's personalization region (e.g., Indonesia/IDR) and the recipe origin region (e.g., Japan/JPY) during import.
- [ ] **Detail Page Cached Pricing**
  - Re-open the details of the newly imported recipe.
  - Verify that the cost calculations resolve using the cached price sidecars immediately, without triggering new AI estimation tasks or credit consumption.

---

## 3. Unit-Aware Pricing & Purchase Unit Resolution
Verify that recipe ingredient amounts scale realistically into purchasable units.

- [ ] **Spoon-to-Volume Scaling**
  - Inspect ingredients measured in spoons (e.g., `1 tbsp soy sauce`, `2 tsp honey`).
  - Verify they are scaled to metric volume families (e.g., `1 tbsp` -> `15 ml`) without raising errors.
- [ ] **Family Unit Constraints**
  - Verify that Slera rejects unsafe conversions between incompatible units (e.g., converting garlic clove count into volume or weight without a known conversion factor).
- [ ] **Purchase Unit Conversion**
  - Add ingredients to the shopping list.
  - Verify that recipe quantities convert to realistic shopping units:
    - [ ] `1 tbsp soy sauce` -> converts to `1 bottle` for shopping.
    - [ ] `2 cloves garlic` -> converts to `1 bulb` for shopping.
    - [ ] `100 g rice` -> converts to `1 bag` for shopping.
- [ ] **Price Trust & Provenance Display**
  - View the recipe details and tap on the price/cost summary.
  - Verify that Slera shows clear labels indicating the price source:
    - *Pantry History* (derived from past receipts/purchases).
    - *Trusted Local Data* (regional indexes).
    - *AI Estimate* (fallback estimated price).
  - Verify labels display correctly in both **English** and **Bahasa Indonesia**.

---

## 4. Receipt Parsing & Shopping List Integration
Verify receipt image scanning, cleaning, and review mechanics.

- [ ] **Receipt Upload Pipeline**
  - Upload a mockup grocery receipt image (can use a mock image scan in the emulator).
  - Verify the Cupertino spinner runs and shows clear stage messages: "Image preparation", "Credit check", "Visible-line reading", "Review", "Add phase".
- [ ] **Row Cleaning & Noise Drop**
  - Verify that non-item rows (subtotal, tax, cash, change, discounts, store loyalty rows) are omitted from the extracted items list.
- [ ] **Low-Confidence / Review Gating**
  - Verify that items with unreadable quantities, units, or names are marked with `needsReview = true` and highlight the reason (e.g., "low confidence", "raw line unsupported").
- [ ] **Shopping List Merge Integration**
  - Accept the parsed receipt items and merge them.
  - Verify that unchecked duplicate rows merge their quantities, while checked rows are kept separate.

---

## 5. Optimistic Batch Deletes
Verify performance and UI responsiveness during bulk removals from Pantry or Shopping lists.

- [ ] **Optimistic UI Selection**
  - Select 5–10 items from the **Pantry** or **Shopping List**.
  - Tap "Delete Selected". Verify that the items disappear immediately from the UI before the network request finishes.
- [ ] **Chunked Firestore Writes**
  - Delete a large batch of items (e.g., 50+ items).
  - Verify they are deleted in a chunked batch write (under the Firestore 500-doc limit per batch) and the app continues to run smoothly.
- [ ] **Rollback on Failure**
  - Simulate a network disconnect or permissions failure prior to bulk deleting.
  - Verify that the deleted items are restored back to the UI when the write transaction fails.

---

## 6. Personalized Shopping Recommendations
Verify Slera's personalized restock suggestions.

- [ ] **Suggest Restock Trigger**
  - Open the **Shopping** tab. Ensure the shopping list has an empty state.
  - Tap the **Suggest restock** / **Sarankan restock** action card.
- [ ] **Personalization Filters**
  - Verify that suggested items do not include items already present in the Pantry or planned on the Shopping list.
  - Set dietary preferences to **Vegan** and verify that meat, eggs, and dairy products are filtered out.
- [ ] **Localization Verification**
  - Switch the app language between English and Bahasa Indonesia.
  - Verify the button copies change correctly (**Suggest restock** vs. **Sarankan restock**).
  - Verify that the recommendation reason badges change appropriately (e.g. `shopping_recommendation:` with sparkles, and localized text like "Disarankan: low stock").

---

## 7. Guided Cooking & Hands-free Voice Controls
Verify hands-free guided cooking intents and spoken responses.

- [ ] **Cooking Session Activation**
  - Start a cooking session on a recipe.
  - Verify step-by-step navigation works via touch buttons.
- [ ] **English Voice Command Intents**
  - Speak or trigger the following commands and verify step actions:
    - [ ] "Next step" -> navigates to next card.
    - [ ] "Previous step" -> navigates to previous card.
    - [ ] "Read the ingredients" -> reads ingredient list aloud.
    - [ ] "Set timer for 5 minutes" -> starts a local step timer.
    - [ ] "What does simmer mean?" -> speaks back an AI technique definition.
    - [ ] "I am out of garlic" -> adds garlic to the shopping list.
    - [ ] "Mark eggs as used" -> toggles eggs checked status.
    - [ ] "Save leftover rice" -> creates a pantry draft with name "Leftover [Recipe Title] Rice" and quantity exactly `1 serving`.
- [ ] **Bahasa Indonesia Voice Command Intents**
  - Switch language to Indonesian and test:
    - [ ] "Langkah berikutnya" -> navigates forward.
    - [ ] "Atur timer lima menit" -> sets timer.
    - [ ] "Ulangi langkah ini" -> reads current step again.
    - [ ] "Simpan sisa nasi" -> saves leftovers draft.
- [ ] **Voice Guide Platform Settings**
  - Open Settings inside Cooking mode. Verify settings apply instantly:
    - [ ] Toggle **Voice Guide** On/Off.
    - [ ] Change **Voice Language** (App language, English, or Bahasa Indonesia).
    - [ ] Adjust **Speech Rate** slider (verify the voice rate speeds up or slows down).
  - Verify that translation cache is checked first (looks for `Recipe.translations[targetLanguage]` to read instructions in the selected guide language without API charges).

---

## 8. Cupertino Navigation & Platform Custom UI
Verify visual styles match Slera's premium design requirements.

- [ ] **Back Navigation Controls**
  - Verify that no page uses standard Material arrow back buttons (`Icons.arrow_back` or Material `BackButton`).
  - Verify that all detail pages use the custom `SleraBackButton` (Cupertino style).
- [ ] **Progress Indicators**
  - Verify that no surface displays the standard Material `CircularProgressIndicator`.
  - Verify that all loading states use `AppleLoadingIndicator` (animating a `CupertinoActivityIndicator`).
- [ ] **Adaptive App Bar Behavior**
  - Verify that `AdaptiveAppBar` does not show a back button on root workspace tabs (Home, Kitchen, Activity, Chat, Profile), but does show a `SleraBackButton` automatically on pushed routes (e.g. settings details).

---

## 9. Profile Settings Registry
Verify settings architecture and split-pane ergonomics.

- [ ] **Registry Route Consistency**
  - Open Settings on a phone screen (single column) and a tablet/wide screen (split-pane layout).
  - Verify that clicking a settings row displays the same layout and navigation route on both screen sizes.
- [ ] **Blocked Users Count**
  - Add a test user to your blocked list.
  - Verify that the "Blocked Users" settings row subtitle updates dynamically to show the actual blocked count.
- [ ] **Disclaimers & Information Accuracy**
  - Verify that settings pages (Privacy & Safety, Notifications, Billing) do not use dummy text placeholders.
  - Verify that the billing section notes that recipe translation remains free.

---

## 10. Batch Add Review Sheet
Verify bulk review sheets match spacing and styling guidelines.

- [ ] **Card Layout & Tokens**
  - Open the voice batch review page or receipt batch review page.
  - Verify that layout borders, margins, and typography sizes conform to the theme rules.
- [ ] **Grid Alignment & Wrapping**
  - Verify that long item names wrap to two lines elegantly, and columns align cleanly on narrow screen sizes.
- [ ] **Chip Badging**
  - Verify that items have distinct chip badges indicating their status (e.g., "Ready", "Needs Review", "Duplicate").
- [ ] **Delete / Save Operations**
  - Delete an item from the review sheet by tapping the Cupertino trash icon.
  - Tap "Confirm" and verify the reviewed list maps correctly to Firestore document creation payloads.

---

## 11. Content Moderation: Block & Report
Verify that users can block/unblock and report comments, ratings, recipes, and profiles.

- [ ] **Comment Blocking & Reporting**
  - Locate a recipe comment from another user.
  - Tap the comments context menu button (ellipsis icon).
  - Tap **Report Content**. Select a reason and submit. Verify snackbar confirmation: "Thank you for reporting...".
  - Tap the ellipsis menu again and tap **Block User**. Verify snackbar confirmation: "User blocked." and verify the comment is immediately filtered out/hidden.
- [ ] **Rating Blocking & Reporting**
  - Open a recipe rating/review from another user.
  - Tap the rating menu button.
  - Verify options to **Report Content** and **Block User** function correctly, hiding the rating immediately upon block.
- [ ] **User Profile Blocking & Reporting**
  - Open another user's profile details page.
  - Verify that a standard back button is NOT present, but rather `SleraBackButton` (Cupertino style) is shown.
  - Tap the actions ellipsis menu in the top-right corner.
  - Verify options **Block User** (or **Unblock User** if already blocked) and **Report Content** are shown.
  - Block the user and verify "User blocked." snackbar.
  - Open the actions menu again. Verify the option has changed to **Unblock User**.
  - Tap **Unblock User** and verify "User unblocked." snackbar.
- [ ] **Recipe Blocking & Reporting**
  - Open a recipe detail page created by another user.
  - Tap the top app bar actions ellipsis button.
  - Verify it displays a sheet with options: **Report Recipe** and **Block User**.
  - Tap **Block User** and verify snackbar confirmation: "User blocked.".
  - Tap the ellipsis button again. Verify the option is now **Unblock User**.
- [ ] **Search & Feed Filtering**
  - With a user blocked, perform a profile search for their username/display name. Verify they are omitted from the results.
  - Perform a recipe search for their recipes. Verify their public recipes are filtered out from the search results.
  - Verify their recipes are also hidden from the Home tab Discovery feed.

