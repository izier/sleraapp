# BUMBU Intelligence & Onboarding Overhaul

I have implemented a massive upgrade to BUMBU's underlying intelligence and user experience, establishing the foundation for a community-driven Food Data Platform.

## 1. Hyper-Personalized 8-Step Onboarding
- **The Journey:** Replaced the single-page settings with a guided 8-stage flow: Living Context -> Household Dynamics -> Kitchen Hardware -> Shopping Habits -> Eating Style -> Restrictions -> Cuisines & Goals -> Meal Focus.
- **Unified UI:** Every step uses the new high-fidelity `PersonalizationOptionTile` (Checklist/Radio) and supports **Custom Options** (e.g., adding a "Wok" or unique dietary goal).
- **Haptic Design:** Added tactile feedback and smooth transitions to make the experience feel premium.

## 2. High-Fidelity AI System
- **Strict Parsing (`recipe-parser`):** Now extracts required **Hardware** and **Origin Region** while strictly maintaining original units. Every ingredient is mapped to a **Canonical ID** (e.g. `mi_sedaap` -> `instant_noodles`).
- **Personalized Adapter:** Now handles automatic dietary substitutions and hardware-aware step modifications.
- **Regional Price Estimator:** Now factors in shopping habits (Bulk vs Fresh) for hyper-local accuracy.

## 3. BUMBU Knowledge Graph & Gamification
- **Intelligence Backbone:** Created a 3-tier Firestore structure (`ingredients_canonical`, `products_canonical`, `market_trends_aggregated`).
- **Brand Intelligence:** BUMBU now understands that *"Mi Sedaap"* is an *"Instant Noodle"*. This ensures your pantry stock is perfectly tracked regardless of brand.
- **Gamified Rewards:**
    - Users earn **+50 Points** for identifying unknown products during receipt scans.
    - Points are visible in the user profile and can be redeemed for **BUMBU Premium**.
- **Regional Cost Logic:** Implemented Purchasing Power Parity (PPP) indices to automatically adjust recipe costs between regions (e.g., Indonesia -> USA).

## 4. Stability & Security Fixes
- **No More Duplicate Households:** Implemented deterministic IDs and atomic batches.
- **Reliable Account Deletion:** Fixed permission errors by reordering data cleanup.
- **Clean Git Environment:** Optimized `.gitignore` to prevent transient data from breaking your staging.

The app is now a powerful, data-driven platform ready for global community growth!
