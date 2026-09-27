# Slera Technical Architecture & System Specifications

> **Last verified against code: 2026-08-06**  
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
│    GoogleGenerativeAI (gemini-2.5-flash) │ GoogleAIFileManager        │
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
| **Model Name** | `"gemini-2.5-flash"` | Multi-modal vision and text extraction model (`video.js:14`). | `[Status: Implemented]` |
| **Region** | `"us-central1"` | Region configured in repository source (`video.js:777`). | `[Status: Implemented]` |
| **Function Timeout** | `540 seconds` | Maximum execution window for multi-modal processing (`video.js:775`). | `[Status: Implemented]` |
| **Memory Limit** | `2 GiB` | Allocated RAM for video/transcript evidence building (`video.js:776`). | `[Status: Implemented]` |
| **Secret Manager** | `geminiApiKey` | Encrypted API key resolution via `defineSecret("GEMINI_API_KEY")`. | `[Status: Implemented]` |

### Recipe Extraction Evidence Pipeline

`[Status: Implemented]`

```javascript
// Step 1: Collect Evidence
let promptEvidence = `SOURCE URL: ${normalizedUrl}\n`;
// Tier 1: YouTube Captions, Title, Description, oEmbed
// Tier 2: OpenGraph / JSON-LD HTML Scraped Evidence
// Tier 3: Attached Video Binary (GoogleAIFileManager)

// Step 2: System Prompt Enforcement
// Model enforces evidence-only parsing with strict fallback:
// { "needsMoreContent": true, "reason": "Insufficient readable evidence" }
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
- **Commodity Basket Engine**: Computes weighted basket totals (e.g. *Sembako*, Protein Staples) and store-type price spreads (`traditional_market` vs `supermarket` vs `wholesale`).
- **Privacy & K-Anonymity**: Enforces minimum sample thresholds ($k \ge 3$) with zero contributor PII leakage.
- **Public Aggregate Caching**: Anonymized snapshots written to `market_trends_aggregated/{region}_{city}_{basketId}`.

### Domain 5: Edge Pre-Filtering & Token Shield (On-Device OCR)
`[Status: Implemented]`
- **Edge Text Recognition**: On-device `google_mlkit_text_recognition` (`OnDeviceOcrService`) extracting line blocks before network transmission.
- **Deterministic Retail Regex**: Instant $0 token parser for high-frequency Indonesian modern trade (Indomaret, Alfamart, Super Indo, Hypermart).
- **3-Tier Hybrid Ingestion Routing**: Deterministic Regex ($0 cost) $\to$ Text-Only LLM Fast-Path (~70% token reduction) $\to$ Multi-modal Gemini Vision Fallback.

### Domain 6: Zero-Friction Messaging Ingestion (WhatsApp & Telegram Webhooks)
`[Status: Implemented]`
- **Messaging Webhook Gateway**: Cloud Function `receiptwebhook` handling inbound media, phone pairing via short codes (`SLR-xxxx`), and instant FCM push notification alerts.
- **Hero Pantry Prompts**: Prominent action banners across empty pantry views and intake menus driving WhatsApp adoption.

### Domain 7: Commercial Kitchen & Catering Intelligence
`[Status: Implemented]`
- **Interactive Batch Costing**: `CateringQuotationSheet` with portion presets (25, 50, 100, 250, 500 portions), target gross margin slider (20% to 75%), packaging and overhead adders.
- **Direct Recipe Surface Integration**: One-tap "Mode Bisnis & Penawaran Katering" trigger directly on `RecipeDetailPage` cost summary card.

### Domain 8: Enterprise BigQuery Lakehouse & Change Data Capture (CDC)
`[Status: Implemented]`
- **CDC Streaming Triggers**: `bigquery_export.js` streaming validated price contributions and daily commodity baskets into Google BigQuery.
- **Spatial Resolution & Anonymization**: Strips raw GPS into Uber H3 spatial index tokens (resolution 7, ~5km²) and hashes contributor IDs via HMAC-SHA256 with server-side salt.
- **Institutional K-Anonymity Gate**: Rejects any analytical or public inflation queries where sample contributor density is $k < 50$.

---

## 6. Document Navigation

- [Technical Security Rules](./TECH_SECURITY_RULES.md)
- [Technical Feed Engine & Moderation](./TECH_FEED_MODERATION.md)
- [Technical Developer Rules & Gates](./TECH_DEV_RULES_GATES.md)
- [Master Product Vision](../master/MASTER_PRODUCT.md)
- [Master README](../README.md)
