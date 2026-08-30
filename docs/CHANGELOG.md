# Slera Release Changelog

> **Version Release History & System Modification Log**  
> *Chronological changelog following [Keep a Changelog](https://keepachangelog.com/en/1.0.0/) and [Semantic Versioning](https://semver.org/spec/v2.0.0.html).*

---
**[ 📚 Docs Portal ](./README.md)** | **[ 👑 Master Product ](./master/MASTER_PRODUCT.md)** | **[ 🗺️ Roadmap ](./master/MASTER_ROADMAP.md)** | **[ 📜 Dev Gates ](./technical/TECH_DEV_RULES_GATES.md)**
---

## [0.2.0+9] - 2026-08-06

### Added
- **Phase 0 Platform Safety & Security Gate**: Server-side Auth & App Check token verification (`functions/src/config.js`), hardened Cloud Firestore rules (`firestore.rules`), 100MB Storage upload rules (`storage.rules`), and 3-flag report auto-moderation trigger (`functions/src/social_triggers.js`).
- **Defensible Kitchen Utility Metrics**: Created strongly-typed `KitchenMetricsTracker` and `AnalyticsService` logging 5 defensible utility metrics (Import completion, Shopping conversion, Cooking completion, Weekly meals, Pantry match accuracy).
- **Pantry-Aware Feed Engine**: Upgraded `video_post_provider.dart` with score-ranking algorithm ($Score = Match_{pantry} \times 0.40 + \dots$), enforced structured recipe uploads (`status: pending_review`), interactive Like/Save/Cook controls, and real-time pantry match % badges.
- **Multi-Merchant Grocery Cart Export**: Upgraded `grocery_ecommerce_service.dart` with Amazon Fresh and Instacart support alongside Sayurbox, Astro, Tokopedia, and Shopee with automatic clipboard payload formatting.

---

## [0.1.4+8] - 2026-07-05

### Added
- **Meal Plan Interactive Scheduler**: Introduced `MealPlanSchedulingSheet` with date picking, meal type selection, serving scaling, and leftover toggles.
- **Notification Preferences Integration**: Connected `NotificationSettingsPage` switches to local storage and Firestore preferences.
- **Multilingual Number & Fraction Parsing**: Enhanced `UnitConverter` for English and Indonesian fractions/words (e.g. "half a", "setengah", "dua belas").

### Changed
- **Scroll Physics Standardization**: Updated `ShoppingPage`, `ChatPage`, `NotificationPage`, and rating previews to use Cupertino `BouncingScrollPhysics`.
- **Adaptive Content Width**: Applied `AdaptiveContentWidth` and dynamic side padding across settings pages and profile menus for tablet/desktop viewports.
- **High-Accuracy Pantry Matching**: Upgraded `RecipePantryMatcher` to match ingredients by canonical Firestore IDs, localized resolved aliases, and fuzzy substring fallback.

### Fixed
- **Clean Architecture Domain Cleanup**: Deleted 25 unused empty stub files and populated `ShoppingListItem` entity, restoring domain model integrity.

---

## [0.1.3+7] - 2026-06-18

### Added
- Short-form video reels feed (`VideoFeedPage`) powered by Chewie and Video Player.
- Mock ad insertion logic for Free-tier users in social feeds.
- Initial Firebase App Check configuration.

---

## [0.1.2+6] - 2026-05-30

### Added
- AI Recipe Parsing engine with Gemini API integration.
- Initial AI Credit tracking and daily guardrail rules.
- Username handle reservation system via Cloud Functions.

---

## [0.1.0+1] - 2026-04-15

### Added
- Initial project scaffolding with Flutter and Firebase.
- Basic Authentication flow (Email, Google, Apple Sign-In).
- Initial Firestore Security Rules and project setup.

---
**[ ⬆ Back to top ](#slera-release-changelog)**
