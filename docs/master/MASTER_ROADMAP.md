# Slera — Master Roadmap: Current Phases vs. Future Goals

> **Last verified against code: 2026-11-27**<br>
> **Stage:** Pre-Release Consumer Development (B2C Beta — International Market)<br>
> **Strategic Principle (Customer-First):** Slera prioritizes validating and polishing the **B2C Consumer Kitchen Loop** (Phase 0–3, targeting Early–Mid 2027 global launch per [BUSINESS_STRATEGY_2027.md](../BUSINESS_STRATEGY_2027.md)) before unlocking high-burn social video feeds, messaging bots, B2B catering workflows, SaaS/Gov tools, or institutional Food Intelligence DaaS (Phase 3–4 Future Goals / Phase 6+).

---

## Summary Comparison

`[Status: Active]`

| Horizon | Focus | Shipped / Default State | Gate to Advance |
| :--- | :--- | :--- | :--- |
| **Phase 0** | Release, Security, Credit & Billing Hardening | **Implemented** (Safety rules `5/5`, 62 exported functions [48-function targeted M1 Iter 2 deploy] & `remote_config.json` on `sleraapp`) | Live store SKUs provisioned + DMCA intake staffed |
| **Phase 1** | **Customer-First Core Kitchen Loop, Sparks & Reverse Trial** | **Implemented & Live-Verified** (`15/120/300` Sparks, 14d Reverse Trial, Kitchen OS, `0`-Spark portability) | Preview pricing reconciliation (`$3.99/$6.99` vs `$4.99/$9.99`) + live billing |
| **Phase 2** | **Commerce Parity, In-Store Mode & 9:16 Cook Card** | **Implemented — Feature-Gated / Human-Key Pending** (Instacart IDP proxy `503` fallback, `ShoppingAisleSorter`, `SleraCookCardCanvas`, `KitchenSavingsCard`, `rendersharecard`) | Provision `INSTACART_IDP_API_KEY` + Impact.com IDs + physical grocery run QA |
| **Phase 3 (Pre-Beta)** | **Global Multicultural Localization & Competitor UX Polish** | **Planned (Next Priority)** (Remove `id_dki_jakarta_*` fallback, USDA/ONS/EU/AU/CA price baselines, localized substitutions/units/tz, Chrome & Competitor UX backlog) | Cross-cultural QA matrix pass across 6+ regions & 8+ cuisines |
| **Phase 3–4 (Long-Term)** | **Future Goals:** Messaging Bot, Creator Bites, B2B Catering, DaaS | **Deferred / Feature-Gated Off** (`deferred_features/`) | Consumer scale + explicit legal/B2B validation |

---

## Phase 0: Foundation, Security & Billing Hardening (Current)

`[Status: Implemented — Legal & Store SKUs Pending]`

- [x] Firestore & Cloud Storage rules + App Check enforcement across sensitive Cloud Functions (`functions/src/`), server-only `parsed_cache`, household `inviteCode` query/join hardening, `validRecipeImportJob` backup import bounds, and `plates/{plateId}` rules ([`../../firestore.rules`](../../firestore.rules); audited `5/5` and deployed to `sleraapp`). `[Status: Implemented]`
- [x] Server-authoritative **Slera Sparks** spend/refund ledger (`functions/src/ai_credits.js`, collection `ai_credit_accounts`) synced with `AiCreditPolicy` (`recipe_translation: 0`, `15/120/300` monthly, `5/25/50` daily) plus margin caps (`DAILY_REFUND_CAP = 3`, `maxDailyAiFallbackTranslations = 15`). `[Status: Implemented]`
- [x] Crashlytics (`firebase_crashlytics`), unified support channel (`support@slera.app`), pre-release ad kill-switch (`feature_ads_enabled = "false"`), Android R8/privacy hardening, and dormant code parked outside active build in [`../../deferred_features/README.md`](../../deferred_features/README.md). `[Status: Implemented]`
- [x] RevenueCat SDK + `revenuecatwebhook` renewal/cancellation/expiration/top-up pack sync (`functions/src/billing.js`, `lib/services/billing/in_app_billing_service.dart`). `[Status: Implemented]`
- [ ] Complete formal legal review, stand up a staffed DMCA takedown channel (`copyright@slera.app`), and provision live App Store / Google Play / RevenueCat SKUs (`slera_plus_*`, `slera_pro_*`, `slera_credits_*`) (unofficial third-party social scrapers/proxies and duplicate client social parsers have already been removed per [MASTER_RIGHTS_RISK.md](./MASTER_RIGHTS_RISK.md)). `[Status: In Progress — Scraper Removal Done; Legal Review & SKUs Planned]`

---

## Phase 1: Customer-First Core Kitchen Loop, Sparks & Reverse Trial

`[Status: Implemented — Verified Live on sleraapp; Store SKUs & Pricing Finalization Pending]`

Focus exclusively on giving home cooks immediate value with minimum friction:

- [x] **Guest Browse, 2-Step Onboarding & 4-Tab Kitchen OS Home**: Visitors explore Home Discovery, Guest Kitchen preview, Recipe Detail, Search, and Guided Cook Mode without sign-up; new accounts complete a 2-step first-run onboarding (preserving full 10-step preferences in Settings). Home leads with single-player Kitchen OS (`HomeQuickActionBar`, `HomeKitchenPulseStrip`, `HomeDailyFocusCard`, `HomePantryRescueStrip`, `_HomeSavedLibraryShelf`) above `For You | Following`, 25 seeded bilingual starter recipes (`scripts/seed_starter_recipes.js`), floating Search, and top-bar Household Chat. `[Status: Implemented]`
- [x] **AI Recipe Capture, `0`-Spark Portability & Official Social Embeds**: Import recipes deterministically from Schema.org/JSON-LD (`0` Sparks, including CORS-blocked server `schemaOnly: true` via `scrapevideometadata`), `.paprikarecipes`/`.paprikarecipe`/`.json` backups (`0` Sparks, saved `private` by default), 1-tap `.json`/`.md` library & single-recipe exports (including Web downloads), official TikTok (`player/v1`) / Instagram (`/embed/captioned/`) / YouTube embeds, local media (`2` Sparks for video, `1` Spark for unstructured text/web/photo), `ios/ShareExtension/` template, Remote Config routing (`gemini-3.5-flash-lite,gemini-3.8-flash`), and free (`0` Sparks) translation (`RecipeTranslationService`). `[Status: Implemented]`
- [x] **Pantry, 1-Tap Stock Toggle & Camera/Gallery Receipt OCR**: Track household pantry items with storage-aware confidence decay, 1-tap stock toggle inside recipe ingredients, dismissible `HomePantryRescueStrip`, voice capture (all tiers), onboarding staples picker, Metric/Imperial toggle, and 3-tier Camera + Gallery e-receipt OCR. `[Status: Implemented]`
- [x] **Personal-Price Costing & Global Store Export**: Consolidate missing ingredients with personal-price-first recipe costing (`hasRegionalBaseline`) and `GroceryEcommerceService` across UK, EU, AU, US, CA, and ID stores + one-tap clipboard handoff. `[Status: Implemented]`
- [x] **Guided Cook Mode, `RepeatCookBanner` & Plates (`Sajian`)**: Step-by-step instructions, interactive timers, voice guidance, Hive session recovery, ad-free execution, `RepeatCookBanner` surfacing past cook count/`rating`/`tweakNote` on Recipe Detail, post-cook 5-second **`SharePlateSheet`** publishing a **Plate (`Sajian`)**, XSS-safe server share cards (`rendersharecard`), and 3-tab Profile (`Recipes | Plates | Reposts`). `[Status: Implemented]`
- [x] **Sparks Redesign, 14-Day No-CC Reverse Trial & Pre-Release Ad Switch**: Free (`15` monthly / `5` daily Slera Sparks + automatic server-granted **14-day Plus Reverse Trial** via `onUserCreatedGrantReverseTrial` / `claimreversetrial`), Plus (`120` monthly / `25` daily pooled Sparks, `2` accounts, `1` kitchen), Pro (`300` monthly / `50` daily pooled Sparks, `6` accounts, `2` kitchens), and rollover packs (`+25`, `+75`), with `feature_ads_enabled` set `"false"` in [`../../remote_config.json`](../../remote_config.json). Note: reconcile [`RegionalPricingService`](../../lib/services/monetization/regional_pricing_service.dart) preview fallback (`$4.99/$39.99` Plus, `$9.99/$79.99` Pro) with target Tier-1 SKUs (`$3.99/$29.99` Plus, `$6.99/$49.99` Pro). `[Status: Implemented — Store SKU Finalization Pending]`

---

## Phase 2: Commerce Parity, In-Store Shopping & Viral Distribution Engine

`[Status: Implemented — Feature-Gated / Human-Key Pending]`

Delivered in codebase and verified live via M1 Chrome Mobile CDP on `sleraapp` (awaiting human vendor keys & physical device grocery validation):

- [x] **Instacart Developer Platform (IDP) Proxy & Regional Fallbacks (`US`/`CA`)**: `HttpInstacartRecipeLinkAdapter` → `createinstacartrecipelink` Cloud Function proxy gated behind `feature_instacart_idp_enabled`, cleanly returning HTTP `503 idp_not_configured` (`fallbackMode: "search_url"` + full clipboard copy) until `INSTACART_IDP_API_KEY` + Impact.com affiliate IDs are provisioned, while non-US regions (`ID`, `UK`, `EU`, `AU`) route straight to localized store search URLs with zero IDP calls. `[Status: Implemented — Human Key Pending]`
- [x] **Aisle-Sorted In-Store Shopping Mode & 1-Tap Actual Price Capture (Global)**: `ShoppingAisleSorter` groups shopping items in canonical supermarket walk order (`Produce → Protein → Dairy → Pantry → Beverages → Frozen → Other` + collapsed `In Cart`), paired with `_ActualPriceCaptureSheet` logging actual paid price + store back into household estimates. `[Status: Implemented]`
- [x] **Viral 9:16 "Slera Cook Card", `KitchenSavingsCard` & Strict Public `rendersharecard`**: `SleraCookCardCanvas` (`RepaintBoundary`) + `ShareCardService.shareStoryImage` (native share + Web `Blob` download), Profile `KitchenSavingsCard` monthly meals/rescued/savings counter, and `rendersharecard` enforcing strict `visibility === "public"` enrichment. `[Status: Implemented]`
- [ ] **External Commerce Keys & Physical Device Validation**: Provision `INSTACART_IDP_API_KEY` + Impact.com IDs, flip `feature_instacart_idp_enabled = "true"`, and test multi-item IDP checkout + native iOS/Android Cook Card sharing & real grocery runs. `[Status: Blocked / Decision Needed]`

---

## Phase 3 (Pre-Beta): Global Multicultural Localization & Competitor UX Polish (Early–Mid 2027)

`[Status: Planned — Next Solo-Dev Priority]`

Detailed execution specs live in [BUSINESS_STRATEGY_2027.md §2.4 & §5 Phase 3](../BUSINESS_STRATEGY_2027.md):

- [ ] **Eliminate Indonesia-Centric Data & Localization Leaks**: Remove global `id_dki_jakarta_*` fallback from `RegionalPriceIndexService.candidateDocIds`; seed curated USDA/BLS, ONS, Eurostat, ABS, and StatsCan baselines into `exports/retail_market_prices.json`; make `ingredient_substitution_service.dart` locale/region-aware (removing Indonesian strings from English keys); expand `RegionalPricingService` & `GroceryPriceService` (`UK`, `CA`, `AU`, `SG`, `MY`, `BR`, replace `'IDR'` unknown fallback, localize `'Free'`/`'/serv'`); add `Canada`/`Singapore`/`Malaysia` + non-ID address fields to onboarding; fix Kitchen `"+ Belanja"` leak; localize `ZeroWasteExpiryService` & `GroceryEcommerceService.generateCartText`; add UK pint (`568.26 ml`) & AU tbsp (`20 ml`) to `UnitConverter`; call `tz.setLocalLocation(...)`; add Tier-1/beachhead ARB locales & deduplicate `logout`/`logOut` ARB keys. `[Status: Planned]`
- [ ] **M1 Chrome QA Polish & Competitor-Inspired UX Backlog**: Fix `320px` ultra-narrow overflows (`recipe_card.dart`, Profile stats), `.json` backup toast wording & `setState` build log, Web `AppPaywallSheet` currency guidance, Shopping add-item scroll, top-level video upload chip, `notification_page.dart` shell guard, and duplicate `recipes` index hygiene; tighten Home above-the-fold density, add post-onboarding first-import + meal-time reminder hook, undated "Cook Next Queue", inline Cooking Mode ingredient cross-off, and `"Ad-free cooking, always"` + cross-OS household sharing paywall copy. `[Status: Planned]`
- [ ] **Controlled Market Radar & Expanded Verified Price Dataset**: Enable `feature_market_radar_trends` / `feature_store_price_comparison` only in neighborhoods with sufficient validated SKU density. `[Status: Planned]`
- [ ] **P0 Video Safety & Moderation Verification**: Complete DMCA & App Check review before ever lifting Remote Config gate on Bites discovery (`feature_bites_video_feed`). `[Status: Planned]`

---

## Phase 3–4 (Long-Term): Future Goals (Deferred / Feature-Gated)

`[Status: Planned — Future Goal]`

These initiatives are **not part of the active consumer launch**. Complete prototype source files are parked outside the active build & deploy in [`../../deferred_features/README.md`](../../deferred_features/README.md) with kill-switches in [`../../remote_config.json`](../../remote_config.json) and `FeatureFlags`:

### Future Goal A: Creator Bites Video Ecosystem & Live Calls
`[Status: Planned — Future Goal]`

- **Current Repo State**: Prototype files are parked in `deferred_features/bites_video_feed/` and `deferred_features/chat_calls/` (plus `deferred_features/chat_ephemeral/`); `flutter_webrtc` is removed from `pubspec.yaml` and Remote Config / `FeatureFlags` gates default `false`.
- **Gate to Revisit**: Proven organic cooking retention without requiring subsidized creator payouts (unlike ad-funded incumbents) and verified oEmbed/copyright compliance.

### Future Goal B: WhatsApp & Telegram Receipt Ingestion Bot
`[Status: Planned — Future Goal]`

- **Current Repo State**: Prototype webhook and UI files (`receipt_webhook.js`, `receipt_inbox_*`) are parked in `deferred_features/messaging_receipt_bot/` and unexported in `functions/index.js`; `FeatureFlags.enableMessagingReceiptForwarder = false`.
- **Gate to Revisit**: Proven weekly receipt logging habit inside the mobile app first.

### Future Goal C: Commercial Catering & SME Kitchen Tools (`SLERA for Kitchens`)
`[Status: Planned — Future Goal]`

- **Current Repo State**: `CateringQuotationSheet` and its tests are parked in `deferred_features/b2b_catering/` with `FeatureFlags.enableB2BCatering = false`.
- **Gate to Revisit**: Dedicated customer discovery proving willingness to pay beyond entrenched F&B POS/HPP incumbents.

### Future Goal D: Institutional Food Intelligence & BigQuery Lakehouse (Horizon 2 DaaS)
`[Status: Planned — Future Goal]`

- **Current Repo State**: `functions/src/market_trends.js` (`MIN_K_ANONYMITY = 3`), `scripts/export_market_basket_bigquery.js`, and `slera_market_radar_sheet.dart` are parked in `deferred_features/market_radar/` and unexported from `functions/index.js`. No live BigQuery streaming CDC or H3 spatial indexer exists.
- **Prerequisites Before Launch**: Sustained high density of validated consumer receipt telemetry, explicit institutional $k \ge 50$ k-anonymity enforcement, privacy compliance, and formal updates to [Terms of Service.txt](../legal/Terms%20of%20Service.txt) and [Privacy Policy.txt](../legal/Privacy%20Policy.txt).

---

## Consumer Success Metrics (Phase 3–5 Launch Targets)

`[Status: Planned]`

| Metric | Question | Launch / Post-Launch Target |
| :--- | :--- | :--- |
| **Landing-to-Home Entry Rate** | Do visitors explore Slera via Sign-Up or Guest mode? | Measure baseline in Phase 4 closed beta |
| **Import-to-Recipe Completion %** | Does parsing work reliably on real user links/text? | `> 85%` successful parses |
| **Recipe-to-Cooking Start %** | Do saved/viewed recipes lead to actual cooking? | `> 35%` of WAU complete ≥1 Guided Cook or Plate log/week |
| **Day-7 / Day-30 Consumer Retention** | Do households come back weekly to cook & plan? | `> 20%` D7 in beta; `> 10%` D30 overall (`> 20%` multi-member vs. `2.4%` median) |
| **Organic Viral Loop & Margin** | Do Cook Cards & household invites drive sustainable unit economics? | `K > 0.25`; blended gross margin `> 70%` |

---

## Document Navigation

`[Status: Active]`

- [2027 Global Business Strategy & Competitor UX Analysis](../BUSINESS_STRATEGY_2027.md)
- [Master Product Vision](./MASTER_PRODUCT.md)
- [Master Rights & Legal Policy](./MASTER_RIGHTS_RISK.md)
- [Master README](../README.md)
- [Technical Architecture](../technical/TECH_ARCHITECTURE.md)
- [Technical Security Rules](../technical/TECH_SECURITY_RULES.md)
