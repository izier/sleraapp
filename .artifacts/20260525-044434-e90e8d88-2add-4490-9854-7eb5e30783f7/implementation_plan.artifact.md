# Implementation Plan - SLERA Intelligence Backbone & Monetizable Knowledge Graph

Build a universal, community-driven 3-tier intelligence system that serves as the data backbone for all SLERA features and generates anonymized market insights.

## User Review Required

> [!IMPORTANT]
> This architecture transforms SLERA from an app into a **Food Data Platform**. Every interaction (adding a recipe, scanning a receipt, updating a profile) enriches a centralized Knowledge Graph. We will implement strict **Anonymized Data Aggregation** to ensure user privacy while building high-value market trend data.

## Proposed Data Architecture (The "SLERA Brain")

### 1. `ingredients_canonical` (Universal Language)
Master dictionary for Recipes, Pantry, and AI.
- **Fields:** `id`, `name`, `category`, `nutritionBaseline`, `substitutes` (List).
- **Integration:** Recipes use these IDs; Pantry maps inventory to these IDs.

### 2. `products_canonical` (Branded Inventory)
Maps real-world products to the generic dictionary.
- **Fields:** `id` (UPC/Name), `ingredientId`, `brand`, `manufacturer`, `certifiedHalal`, `isVegan`, `priceSnapshots` (Map of region -> price).
- **Monetization:** Anonymized volume trends (e.g., "Brand X is gaining 5% share in Region Y").

### 3. `market_trends_aggregated` (The B2B Layer)
Public/Aggregated view of the knowledge graph.
- **Rules:** NO User IDs. Aggregated by Region (Min 100 samples per data point).
- **Insights:** Regional price fluctuations, popular brand mappings, consumption shifts.

---

## Feature Integration Strategy

| Feature | Knowledge Graph Usage |
| :--- | :--- |
| **Recipes** | Pulls `ingredientId` for accurate nutrition and `marketPrice` for budget estimates. |
| **Pantry** | Maps receipt items (Branded) to `ingredientId` (Generic) to satisfy recipe needs. |
| **Shopping** | Recommends brands based on `products_canonical` ratings and regional price parity. |
| **Personalization** | Filters `products_canonical` based on user allergies/prohibitions at the brand level. |

---

## Proposed Changes

### [Intelligence Layer]

#### [NEW] [pantry_canonical_service.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/pantry/domain/services/pantry_canonical_service.dart)
- Primary resolver: `Branded Product -> Generic Ingredient -> User Pantry Stock`.

#### [recipe_cost_provider.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/recipe/presentation/providers/recipe_cost_provider.dart)
- Update to fetch baseline costs from `market_trends_aggregated` when user history is missing.

---

### [Gamification & Privacy]

#### [Contribution UI]
- Points rewarded for "Brand Identification" and "Price Verification".
- 1,000 Points = 1 Month Premium (User incentive to clean the global database).

#### [Privacy Shield]
- Implement a "Differential Privacy" layer in Cloud Functions: only write to `market_trends_aggregated` after a threshold of users provide the same data point.
- **Rules:** Data must be aggregated by Region. NO User IDs allowed.

---

### [Monetization & Tiers]

#### [NEW] [user_tier_provider.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/auth/presentation/providers/user_tier_provider.dart)
- Manages feature gating based on L0, L1, L2 tiers.
- Implements PPP-adjusted pricing logic for subscription views.

---

## Verification Plan

### Manual Verification
1.  **Cross-Feature Sync:** Add a new brand "Oatsy" mapped to "Oats". Verify that a "Health-focused" user sees "Oatsy" as a suggested purchase in their Shopping List.
2.  **Price Delta:** Verify that the recipe cost in the UI updates immediately after a community price verification in the user's region.
3.  **Anonymization:** Verify that no User IDs are present in the `market_trends_aggregated` collection.
