# Slera Micro-to-Meso Kitchen Intelligence Workflow

> **Strategic Direction (Customer-First):** Execute **Phase 1–2 (Micro Household Loop)** completely before pursuing **Future Goals (Phase 3–4 Meso B2B & Macro Food Intelligence DaaS)**.

---

## Phased Architecture Pipeline

```mermaid
flowchart LR
    subgraph ACTIVE["Active Phases 1-2: Micro Household Utility (B2C)"]
        H1["Recipe Parsing (Text / Web / URLs)"] --> H2["Pantry Inventory & Shelf-Life Decay"]
        H2 --> H3["On-Device OCR & Retail Regex ($0 Token Shield)"]
        H3 --> H4["Shopping Gaps & Cook Mode Execution"]
    end

    subgraph FUTURE_MESO["Future Goal (Phase 3): Meso Catering & SME Tools (Gated)"]
        M1["POS / Wholesale Invoice Study"] --> M2["Batch Costing Sheet (CateringQuotationSheet)"]
        M2 --> M3["Validated B2B HPP Workflows"]
    end

    subgraph FUTURE_MACRO["Future Goal (Phase 4): Macro Food Intelligence (Not Built)"]
        MAC1["Async BigQuery CDC + H3 Spatial Index"] --> MAC2["k >= 50 Institutional K-Anonymity"]
        MAC2 --> MAC3["DaaS / Public Volatility Bulletins"]
    end

    ACTIVE -. "Deferred until consumer density & UU PDP / ToS updates" .-> FUTURE_MESO
    FUTURE_MESO -. "Requires k >= 50 density & enterprise validation" .-> FUTURE_MACRO
```

---

## Current Developmental Phases (Micro Consumer Engine)

### Phase 1: Core Consumer Kitchen Loop `[Status: Implemented]`
- **Objective**: Deliver immediate home-cook utility with zero data-entry burden and Guest Browse access.
- **Verified Capabilities**:
  - Guest discovery across public `recipes` + Guided Cook Mode (`guestModeProvider`, `LandingPage`).
  - Recipe import (`recipe_import_service.dart`), free recipe translation (`recipe_translation: 0`), pantry matching (`RecipePantryMatcher`), shopping gap consolidation, and Hive-persisted cooking timers (`cooking_provider.dart`).
  - Edge OCR + deterministic Indonesian retail regex (`OnDeviceOcrService`) reducing unnecessary vision LLM calls.

### Phase 2: Household Retention & Local Baseline Enrichment `[Status: Planned / Partial]`
- **Current Repo State**:
  - `exports/retail_market_prices.json` holds `43` static reference SKUs; `tools/scrapers/retail_dataset_builder.js` is currently empty (`0` bytes).
  - Controlled Market Radar (`feature_market_radar_trends`), Store Price Spread (`feature_store_price_comparison`), and Multi-Store Basket Optimization (`feature_basket_optimization`) are implemented in UI/services but **disabled by default** in `remote_config.json` (`false`) until SKU coverage and neighborhood density are validated against public Indonesian price benchmarks (Bank Indonesia PIHPS / Bapanas).

---

## Future Long-Term Goals (Deferred / Feature-Gated)

### Future Goal — Phase 3: Commercial Catering & Warung Costing `[Status: Implemented — Feature-Gated Off in Phase 1]`
- **Current Repo State**: `CateringQuotationSheet` exists in UI but is hidden behind `FeatureFlags.enableB2BCatering = false`. WhatsApp/Telegram receipt forwarding (`receipt_webhook.js`) is a placeholder stub hidden behind `FeatureFlags.enableMessagingReceiptForwarder = false`.
- **Gate to Advance**: Validate consumer loop first; benchmark willingness to pay directly against Indonesian F&B POS/HPP incumbents (Moka, Majoo, ESB).

### Future Goal — Phase 4: Macro Food Intelligence & BigQuery Lakehouse `[Status: Planned — Future Goal]`
- **Current Repo State**:
  - `functions/src/market_trends.js` is a Firestore aggregation prototype enforcing `MIN_K_ANONYMITY = 3` (not `k >= 50`).
  - `scripts/export_market_basket_bigquery.js` is an offline manual NDJSON script reading static seed JSONs; no live Cloud Function CDC exporter or Uber H3 spatial pipeline exists yet.
- **Hard Prerequisites**: Consumer scale in a beachhead city, strict `k >= 50` anonymity verification, UU PDP compliance, and formal amendments to [Terms of Service](../legal/Terms%20of%20Service.txt) and [Privacy Policy](../legal/Privacy%20Policy.txt).

---

## Navigation

- [Master Product Vision](../master/MASTER_PRODUCT.md)
- [Master Roadmap: Current Phases vs. Future Goals](../master/MASTER_ROADMAP.md)
- [Technical Architecture](./TECH_ARCHITECTURE.md)
- [Master README](../README.md)
