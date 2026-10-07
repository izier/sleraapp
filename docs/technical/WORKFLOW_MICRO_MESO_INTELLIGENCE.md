# Micro–Meso Food Intelligence Workflow

> **Target Horizon**: Connect micro-scale household kitchens and meso-scale small F&B operators (warungs, caterers, coffee shops) and neighborhood store networks with real-time price, SKU, and brand intelligence.  
> **Status**: Active Architecture & Roadmap  
> **Quality Gate**: Strictly 0 Analyzer Errors, Clean Flutter Tests, Design Tokens, and Localization.

---

## 1. Scale Definition & Ecosystem Taxonomy

```mermaid
flowchart LR
    subgraph Micro ["Micro Scale (Households & Consumers)"]
        H1["Pantry Expiry Tracking"]
        H2["Single Shopping Trip List"]
        H3["Receipt Scanning (On-Device OCR)"]
    end

    subgraph Meso ["Meso Scale (Neighborhood & Small F&B)"]
        M1["Multi-Store & Brand Basket Radar"]
        M2["Warung / Catering Dynamic COGS (HPP)"]
        M3["WhatsApp Client Quotations"]
        M4["Neighborhood Bulk Buying (Patungan)"]
        M5["Local Chain & Wholesale Telemetry"]
    end

    subgraph Macro ["Macro Scale (Enterprise & Regional)"]
        MAC1["BigQuery CDC Lakehouse"]
        MAC2["FMCG Brand Dashboards"]
        MAC3["Government Regional CPI Feeds"]
    end

    Micro -->|Receipts & Pantry| Meso
    Meso -->|Wholesale Invoices & Basket Data| Macro
```

---

## 2. Work Streams & Implementation Phasing

### Phase 1: Multi-Store & Brand Basket Price Radar (Micro $\rightarrow$ Meso)
- **Objective**: When a user prepares a shopping list, evaluate total basket costs across nearby store chains (**Indomaret**, **Alfamart**, **Super Indo**, **Pasar Tradisional**) combined with **Brand Alternatives** (Premium vs Popular vs Private Label vs Subsidized).
- **Core Entities**:
  - `ProductSku` (`pricingMatrix`, `brandTier`, `storePosAliases`).
  - `FmcgBrandIntelligenceService` (`stapleBrandDictionary`, `evaluateSubstitution`).
  - `RegionalPriceIndexService`.
- **Key UX Surfaces**:
  - `SleraMarketRadarSheet` and `ShoppingSummaryCard` with interactive store & brand trade-down toggles.

### Phase 2: On-Device Receipt Parser & Zero-Cost OCR (Micro Ingestion)
- **Objective**: Ingest Indomaret & Alfamart thermal paper receipts in <1.2 seconds on-device with \$0 cloud AI cost.
- **Components**:
  - `OnDeviceOcrService` utilizing `google_mlkit_text_recognition`.
  - Indonesian supermarket deterministic regex parser (date, store, PLU/item, total).
  - Fallback to Option B fuzzy proposal (`SkuMatchResult.proposal`) for user verification.

### Phase 3: Commercial Catering & Warung Dynamic Costing (Meso Engine)
- **Objective**: Give small food businesses and home caterers automated batch COGS (HPP) calculation and WhatsApp proposal exports.
- **Components**:
  - `RecipeDetailPage` Mode Bisnis toggle (25 to 500 portions).
  - Dynamic gross margin slider (30% to 75%).
  - Wholesale supplier price contribution bridge (`storeType: "wholesale"`).

### Phase 4: Neighborhood Group Buying & Collective Purchasing (Meso Community)
- **Objective**: Enable households, kost residents, and neighboring warungs to consolidate high-volume staple orders (beras 50kg, minyak dus) to unlock wholesale tier pricing.
- **Components**:
  - Shared "Patungan Belanja" basket sync.
  - Split-invoice calculator and pickup coordinator.
