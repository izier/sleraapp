# BUMBU — Product Context, MVP Scope & Execution Strategy

## Document Purpose

This document serves as the master decision-making reference and living context for BUMBU. It reconciles the conceptual product vision and strategic execution layers with the **actual, verified implementation** of the codebase, ensuring that all guidelines reflect reality.

Use this document to align technical decisions, guide feature implementation, establish AI safety guardrails, and track development progress.

---

# 1. Product Overview & Core Vision

BUMBU is an AI-powered cooking ecosystem designed to eliminate friction throughout the entire food journey. Rather than functioning as a traditional recipe application, BUMBU acts as an integrated **cooking operating system** that helps users discover, create, organize, personalize, shop for, cook, update, and share food workflows inside a single cohesive platform.

BUMBU's long-term competitive advantage lies in connecting recipes, pantry inventory, shopping behavior, cooking actions, personalization, and community-driven food intelligence into one continuous, self-reinforcing loop.

### The Core Product Loop
```
Import or Discover a Recipe ──> Structure & Parse with AI ──> Personalize to Profile
          ▲                                                                 │
          │                                                                 ▼
Pantry Deductions & Reviews <── Guided Cooking Mode <── Generate Shopping List
```

---

# 2. Mission & Product Positioning

### Mission
**Help people cook better with less effort.**
BUMBU reduces the time, decisions, and manual work traditionally required for cooking by transforming fragmented food tasks into a seamless, intelligent, and context-aware experience.

### Internal Positioning
*BUMBU is a kitchen operating system.* It couples structured food intelligence, real-time pantry inventory, shopping behavior, and step-by-step cooking execution into a single, clean architectural backend.

### User-Facing Positioning
*BUMBU makes your kitchen smart.* It turns recipe lists and pantry items into practical cooking, shopping, and meal decisions automatically, saving users money, time, and mental energy.

---

# 3. Full-Core MVP Scope Definition

The BUMBU MVP is a **full-core, constraint-aware** version of the product. Rather than delivering a minimal recipe list, the MVP establishes the complete integrated cooking loop.

A capability is included in the MVP when it can be delivered reliably via client-side intelligence, Google Gemini APIs, and Firebase backend services without requiring expensive third-party infrastructure.

### MVP Inclusion Rules
* **Core Loop Strengthening**: The feature directly bridges recipes, pantry inventory, shopping, and guided cooking.
* **Cost Sustainability**: The feature runs locally on the client or utilizes controlled Firebase resources.
* **Confidence-Aware Automation**: The system can fail gracefully, returning confidence scores and prompting user correction rather than blocking workflows.

### Postponed From MVP
* **Short-Form Video Feed**: TikTok-style scrollable video content is postponed due to high hosting, bandwidth, and moderation costs.
* **Video Recipe Parsing**: Real-time recipe extraction from YouTube, TikTok, or Instagram videos is deferred due to source-extraction instability (the backend Cloud Function is ready, but the client is locked with friendly error guides).
* **Supermarket Checkout Integrations**: Direct store checkout and paid grocery stock APIs are postponed.
* **Deep ML Recommendations**: Replaced in the MVP by explainable, rule-based matching algorithms.

---

# 4. Detailed Feature Scope

### A. Recipe Intelligence
* **Web Recipe Ingestion**: Highly robust local parsing engine (`WebRecipeExtractor`) supporting JSON-LD schema parsing, Open Graph, and custom HTML scraper fallbacks.
* **Raw Text Import**: Polished text parser backed by Gemini API processing.
* **AI Adaptations & Variations**: Predefined culinary adaptations (halal, vegan, low-calorie, budget) generated dynamically via `RecipeAdaptationController` and cached directly in Firestore inside the parent recipe document's `variations` map.
* **Multi-Language Translation**: Localized recipe translation powered by `RecipeTranslationController` and cached under `translations` in Firestore.
* **Recipe Scaling**: Dynamic adjustment of ingredient quantities based on user-selected serving sizes.

### B. Pantry Intelligence
* **Pantry Projections**: Real-time event folding where pantry quantities update dynamically inside the client-side `PantryProjectionService` before writing to Firestore `pantry_lines`.
* **Quick Parser Drafts**: Local heuristic parser (`PantryQuickParser`) converting raw lines (e.g., `"500g Greek yogurt"`) into structured amount, unit, and confidence maps.
* **Pantry Expiration & Expiration Alerts**: Local expiration date calculation based on `IngredientAnalyzer` decay defaults, scheduled via local notification systems.
* **Confidence Scoring**: Dynamic recalculation of identity and quantity confidence values (decaying over time using a non-linear decay algorithm).
* **Open Food Facts Integration**: Barcode scanner integration utilizing the free Open Food Facts API for automated branded product lookup.

### C. Shopping Intelligence
* **Auto-Generated Lists**: Scrapes missing ingredients from a recipe by comparing its items against current `pantry_lines` using the `RecipePantryMatcher`.
* **Duplicate Merging**: Smart ingredient addition in `ShoppingListController` combining quantities of duplicate ingredients (e.g., adding `200g` and `300g` of chicken to make `500g` or `0.5kg` using `UnitConverter`).
* **AI Receipt OCR Processing**: Local receipt scanning triggering `gemini_receipt_parser` to extract items, quantities, and prices.
* **Bought-to-Pantry Sync**: Cleared shopping items are automatically appended as quick pantry drafts, updating inventory levels and saving receipts to `shopping_history`.
* **Product-to-Ingredient Mapping**: Local interface for users to resolve unknown branded items to generic base ingredients.

### D. Guided Cooking
* **Step-by-Step Cooking**: Visual, swipeable step cards on `CookingPage` with checklist sheets and integrated timers.
* **Picture-in-Picture (PiP) Overlay**: A floating PiP window (`CookingPipOverlay`) displaying the cooking step, ingredients, and active timers when the user leaves the app.
* **Automated Expiration & Alerts**: Multi-channel local timers (`CookingTimer`) that fire push alerts even when the application is backgrounded.
* **Automatic Pantry Depletion**: Dynamic depletion of pantry quantities upon session completion, adjusting confidence levels and creating a history ledger in `cooking_history`.

---

# 5. Core Intelligence Engines

BUMBU is structured around deterministic, semi-deterministic, and AI-backed intelligence engines to optimize speed, accuracy, and operational cost:

| Engine Name | Class / File Path | Responsibility | Verification Status |
| :--- | :--- | :--- | :--- |
| **Recipe Ingestion & Parsing** | `WebRecipeExtractor` | Scrapes URLs using JSON-LD, Open Graph, or raw HTML fallbacks. Passes text to Gemini. | **Fully Functional** |
| **Pantry Projection** | `PantryProjectionService` | Merges quick parser drafts, projects inventory events, and raises confidence upon verification. | **Fully Functional** |
| **Pantry Quick Parser** | `PantryQuickParser` | Local heuristic engine parsing raw text (e.g., `"2 cloves garlic"`) into structured quantities and units. | **Fully Functional** |
| **Unit Converter** | `UnitConverter` | Normalizes mass, volume, and count. Handles addition and converts between families using density assumptions. | **Fully Functional** |
| **Recipe Pantry Matcher** | `RecipePantryMatcher` | Evaluates recipe ingredient lists against pantry inventory using normalized name matching. | **Fully Functional** |
| **Inventory Depletion** | `CookingNotifier` | Executes automatic pantry line subtraction when cooking sessions are completed. | **Fully Functional** |
| **Ingredient Analyzer** | `IngredientAnalyzer` | Classifies ingredients into categories, defines storage types, and maps default shelf life. | **Fully Functional** |
| **Product Mapping** | `PantryIngredientService` | Resolves branded/product text to generic ingredient IDs via Firestore `products`. | **Fully Functional** |
| **Receipt Parser** | `GeminiReceiptParser` | Extracts line items, prices, and quantities from raw receipt OCR scan bytes. | **Fully Functional** |
| **Recipe Adaptation** | `RecipeAdaptationController` | Queries AI to adapt recipes (halal, vegan, budget) and updates parent `recipes` documents. | **Fully Functional** |
| **Recipe Translation** | `RecipeTranslationController` | Translates recipes on-the-fly and caches them in Firestore. | **Fully Functional** |
| **Personalization Engine** | `RecipeDetailPage` (Warnings) | Scrapes ingredient logs against `UserPersonalization` to trigger allergen and dietary warnings. | **Fully Functional** |
| **Contribution Rewards** | `AuthNotifier` | Increments point ledgers (`points`) when users map products or verify regional prices. | **Fully Functional** |

---

# 6. Unit Conversion, Confidence & Expiration Decay Models

BUMBU leverages local mathematical heuristics to manage inventory uncertainty without placing heavy demands on Cloud AI:

### 1. Unit Normalization & Conversion Heuristics
Located in `UnitConverter`, BUMBU maps units to three distinct families:
* **Mass**: `g` (base), `kg`, `mg`, `ons`, `lb`, `oz`
* **Volume**: `ml` (base), `l`, `liter`, `tsp`, `tbsp`, `cup`, `pt`, `qt`, `gal`, `pinch`, `cubit`, `dash`
* **Count**: `pcs` (base), `butir`, `siung`, `clove`, `bunch`, `ikat`, `pack`, `bungkus`, `slice`, `potong`, `can`, `kaleng`, `jar`, `bottle`, `botol`

If units differ but share a family, `UnitConverter.convert` performs an exact mathematical conversion. If they cross families (e.g., converting grams to milliliters), BUMBU applies **cross-family heuristics** assuming water-like density (`1g = 1ml`) to estimate the quantity.

### 2. Expiration Decay Model (Non-Linear)
Managed in `PantryLine.effectiveConfidence`, BUMBU automatically degrades pantry quantity confidence over time based on the ingredient's default shelf life (resolved by `IngredientAnalyzer`):
* **Proteins**: 3 days shelf life
* **Produce**: 7 days shelf life
* **Dairy**: 10 days shelf life
* **Pantry / Dry Goods**: 365 days shelf life
* **Spices & Seasonings**: 730 days shelf life
* **Beverages**: 180 days shelf life
* **Frozen Goods**: 90 days shelf life

Confidence values degrade dynamically using a non-linear decay formula:
$$C_{effective} = C_{initial} \times \left(1 - \frac{Age_{days}}{ShelfLife_{days}}\right)^2$$

When $Age_{days} \ge ShelfLife_{days}$, the effective confidence drops to a baseline of `0.2`. The `RecipePantryMatcher` treats any pantry item with an `effectiveConfidence >= 0.5` as "in stock." Items dropping below `0.5` are flagged as "unsure" or "might be out," prompting local expiration warnings and scheduling notification reminders.

---

# 7. Inventory Depletion Model

The `CookingNotifier` closes the cooking loop by automatically deducting estimated ingredient quantities when a user completes a guided cooking session:

1. **Step-Ingredient Mapping**: When the user triggers `finishCooking(recipeId)`, the notifier loops through all recipe ingredients.
2. **Ingredient Matching**: The ingredient's display name is resolved to its generic ID using `PantryIngredientIds.localFromDisplayName`.
3. **Subtraction & Unit Matching**:
   * **Matching Units**: If the recipe unit matches the pantry unit, the quantity is subtracted directly: `newQty = oldQty - ingredientQty`.
   * **Compatible Units**: If units differ, BUMBU attempts conversion using `UnitConverter.convert`. Upon success, the converted amount is subtracted. The new confidence is calculated proportionally:
     $$\text{newConfidence} = \left(\text{oldConfidence} \times \frac{\text{newQty}}{\text{oldQty}}\right)\text{.clamp}(0.0, 1.0)$$
   * **Incompatible Units**: If units are incompatible (e.g., "1 pinch" vs "500g"), BUMBU applies a **confidence penalty** rather than a hard quantity deduction. The penalty is `0.3` if the user checked the ingredient off during cooking, and `0.1` if it was left unchecked:
     $$\text{newQtyConf} = (\text{pantryLine.quantityConfidence} - \text{penalty})\text{.clamp}(0.2, 1.0)$$
     $$\text{newIdConf} = (\text{pantryLine.identityConfidence} - (\text{penalty} \times 0.5))\text{.clamp}(0.2, 1.0)$$
4. **State Transition**: If quantity values drop to `0` or quantity confidence falls to `0.2` or below, the item's status is set to `'empty'`. If confidence falls below `0.8`, it is updated to `'unsure'`. Otherwise, it remains `'in_stock'`.
5. **Deduction History**: Logs the completed session in `cooking_history` and updates Firestore `pantry_lines` via a batched write transaction.

---

# 8. Firestore Data Model Direction

BUMBU uses a structured, 3-layer data model designed to scale into a global food data platform:

```
┌───────────────────────────────────────────────────────────┐
│                    3-TIER DATA SYSTEM                     │
├───────────────────────────────────────────────────────────┤
│ 1. Generic Layer (ingredients)                            │
│    - Dictionary of generic ingredients, default shelf life│
│                                                           │
│ 2. Branded Layer (products)                               │
│    - Maps brand names & barcodes to generic ingredient IDs│
│                                                           │
│ 3. Regional Layer (ingredient_prices)                     │
│    - Track prices extracted from anonymous receipt scans  │
└───────────────────────────────────────────────────────────┘
```

### 1. Generic Layer (`ingredients`)
* **Purpose**: Universal food dictionary used by recipes, pantry, and parsing engines.
* **Keys**: Clean generic ingredient IDs (e.g., `chicken_egg`, `garlic`, `instant_noodles`).
* **Fields**: `name`, `localizedNames`, `category`, `defaultUnit`, `shelfLifeDays`, `allergenTags`, `dietaryTags`.

### 2. Branded/Product Layer (`products`)
* **Purpose**: Maps commercial products, barcodes, and receipt names to generic ingredient IDs.
* **Fields**: `name` (brand), `ingredientId` (generic), `contributorCount`, `lastContributorId`, `updatedAt`.
* **Verified Code Reference**: `PantryIngredientService.registerProductMapping` maps brand names directly, increments the contributor count, and tracks the last contributor to prevent duplicate mappings.

### 3. Regional Price Layer (`ingredient_prices`)
* **Purpose**: Stores community-submitted price records derived from receipt OCR scans.
* **Fields**: `ingredientId`, `productId`, `region`, `normalizedPrice`, `currency`, `sampleCount`, `lastUpdated`.

### 4. User-Owned Private Layers
Located under user-specific subcollections:
* `users/{userId}/active_cooking_sessions`
* `users/{userId}/cooking_plans`
* `shopping_lists/{householdId}` (stores `items` array of `ShoppingListItem`)
* `households/{householdId}/pantry_lines` (stores projected `PantryLine` documents)
* `users/{userId}/activities` & `users/{userId}/notifications`

---

# 9. Monetization, AI Credits, And Rewards

BUMBU's consumer monetization should be built around real cooking behavior, not arbitrary "AI parses per day." Most users import a few recipes, scan receipts, adapt meals, and estimate costs around weekly cooking rhythms. The product model is therefore:

* **AI Credits**: a monthly usage budget spent on AI actions.
* **Bumbu Points**: contribution rewards earned by improving BUMBU's regional food database.
* **Dynamic regional pricing**: subscription prices adjusted by income region and rounded to familiar local store price points.

### 1. Consumer Subscription Tiers

The regular BUMBU mobile app has three consumer tiers:

| Tier | Target User | Kitchen Sharing | Monthly AI Credits | Daily Guardrail | Core Positioning |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Free** | Basic solo cook | 1 private solo kitchen | **10 credits/month** | 3 credits/day | Try BUMBU, browse/save recipes, manual pantry, basic shopping list, social, guided cooking basics. |
| **Plus** | Optimal solo cook or couple | 1 shared kitchen, up to 2 accounts | **180 pooled credits/month** | 20 credits/day | The main paid plan: AI imports, receipt OCR, recipe adaptation, translation, price estimates, pantry automation, expiration alerts, and meal suggestions. |
| **Pro** | Family, housemates, or heavy home kitchen | 1-2 shared kitchens, up to 6 accounts | **600 pooled credits/month** | 50 credits/day | Household coordination: richer meal planning, advanced pantry/shopping automation, priority AI, batch imports, shared analytics, and deeper price insights. |

The daily guardrail is an abuse and cost-control limit, not the headline value. The user-facing value should be the monthly pooled credit budget and the practical workflows unlocked by each tier.

### 2. AI Credit Cost Model

AI credits should be shared across AI features so users can spend them on what they actually need:

| AI Action | Credit Cost | Notes |
| :--- | :--- | :--- |
| Raw text recipe import | 1 | Lowest-cost import path. |
| Web/link recipe import | 1 | Structured page or normal article extraction. |
| Video/social recipe import | 2-3 | Higher cost because video, transcript, or visual evidence may be processed. |
| Receipt OCR scan | 1 | Converts receipt text/images into grocery items and prices. |
| Recipe adaptation | 1 | Halal, vegan, budget, low-calorie, allergy-aware, etc. |
| Recipe translation | 1 | Per recipe language target. |
| Full recipe price estimate | 1 | Uses ingredient, quantity, unit, serving, and location context. |
| Pantry-based meal suggestion | 1 | Suggests meals from pantry and preferences. |
| Voice/live cooking AI | Separate minute pool | More suitable for Pro or future add-ons because live audio costs behave differently. |

The code should store credit costs in configuration, not scatter raw numbers through UI or providers.

### 3. Dynamic Regional Pricing

BUMBU should set price anchors by income region, then round to local App Store / Play Store price points.

| Region Pricing Group | Internal Multiplier Vs High-Income Base | Example Strategy |
| :--- | :--- | :--- |
| High income | 1.00x | USA, Canada, Western Europe, Japan, Singapore. |
| Upper-middle income | 0.55-0.70x | Large emerging markets where full US pricing would suppress conversion. |
| Lower-middle income | 0.30-0.45x | Indonesia, India, Philippines, Vietnam-style launch pricing. |
| Low income | 0.15-0.30x | Keep affordable, with stronger free tier and point redemption. |

Recommended planning anchors:

| Tier | High-Income Monthly Base | Indonesia Launch Range | Annual Strategy |
| :--- | :--- | :--- | :--- |
| **Plus** | **USD 4.99/month** | **Rp 29.000-Rp 39.000/month** | 15-25% discount, rounded to local price points. |
| **Pro** | **USD 9.99/month** | **Rp 59.000-Rp 79.000/month** | 15-25% discount, positioned as household value. |

Regional pricing should be managed through store products and/or remote configuration. User-facing copy should always show localized prices from the billing provider rather than hardcoded currency strings.

### 4. Future Commercial Product Line

Commercial usage should not be squeezed into the consumer Pro tier. After the consumer app is published and has enough visibility, BUMBU can grow into a separate product line:

**BUMBU for Kitchens**: a robust web or desktop-first product for restaurants, cafes, caterers, ghost kitchens, cooking classes, and meal-prep sellers.

Potential commercial capabilities:

* Standardized recipe cards and batch scaling.
* Menu costing and margin tracking.
* Supplier/vendor price tracking.
* Prep lists, production planning, and staff roles.
* Multi-location inventory and purchase planning.
* CSV/export workflows and admin dashboards.

Commercial pricing should be based on seats, locations, and operational value rather than consumer AI credits. Early planning anchors: Starter at roughly USD 19-29/month/location in high-income markets, with region-adjusted pricing such as Rp 149.000-Rp 249.000/month/location in Indonesia. This requires a separate billing and compliance review before implementation.

### 5. Bumbu Points And Contribution Rewards

Bumbu Points are not AI credits. They are non-cash, non-transferable rewards for improving BUMBU's shared food intelligence. They can be redeemed for bonus credits, short Plus access, discounts, badges, or early access.

Point rewards should be pending until accepted by backend validation, duplicate detection, or enough community confidence.

| Contribution | Suggested Points | Validation Requirement |
| :--- | :--- | :--- |
| First accepted product-to-ingredient mapping | +20 to +25 | Not duplicate, plausible ingredient target. |
| Verify a suggested product mapping | +5 | Matches existing candidate or trusted consensus. |
| Submit regional ingredient price from receipt | +10 | Receipt-derived, anonymized, location-safe. |
| Correct AI-parsed recipe fields | +5 to +15 | Accepted correction to ingredients, steps, units, or servings. |
| Add missing barcode or product alias | +15 | Unique and useful for future scans. |
| Flag incorrect product, price, or mapping data | +5 | Paid only if accepted. |
| Add product/package photo | +20 | Later feature, requires moderation. |

Suggested redemption table:

| Reward | Point Cost |
| :--- | :--- |
| 10 bonus AI credits | 100 points |
| 50 bonus AI credits | 400 points |
| 1 week Plus access | 700 points |
| 1 month Plus access | 2,000 points |
| Contributor badges | Milestone-based |
| Early access features | Milestone-based |

Monthly reward caps prevent farming:

| Tier | Monthly Reward Benefit Cap |
| :--- | :--- |
| **Free** | Up to 50 bonus AI credits/month from points. |
| **Plus** | Up to 100 bonus AI credits/month or partial renewal discount. |
| **Pro** | Up to 200 bonus AI credits/month, pooled for the household. |

Trust levels can raise acceptance speed and monthly caps over time:

* **New contributor**: lower trust, all meaningful rewards stay pending.
* **Trusted contributor**: full points after automated validation.
* **Local expert contributor**: higher cap, badges, and faster validation for a known region or category.

Strategic logic: BUMBU rewards people for making the app smarter for their region, especially Indonesian groceries, local prices, barcode aliases, and real recipe corrections. It should not reward empty streaks or easy-to-farm actions.

---

# 10. Privacy & AI Safety Principles

### 1. Privacy-First Data Aggregation
* **Strict Anonymization**: No User IDs or personally identifiable information (PII) are stored in the shared `products` or `ingredient_prices` collections.
* **Aggregated Market Trends**: Dynamic market prices are only aggregated after a region reaches a minimum sample size of **100+ distinct users** to prevent household tracking.
* **Complete Account Deletion**: Fully verified in `AuthNotifier.deleteAccount()`. Deleting an account recursively purges the user profile, user-uploaded recipes, storage avatars, household pantry lines, active sessions, social follows, activities, notifications, and shopping lists.

### 2. AI Safety & Validation Guardrails
* **Evidence-Based Mode**: For web recipe imports, the AI is constrained to extract *only* what is present in the source text. It is prohibited from inventing missing ingredients, steps, or quantities.
* **Interactive Allergen Alerts**: Implemented dynamically in `RecipeDetailPage`. Cross-references ingredients in real time against the user's `UserPersonalization` allergies and food prohibitions, displaying orange alert banners and warnings next to specific ingredients before cooking begins.
* **Low-Confidence Warning Labeling**: High-variance AI substitutions are marked as "unsure" to ensure user review.

---

# 11. Current Development Status

The BUMBU architecture is extremely mature, featuring a Clean Architecture design coupled with Riverpod state management and Firestore backend engines.

```
┌───────────────────────────────────────────────────────────┐
│                     DEVELOPMENT STATUS                    │
├───────────────────────────────────────────────────────────┤
│ Foundation & Architecture ───────────────────────── 92%   │
│ Authentication & Profiles ───────────────────────── 95%   │
│ Personalization ─────────────────────────────────── 80%   │
│ Recipe System ───────────────────────────────────── 90%   │
│ AI Recipe Import ────────────────────────────────── 82%   │
│ Pantry System ───────────────────────────────────── 85%   │
│ Shopping System ─────────────────────────────────── 85%   │
│ Social Feed ─────────────────────────────────────── 45%   │
│ Activity & Messaging ────────────────────────────── 78%   │
│ Guided Cooking Mode ─────────────────────────────── 80%   │
│ Community Food Data ─────────────────────────────── 95%   │
│ Testing & Release Readiness ─────────────────────── 30%   │
└───────────────────────────────────────────────────────────┘
```

### Detailed Module Audit

* **Foundation & Architecture (92%)**: Decoupled presentation, domain, and data layers. Double-backed localization assets (`app_en.arb`, `app_id.arb`) are fully integrated.
* **Authentication & Profiles (95%)**: Secure Email/Username registration with Google & Apple OAuth. Multi-user household structures (`Household`) are supported. Fully implements comprehensive GDPR-compliant account and subcollection deletion.
* **Personalization (80%)**: Pre-seeded pantry items dynamically adjust to match user preferences (such as cuisine selections). Interactive warnings for allergies and food prohibitions are computed at runtime in `RecipeDetailPage` to protect the user.
* **Recipe System (90%)**: Sturdy core model (`Recipe`) supporting steps, timers, ratings, and serving scaling. AI recipe adaptations and translations are dynamically requested and cached inside Firestore `recipes.variations` and `recipes.translations` maps.
* **AI Recipe Import (82%)**: Client supports Raw Text and URL scraping through the local `WebRecipeExtractor` (supporting JSON-LD schema parsing, Open Graph, and custom HTML scrape fallbacks). Backend function `scrapevideometadata` is fully operational with YouTube audio/video downloading and Gemini File API ingestion, but the client is currently locked with a text guide.
* **Pantry System (85%)**: Implements quick parsing drafts (`PantryQuickParser`), live projection folding (`PantryProjectionService`), and non-linear expiration decay scoring. Fully migrated from hashcode-based IDs to clean, standardized slugs mapped to `/ingredients` via `PantryIngredientIds` with logical multilingual alias fallbacks.
* **Shopping System (85%)**: Automatically compares recipe ingredients against pantry lines to detect missing items, merges duplicate entries, scans receipts via receipt OCR, and syncs purchased items directly to the pantry.
* **Social Feed (45%)**: Simple chronological stream of public recipes from Firestore. Rich creator vertical scrolling, dynamic rankings, and trending algorithms are postponed.
* **Activity & Messaging (78%)**: Live direct messaging rooms, chat rooms with recipe-sharing cards, notification counting badges, and system/push notification integrations.
* **Testing & Release Readiness (20%)**: Core unit test files under `test/` (e.g., `web_recipe_extractor_test.dart`, `recipe_card_test.dart`, and `feature_placeholder_page_test.dart`) are implemented. However, the suite lacks extensive repository mocks and E2E UI verification.

---

# 12. Strategic Priorities & Suggested Execution Layers

### Layer 1 — Core Hardening
1. **Extend Test Suite**: Transition from widget placeholders to testing core business logic engines (add unit tests for `UnitConverter`, `RecipePantryMatcher`, and `PantryProjectionService`).
2. **Refine Video Fallback UX**: Harden the URL ingestion sheet when users paste video URLs, directing them to paste raw recipe text with a friendly error guide.

### Layer 2 — Automation Refining
1. **Pantry Depletion Reviews**: Implement a post-cooking popup listing deducted pantry quantities, allowing users to undo deductions or manually override quantity changes.
2. **Pantry Expiration Notification Scheduling**: Dynamically schedule/cancel local alerts on the client when items are added, depleted, or updated.

### Layer 3 — Community Grocery Index
1. **Contribution Missions**: Add a dynamic "Community Mission" card to the top of the Activity/Plan tab, prompting users to identify unknown receipt items to earn contribution points.
2. **Price Index Validation**: Implement regional price normalization checks to filter out fraudulent price submissions.

---

# 13. Testing & Release QA Checklist

Before proceeding to an public app store release, developers must verify the following items:

* [ ] **Auth Flow & Deletion**: Create a user account → sign in with Google → perform edits → trigger account deletion → verify all database references under `users`, `users_public`, `preferences`, `shopping_lists`, `households`, `cooking_history`, `follows`, and `active_cooking_sessions` are fully deleted.
* [ ] **Recipe Import & Adaptations**: Paste a recipe URL → verify correct ingredient parsing → run "halal" adaptation → verify the adapted recipe is saved to Firestore `recipes.variations.halal`.
* [ ] **Pantry Sync & Depletion**: Add `"500g chicken"` to shopping list → check item → click "bought" → verify it appears in `pantry_lines` → start guided cooking session for a recipe requiring `"200g chicken"` → click finish → verify `pantry_lines` quantity drops to `"300g chicken"` with proportion-adjusted confidence.
* [ ] **Personalization Warnings**: Set `"Peanuts"` as an allergy in onboarding → open a recipe containing peanut butter → verify that orange warning banners appear at both the top of the page and next to the ingredient list.
* [ ] **Offline Readiness**: Turn off internet connection → verify that local unit conversions and existing pantry list items load correctly from the offline Firestore cache.

---

# 14. Strategic Recommendations on Implemented Features

Based on our thorough codebase review, here are strategic enhancements for features already built:

### A. Pantry Expiration Alerts (Ingredient Analyzer & Projection)
* **Status**: `IngredientAnalyzer` successfully defines categories and default shelf lives (e.g., 3 days for proteins, 7 for produce) to calculate dynamic confidence decay.
* **Enhancement**: Ensure scheduled local notifications (`flutter_local_notifications`) align with this decay. Introduce a local service that runs on app lifecycle changes, checks if any `PantryLine.effectiveConfidence` is set to drop below `0.5` (the threshold for "in stock" matching) before the user's next estimated app open, and schedules a gentle reminder (e.g., *"Your Chicken is expiring soon, ready to cook?"*).

### B. Guided Cooking & Inventory Depletion (`CookingNotifier`)
* **Status**: Clicking `finishCooking()` silently depletes quantities in Firestore, handles unit conversions, and applies confidence penalties for mismatched units.
* **Enhancement**: **Introduce a "Deduction Review Sheet" modal** when the user finishes cooking. Instead of silently updating the database, present a checkable summary:
  > *"We estimated you used **200g Chicken** and **1 Onion**. Does this look correct?"*

  This prevents inventory drift from low-confidence estimations (like a `"pinch"` of salt or `"1 cup"` of chopped onions) and gives users immediate control to override or undo a deduction before it writes to Firestore.

### C. AI Adaptations Caching (`RecipeAdaptationController`)
* **Status**: Adapted recipes are stored in the parent recipe document's `variations` map to minimize read costs.
* **Enhancement**: To protect Firestore from the 1MB document limit, **constrain the maximum number of cached variations** (e.g., only store standard, widely used categories: `halal`, `vegan`, `low_cal`, `budget`). If a user requests a custom prompt-based adaptation (e.g., *"Make this recipe toddler-friendly"*), save that variation under a separate `users/{userId}/custom_variations` subcollection rather than expanding the parent recipe document.

### D. GDPR Account Deletion (`AuthNotifier.deleteAccount`)
* **Status**: The deletion sequence recursively deletes user profiles, recipes, storage avatars, household subcollections, follows, and history.
* **Enhancement**: Because this sequence involves many consecutive asynchronous Firestore calls, a client crash or lost internet connection halfway through would leave the user's account in an orphaned, partially deleted state. **Consolidate this sequence into a single Firestore transaction batch** or offload the purge to a Firebase Cloud Function triggered by user deletion to guarantee atomicity.

---

# 15. Strategic Recommendations on Unimplemented Features

Recommendations for building out BUMBU's remaining roadmap:

### A. Explainable Recipe Match Scoring (Personalization)
* **Enhancement**: Implement a client-side `RecipePersonalizationMatcher` that calculates a weighted Match Score for the Home Feed:
  * **Safety / Dietary fit (40%)**: Boost matching categories (e.g., Gluten-Free). *Crucial: If a recipe contains a designated food prohibition or allergy, apply a -100% penalty and display a prominent warning banner.*
  * **Pantry Availability (30%)**: Score based on the percentage of ingredients currently in stock.
  * **Appliance Compatibility (30%)**: Deduct points if a recipe requires gear the user does not own (e.g., Oven).
* **UI Pattern**: Display the score as a simple badge on feed cards (e.g., `"95% Match — 0 items to buy"` or `"70% Match — Needs Oven"`). This instantly showcases BUMBU's connected intelligence compared to basic recipe lists.

### B. Receipt OCR & Product Mapping Hub (Community Data)
* **Enhancement**: Leverage the existing receipt scanner to bootstrap your regional grocery database. When the `GeminiReceiptParser` processes a receipt, identify brand names that do not map to generic ingredients (where `ingredientId == null`).
* **UI Pattern**: Prompt the user to map it in a **"Mapping Sheet"** (e.g., *"Map 'Mi Sedaap' to instant noodles"*). Award the **+50 contribution points** immediately, and update the global `products` collection to benefit all future users scanning that receipt.

### C. Gamified Point Ledgers (Rewards)
* **Enhancement**: Do not worry about building complex point-redemption payout gateways yet. Instead, establish **Social Proof and Badges** in the user's Profile tab. Display their current point balance and contribution milestones (e.g., *"Local Price Verifier"* or *"Top Ingredient Mapper"*). Gamification will drive early organic data entry.

---

# 16. Recommended Next Development Phase (Execution Plan)

An actionable 4-week execution roadmap divided into highly focused development layers:

```
┌──────────────────────────────────────────────────────────┐
│                   NEXT DEVELOPMENT PHASE                 │
├──────────────────────────────────────────────────────────┤
│ 1. HARDEN CORE AUTOMATION (Weeks 1-2)                    │
│    - Deductions review modal at end of cooking           │
│    - Client-side weighted Match Score logic              │
│    - Atomic Firestore transaction for account deletion   │
│                                                          │
│ 2. REINFORCE TESTS & SECURITY (Week 3)                   │
│    - Unit tests for UnitConverter & Matcher              │
│    - Firestore Security Rules member validation audit    │
│                                                          │
│ 3. LAUNCH COMMUNITY FEATURES (Week 4)                    │
│    - Receipt OCR product mapping UI & point payouts      │
│    - Profile contribution badges & stats ledger          │
└──────────────────────────────────────────────────────────┘
```

### Layer 1: Harden Core Automation (Weeks 1-2)
* **UI/UX**: Build the post-cooking **Deduction Review Sheet** and integrate it with `CookingNotifier.finishCooking()`.
* **Feed Optimization**: Code the client-side weighted recipe Match Score sorting, replacing the chronological home feed sorting with personalized matches.
* **Reliability**: Refactor the account deletion logic into an atomic transactional batch to ensure data integrity during profile purges.

### Layer 2: Reinforce Testing & Security (Week 3)
* **Test Suite**: Expand tests in `test/` to mock `UnitConverter` (normalizations, additions, and decimal parsing) and `RecipePantryMatcher`.
* **Security Audit**: Ensure that Firestore Security Rules (`firestore.rules`) strictly enforce that household pantry subcollections (`households/{id}/pantry_lines`) and shopping lists are only accessible by users registered in that household's `memberIds` array.

### Layer 3: Launch Community Features (Week 4)
* **Data Ingestion**: Polish the **Receipt OCR Mapping Hub** to allow users to map unknown grocery items to generic ingredient IDs and verify regional prices.
* **Gamification**: Build the **Contribution Dashboard** in the Profile view, showing accumulated points, badges, and contribution histories.

---

# 17. Verified Codebase Review Update - May 2026

This update is based on a direct review of `bumbu_context.md`, the full `lib/` tree, `firestore.rules`, and the prompt files under `prompts/`. The `lib/` review covered every Dart file through a complete inventory pass, with detailed reads of the active app, routing, auth, recipe, AI import, pantry, shopping, cooking, chat, notification, profile, search, personalization, shared utility, and Firebase integration paths.

## Updated Development Progress Snapshot

| Area | Previous estimate | Verified estimate | Notes |
| --- | ---: | ---: | --- |
| Foundation and architecture | 92% | 82% | App structure is strong, but Firebase initialization is duplicated, `AppConfig.initialize()` is not called, and several domain/usecase files remain placeholders. |
| Authentication and profiles | 95% | 86% | Core auth is usable, but profile refresh/quota updates can drop `currentHouseholdId` and `points`, and public profile sync currently exposes email addresses. |
| Personalization | 80% | 78% | Preference capture and warnings exist, but feed ranking is still mostly chronological/client-side and not yet a full match-score system. |
| Recipe system | 90% | 78% | Recipe models and detail flows are rich, but social state, adaptation cache writes, translation writes, and author-only rules are not fully aligned. |
| AI recipe import | 82% | 62% | Parser/provider logic is substantial, but `recipe_import_service.dart` currently has invalid Dart syntax, quotas are inconsistent, and price/cache writes conflict with rules. |
| Pantry system | 85% | 78% | Pantry lines, projections, parsing, and canonical IDs are well developed, but concurrent updates can lose changes and shared ingredient/product writes are rule-limited. |
| Shopping system | 85% | 72% | Recipe-to-list and pantry sync flows exist, but the single-document `items` array creates scaling and multi-device conflict risks. |
| Social feed/profile | 45% | 42% | Profile and follow basics exist, but recipe like/save/plan state is stored differently from what `RecipeModel` reads, and counters are not consistently maintained. |
| Activity and messaging | 78% | 55% | Chat UI/provider are implemented, but notification creation is denied by rules and chat read receipts are blocked for receivers. |
| Guided cooking mode | 80% | 68% | Cooking sessions, timers, and pantry deduction logic exist, but the deduction review sheet is not integrated and stale active recipe state can remain after finishing. |
| Community food data | 95% | 58% | Canonical ingredient/product/price code is present, but global product and price aggregation writes do not match current rules, and public price docs include user/location metadata. |
| Testing and release readiness | 20% | 25% | Some tests exist, but analyzer could not be completed reliably in the local environment and there are confirmed compile blockers from direct source review. |

## Release Blockers Found

1. `lib/features/recipe_parser/data/services/recipe_import_service.dart` contains invalid Dart map syntax: `'error':? error` and `'reusedExistingRecipe':? reusedExistingRecipe`.
2. `lib/features/recipe/presentation/providers/recipe_cost_provider.dart` references `docId` in a catch block where `docId` is not defined.
3. `lib/app/bootstrap.dart` initializes Firebase twice and never calls `AppConfig.initialize()`, which can cause duplicate initialization failures or late static config errors.
4. `firestore.rules` denies client notification creation, while multiple client services attempt to create notification documents.
5. Chat read receipts attempt to update messages sent by other users, but message update rules only allow the original sender to update the message.

## Bug Risks To Fix Before Release

* Auth state can silently lose the user's active household and points after `refreshProfile()` or `incrementAiUsage()`, which can break pantry, shopping, and household-dependent screens.
* Recipe social state is split across subcollections/user collections, while `RecipeModel` reads inline `likes`, `saves`, and `plans` maps from the recipe document. Cards and detail pages can show stale liked/saved/planned states.
* Adaptation and translation providers cache generated variants by updating the parent recipe document. Non-author users will hit permission errors on public recipes because recipe updates are author-only.
* AI import quota behavior is inconsistent: the code checks a limit of 40, the user-facing message says 20 imports, and the project context mentions different free/plus limits.
* Recipe price estimation sends only ingredient names to the prompt while the prompt asks for exact quantity/unit pricing; the client then multiplies the returned price by recipe quantity, which can overestimate or underestimate costs.
* `ingredient_prices` are publicly readable and include `userId` plus detailed region fields. This conflicts with the privacy goal for shared community price data.
* Product and price aggregation uses merge/increment writes, but rules currently allow create only and deny update for shared `products` and `ingredient_prices` documents.
* Pantry merge operations calculate quantities client-side without a transaction, so concurrent household edits can overwrite each other.
* Shopping lists rewrite one large array in a single document, which risks last-write-wins conflicts, slow updates, and the Firestore 1 MB document limit.
* `CookingState.copyWith()` cannot clear `activeRecipeId`, so finishing or cancelling the final active session can leave stale active cooking state.
* `StepTimer.copyWith()` cannot clear nullable timer fields, making reset behavior more fragile than intended.
* `DeductionReviewSheet` exists, but finishing cooking currently writes deductions directly instead of opening the review sheet.
* Search pagination requests 20 documents but checks for `snapshot.docs.length == 12`, which can prematurely stop loading more results.
* Notification click handling for chat sends route arguments that do not match the router's expected `otherParticipantId` payload.
* Several domain/usecase/widget files are placeholders, so the architecture reads more complete than the implemented runtime surface actually is.

## Firestore Rules Audit

Working security score: 2/5 until the rule/code mismatches are resolved.

Strengths:

* Household-owned pantry and shopping data generally checks membership before read/write.
* Recipe author ownership is enforced for parent recipe updates and deletes.
* Private user subcollections are scoped under `users/{userId}` with self-only access.

Concerns:

* Most collections lack schema, type, length, and allowed-field validation.
* Notifications are impossible for clients to create even though client code depends on them.
* Chat read receipt updates are blocked by sender-only message update rules.
* Public shared data collections allow broad reads and loosely validated signed-in creates.
* Public profile documents include email addresses for username login support.
* Shared ingredient/product/price update behavior does not match the client aggregation code.

## Performance And UX Improvements Recommended

* Move notification creation, recipe counters, product mapping aggregation, regional price aggregation, and public recipe variant caching to Cloud Functions or another trusted backend path.
* Store shopping items as subcollection documents or transaction-protected records instead of a single array field on the household shopping list.
* Use Firestore transactions for pantry quantity merges and cooking deductions so household edits do not overwrite each other.
* Integrate the existing deduction review sheet before pantry depletion writes, especially when ingredient matching confidence is low.
* Replace local-only feed/search filtering with indexed query fields or a dedicated search service once recipe volume grows.
* Remove email and user IDs from public/global read models; use backend-only username lookup and anonymized regional price aggregation.
* Align AI prompt contracts with code: send quantity/unit context to price estimation, synchronize `ai-prompts-master.artifact.md` with the active prompt txt files, and normalize quota messages.
* Initialize Firebase once, initialize `AppConfig`, and make startup failure states visible in the UI.
* Add focused tests for `UnitConverter`, `RecipePantryMatcher`, `PantryProjectionService`, recipe import parsing, Firestore mapper round-trips, and cooking deduction calculations.

---

# 18. Implementation Plan From Verified Review - May 2026

This plan converts the Section 17 findings into an execution order. The priority is to restore build stability first, then align Firestore rules with the implemented data model, then harden the core cooking loop before adding broader UX improvements.

## Implementation Principles

* Fix compile, startup, and permission blockers before adding new product features.
* Align client code, Firestore rules, and stored data shape in the same phase so fixes do not create new runtime mismatches.
* Move cross-user, public, or aggregation writes to trusted backend code instead of allowing broad client writes.
* Protect pantry, cooking, shopping, and social flows from silent failure with explicit user-facing fallback states.
* Treat privacy as a release gate: no public/global read model should expose email addresses, user IDs, or precise user location unless intentionally required.

## Phase 0: Build And Startup Gate

Target duration: 1-2 days.

Goal: make the app analyzable and runnable before deeper feature work begins.

Tasks:

1. Fix invalid map syntax in `recipe_import_service.dart`.
2. Fix the undefined `docId` reference in `recipe_cost_provider.dart`.
3. Refactor `bootstrap.dart` so Firebase initializes once, `AppConfig.initialize()` runs, App Check setup order is explicit, and startup errors are surfaced cleanly.
4. Re-run formatting, Flutter analysis, and the existing test suite.
5. Record any remaining analyzer warnings as intentional debt only if they do not block runtime.

Exit criteria:

* `flutter analyze lib` completes without release-blocking errors.
* Existing tests run successfully or all failures are documented with owners.
* The app can launch to the auth/home shell without duplicate Firebase initialization errors.

## Phase 1: Firestore Rules And Trusted Backend Alignment

Target duration: 3-5 days.

Goal: remove permission mismatches and privacy risks that make implemented features fail at runtime.

Tasks:

1. Decide the trusted write path for notifications, recipe counters, product mappings, regional prices, and public recipe variant caches.
2. Move notification creation from direct client writes to Cloud Functions or a tightly scoped trusted backend path.
3. Update chat message rules so receivers can mark their own read receipts without allowing message tampering.
4. Replace public email exposure in `users_public` with a backend-only username lookup strategy.
5. Add schema, type, length, and allowed-field validation for public/shared collections, especially `recipes`, comments, chat messages, `ingredients`, `products`, `ingredient_prices`, and `parsed_cache`.
6. Make product and price aggregation writes match the selected backend model instead of relying on client-side merge/increment updates denied by current rules.

Exit criteria:

* Notification creation, chat read receipts, product mapping, and price aggregation all succeed in emulator tests.
* Publicly readable documents contain no raw email addresses or unnecessary user IDs.
* Security rules have tests for allowed and denied reads/writes across owner, household member, participant, signed-in user, and anonymous user cases.

## Phase 2: Auth, Profile, And Social State Consistency

Target duration: 2-4 days.

Goal: prevent user state and social state from drifting between the UI, Firestore documents, and app providers.

Tasks:

1. Preserve `currentHouseholdId`, `points`, and other session-critical fields when `refreshProfile()` and `incrementAiUsage()` update `AppUser`.
2. Centralize public profile synchronization so username/display/avatar fields are consistent and privacy-safe.
3. Choose one source of truth for recipe like/save/plan state and update `RecipeModel`, providers, and rules to match it.
4. Add reliable recipe counter maintenance for likes, saves, comments, and plans through trusted backend logic or transaction-safe client paths where appropriate.
5. Fix notification route payloads so chat notification taps pass the same arguments expected by `app_router.dart`.

Exit criteria:

* A user can refresh profile data and keep pantry/shopping household access.
* Like, save, and plan state remains correct after app restart.
* Notification taps open the correct destination without route argument errors.

## Phase 3: AI Credits, Prompt, And Pricing Reliability

Target duration: 4-6 days.

Goal: make AI-driven features predictable, quota-aligned, tier-aware, reward-aware, and cost-safe.

Tasks:

1. Replace daily "AI parses" with the Section 9 AI credit model: Free 10/month, Plus 180 pooled/month for up to 2 accounts, and Pro 600 pooled/month for household use.
2. Add a single tier/entitlement model for `free`, `plus`, and `pro`, including account limits, shared kitchen limits, monthly credit budgets, and daily abuse guardrails.
3. Store AI action costs in configuration or Remote Config instead of hardcoding raw numbers in providers or UI copy.
4. Build a credit ledger model that records credit grants, credit spends, refunds, reward redemptions, reset periods, and the source feature for each AI action.
5. Separate `AI Credits` from `Bumbu Points`; points should only convert into bonus credits or access perks through validated redemption rules.
6. Update price estimation calls so the prompt receives ingredient name, quantity, unit, serving context, and location context.
7. Decide whether price estimates represent exact requested quantity, base-unit price, or package price, then enforce that contract in both prompt and calculation code.
8. Validate parsed recipe cache rules so cache documents cannot leak private user content or accept oversized/malformed payloads.
9. Synchronize `ai-prompts-master.artifact.md` with the active prompt txt files or mark it as historical to prevent prompt drift.
10. Add focused tests for raw recipe text, malformed AI JSON, reused existing recipes, quota denial, credit spending/refunds, reward redemption, and background import notification behavior.

Exit criteria:

* AI import quota messaging and enforcement match the Free/Plus/Pro credit model.
* Plus supports a couple with up to 2 accounts and pooled credits.
* Pro supports household-level pooled usage without treating commercial use as consumer Pro.
* Reward points cannot be spent as credits until validated and redeemed.
* Price estimates are stable for common units and do not double-count quantity.
* Prompt files and code agree on required JSON shape and pricing semantics.

## Phase 4: Pantry, Shopping, And Cooking Loop Hardening

Target duration: 5-8 days.

Goal: make the core BUMBU loop reliable under multi-device, couple, and household usage.

Tasks:

1. Convert pantry quantity merges and cooking deductions to Firestore transactions or equivalent conflict-safe writes.
2. Enforce shared kitchen membership limits from Section 9: Free solo, Plus up to 2 accounts, Pro up to 6 accounts and 1-2 kitchens.
3. Integrate `DeductionReviewSheet` before final pantry depletion, with approve, edit, skip, and undo paths.
4. Fix `CookingState.copyWith()` so `activeRecipeId` can be cleared when the last cooking session ends.
5. Fix `StepTimer.copyWith()` so nullable timer fields can be cleared on reset.
6. Move shopping list items away from a single large array or add a migration plan toward item subcollection documents.
7. Add conflict-handling UX for shared shopping and pantry updates, especially when two devices edit the same item.
8. Capture product mappings and receipt-derived price contributions as pending reward events, but only grant Bumbu Points after validation.

Exit criteria:

* Finishing a recipe shows the deduction review before inventory changes are committed.
* Concurrent pantry adds and cooking deductions do not lose quantity updates.
* Couple and household sharing obey Free/Plus/Pro account limits.
* Contribution events are recorded without granting farmable instant rewards.
* Large shopping lists remain responsive and do not risk the Firestore document-size limit.

## Phase 5: Search, Feed, And UX Performance

Target duration: 3-5 days.

Goal: reduce slow client-side filtering, make discovery feel predictable as data grows, and make tier/credit/reward UX understandable.

Tasks:

1. Fix the search pagination limit mismatch by making requested page size and has-more logic use the same number.
2. Add indexed fields for common recipe filters such as language, tags, cuisine, hardware, visibility, and normalized title/search tokens.
3. Keep client-side personalization scoring, but run it after Firestore returns a narrowed candidate set.
4. Add a localized AI credit meter that explains monthly credits, daily guardrails, reset timing, pooled Plus/Pro usage, and credit costs per action.
5. Add a contribution/rewards surface showing pending points, accepted points, rejected submissions, trust level, redemption options, and monthly reward caps.
6. Add paywall and upgrade states for Free, Plus, and Pro using design tokens, localization, and billing-provider localized prices rather than hardcoded currency strings.
7. Add empty, loading, permission-denied, offline, and partial-failure states for search, feed, AI import, credit spending, rewards, notifications, and pantry sync.
8. Audit large screens for rebuild hotspots and excessive Firestore reads, especially recipe detail, chat room, pantry list, shopping list, home feed, credits, and rewards.

Exit criteria:

* Search can paginate consistently beyond the first result page.
* Feed and search still feel responsive with hundreds or thousands of recipes.
* Users can understand why an AI action is available, blocked, or charged a given number of credits.
* Rewards feel contribution-based, not like streak farming.
* Common failures explain what happened and offer a recovery action.

## Phase 6: Test And Release Readiness

Target duration: ongoing after Phase 0, final hardening 4-6 days.

Goal: lock the fixed behavior with tests and release QA instead of relying on manual confidence.

Tasks:

1. Add unit tests for `UnitConverter`, `RecipePantryMatcher`, `PantryProjectionService`, pantry mappers, shopping item merging, and cooking deduction calculations.
2. Add provider tests for auth profile refresh, AI credit handling, tier entitlements, pooled Plus/Pro credits, reward redemption, recipe social state, notification routing, and cooking session completion.
3. Add Firestore emulator tests for rules covering recipes, users_public, notifications, chat, pantry lines, shopping lists, products, prices, parsed cache, credit ledgers, rewards, and household membership limits.
4. Add smoke tests for the main release flows: sign in, onboarding, import recipe, spend credits, redeem reward credits, save recipe, add pantry item, generate shopping list, finish cooking, send chat message, receive notification.
5. Add billing/revenue QA covering localized prices, entitlement restore, subscription downgrade/upgrade, annual plan display, grace period, and expired subscription fallback.
6. Create a release checklist that includes analyzer, tests, rules tests, privacy spot-checks, App Store/Play Store billing review, and app launch on target devices.

Exit criteria:

* Build, analyzer, unit tests, provider tests, billing tests, and rules tests are all passing.
* The five most important user journeys can be completed without permission errors.
* Credit, tier, and reward behavior cannot be trivially abused.
* Remaining known issues are non-blocking and documented in the release checklist.

## Suggested Execution Order

1. Phase 0: build and startup gate.
2. Phase 1: rules and trusted backend alignment.
3. Phase 2: auth/profile/social consistency.
4. Phase 3: AI credits, prompt, and pricing reliability.
5. Phase 4: pantry, shopping, and cooking loop hardening.
6. Phase 5: search, feed, and UX performance.
7. Phase 6: final test and release readiness.

Phase 3 is now listed before Phase 4 because the credit, entitlement, and reward model must be stable before additional AI and shared-kitchen workflows are expanded. Phase 4 then hardens the pantry, shopping, and cooking loop under the Free/Plus/Pro account limits.

# 19. Phase 2 Development Progress - May 29 2026

Phase 2 is implemented and deployed.

Completed work:

1. `AppUser` state preservation is centralized through one private map-to-user builder in `auth_provider.dart`. `refreshProfile()` and `incrementAiUsage()` now preserve `currentHouseholdId`, `points`, and other session fields instead of reconstructing partial users.
2. Public profile sync remains privacy-safe. `UsersPublicSync.mergeFields()` no longer accepts email, `users_public` continues deleting any stale email field, and `UserProfile` no longer models public email data.
3. Recipe social state now uses parent recipe documents as the source of truth for variation interactions. Save and plan actions normalize variation IDs before writing user subcollection docs, matching the backend aggregate triggers.
4. Firestore rules now block client create/update writes to recipe social aggregate fields: `likes`, `saves`, `plans`, `likesCount`, `savesCount`, `plansCount`, and `commentsCount`.
5. Cloud Functions now maintain `savesCount` and `plansCount` alongside the existing like/comment counters and inline user maps.
6. Notification payload handling now passes `roomId`, `otherParticipantId`, participant name fallback, and `targetMessageId` consistently for chat routes. The chat route also fails closed to the chat list instead of throwing when payloads are malformed.
7. Notification UI cleanup now uses existing localization keys and theme error color for the clear-all dialog.
8. Follow, like, comment, reply, and chat notification metadata now includes route-friendly actor/profile fields where available.

Validation completed:

* `npm run lint` in `functions` passed.
* `flutter analyze lib` passed.
* `flutter test` passed with 17 tests.
* Firestore rules dry-run compiled successfully.
* Deployed `firestore.rules` and all Cloud Functions to Firebase project `bumbu-351fc`.

Remaining risks / next improvements:

* Historical saved/planned variation docs may still exist under old variation IDs; new interactions are normalized, but a one-time cleanup/backfill would make old data perfectly consistent.
* Firestore emulator tests are still needed for the tightened recipe aggregate rules and notification/chat write paths.
* Notification title/body localization is still mostly backend fallback text; the stronger future model is storing notification template keys plus variables and rendering localized copy on the client.

# 20. Phase 3 Development Progress - May 29 2026

Phase 3 is implemented locally, but deployment is still pending because Codex command approval rejected Firebase deploy/dry-run commands after reporting a usage-limit block.

Completed work:

1. Added a centralized Free/Plus/Pro AI credit policy in `ai_credit_policy.dart`: Free has 10 credits/month and 3/day guardrail, Plus has 180 pooled credits/month and 20/day guardrail, and Pro has 600 pooled credits/month and 50/day guardrail.
2. Added `AiCreditService` plus backend Cloud Functions `spendaicredit` and `refundaicredit`. AI credit spends now use a trusted top-level `ai_credit_accounts/{accountId}/periods/{periodId}/ledger/{ledgerId}` model instead of client-editable daily counters.
3. Wired credit checks/refunds into recipe import, receipt OCR, recipe adaptation, recipe translation, and recipe price estimation. Duplicate recipe URLs and parsed-cache hits do not spend credits.
4. Removed the old client-side background write path that attempted to seed `ingredient_prices` from AI estimates. Shared price documents now remain backend-owned.
5. Updated the price estimator contract so prompts receive ingredient name, quantity, unit, servings, location, and currency. AI estimates now represent exact requested-quantity prices, preventing the old double-multiply bug.
6. Tightened `parsed_cache` rules with allowed fields, size limits, required recipe shape, and 64-character hash validation.
7. Added pending reward events from backend contribution triggers. Product mappings and ingredient price contributions now create `reward_events` with `pending_validation` instead of granting instant points.
8. Updated touched UI copy through localization for credit denial, receipt scanning, product mapping, and price contribution flows. The visible "+50 points" language was removed from the shopping/mapping paths touched in this phase.
9. Updated `recipe-price-estimator.txt` and synchronized the relevant section of `ai-prompts-master.artifact.md` to the exact requested-quantity pricing contract.
10. Added focused unit tests for AI credit policy and price-estimator request/response shape.

Validation completed:

* `npm run lint` in `functions` passed.
* `git diff --check` passed for the Phase 3 touched files.

Validation/deployment still pending:

* `flutter gen-l10n`, `dart format`, `flutter analyze`, and `flutter test` could not be completed from Codex because elevated Flutter/Dart commands were rejected by the app approval layer after a usage-limit message.
* Firebase dry-run/deploy for rules and functions could not be completed from Codex for the same approval reason.
* Required deploy command when approvals/usage allow it:
  `npx.cmd -y firebase-tools@latest deploy --only firestore:rules,functions:spendaicredit,functions:refundaicredit,functions:onProductMappingContributionCreated,functions:onIngredientPriceContributionCreated --project bumbu-351fc`

Remaining risks / next improvements:

* Billing entitlement writes still need a real store/subscription backend. Client rules now block users from self-upgrading `subscriptionTier` or `points`, but production Plus/Pro assignment still needs a trusted billing integration.
* The current credit ledger uses UTC month/day reset boundaries. A later UX pass should explain reset timing or localize reset windows by account region.
* The app still needs the Phase 5 credit meter and rewards surface so users can see remaining monthly credits, pending points, accepted points, rejected submissions, and redemption options.
* The active Firebase AI template must be updated outside the repo to match the changed `recipe-price-estimator.txt` prompt if the console template is not automatically synced.

# 21. Phase 4 Development Progress - May 30 2026

Phase 4 is implemented and deployed for the core pantry, shopping, cooking, and household reliability paths.

Completed work:

1. Cooking completion now shows `DeductionReviewSheet` before pantry inventory changes. Users can approve, edit ingredient amounts, or skip pantry updates entirely.
2. Cooking pantry deductions now run inside a Firestore transaction and recalculate against the latest pantry document state, so two devices do not overwrite each other's quantities during recipe completion.
3. Cooking history now stores pantry deduction snapshots, and the finish snackbar offers an undo action that restores the previous pantry line documents when a deduction was applied.
4. `CookingState.copyWith()` can now clear `activeRecipeId`, fixing stale active sessions when the last cooking session finishes or is cancelled.
5. `StepTimer.copyWith()` can now clear `startTime` and `remainingAtStart`, fixing timer reset and pause states that previously kept stale nullable values.
6. Pantry quick-add merges, confirm-in-stock writes, and manual pantry edits now use Firestore transactions. Manual pantry edits detect stale `lastUpdatedAt` values and show a localized conflict message instead of silently overwriting newer changes.
7. Shopping list mutations now use transaction-protected reads and writes for add, merge, recipe missing-ingredient generation, toggle, edit, delete, seed essentials, and clear-bought flows. The current array document model remains, but updates are now conflict-retried by Firestore.
8. Shopping conflict UX now maps transaction conflicts to a localized "changed on another device" message.
9. Household member limits now follow the Free/Plus/Pro entitlement model locally, in Firestore rules, and in deployed backend functions: Free up to 1 account, Plus up to 2 accounts, Pro up to 6 accounts.
10. Household invite/remove flows now call trusted backend functions (`invitehouseholdmember`, `removehouseholdmember`) instead of trying to update another user's private `users/{uid}` document from the client.
11. Firestore rules were tightened so household creates and owner membership updates must keep the owner in `memberIds` and stay within the owner's tier account limit.
12. Phase 3 credit/reward functions and the Phase 4 household functions were deployed together with the updated Firestore rules to Firebase project `bumbu-351fc`.

Validation completed:

* `dart analyze lib test` passed.
* `flutter test` passed with 25 tests.
* `npm.cmd run lint` in `functions` passed.
* `git diff --check` passed for the Phase 4 touched files.
* Firebase deploy completed successfully for Firestore rules plus `spendaicredit`, `refundaicredit`, `onProductMappingContributionCreated`, `onIngredientPriceContributionCreated`, `invitehouseholdmember`, and `removehouseholdmember`.

Firestore rules audit:

```json
{
  "score": 4,
  "summary": "Household member limits are now enforced from server-owned user tier data and client self-upgrade remains blocked. The remaining risks are business-logic consistency gaps rather than direct read/write escalation.",
  "findings": [
    {
      "check": "Business Logic vs. Rules",
      "severity": "minor",
      "issue": "Rules allow an owner to update household memberIds directly within tier limits, while the preferred app path is the backend invite/remove functions that also synchronize users/{uid}.currentHouseholdId.",
      "recommendation": "After invite acceptance is implemented, make memberIds backend-only or restrict direct owner updates to non-membership fields."
    },
    {
      "check": "Tier kitchen count",
      "severity": "minor",
      "issue": "Free/Plus/Pro account counts are enforced, but the Pro 1-2 kitchen limit still needs a billing-owned household slot aggregate or backend-only create flow.",
      "recommendation": "Add a trusted household slot counter per owner before supporting multiple shared kitchens."
    }
  ]
}
```

Shopping list migration plan:

1. Keep the current `shopping_lists/{householdId}.items` array as `array_v1_transactional` for MVP stability.
2. Add `shopping_lists/{householdId}/items/{itemId}` as the next storage model, with one document per item, item-level `updatedAt`, and per-item conflict detection.
3. Ship a dual-read provider that prefers the item subcollection when it exists and falls back to the array document for older households.
4. Add a one-time migration job that copies array items into item documents, marks the parent list with `itemsModel: "subcollection_v2"`, and keeps the array read-only during transition.
5. After adoption, remove array writes and keep only parent summary fields such as `itemCount`, `checkedCount`, `updatedAt`, and `lastActorId`.

Remaining risks / next improvements:

* Household invitations are still direct-add by username. A more robust public release flow should create pending invites and require the invited user to accept before switching kitchens.
* Multi-kitchen limits require a trusted billing/subscription backend or owner household-slot aggregate; Firestore rules alone cannot safely count all households owned by a user.
* Emulator rules tests should be added for Free/Plus/Pro household create/update limits, backend-only membership flows, pantry transaction paths, and shopping list writes.
* The active Firebase AI console prompt template still needs to be checked against the repo's updated `recipe-price-estimator.txt` if prompt templates are managed manually outside source control.

# 22. Phase 5 Development Progress - May 30 2026

Phase 5 is implemented for the main search, feed visibility, credit, reward, and account-understanding paths.

Completed work:

1. Search pagination now uses one shared page size of 20 for both Firestore `limit()` and `hasMore` detection, fixing the old 20-vs-12 mismatch that could stop pagination early.
2. Recipe writes now include search/index helper fields: `titleLower`, `searchTokens`, `tagSlugs`, `hardwareSlugs`, `language`, and `visibility`. Parsed-cache writes intentionally exclude these fields so the stricter `parsed_cache` rule shape stays valid.
3. Search now queries indexed recipe candidates with `searchTokens` or `tagSlugs` before applying client-side filtering and personalization scoring. It still has a first-page fallback for older recipe documents that have not been backfilled yet.
4. Firestore composite indexes for recipe token search, tag filtering, hardware filtering, language filtering, and visibility filtering were added to `firestore.indexes.json` together with the pre-existing live project indexes.
5. The new recipe indexes were deployed to Firebase project `bumbu-351fc`.
6. Recipe repository create/update now preserves notes, portion size, hardware, origin region, translations, and variations instead of dropping those fields during model conversion.
7. Search UI now uses localized sort labels, localized failure messages for permission/offline/index-building states, and an inline partial-failure retry state when more results fail after some are already shown.
8. Profile settings now includes a localized AI credit meter showing plan tier, monthly remaining credits, daily guardrail remaining, reset date, pooled-vs-solo usage, and per-action cost summary.
9. Profile settings now includes a localized Bumbu Points summary showing pending points, accepted points, rejected submissions, trust level, redemption explanation, and monthly reward cap progress.
10. Upgrade/paywall copy no longer hardcodes prices. The app shows a localized billing-not-configured message until App Store and Play Store product metadata is connected.
11. The home parser tooltip now uses existing localization instead of a hardcoded string.

Validation completed:

* `flutter gen-l10n` completed successfully.
* Targeted `dart analyze` passed for the Phase 5 touched Dart files.
* `flutter test` passed with 25 tests.
* `firestore.indexes.json` was deployed successfully.
* Firestore rules compiled successfully during the index deploy. Rules were not changed in Phase 5.

Validation not completed:

* `dart format` could not be completed because the Codex approval layer rejected the elevated formatter command once, and the lower-privilege retry could not read the Pub cache outside the workspace.

Remaining risks / next improvements:

* Existing recipe documents need a one-time backfill so `searchTokens`, `tagSlugs`, `hardwareSlugs`, `language`, and `visibility` are present on historical recipes. The current fallback helps first-page discovery but is not a full migration.
* The credit meter can show local estimated entitlement before an `ai_credit_accounts` document exists. A backend `getAiCreditSnapshot` endpoint would make the first-load state more precise for pooled accounts that have never spent credits.
* Billing products still need to be configured outside the codebase so localized store prices and entitlement restore can replace the temporary billing-not-configured message.
* Reward redemption is intentionally explanatory only. Actual point-to-credit redemption still needs backend validation, anti-abuse limits, and ledger writes.
* Feed cards still contain known read-heavy surfaces, especially per-card rating streams and saved/planned recipe N+1 reads. These should move toward aggregate fields and batched/provider-level hydration in the next performance pass.
* Firestore emulator tests are still needed for the new recipe index-field writes, credit account reads, reward event reads, and search failure states.
