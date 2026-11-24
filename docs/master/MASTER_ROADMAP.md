# Slera — Master Roadmap: Current Phases vs. Future Goals

> **Stage:** Pre-Release Consumer Development (B2C Beta — International Market)  
> **Strategic Principle (Customer-First):** Slera prioritizes validating and polishing the **B2C Consumer Kitchen Loop** (Phase 0–2) before unlocking high-burn social video feeds, messaging bots, B2B catering workflows, SaaS/Gov tools, or institutional Food Intelligence DaaS (Phase 3–4 Future Goals).

---

## Summary Comparison

| Horizon | Focus | Shipped / Default State | Gate to Advance |
| :--- | :--- | :--- | :--- |
| **Phase 0** | Release, Security, Credit & Billing Hardening | **Active** (Safety rules, RevenueCat webhook & expiry tests implemented) | Zero P0 blockers + live store SKUs provisioned |
| **Phase 1** | **Customer-First Core Kitchen Loop + Guest Try** | **Active Target** (Enabled by default in `remote_config.json`) | Day-7 / Day-30 consumer activation & cook completion |
| **Phase 2** | Consumer Retention, Household Depth & Controlled Discovery | **Next Validation Phase** (Pantry/shopping partial; Bites/Price Radar gated off) | Verified weekly repeat cooking & Plus/Pro conversion |
| **Phase 3–4** | **Future Goals:** Messaging Bot, Creator Bites, B2B Catering, DaaS | **Deferred / Feature-Gated Off** | Consumer scale + explicit legal/B2B validation |

---

## Phase 0: Foundation, Security & Billing Hardening (Current)

`[Status: Active]`

- [x] Firestore & Cloud Storage rules + App Check enforcement across sensitive Cloud Functions (`functions/src/`), server-only `parsed_cache`, household `inviteCode` query/join hardening, and `plates/{plateId}` rules (`firestore.rules`). `[Status: Implemented]`
- [x] Server-authoritative **Slera Sparks** spend/refund ledger (`functions/src/ai_credits.js`, collection `ai_credit_accounts`) synced with `AiCreditPolicy` (`recipe_translation: 0`) plus margin caps (`DAILY_REFUND_CAP = 3`, `maxDailyAiFallbackTranslations = 15`). `[Status: Implemented]`
- [x] Crashlytics (`firebase_crashlytics`), unified support channel (`support@slera.app`), pre-release ad kill-switch (`feature_ads_enabled = "false"`), Android R8/privacy hardening, and dormant code parked outside active build in [`../../deferred_features/README.md`](../../deferred_features/README.md). `[Status: Implemented]`
- [x] RevenueCat SDK + `revenuecatwebhook` renewal/cancellation/expiration/top-up pack sync (`functions/src/billing.js`, `lib/services/billing/in_app_billing_service.dart`). `[Status: Implemented]`
- [ ] Complete formal legal review and stand up a staffed DMCA takedown channel (unofficial third-party social scrapers/proxies and duplicate client social parsers have been removed from `functions/src/video.js` and `lib/services/ai/web_recipe_extractor.dart`) ([MASTER_RIGHTS_RISK.md](./MASTER_RIGHTS_RISK.md)). `[Status: In Progress — Scraper Removal Done; Legal Review Planned]`

---

## Phase 1: Customer-First Core Kitchen Loop (Current Target)

`[Status: Implemented — Polishing Activation & Conversion]`

Focus exclusively on giving home cooks immediate value with minimum friction:

- [x] **Guest Browse, 2-Step Onboarding & 4-Tab Social Home**: Visitors explore Home Discovery, Guest Kitchen preview, Recipe Detail, Search, and Guided Cook Mode without sign-up; new accounts complete a 2-step first-run onboarding (preserving email verification, username setup, and full 10-step preferences from Settings). Home features a social **`For You \| Following` feed**, 25 seeded bilingual starter recipes (`scripts/seed_starter_recipes.js`), floating Search, and top-bar Household Chat. `[Status: Implemented]`
- [x] **AI Recipe Capture, Official Social Embeds & Share Extension**: Import recipes from Schema.org, official oEmbed/YouTube, official TikTok (`player/v1`) and Instagram (`/embed/captioned/`) step video embeds, local media (`30 MB` / 3 min video guard), caption outbound URL detection, `ios/ShareExtension/` template, server-only `parsed_cache` dedupe, private-by-default imports, Remote Config routing (`AiModelRouter`), and free (`0` Sparks) translation (`RecipeTranslationService`). `[Status: Implemented]`
- [x] **Pantry, 1-Tap Stock Toggle & Camera/Gallery Receipt OCR**: Track household pantry items with storage-aware confidence decay, 1-tap stock toggle inside recipe ingredients, dismissible `HomePantryRescueStrip`, voice capture (all tiers), onboarding staples picker, Metric/Imperial toggle, and 3-tier Camera + Gallery e-receipt OCR. `[Status: Implemented]`
- [x] **Personal-Price Costing & Global Store Export**: Consolidate missing ingredients with personal-price-first recipe costing (`hasRegionalBaseline`) and `GroceryEcommerceService` across UK, EU, AU, US, CA, and ID stores + one-tap clipboard handoff. `[Status: Implemented]`
- [x] **Guided Cook Mode & Plates (`Sajian`)**: Step-by-step instructions, interactive timers, voice guidance, Hive session recovery, ad-free execution, post-cook 5-second **`SharePlateSheet`** publishing a **Plate (`Sajian`)** photo + rating + tweak note, XSS-safe server share cards (`rendersharecard`), and 3-tab Profile (`Recipes \| Plates \| Reposts`). `[Status: Implemented]`
- [x] **Honest Tier Paywall & Pre-Release Ad Switch**: Free (`10` Slera Sparks), Plus (`60` Sparks, `2` accounts), Pro (`180` Sparks, `6` accounts), and rollover packs (`+25`, `+75`), with `feature_ads_enabled` set `"false"` in [`../../remote_config.json`](../../remote_config.json) pre-release until store/AdMob IDs are live. `[Status: Implemented]`

---

## Phase 2: Household Retention & Local Utility Validation (Next)

`[Status: Planned]`

Only expand once Phase 1 proves repeatable home-cook retention:

- [ ] **Local Pantry Guest Trial (Optional)**: Evaluate allowing limited offline local pantry/shopping trial before sign-up if activation drop-off occurs at Kitchen tab sign-in. `[Status: Planned]`
- [ ] **Expanded Verified Local Price Dataset**: Expand international & local verified retail price baselines beyond the initial `exports/retail_market_prices.json` sample with curated regional datasets anchored against public sources (e.g., USDA, ONS/Eurostat, Bank Indonesia PIHPS / Bapanas). `[Status: Planned]`
- [ ] **Controlled Market Radar & Store Price Spread Rollout**: Enable `feature_market_radar_trends` / `feature_store_price_comparison` only in neighborhoods where validated SKU density is sufficient. `[Status: Planned]`
- [ ] **P0 Video Safety & Moderation Verification**: Complete DMCA & App Check review before lifting Remote Config gate on Bites discovery (`feature_bites_video_feed`). `[Status: Planned]`

---

## Phase 3–4: Future Long-Term Goals (Deferred / Feature-Gated)

`[Status: Planned — Future Goal]`

These initiatives are **not part of the active consumer launch**. Complete prototype source files are parked outside the active build & deploy in [`../../deferred_features/README.md`](../../deferred_features/README.md) with kill-switches in `remote_config.json` and `FeatureFlags`:

### Future Goal A: Creator Bites Video Ecosystem & Live Calls
- **Current Repo State**: Prototype files are parked in `deferred_features/bites_video_feed/` and `deferred_features/chat_calls/` (plus `deferred_features/chat_ephemeral/`); `flutter_webrtc` is removed from `pubspec.yaml` and Remote Config / `FeatureFlags` gates default `false`.
- **Gate to Revisit**: Proven organic cooking retention without requiring subsidized creator payouts (unlike ad-funded incumbents like Yummy App / Cookpad ID) and verified oEmbed/copyright compliance.

### Future Goal B: WhatsApp & Telegram Receipt Ingestion Bot
- **Current Repo State**: Prototype webhook and UI files (`receipt_webhook.js`, `receipt_inbox_*`) are parked in `deferred_features/messaging_receipt_bot/` and unexported in `functions/index.js`; `FeatureFlags.enableMessagingReceiptForwarder = false`.
- **Gate to Revisit**: Proven weekly receipt logging habit inside the mobile app first.

### Future Goal C: Commercial Catering & SME Kitchen Tools (`SLERA for Kitchens`)
- **Current Repo State**: `CateringQuotationSheet` and its tests are parked in `deferred_features/b2b_catering/` with `FeatureFlags.enableB2BCatering = false`.
- **Gate to Revisit**: Dedicated customer discovery proving willingness to pay beyond entrenched Indonesian F&B POS/HPP incumbents (Moka, Majoo, ESB).

### Future Goal D: Institutional Food Intelligence & BigQuery Lakehouse (Horizon 2 DaaS)
- **Current Repo State**: `functions/src/market_trends.js` (`MIN_K_ANONYMITY = 3`), `scripts/export_market_basket_bigquery.js`, and `slera_market_radar_sheet.dart` are parked in `deferred_features/market_radar/` and unexported from `functions/index.js`. No live BigQuery streaming CDC or H3 spatial indexer exists.
- **Prerequisites Before Launch**: Sustained high density of validated consumer receipt telemetry, explicit institutional $k \ge 50$ k-anonymity enforcement, Indonesian UU PDP compliance, and formal updates to [Terms of Service.txt](../legal/Terms%20of%20Service.txt) and [Privacy Policy.txt](../legal/Privacy%20Policy.txt) (which currently limit processing to non-commercial consumer use and state user data is not sold).

---

## Consumer Success Metrics (Phase 1–2 Targets)

`[Status: Planned]`

| Metric | Question | Phase 1 Target |
| :--- | :--- | :--- |
| **Landing-to-Home Entry Rate** | Do visitors explore Slera via Sign-Up or Guest mode? | Measure baseline in Phase 1 beta |
| **Import-to-Recipe Completion %** | Does parsing work reliably on real user links/text? | `> 85%` successful parses |
| **Recipe-to-Cooking Start %** | Do saved/viewed recipes lead to actual cooking? | Track baseline before gating Bites |
| **Day-7 / Day-30 Consumer Retention** | Do households come back weekly to cook & plan? | Beat Food & Drink category median (`~2.4%–3.7%` D30) |
| **Free-to-Plus Trial Conversion** | Will home cooks pay for household sync & pooled Slera Sparks? | Validate with live beta cohorts |

---

## Document Navigation

- [Master Product Vision](./MASTER_PRODUCT.md)
- [Master Rights & Legal Policy](./MASTER_RIGHTS_RISK.md)
- [Master README](../README.md)
- [Technical Architecture](../technical/TECH_ARCHITECTURE.md)
- [Technical Security Rules](../technical/TECH_SECURITY_RULES.md)
