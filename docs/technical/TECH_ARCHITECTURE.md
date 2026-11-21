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
│    GoogleGenerativeAI (gemini-3.8-flash) │ GoogleAIFileManager        │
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
│   ├── chat/                   # Household chat & AI assistance
│   ├── cooking/                # Guided cooking mode, timers, recovery
│   ├── household/              # Shared kitchen state & permissions
│   ├── pantry/                 # Pantry inventory & shelf-life tracking
│   ├── recipe/                 # Recipe domain, scaling, translation
│   ├── recipe_parser/          # AI link import & structured parsing
│   ├── shopping/               # Shopping list consolidation & receipts
│   └── social/                 # Video feed, creator bites, engagement
├── services/                   # Firebase, AI, Ads, Sharing services
└── shared/                     # Shared widgets, dialogs, navigation
```

---

## 3. Backend Functions & Gemini Engine Specification

[Status: Implemented]

The repository configures the backend recipe ingestion pipeline as a Cloud Functions v2 workload in `us-central1`; deployment is verified in production.

### Gemini Engine Configuration (`functions/src/video.js`)

| Parameter | Authoritative Source Code Value | Description | Status |
| --- | --- | --- | --- |
| **Model Name** | `"gemini-3.8-flash"` | Multi-modal vision and text extraction model (`video.js:14`). | `[Status: Implemented]` |
| **Region** | `"us-central1"` | Region configured in repository source (`video.js:777`). | `[Status: Implemented]` |
| **Function Timeout** | `540 seconds` | Maximum execution window for multi-modal processing (`video.js:775`). | `[Status: Implemented]` |
| **Memory Limit** | `2 GiB` | Allocated RAM for video/transcript evidence building (`video.js:776`). | `[Status: Implemented]` |
| **Secret Manager** | `geminiApiKey` | Encrypted API key resolution via `defineSecret("GEMINI_API_KEY")`. | `[Status: Implemented]` |

### Universal Multi-Source Recipe Extraction Pipeline

`[Status: Implemented]`

```javascript
// Path 1: Direct Media URLs (video/*, audio/*, image/*, application/pdf)
//   -> Streamed with Referer + size/MIME guards to GoogleAIFileManager or Gemini Vision
// Path 2: YouTube (watch, shorts, live, youtu.be, arbitrary query params)
//   -> Captions + HTML playerResponse + oEmbed + native Gemini YouTube fileUri
// Path 3: Social & Video Platforms (TikTok video & photo carousels + subtitles,
//   Instagram Reels/Posts/Carousels + login redirect unwrapping, Facebook Reels/Watch,
//   X/Twitter video/photos/quotes, Reddit v.redd.it video + DASH audio + outbound links,
//   Pinterest __PWS_DATA__ video/rich pins/outbound links, Vimeo config + VTT, Dailymotion,
//   Streamable, Threads, Xiaohongshu, Bilibili)
//   -> Dedicated extractors first -> Gemini File API video/audio OR carousel Vision
//   -> Automatic multimodal escalation if text-only pass returns needsMoreContent
// Path 4: Web Pages & Blogs (cleaned DOM, Schema.org JSON-LD, Microdata, Jina Reader,
//   embedded YouTube iframes / HTML5 <video> / VideoObject escalation)
// Path 5: Local Device Media (RecipeImportSheet Video/Photo/Camera & OS Share Intent)
//   -> <=18 MB inline Gemini multimodal; 18-95 MB private temp upload -> Cloud Function -> cleanup
```

---

## 4. Frontend State & Controller Lifecycle Fixes

`[Status: Implemented]`

### 1. Reel Page Controller Bug Fix

- **Problem**: In `lib/features/social/presentation/pages/video_feed_page.dart:41`, `_pageController` is declared as `late final PageController _pageController;` and mutated when index changes, triggering compile/runtime exceptions.
- **Specification Fix**: Remove `final` modifier; manage initialization and disposal cleanly inside state lifecycle:
```dart
// Corrected Declaration
late PageController _pageController;

@override
void initState() {
  super.initState();
  _currentIndex = widget.initialIndex;
  _pageController = PageController(initialPage: widget.initialIndex);
}
```

### 2. Video Preload Controller Ownership Fix

- **Problem**: Conflicting ownership of `VideoPlayerController` between `VideoPreloadManager` (`lib/features/social/domain/services/video_preload_manager.dart`) and individual reel item widgets leading to double-disposal.
- **Specification Fix**: Establish `VideoPreloadManager` as the **sole owner** of controller instantiation and disposal. Reel widgets consume cached controllers as `UnmodifiableView` and must never call `.dispose()` directly.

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
- **Commodity Basket Engine**: Computes weighted basket totals (e.g. *Sembako*, Protein Staples) and store-type price spreads (`traditional_market` vs `supermarket` vs `wholesale`) inside `functions/src/market_trends.js`.
- **Privacy & K-Anonymity**: Current aggregation prototype uses `MIN_K_ANONYMITY = 3` in `market_trends.js` (`k >= 50` target and formal DP/anonymization gates are deferred to future commercial release).
- **Phase 1 Remote Gate**: Consumer-facing Market Radar, Basket Optimization, and Store Price Comparison UI surfaces default to **disabled** via Remote Config (`feature_market_radar_trends`, `feature_basket_optimization`, `feature_store_price_comparison` = `false`) during Phase 1 Customer-First rollout.

### Domain 5: Edge Pre-Filtering & Token Shield (On-Device OCR)
`[Status: Implemented]`
- **Edge Text Recognition**: On-device `google_mlkit_text_recognition` (`OnDeviceOcrService`) extracting line blocks before network transmission.
- **Deterministic Retail Regex**: Instant $0 token parser for high-frequency Indonesian modern trade (Indomaret, Alfamart, Super Indo, Hypermart).
- **3-Tier Hybrid Ingestion Routing**: Deterministic Regex ($0 cost) $\to$ Text-Only LLM Fast-Path $\to$ Multi-modal Gemini Vision Fallback.

### Domain 6: Zero-Friction Messaging Ingestion (WhatsApp & Telegram Webhooks)
`[Status: Planned — Future Goal]`
- **Current State**: `functions/src/receipt_webhook.js` (`receiptwebhook`) creates placeholder `receipt_inbox` records (`items: []`, `total: 0`, `sourceMediaUrl: "whatsapp_media://..."`) and pairing short codes (`SLR-xxxx`), without downloading WhatsApp/Telegram binary media, running webhook OCR, or replying via bot APIs.
- **Phase 1 Gate**: Hidden behind `FeatureFlags.enableMessagingReceiptForwarder = false` until full media ingestion and consumer retention are validated.

### Domain 7: Commercial Kitchen & Catering Intelligence
`[Status: Implemented — Feature-Gated Off in Phase 1]`
- **Current State**: `CateringQuotationSheet` provides portion presets (25–500 portions), target margin slider, and packaging/overhead inputs.
- **Phase 1 Gate**: Gated behind `FeatureFlags.enableB2BCatering = false` as a **Future Goal** while core focus remains on B2C home cooks, pending validation against entrenched Indonesian F&B POS/HPP incumbents (Moka, Majoo, ESB).

### Domain 8: Offline Market Data Exporter & Future BigQuery Lakehouse
`[Status: Planned — Future Goal]`
- **Current State**: No `bigquery_export.js` Cloud Function CDC trigger or Uber H3 spatial indexer exists in `functions/src/`. An offline utility (`scripts/export_market_basket_bigquery.js`) transforms static seed JSON files into sample `functions/schemas/*.ndjson` exports, and `exports/retail_market_prices.json` holds 43 static SKUs while `tools/scrapers/retail_dataset_builder.js` is empty (0 bytes).
- **Future Horizon Requirements**: Live BigQuery streaming, institutional $k \ge 50$ enforcement, UU PDP consent/privacy updates, and ToS amendments are deferred until verified B2C consumer density and legal review are completed.

---

## 6. Document Navigation

- [Technical Security Rules](./TECH_SECURITY_RULES.md)
- [Technical Feed Engine & Moderation](./TECH_FEED_MODERATION.md)
- [Technical Developer Rules & Gates](./TECH_DEV_RULES_GATES.md)
- [Master Product Vision](../master/MASTER_PRODUCT.md)
- [Master README](../README.md)
