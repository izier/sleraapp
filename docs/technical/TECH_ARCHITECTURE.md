# Slera Technical Architecture & System Specifications

> **Last verified against code: 2026-11-20**  
> **Target Audience: Developers, System Architects, AI Agents**

---

## 1. System Topology & Architecture Overview

[Status: Implemented]

Slera follows a layered, domain-driven client architecture connected to Firebase services. This document is verified against repository source, not a live deployment.

```
┌────────────────────────────────────────────────────────────────────────┐
│                        FLUTTER PRESENTATION LAYER                      │ [Status: Implemented]
│   Riverpod 3.4 State Notifiers, ConsumerStatefulWidgets, GoRouter       │
└───────────────────────────────────┬────────────────────────────────────┘
                                    │
                                    ▼
┌────────────────────────────────────────────────────────────────────────┐
│                           DOMAIN & DATA LAYER                          │ [Status: Implemented]
│   Entities, Value Objects, Repositories, Offline Caching (Hive/Prefs)  │
└───────────────────────────────────┬────────────────────────────────────┘
                                    │
                                    ▼
┌────────────────────────────────────────────────────────────────────────┐
│                     FIREBASE BACKEND SERVICES (Node.js)                │ [Status: Implemented]
│ Cloud Functions v2 (us-central1)      │ Cloud Firestore │ Cloud Storage │
└───────────────────────────────────┬────────────────────────────────────┘
                                    │
                                    ▼
┌────────────────────────────────────────────────────────────────────────┐
│                        GEMINI AI INGESTION ENGINE                      │ [Status: Implemented]
│  AiModelRouter / ai_models.js (Remote Config) │ GoogleAIFileManager    │
└────────────────────────────────────────────────────────────────────────┘
```

---

## 2. Source Code Architecture & Directory Structure

[Status: Implemented]

```
lib/
├── app/                        # App config, routing (GoRouter), theme tokens
├── core/                       # Core utilities, monetization policies, errors
├── features/                   # Feature modules (Domain-driven design)
│   ├── auth/                   # Authentication & user profile
│   ├── chat/                   # Top-bar household chat for in-app recipe sharing
│   ├── cooking/                # Guided cooking mode, official step embeds, timers, recovery
│   ├── household/              # Shared kitchen state & permissions
│   ├── pantry/                 # Pantry inventory & shelf-life tracking
│   ├── plates/                 # Post-cook Plates (Sajian) social check-ins & feed cards
│   ├── recipe/                 # Recipe domain, scaling, translation
│   ├── recipe_parser/          # AI link import & structured parsing
│   ├── shopping/               # Shopping list consolidation & receipts
│   └── social/                 # Social activity, cooking plans & reposts
├── services/                   # Firebase, AI, Ads, Sharing services
└── shared/                     # Shared widgets, dialogs, navigation
```

> Dormant Horizon 2/3 prototypes (`chat_calls`, `chat_ephemeral`, `bites_video_feed`, `b2b_catering`, `market_radar`, `messaging_receipt_bot`) live outside `lib/` and `functions/src/` in [`../../deferred_features/README.md`](../../deferred_features/README.md) (excluded via `analysis_options.yaml`).

---

## 3. Backend Functions & Gemini Engine Specification

[Status: Implemented]

The repository configures the backend recipe ingestion pipeline as a Cloud Functions v2 workload in `us-central1` (**pre-release B2C development stage**; legacy third-party social downloaders/proxies removed).

### Gemini Engine Configuration (`functions/src/ai_models.js`, `functions/src/video.js`, `lib/services/ai/ai_model_router.dart`)

| Parameter | Authoritative Source Code Value | Description | Status |
| --- | --- | --- | --- |
| **Model Routing** | Remote Config (`ai_model_fast`, `ai_model_balanced`, `ai_model_multimodal`, `ai_model_moderation`, `ai_model_fallback_chain`) | Dynamic model selection defaulting to `gemini-flash-lite-latest` / `gemini-flash-latest` with fallback chain & sticky 404 demotion. | `[Status: Implemented]` |
| **Region** | `"us-central1"` | Region configured in repository source (`functions/src/video.js`). | `[Status: Implemented]` |
| **Function Timeout** | `540 seconds` | Maximum execution window for multi-modal processing (`functions/src/video.js`). | `[Status: Implemented]` |
| **Memory Limit** | `2 GiB` | Allocated RAM for video/transcript evidence building (`functions/src/video.js`). | `[Status: Implemented]` |
| **Secret Manager** | `geminiApiKey` | Encrypted API key resolution via `defineSecret("GEMINI_API_KEY")`. | `[Status: Implemented]` |

### Universal Multi-Source Recipe Extraction & Translation Pipeline

`[Status: Implemented]`

```javascript
// Cache & Deduplication: canonicalizeRecipeUrl() / canonical_url.js
//   -> Deterministic SHA-256 canonical keys (YouTube, TikTok, IG, X, FB, Reddit, Pinterest, Vimeo, blogs)
//   -> Pre-scrape & post-redirect parsed_cache lookup (free cacheHit credit refund) + public sourceUrl dedupe
// Path 1: Direct Media URLs (video/*, audio/*, image/*, application/pdf)
//   -> Streamed with Referer + size/MIME guards to GoogleAIFileManager or Gemini Vision
// Path 2: YouTube (watch, shorts, live, youtu.be, arbitrary query params)
//   -> Captions + HTML playerResponse + official YouTube oEmbed + native Gemini YouTube fileUri
// Path 3: ToS-Safe Social & Video Platforms (TikTok official oEmbed + public HTML, official X publish oEmbed,
//   optional official Meta oEmbed via META_OEMBED_ACCESS_TOKEN, Reddit JSON + outbound links, Pinterest,
//   Vimeo oEmbed + VTT, Dailymotion oEmbed, Streamable API, plus user-supplied sharedText)
//   -> Unofficial third-party downloaders/CORS proxies removed; gated/unreadable posts return
//      fallbackMode: "social_media_upload" -> RecipeImportSheet 1-tap Guided Fallback (Video / Screenshots / Caption)
// Path 4: Web Pages & Blogs (honest UA HTML, Schema.org JSON-LD, Microdata, OpenGraph, embedded media)
// Path 5: Local Device Media (RecipeImportSheet Video/Photo/Camera & OS Share Intent)
//   -> <=18 MB inline Gemini multimodal; 18-95 MB private temp upload -> Cloud Function -> cleanup
// Translation: google_mlkit_translation (on-device $0.00 primary on Android/iOS) + firebase_ai fast-tier fallback
```

---

## 4. Parked Reel Controller Lifecycle Fixes (`deferred_features/bites_video_feed/`)

`[Status: Parked Pre-Release — See ../../deferred_features/README.md]`

Prior fixes to `video_feed_page.dart` (removing `final` on `PageController _pageController`) and `VideoPreloadManager` (single controller ownership & disposal) are preserved inside [`../../deferred_features/bites_video_feed/`](../../deferred_features/README.md) while Bites remains parked outside the active pre-release build.

---

## 5. Food Intelligence Platform Architecture

`[Status: Implemented]`

Slera's Food Intelligence engine bridges personal household pantry management with aggregate regional market telemetry across four progressive domains:

### Domain 1: Multimodal Intake (Sensors)
- **Lossless Ingestion**: Captures `storeName`, `storeType`, and `receiptId` across OCR, voice, and barcodes.
- **Natural Language & Audio Parsing**: Real-time spoken price parsing in `UnitConverter` supporting Indonesian thousands periods (`25.000` -> `25000`, `35 ribu` -> `35000`) and standard currencies.
- **Review Telemetry**: Ground-truth inline review sheet (`VoiceItemBatchReviewSheet`) preserving user price and store origin metadata.

### Domain 2: Data Pipelines & Normalization
- **Bilingual Culinary Food Ontology**: High-performance $O(1)$ lookup table (`PantryIngredientIds`) mapping Indonesian and English synonyms with noise qualifier stripping (`fresh`, `segar`, `organik`, `kupas`).
- **Telemetry Scaling**: Normalizes client unit prices to canonical base units (`kg`, `l`, `pcs`) and unit families (`mass`, `volume`, `count`).
- **Cloud Functions Guard**: Sanity bounds checking and outlier gating in `moderatePriceContribution` preventing index poisoning.

### Domain 3: Intelligence & Predictive Core
- **Boundary-Aware Classification**: Word-boundary regex matching eliminating collision traps (`eggplant` -> Produce, `watermelon` -> Produce, `peanut butter` -> Pantry).
- **Storage-Aware Shelf Life**: Dynamically scales shelf-life based on storage environment (`Freezer` meats 120 days vs `Fridge` 3 days; `Pantry` alliums 30 days).
- **Quadratic Confidence Degradation**: $C = C_0 \times (1 - \text{age}/\text{shelfLifeDays})^2$.
- **Ontology-Synchronized Auto-Replenishment**: Cross-language deduplication and replenishment candidate evaluation when inventory decays below 0.4.

### Domain 4: Ecosystem & Aggregation Readiness
`[Status: Parked Pre-Release]`
- **Commodity Basket Engine**: `market_trends.js` (`getregionalmarketbasket`, `MIN_K_ANONYMITY = 3`) and `slera_market_radar_sheet.dart` are parked in [`../../deferred_features/market_radar/`](../../deferred_features/README.md) and unexported from `functions/index.js`.
- **Phase 1 Gate**: Market Radar, Basket Optimization, and Store Price Comparison remain disabled via Remote Config (`feature_market_radar_trends`, `feature_basket_optimization`, `feature_store_price_comparison` = `false`).

### Domain 5: Edge Pre-Filtering & Token Shield (On-Device OCR)
`[Status: Implemented]`
- **Edge Text Recognition**: On-device `google_mlkit_text_recognition` (`OnDeviceOcrService`) extracting line blocks before network transmission (`!kIsWeb`).
- **Deterministic Retail Regex**: Instant `0`-Spark parser for high-frequency Indonesian modern trade (`Indomaret`, `Alfamart`, `Super Indo`, `Hypermart`) via `ShoppingListController.prepareReceiptImage`.
- **3-Tier Hybrid Ingestion Routing**: Deterministic Regex (`0` Sparks) $\to$ Fast Text-Only LLM Parse (`1` Spark, global multi-currency) $\to$ Multi-modal Gemini Vision Fallback (`1` Spark), supporting both Camera and Gallery image inputs.

### Domain 6: Zero-Friction Messaging Ingestion (WhatsApp & Telegram Webhooks)
`[Status: Parked Pre-Release — Future Goal]`
- **Current State**: `receipt_webhook.js` and pairing UI widgets (`receipt_inbox_*`) are parked in [`../../deferred_features/messaging_receipt_bot/`](../../deferred_features/README.md) and unexported from `functions/index.js`, gated off behind `FeatureFlags.enableMessagingReceiptForwarder = false`.

### Domain 7: Commercial Kitchen & Catering Intelligence
`[Status: Parked Pre-Release — Future Goal]`
- **Current State**: `CateringQuotationSheet` and its unit tests are parked in [`../../deferred_features/b2b_catering/`](../../deferred_features/README.md), gated behind `FeatureFlags.enableB2BCatering = false`.

### Domain 8: Offline Market Data Exporter & Future BigQuery Lakehouse
`[Status: Parked Pre-Release — Future Goal]`
- **Current State**: No `bigquery_export.js` Cloud Function CDC trigger or Uber H3 spatial indexer exists in `functions/src/`. The offline `export_market_basket_bigquery.js` script is parked in [`../../deferred_features/market_radar/`](../../deferred_features/README.md), while `exports/retail_market_prices.json` retains initial sample SKUs.
- **Future Horizon Requirements**: Live BigQuery streaming, institutional $k \ge 50$ enforcement, UU PDP consent/privacy updates, and ToS amendments are deferred until verified B2C consumer density and legal review are completed.

---

## 6. Non-Disruptive Ad & Self-Funding Slera Sparks Architecture

`[Status: Implemented — Ads Default Off Pre-Release]`

- **Pre-Release Ad Switch**: `feature_ads_enabled` defaults to `"false"` in [`../../remote_config.json`](../../remote_config.json) pre-launch until Google Play / App Store / AdMob production IDs are provisioned.
- **Ad-Free Cooking Execution**: Post-cooking interstitials (`showInterstitialAd`, startup `preloadInterstitialAd`) have been removed (`ad_service.dart`, `cooking_mode_page.dart`, `app.dart`) so Cooking Mode and step timers remain 100% uninterrupted.
- **Native Feed Ads (`SleraNativeAdCard`)**: Editorial theme-matched `NativeAd` + `NativeTemplateStyle` cards render only for eligible Free-tier users when `AppFeature.ads` is enabled, starting after the 3rd recipe (`recipeCount >= 4`) and every 6 recipes thereafter (capped at 3 ads per feed: indices `2, 8, 14`), plus a compact card below the recipe detail ingredients section (`recipe_detail_page.dart`). Plus/Pro and disabled states collapse cleanly to zero space.
- **Server-Side Verified Rewarded Slera Sparks (`admobssvcallback`)**: Signed-in Free-tier users can opt in via `EarnAiCreditsAdButton` (`RecipeImportSheet`, `AiCreditMeterCard`, Billing settings, `AppPaywallSheet`, `PantryChefSheet`, `TasteRescueSheet`). `functions/src/ad_rewards.js` verifies Google AdMob ECDSA P-256 SHA-256 SSV signatures against Google's verifier keys (`24h` cache + cache-miss refresh), enforces idempotency on server-only `ad_reward_events/{transaction_id}`, enforces `2`/day UTC and `15`/month UTC caps, and atomically increments `+1` rollover `bonusCredits` on backend collection `ai_credit_accounts/{accountId}` (database field names kept for backwards compatibility; user-facing UI calls them **Slera Sparks**).

---

## 7. Document Navigation

- [Technical Security Rules](./TECH_SECURITY_RULES.md)
- [Technical Feed Engine & Moderation](./TECH_FEED_MODERATION.md)
- [Technical Developer Rules & Gates](./TECH_DEV_RULES_GATES.md)
- [Master Product Vision](../master/MASTER_PRODUCT.md)
- [Master README](../README.md)
