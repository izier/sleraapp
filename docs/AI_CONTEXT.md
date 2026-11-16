# Slera AI Context & Permanent Session Memory

> **IMPORTANT**: This document is the permanent memory context for AI assistant pair-programming sessions. Every AI assistant working on the Slera repository MUST review and adhere to these guidelines before generating code or proposing changes.

---
**[ 📚 Docs Portal ](./README.md)** | **[ 👑 Master Product ](./master/MASTER_PRODUCT.md)** | **[ 📜 Dev Gates ](./technical/TECH_DEV_RULES_GATES.md)** | **[ 🏗️ Tech Architecture ](./technical/TECH_ARCHITECTURE.md)**
---

## Project Core Context

**Slera** is a consumer kitchen companion connecting recipe discovery, AI parsing, probabilistic pantry tracking, smart grocery shopping, guided cooking, household collaboration, and regional price intelligence into one continuous kitchen loop.

- **North Star**: Help households cook better with less effort.
- **Brand Slogan**: *"See it. Cook it." (Lihat. Masak.)*
- **Brand Personality**: Practical, Warm, Honest, Local, Calm.
- **Core Technology**: Flutter (`3.38.1+`), Dart (`3.10+`), Riverpod (`3.4.2`), GoRouter (`17.2.2`), Firebase (Auth, Firestore, Storage, Cloud Functions, App Check, Gemini AI), Hive local storage.

---

## Architecture & Code Philosophy

- **Architecture Pattern**: Clean Architecture with Feature-Driven Modular Structure (`lib/features/{feature_name}/`).
- **Strict Layer Decoupling**:
  - `domain/`: Immutable entities, use cases, repository interfaces (Zero Flutter SDK dependencies).
  - `data/`: DTO models with `@freezed` serialization, data sources.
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
3. **DO NOT bypass AI Credit Ledgers**: AI credit transactions and spending guardrails MUST run through trusted backend paths (`functions/src/ai_credits.js`).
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

1. **`app_theme_data.dart` File Size**: Single 54 KB theme file requiring decomposition into sub-builders.
2. **Unregistered Placeholder Page**: `FeaturePlaceholderPage` exists in `lib/shared/widgets/` but is not routed in `app_router.dart`.
3. **Empty Cards Directory**: `lib/shared/widgets/cards/` is currently an empty directory.
4. **Root Log Files**: Root directory contains large scratch log files (`error.txt`).

---

## Current Development Priorities

1. **Customer-First Phase 0/1 Focus**: Ship and validate the core B2C kitchen loop (**Guest Browse -> Capture -> Pantry/Receipt -> Shopping -> Cook Mode**).
2. **AI Credit & Billing Hardening**: Maintain consistent client/backend AI credit costs (`recipe_translation: 0` across client and `functions/src/config.js`) and add Play RTDN / App Store Server Notifications V2 lifecycle webhooks to `functions/src/billing.js`.
3. **Future-Goal Gating**: Keep Horizon 2/3 surfaces (`bitesVideoFeed`, `bitesUpload`, `liveVideoCalling`, `liveAudioCalling`, `marketRadarTrends`, `basketOptimization`, `storePriceComparison` in `remote_config.json`, plus `enableMessagingReceiptForwarder`, `enableChatCalls`, `enableB2BCatering`, `enableEphemeralChatMedia` in `lib/app/config/feature_flags.dart`) disabled by default until Phase 1 consumer retention is proven.
4. **Offline Cooking Cache**: Persist active cooking session state cleanly via Hive local storage.

---
**[ ⬆ Back to top ](#slera-ai-context--permanent-session-memory)**
