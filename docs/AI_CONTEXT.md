# Slera AI Context & Permanent Session Memory

> **IMPORTANT**: This document is the permanent memory context for AI assistant pair-programming sessions. Every AI assistant working on the Slera repository MUST review and adhere to these guidelines before generating code or proposing changes.

---
**[ 📚 Docs Portal ](./README.md)** | **[ 👑 Master Product ](./master/MASTER_PRODUCT.md)** | **[ 📜 Dev Gates ](./technical/TECH_DEV_RULES_GATES.md)** | **[ 🏗️ Tech Architecture ](./technical/TECH_ARCHITECTURE.md)**
---

## Project Core Context

**Slera** is a **pre-release, international-first B2C consumer kitchen companion** connecting recipe discovery, ToS-safe social/web recipe capture, multi-input pantry tracking (onboarding staples, free voice capture, paste/text batch add, barcode, manual, optional 3-tier receipt OCR), region-aware grocery shopping, guided cooking with inline Metric/Imperial toggle, and scoped in-app household chat into one continuous loop.

- **Lifecycle & Focus**: Pre-release consumer beta (`0.1.4+8`). B2B catering, SaaS/POS, institutional market trends/BigQuery export, Bites video feeds, ephemeral chat media, WhatsApp receipt bots, and live WebRTC calls are parked outside the active build in [`deferred_features/`](../deferred_features/README.md), while pre-release ad units default off via Remote Config (`feature_ads_enabled = "false"`).
- **Monetization Naming**: User-facing AI allowances are **Slera Sparks** (`Sparks` / `Spark`) with transparent daily limits (backend Firestore schemas retain `ai_credit_accounts` for compatibility).
- **North Star**: Help households cook better with less effort.
- **Brand Slogan**: *"See it. Cook it." (Lihat. Masak.)*
- **Brand Personality**: Practical, Warm, Honest, Local, Calm.
- **Core Technology**: Flutter (`3.38.1+`), Dart (`3.10+`), Riverpod (`3.4.2`), GoRouter (`18.0.1`), Firebase (Auth, Firestore, Storage, Cloud Functions, App Check, Crashlytics, Gemini AI), Hive local storage.

---

## Architecture & Code Philosophy

- **Architecture Pattern**: Clean Architecture with Feature-Driven Modular Structure (`lib/features/{feature_name}/`).
- **Strict Layer Decoupling**:
  - `domain/`: Immutable entities, use cases, repository interfaces (Zero Flutter SDK dependencies).
  - `data/`: Immutable hand-written Firestore/JSON DTO models and data sources (codegen deps removed).
  - `presentation/`: Flutter screens, widgets, Riverpod Notifiers/Providers.
- **Zero Analyzer Warnings**: Code MUST pass `flutter analyze` with **0 warnings** and **0 errors**.
- **Test Integrity**: All test suites in `test/` MUST pass cleanly (`flutter test`).
- **Reuse First**: Always inspect [`lib/shared/widgets/`](file:///c:/Users/ASUS/StudioProjects/slera/lib/shared/widgets/) before creating a new UI component.
- **Scroll Physics**: Enforce `physics: const BouncingScrollPhysics()` on all scrollable list views.

---

## Non-Negotiable Rules for AI Assistant Sessions

> [!CAUTION]
> AI agents MUST NEVER perform the following actions without explicit user instruction:

1. **DO NOT modify application code, refactor, or fix bugs when tasked purely with documentation or auditing.**
2. **DO NOT loosen Firestore Security Rules** (`firestore.rules`) or bypass security validation.
3. **DO NOT bypass Slera Sparks Ledgers**: Slera Sparks (backend `ai_credit_accounts` ledger) transactions and daily limit checks MUST run through trusted backend paths (`functions/src/ai_credits.js`).
4. **DO NOT hardcode hex colors or arbitrary pixel values** directly inside presentation widgets.
5. **DO NOT delete or comment out failing unit tests** to claim artificial build passes.
6. **DO NOT use vague AI buzzwords** in user-facing UI text (e.g. avoid *"Magically optimize"*, use *"You have most of this"*).

---

## Reusable Component Catalog

Before building new UI elements, reference these canonical widgets:

| Widget Class | File Location | Purpose |
| --- | --- | --- |
| `AdaptiveButton` | [`lib/shared/widgets/buttons/adaptive_button.dart`](file:///c:/Users/ASUS/StudioProjects/slera/lib/shared/widgets/buttons/adaptive_button.dart) | Platform-adaptive Cupertino/Material button |
| `AdaptiveDialog` | [`lib/shared/widgets/modals/adaptive_dialog.dart`](file:///c:/Users/ASUS/StudioProjects/slera/lib/shared/widgets/modals/adaptive_dialog.dart) | Platform-adaptive alert dialog |
| `AppBottomSheet` | [`lib/shared/widgets/modals/app_bottom_sheet.dart`](file:///c:/Users/ASUS/StudioProjects/slera/lib/shared/widgets/modals/app_bottom_sheet.dart) | Rounded modal bottom sheet wrapper |
| `AppPaywallSheet` | [`lib/shared/widgets/modals/app_paywall_sheet.dart`](file:///c:/Users/ASUS/StudioProjects/slera/lib/shared/widgets/modals/app_paywall_sheet.dart) | Subscription tier & credit quota paywall |
| `AdaptiveContentWidth` | [`lib/shared/widgets/layout/adaptive_content_width.dart`](file:///c:/Users/ASUS/StudioProjects/slera/lib/shared/widgets/layout/adaptive_content_width.dart) | Responsive width constraint container |
| `AdaptiveNavigationScaffold` | [`lib/shared/widgets/layout/adaptive_navigation_scaffold.dart`](file:///c:/Users/ASUS/StudioProjects/slera/lib/shared/widgets/layout/adaptive_navigation_scaffold.dart) | Responsive rail/bottom navigation scaffold |
| `GlassContainer` | [`lib/shared/widgets/layout/glass_container.dart`](file:///c:/Users/ASUS/StudioProjects/slera/lib/shared/widgets/layout/glass_container.dart) | Glassmorphic card container with backdrop blur |
| `AppEmptyState` | [`lib/shared/widgets/layout/app_empty_state.dart`](file:///c:/Users/ASUS/StudioProjects/slera/lib/shared/widgets/layout/app_empty_state.dart) | Standardized empty state view |
| `SleraBackButton` | [`lib/shared/widgets/navigation/slera_back_button.dart`](file:///c:/Users/ASUS/StudioProjects/slera/lib/shared/widgets/navigation/slera_back_button.dart) | Platform-adaptive back navigation button |

---

## Important Core Services

- **`AiRecipeService`** (`lib/services/ai/`): Gemini API integration for recipe extraction, adaptation, and free translation.
- **`RecipePantryMatcher`** (`lib/features/pantry/domain/`): High-accuracy ingredient matching against household inventory.
- **`NotificationService`** (`lib/services/notification_service.dart`): FCM push notifications and local cooking timer alarms.
- **`RemoteConfigService`** (`lib/services/remote_config_service.dart`): Dynamic feature flags and AI credit quotas.

---

## Active Known Issues & Debt

1. **`app_theme_data.dart` File Size**: Single theme file benefiting from gradual decomposition into focused sub-builders.
2. **Offline Cooking Cache**: Persist active cooking session state cleanly via Hive local storage.

---

## Current Development Priorities

1. **Customer-First Phase 0/1 Focus**: Ship and validate the core B2C social + kitchen loop (**Guest Browse -> Capture -> Pantry/Receipt -> Shopping -> Cook Mode -> Share a Plate**).
2. **AI Credit & Billing Hardening**: Maintain consistent client/backend AI credit costs (`recipe_translation: 0` across client and `functions/src/config.js`), margin guard caps (`DAILY_REFUND_CAP`, `maxDailyAiFallbackTranslations`), and Play RTDN / App Store Server Notifications V2 lifecycle webhooks (`functions/src/billing.js`).
3. **Parked Prototypes (`deferred_features/`)**: Complete prototype code for Horizon 2/3 surfaces (`chat_calls/`, `chat_ephemeral/`, `bites_video_feed/`, `b2b_catering/`, `market_radar/`, `messaging_receipt_bot/`) lives outside `lib/` and `functions/src/` in [`deferred_features/`](../deferred_features/README.md) with feature flags (`remote_config.json`, `lib/app/config/feature_flags.dart`) kept disabled until Phase 1 consumer retention is proven.

---
**[ ⬆ Back to top ](#slera-ai-context--permanent-session-memory)**
