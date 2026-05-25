# BUMBU — Product Context & Vision

## Overview

BUMBU is an AI-powered cooking ecosystem designed to eliminate friction throughout the entire food journey.

Rather than functioning as a traditional recipe application, BUMBU serves as an integrated cooking operating system that helps users discover, organize, personalize, shop for, prepare, and share food within a single platform.

By combining food intelligence, automation, personalization, and social discovery, BUMBU aims to become the central hub for modern home cooking.

---

# Mission

Help people cook better with less effort.

BUMBU reduces the time, decisions, and manual work traditionally required for cooking by transforming fragmented food-related tasks into a seamless, intelligent experience.

---

# Product Pillars

## 1. Food Intelligence

Transform unstructured food content into structured, reusable knowledge.

### Capabilities

- AI recipe parsing from URLs
- Video recipe understanding
- Ingredient normalization
- Recipe standardization
- Ingredient relationship mapping
- Context-aware substitutions

## 2. Personalized Cooking

Adapt the cooking experience to each individual user.

### Personalization Factors

- Dietary preferences
- Allergies and restrictions
- Cooking skill level
- Available ingredients
- Budget constraints
- Regional availability
- Language preferences
- Household composition

The platform should continuously learn from user behavior and improve recommendations over time.

## 3. Kitchen Automation

Reduce repetitive tasks through intelligent automation.

### Examples

- Automatic pantry updates
- Smart ingredient depletion
- Auto-generated shopping lists
- Recipe scaling
- Ingredient substitutions
- Meal planning assistance
- Inventory forecasting

## 4. Social Food Discovery

Enable food discovery through people rather than search alone.

Users should be able to:

- Follow creators
- Share recipes
- Share cooking experiences
- Discover trending meals
- Save recommendations
- Engage through short-form content

The long-term objective is to create a social graph around food and cooking.

---

# Core Product Principles

Every feature should optimize for:

1. Convenience
2. Automation
3. Minimal user effort
4. Low cognitive load
5. Fast interactions
6. Personalization
7. Mobile-first design
8. Visual clarity
9. Friction reduction
10. Context awareness

When making product decisions, convenience should take precedence over complexity.

---

# Design Philosophy

## UX Principles

The interface should feel:

- Modern
- Lightweight
- Calm
- Fast
- Predictable
- Personalized

Users should rarely encounter unnecessary forms, configuration screens, or repetitive actions.

## Design System Rules

- Use design tokens exclusively.
- Avoid hardcoded values.
- Maintain consistent spacing, typography, and elevation.
- Prioritize readability and hierarchy.
- Use motion intentionally, never decoratively.
- Minimize visual clutter.
- Favor progressive disclosure over dense interfaces.
- Ensure accessibility remains a first-class consideration.

---

# Ecosystem Architecture

## Recipe Intelligence

- Recipe ingestion
- AI parsing
- Recipe normalization
- Recipe storage
- Recipe editing
- Recipe versioning

## Pantry Intelligence

- Ingredient tracking
- Inventory prediction
- Expiration awareness
- Consumption forecasting
- Household pantry management

## Shopping Intelligence

- Smart shopping lists
- Pantry-aware recommendations
- Price-aware purchasing
- Grocery synchronization
- Household collaboration

## Cooking Intelligence

- Guided cooking mode
- Adaptive instructions
- Step synchronization
- Timers and reminders
- Context-aware assistance

## Social Intelligence

- Discovery feeds
- Creator ecosystems
- Engagement systems
- Community recommendations
- Food trend identification

---

# Current Development Status

| Area | Progress | Key Observations & Verified Files |
| :--- | :---: | :--- |
| **Foundation & Architecture** | **92%** | Robust Clean Architecture structure with clearly decoupled presentation, domain, and data layers. State management is elegantly handled by Riverpod AsyncNotifiers. Double-backed localization files (`app_en.arb`, `app_id.arb`) are in place. |
| **Authentication & Profiles** | **95%** | Exceptionally mature module. Fully implements Multi-provider OAuth (Google & Apple) along with traditional secure email sign-ups, localized authentication error mappings, profile editors, household/family sharing management, and waiting views. |
| **Personalization** | **80%** | Pre-seeded pantry items dynamically adjust to match user preferences (such as cuisine selections). Interactive warnings for allergies and food prohibitions are computed at runtime in `RecipeDetailPage` to protect the user. |
| **Recipe System** | **90%** | Comprehensive recipe structure supporting ratings/reviews, detailed steps, and scaling of servings. AI-backed recipe adaptations (vegan, halal, low-calorie, budget) and translations are generated dynamically and cached as variation maps in Firestore. |
| **AI Recipe Import** | **82%** | Excellent local web parsing and Gemini processing structure with hash caching in Firestore. The backend Cloud Function `scrapevideometadata` is fully operational with YouTube audio/video downloading and Gemini File API ingestion. However, the client is currently set to bypass video platform links (YouTube) with a text guide. |
| **Pantry System** | **72%** | Supports smart additions via quick parser drafts, remote synchronization, live projections, and interactive barcode scanning integrated with the Open Food Facts API. Next step is predictive forecasting and inventory depletion modeling. |
| **Shopping System** | **85%** | **Highly Complete.** Features advanced automated shopping items generation comparing recipe ingredients against current pantry lines, duplicate merging, AI receipt OCR processing, shopping history logging, and automatic bought items pantry syncing. |
| **Social Feed** | **40%** | The home feed simply displays a direct reverse-chronological stream of recipes from Firestore. The creator ecosystems, short-form video scrolls, personalized engagement rankings, and trending lists have not yet been built. |
| **Activity & Messaging** | **78%** | Fully working direct messaging rooms, chat rooms with recipe-sharing cards, notification counting badges, and system/push notification integrations. |
| **Cooking Mode** | **78%** | Well-designed guided step cooking workflow with voice controls, Picture-in-Picture (PiP) video synchronization, step-timer parsing, checklist sheets, and post-cooking review sheets. |
| **Testing & Release Readiness** | **15%** | Highly deficient in tests. Only 3 files exist under the `test/` directory. Lacks unit tests for repositories/use cases and automated/E2E UI testing. |

### Overall Progress

- **Functional MVP**: ~82%
- **Full Product Vision**: ~62%

---

# Strategic Priorities

## Priority 1 — High-Fidelity Text-Based Recipe Ingestion
- Standardize web parsing models (supporting JSON-LD schema parsing, Open Graph, and custom HTML scrape fallbacks).
- Build a polished, direct copy-paste raw text recipe parser with client-side OCR formatting tools.
- Lock/deprecate video URLs in the import UI with friendly error states prompting text copy-pasting.

## Priority 2 — Cost-Free Local Pantry Expiration & Depletion Engine
- Set up localized decay mapping inside `lib/features/pantry/` mapping food categories to standard decay shelf-life days.
- Leverage the `flutter_local_notifications` scheduling mechanism to queue localized alerts for calculated expiration dates.
- Write local cancellation and rescheduling logic to automatically update notification IDs when quantities are modified or items re-added.

## Priority 3 — Static Card-Based Discovery Feed
- Structure `HomePage` using Firestore cached queries and static visual cards (deferring video feeds and ranking algorithms).
- Optimize local recipe search indexing and favorited collections to keep cloud read volumes extremely lightweight.

## Priority 4 — Direct Feature Completion & Rapid Deployment
- Prioritize reaching 100% MVP completion across all core modules (Pantry, Shopping, and Guided Cooking).
- Shift developer effort from writing exhaustive automated test mocks (TDD) to direct clean code execution and manual UI validation.

---

# Competitive Advantage

BUMBU's differentiation does not come from recipes alone.

Its defensibility comes from the combination of:

- Structured food intelligence
- Personalized decision-making
- Pantry awareness
- Shopping integration
- AI-assisted workflows
- Social discovery
- End-to-end ecosystem ownership

While competitors solve individual cooking problems, BUMBU aims to unify the entire cooking lifecycle into a single intelligent platform.

---

# Long-Term Vision

BUMBU becomes:

- A food intelligence platform
- A cooking operating system
- A personalized kitchen assistant
- A social food network
- The default digital layer between people and their kitchens

Success is achieved when users no longer think in terms of recipes, shopping, pantry management, or meal planning as separate activities, but experience them as one continuous workflow powered by BUMBU.

---

# User Tiers & Monetization Strategy

BUMBU uses a value-based tiered structure designed to grow with the user's culinary complexity while ensuring global accessibility through regional pricing.

## 1. User Tiers

| Tier | Name | Target | Key Features | AI Limits |
| :--- | :--- | :--- | :--- | :--- |
| **L0** | **Basic (Free)** | Casual Discovery | Browse recipes, manual pantry, basic shopping list, community engagement. | 3 AI Parses / Day |
| **L1** | **Plus (Home Cook)** | Active Home Cook | Unlimited AI parsing, Receipt OCR, advanced expiration alerts, basic meal planning. | Unlimited |
| **L2** | **Pro (Master Chef)** | Household Power | Shared household accounts, guided voice cooking, advanced price analytics, 3rd party discount integrations. | Priority Access |

## 2. Regional Pricing (PPP Strategy)

To ensure BUMBU is affordable globally, pricing is not a flat conversion of USD. It is calculated using a **Purchasing Power Parity (PPP)** model.

### Pricing Logic
- **Base Benchmark**: USA (Pro Tier = $9.99 / month).
- **Regional Multiplier**: A dynamic coefficient derived from regional GNI per capita or local cost-of-living indices.
- **Example Calculation**:
  - **USA**: $9.99 × 1.0 = **$9.99**
  - **Indonesia**: $9.99 × 0.3 = **~$3.00 (Rp 45.000)**
  - **Europe (Average)**: $9.99 × 0.85 = **~$8.50 (€7.99)**

### Technical Implementation
- Store `price_index_by_region` in Firestore.
- Detect user region during onboarding via IP/Localization.
- Apply the multiplier to the `BasePrice` before presenting the subscription UI.

---

# Strategic Developer Recommendations (Updated)

Based on our discussions, strategic decisions to optimize for maximum cost efficiency, rapid publication, and robust core features, our technical implementation recommendations are refined as follows:

## 1. Implement a Triple-Tiered Video Ingestion Engine (The Soul of BUMBU)
- **Problem**: YouTube, Instagram, TikTok, Facebook, Reddit, and X represent BUMBU's core ingestion soul, but standard video parsing or scraping is frequently rate-limited or blocked by strict platform firewalls, while purely visual/ASMR or text-overlay videos lack transcripts entirely.
- **Solution**: Establish a robust, three-stage progressive ingestion pipeline handling URLs shared via external intent or direct client-side pasting, with zero user-side description inputs (reducing hallucination and friction):
  - **Tier 1: Free Direct Scraping (100% Free)**: Attempt to parse metadata and auto-generated transcripts (for YouTube) directly using lightweight HTTP calls and headers. This resolves ~80% of standard links instantly and for free.
  - **Tier 2: Proxy-Rotating Metadata Scraper API (Lightweight Paid Fallback)**: If direct scraping is blocked (e.g. returning a 403 or 429), fall back to a rotating proxy metadata scraper API (via a cheap RapidAPI or Apify instance) to fetch *only* the post caption, description, and top comments (where creators almost always write the recipe text to boost SEO). This is extremely cheap since we avoid video data transfers.
  - **Tier 3: Multimodal Vision Fallback (Visual ASMR & Text Overlay videos)**: If Tiers 1 and 2 succeed in getting metadata but the caption lacks ingredients (silent ASMR videos with overlays), fall back to downloading the video file via a proxy-downloader and uploading it to `GoogleAIFileManager`. Let Gemini `gemini-2.5-flash` "watch" the video to run visual OCR on overlays, transcribe audio, and structure the recipe. Delete files instantly in the `finally` block to keep storage costs at exactly $0.00.

## 2. Zero-Compute Client-Side Pantry Expiration & Notification Engine
- **Problem**: Running backend trigger functions or cron jobs to calculate pantry decay and push alerts to users incurs ongoing database read/write and compute fees.
- **Solution**: Perform all calculation and reminder scheduling locally on the device at exactly $0.00 cost:
  - **Shelf Life Presets**: Define a local category-to-decay mapping (e.g., *Produce* = 4 days, *Dairy* = 7 days, *Meat* = 3 days, *Dry Goods* = 90 days).
  - **Timestamp Tracking**: When a pantry item is added or updated in `PantryRepository`, calculate `decayDate = lastUpdatedAt + shelfLifeDays`.
  - **Scheduled Local Notifications**: Use `flutter_local_notifications` to schedule a notification at the calculated `decayDate`. Use the hash of the item's canonical ID as the unique `notificationId`.
  - **Reschedule Listener**: When an item is re-purchased, edited, or deleted, call `cancel(notificationId)` on the notification plugin, recalculate the decay, and schedule a new notification if necessary.

## 3. Client-Side, Static Allergen Warning Engine
- **Problem**: AI-driven personalization using real-time LLM requests or vector lookups for allergen and dietary compliance introduces high operational and API cost overhead.
- **Solution**: Keep personalization localized and free for the MVP:
  - Create a static, client-side allergen dictionary (`assets/allergen_dictionary.json` or a direct Dart `Map` in `lib/features/recipe/`) mapping common diet groups or allergens to ingredients (e.g., *Dairy* maps to: "milk", "butter", "cheese", "yogurt", "cream").
  - Run high-performance local regex keyword matches against recipe ingredients on the detail page to flag allergen warnings instantly and offline.

## 4. Deferring High-Bandwidth Video Feeds
- **Problem**: Building and serving a short-form video feed (similar to TikTok) requires heavy server bandwidth, storage, transcoding pipelines, and cloud egress cost.
- **Solution**: Optimize the home feed to display highly visual, static card-based recipes. Defer video scrolling entirely. Leverage Cloud Firestore local caching to avoid redundant network queries, keeping user experience extremely snappy while keeping backend hosting fees near absolute zero.

## 5. Rapid Launch Priority over Testing Suite
- **Problem**: Rigid test-driven development (TDD) and extensive unit testing suites slow down initial speed-to-market and delay real user validation.
- **Solution**: Shift 100% of engineering bandwidth to completing the core features (guided cooking workflows, receipt OCR parser, local notifications, UI/UX polish). Defer deep test coverage to post-launch phases once the core architecture is validated by actual users.

## 6. Strict Quality, Clean Architecture, and Unified UX Guidelines
- **No Hardcoded Styling**: All layout and presentation widgets must strictly adhere to BUMBU's design system tokens (colors, margins, spacing, shapes, and typography). Hardcoding raw values (e.g., `Colors.red`, `16.0` padding) is strictly prohibited.
- **Proper Multi-lingual Localization**: Never hardcode user-facing raw strings in presentation views. All static text, labels, and error messages must be declared inside BUMBU's localization files (supporting English `app_en.arb` and Indonesian `app_id.arb`) and retrieved using localized providers.
- **Unified UX & Widget Reuse**: Maintain maximum visual coherence across modules. When introducing or editing UI elements (such as buttons, list entries, header cards, or sheets), subclass or duplicate the precise structural widgets already active in other sections (e.g., matching the style of search bars, lists, and summary cards in Pantry and Shopping tabs).