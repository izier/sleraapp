# Slera AI Context & Permanent Session Memory

> **Last verified against code: 2026-11-27**<br>
> **IMPORTANT**: This document is the permanent memory context for AI assistant pair-programming sessions. Every AI assistant working on the Slera repository MUST review and adhere to these guidelines before generating code or proposing changes.

---
**[ 📚 Docs Portal ](./README.md)** | **[ 👑 Master Product ](./master/MASTER_PRODUCT.md)** | **[ 🗺️ 2027 Strategy ](./BUSINESS_STRATEGY_2027.md)** | **[ 📜 Dev Gates ](./technical/TECH_DEV_RULES_GATES.md)** | **[ 🏗️ Tech Architecture ](./technical/TECH_ARCHITECTURE.md)**
---

## Project Core Context

`[Status: Active]`

**Slera** is a **pre-release, international-first B2C consumer kitchen companion** connecting recipe discovery, ToS-safe social/web recipe capture (`0`-Spark Schema.org/JSON-LD & `.paprikarecipes`/`.json` imports, 1-tap JSON/MD export), multi-input pantry tracking (onboarding staples, free voice capture, paste/text batch add, barcode, manual, optional 3-tier receipt OCR), region-aware grocery shopping (Instacart IDP proxy + Aisle-Sorted In-Store Mode + 1-tap price capture), guided cooking with inline Metric/Imperial toggle & `RepeatCookBanner`, 9:16 `SleraCookCardCanvas` sharing, and scoped in-app household chat into one continuous loop.

- **Lifecycle & Focus**: Pre-release consumer beta (`0.1.4+8`), deployed to Firebase `sleraapp` (62 exported Cloud Functions in [`functions/index.js`](../functions/index.js), with 48 targeted functions deployed in M1 Iter 2; audited `firestore.rules`, deduplicated `firestore.indexes.json`, `remote_config.json`). B2B catering, SaaS/POS, institutional market trends/BigQuery export, Bites video feeds, ephemeral chat media, WhatsApp receipt bots, and live WebRTC calls are parked outside the active build in [`deferred_features/`](../deferred_features/README.md), while pre-release ad units (`feature_ads_enabled`) and Instacart IDP (`feature_instacart_idp_enabled`) default `"false"` in [`remote_config.json`](../remote_config.json).
- **Monetization Naming**: User-facing AI allowances are **Slera Sparks** (`Sparks` / `Spark`) (`15/120/300` monthly, `5/25/50` daily guardrails, `recipe_translation: 0`, `2`-Spark video import) paired with a server-granted **14-day no-CC Plus Reverse Trial** (`onUserCreatedGrantReverseTrial` / `claimreversetrial`; backend schemas retain `ai_credit_accounts` for compatibility).
- **North Star**: Help households cook better with less effort.
- **Brand Slogan**: *"See it. Cook it." (Lihat. Masak.)*
- **Brand Personality**: Practical, Warm, Honest, Local, Calm.
- **Core Technology**: Flutter (`>=3.38.1`, verified on `3.50.1`), Dart (`>=3.10.0`), Riverpod (`3.4.2`), GoRouter (`18.0.1`), Firebase (Auth, Firestore, Storage, Cloud Functions v2, App Check, Crashlytics, Gemini AI `gemini-3.5-flash-lite,gemini-3.8-flash`), Hive local storage.

---

## Architecture & Code Philosophy

`[Status: Implemented]`

- **Architecture Pattern**: Clean Architecture with Feature-Driven Modular Structure (`lib/features/{feature_name}/`).
- **Strict Layer Decoupling**:
  - `domain/`: Immutable entities, use cases, repository interfaces (Zero Flutter SDK dependencies).
  - `data/`: Immutable hand-written Firestore/JSON DTO models and data sources (codegen deps removed).
  - `presentation/`: Flutter screens, widgets, Riverpod Notifiers/Providers.
- **Zero Analyzer Warnings**: Code MUST pass `flutter analyze` with **0 warnings** and **0 errors**.
- **Test Integrity**: All test suites in `test/` MUST pass cleanly (`flutter test`).
- **Reuse First**: Always inspect [`lib/shared/widgets/`](../lib/shared/widgets/) before creating a new UI component.
- **Scroll Physics**: Enforce `physics: const BouncingScrollPhysics()` on all scrollable list views.
- **Web Compatibility**: Keep `dart:io` isolated behind conditional imports (`web_download_helper`), pass `usePlatformViewOnWeb: false` when rendering `RecipeImage` inside `RepaintBoundary` (`SleraCookCardCanvas`), and guard shell routes cleanly via `isShellBranchLocation` / `navigateToAppLocation`.

---

## Non-Negotiable Rules for AI Assistant Sessions

`[Status: Implemented]`

> [!CAUTION]
> AI agents MUST NEVER perform the following actions without explicit user instruction:

1. **DO NOT modify application code, refactor, or fix bugs when tasked purely with documentation or auditing.**
2. **DO NOT loosen Firestore Security Rules** (`firestore.rules`) or bypass security validation; delegate `firestore.rules` changes to `firestore-rules-author` (or follow `firestore-rules-creation` + `firebase-security-rules-auditor` if delegation is unavailable).
3. **DO NOT bypass Slera Sparks Ledgers**: Slera Sparks (backend `ai_credit_accounts` ledger) transactions and daily limit checks MUST run through trusted backend paths (`functions/src/ai_credits.js`).
4. **DO NOT hardcode hex colors or arbitrary pixel values** directly inside presentation widgets.
5. **DO NOT delete or comment out failing unit tests** to claim artificial build passes.
6. **DO NOT use vague AI buzzwords** in user-facing UI text (e.g. avoid *"Magically optimize"*, use *"You have most of this"*).

---

## Reusable Component Catalog

`[Status: Implemented]`

Before building new UI elements, reference these canonical widgets:

| Widget Class | File Location | Purpose |
| --- | --- | --- |
| `AdaptiveButton` | [`lib/shared/widgets/buttons/adaptive_button.dart`](../lib/shared/widgets/buttons/adaptive_button.dart) | Platform-adaptive Cupertino/Material button |
| `AdaptiveDialog` | [`lib/shared/widgets/modals/adaptive_dialog.dart`](../lib/shared/widgets/modals/adaptive_dialog.dart) | Platform-adaptive alert dialog |
| `AppBottomSheet` | [`lib/shared/widgets/modals/app_bottom_sheet.dart`](../lib/shared/widgets/modals/app_bottom_sheet.dart) | Rounded modal bottom sheet wrapper |
| `AppPaywallSheet` | [`lib/shared/widgets/modals/app_paywall_sheet.dart`](../lib/shared/widgets/modals/app_paywall_sheet.dart) | Subscription tier & credit quota paywall |
| `AdaptiveContentWidth` | [`lib/shared/widgets/layout/adaptive_content_width.dart`](../lib/shared/widgets/layout/adaptive_content_width.dart) | Responsive width constraint container |
| `AdaptiveNavigationScaffold` | [`lib/shared/widgets/layout/adaptive_navigation_scaffold.dart`](../lib/shared/widgets/layout/adaptive_navigation_scaffold.dart) | Responsive rail/bottom navigation scaffold |
| `GlassContainer` | [`lib/shared/widgets/layout/glass_container.dart`](../lib/shared/widgets/layout/glass_container.dart) | Glassmorphic card container with backdrop blur |
| `AppEmptyState` | [`lib/shared/widgets/layout/app_empty_state.dart`](../lib/shared/widgets/layout/app_empty_state.dart) | Standardized empty state view |
| `SleraBackButton` | [`lib/shared/widgets/navigation/slera_back_button.dart`](../lib/shared/widgets/navigation/slera_back_button.dart) | Platform-adaptive back navigation button |

---

## Important Core Services

`[Status: Implemented]`

- **`AiRecipeService`** (`lib/services/ai/`): Gemini API integration for recipe extraction, adaptation, and free (`0`-Spark) translation.
- **`RecipePantryMatcher`** (`lib/features/recipe/domain/services/recipe_pantry_matcher.dart`): High-accuracy ingredient matching against household inventory.
- **`NotificationService`** (`lib/services/firebase/notification_service.dart`): FCM push notifications and local cooking timer alarms.
- **`RemoteConfigService`** (`lib/services/remote_config_service.dart`): Dynamic feature flags, Gemini fallback chain, and AI credit quotas.
- **`GroceryEcommerceService`** (`lib/services/grocery/grocery_ecommerce_service.dart`): Regional store exports + US/CA Instacart IDP `createinstacartrecipelink` adapter.
- **`ShareCardService`** (`lib/services/sharing/share_card_service.dart`): 9:16 `SleraCookCardCanvas` PNG capture & Web download/share.

---

## Active Known Issues & Debt

`[Status: Active]`

1. **`app_theme_data.dart` File Size**: Single theme file benefiting from gradual decomposition into focused sub-builders.
2. **Offline Cooking Cache**: Persist active cooking session state cleanly via Hive local storage.
3. **M1 Live Chrome Mobile Polish & Hygiene Backlog** (captured `2026-11-27`, non-blocking at `390x844`):
   - `320px` ultra-narrow overflow in `recipe_card.dart` (`20px`) & Profile header stats (`5.6px`).
   - `.json` backup import non-fatal `setState` build-phase console log and misleading `"Recipe imported to community collection"` toast on private imports.
   - Kitchen → Pantry quick-action chips showing `"+ Belanja <ingredient>"` on `en` sessions; Web `AppPaywallSheet` USD debug preview display; `AppPaywallSheet` benefits top fade; `ShoppingPage` add-item auto-scroll; `RecipeImportSheet` video upload discoverability inside `_ImportStatus`; `notification_page.dart:332-336` missing `|| isShellBranchLocation(target.location)`; 1 duplicate `recipes` index in `firestore.indexes.json`.
4. **Phase 3 Global Localization Leaks** (audited in Survey 2, queued in [BUSINESS_STRATEGY_2027.md](./BUSINESS_STRATEGY_2027.md)):
   - `RegionalPriceIndexService.candidateDocIds` global `id_dki_jakarta_*` fallback; 100% ID SKUs in `exports/retail_market_prices.json`.
   - `ingredient_substitution_service.dart` Indonesian terms inside English keys & missing `locale`/`region` param.
   - `RegionalPricingService` missing `UK`/`CA`/`AU`/`SG`/`MY`/`BR` & preview fallback (`$4.99/$9.99`) vs target (`$3.99/$6.99`); `GroceryPriceService` `'IDR'` default & missing currency symbols.
   - `onboarding_flow_page.dart` `district`/`subdistrict` mental model & missing `Canada`/`Singapore`/`Malaysia`; `ZeroWasteExpiryService` & `GroceryEcommerceService.generateCartText` hardcoded English strings; `UnitConverter` missing UK pint (`568.26 ml`) / AU tbsp (`20 ml`); `tz.setLocalLocation` never called (`tz.local` stays UTC); `logout`/`logOut` ARB key case collision.

---

## Current Development Priorities

`[Status: Active]`

1. **Phase 1–2 Live Verification Complete (`sleraapp`)**: Core consumer kitchen loop (`15/120/300` Sparks, 14-day Reverse Trial, `0`-Spark Schema.org/Paprika/JSON import & JSON/MD export, `Home Kitchen OS`, `RepeatCookBanner`, Instacart IDP `503` fallback, `ShoppingAisleSorter` In-Store Mode + price capture, 9:16 `SleraCookCardCanvas`, `KitchenSavingsCard`, `rendersharecard`) is implemented and verified live in Chrome Mobile CDP (`937` Flutter tests, `121` Functions tests, `68 + 10` rules tests).
2. **Phase 3 Global Localization & Competitor UX Backlog (Next Code Milestone)**: Resolve the Indonesia-centric leaks above plus high-ROI competitor UX upgrades (Home density tightening, post-onboarding first-import + meal-time reminder hook, Paywall *"Ad-free cooking, always"* & cross-OS Household Sharing clarity, undated "Cook Next Queue", inline Cooking Mode ingredient cross-off) ahead of Q2 2027 global launch.
3. **Human-Only Release Gates**: Provision `INSTACART_IDP_API_KEY`, Impact.com IDs, App Store / Google Play / RevenueCat SKUs, legal/DMCA staffing (`copyright@slera.app`), and physical iOS/Android validation.
4. **Parked Prototypes (`deferred_features/`)**: Complete prototype code for Horizon 2/3 surfaces (`chat_calls/`, `chat_ephemeral/`, `bites_video_feed/`, `b2b_catering/`, `market_radar/`, `messaging_receipt_bot/`) remains outside `lib/` and `functions/src/` in [`deferred_features/`](../deferred_features/README.md) with feature flags (`remote_config.json`, `lib/app/config/feature_flags.dart`) kept disabled until consumer retention is proven.

---
**[ ⬆ Back to top ](#slera-ai-context--permanent-session-memory)**
