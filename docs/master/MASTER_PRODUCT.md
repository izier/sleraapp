# Slera — Master Product Vision & Consumer Kitchen Architecture

> **Stage:** Pre-Release Consumer Development (B2C Beta — Not Yet Publicly Launched)  
> **Target Market:** International / Global-First (English & Indonesian supported; regional pricing & store exports adapt automatically)  
> **Product Direction:** Customer-First (B2C Home Kitchen Companion)  
>
> **Strategic Rule:** Prove single-player and household consumer kitchen retention (**Phase 1–2**) before activating creator video networks, messaging bots, B2B catering, or food-intelligence DaaS (**Future Goals**).

---

## 1. Core Kitchen Loop (Customer-First Phase 1)

`[Status: Implemented]`

Slera closes the daily international consumer loop between discovering food online and getting dinner on the table — without requiring receipt scans to populate the pantry:

```
┌──────────────────────────────────────────────────────────────────────┐
│                       1. BROWSE / CAPTURE                            │ [Status: Implemented]
│  Guest recipe browse; sign in to capture web/TikTok/IG/YouTube links │
└──────────────────────────────────┬───────────────────────────────────┘
                                   ▼
┌──────────────────────────────────────────────────────────────────────┐
│                       2. MULTI-INPUT PANTRY & MATCH                  │ [Status: Implemented]
│  Onboarding staples, voice (free), paste, barcode, manual, or OCR    │
└──────────────────────────────────┬───────────────────────────────────┘
                                   ▼
┌──────────────────────────────────────────────────────────────────────┐
│                       3. SHOP & EXPORT                               │ [Status: Implemented]
│  Missing ingredient list, clipboard copy, region-aware store links   │
└──────────────────────────────────┬───────────────────────────────────┘
                                   ▼
┌──────────────────────────────────────────────────────────────────────┐
│                       4. COOK GUIDED MODE                            │ [Status: Implemented]
│  Step embeds, Metric/Imperial toggle, timers, voice help & deduct    │
└──────────────────────────────────────────────────────────────────────┘
```

---

## 2. Active Consumer Personas (Phase 1–2)

`[Status: Implemented]`

1. **First-Time Visitor (Guest Mode)**: Browses public recipes, inspects ingredients and costs, and opens Guided Cook Mode immediately from Landing without mandatory sign-up (`guestModeProvider`). Prompted to sign in free when saving recipes, scanning receipts, or spending Slera Sparks.
2. **Solo Home Cook & Budget Planner (Free)**: Manages personal recipes, pantry staples, voice item capture, shopping lists, and tests AI imports/receipt OCR using a monthly starter allowance (`10` Slera Sparks/month, `3`/day limit, ad-supported), plus optional one-time rollover Spark packs.
3. **Serious Home Cook / Couple (Plus)**: Coordinates 2 accounts across 1 shared kitchen with `60` pooled monthly Slera Sparks, `15`/day limit, recipe adaptation, unlimited offline recipe cache, and ad-free cooking.
4. **Multi-Cook Household (Pro)**: Coordinates up to `6` accounts across `2` shared kitchens with `180` pooled monthly Slera Sparks, `35`/day limit, and priority support.

---

## 3. Core App Surfaces

### Active in Phase 1 (Customer-First Default)

| Surface | User Question Answered | Current Implementation Status |
| :--- | :--- | :--- |
| **Landing & Guest Entry** | *Can I try Slera before creating an account?* | `[Status: Implemented]` Interactive walkthrough + `"Browse as Guest"` CTA, 2-step first-run onboarding for new sign-ups (10-step full preferences preserved in Settings), and Guest Kitchen preview |
| **Home Discovery & Search** | *What can I cook or share today?* | `[Status: Implemented]` Social **`For You \| Following`** feed blending creator recipes and friends' **Plates (`Sajian`)**, pantry rescue strip (`HomePantryRescueStrip`), `+ Import` CTA, & floating Search beside 4-tab nav |
| **AI Recipe Import** | *How do I save recipes from links or text?* | `[Status: Implemented]` ToS-safe server/web URL, media (`30 MB` / 3 min local video guard) & text parser, server-only `parsed_cache` dedupe, 1-tap guided fallback, official TikTok/Instagram/YouTube step embeds, `ios/ShareExtension/` template, & free translation (`0` Sparks) |
| **Kitchen (Pantry & Shopping)** | *What do I have, and what do I need to buy?* | `[Status: Implemented]` 6 pantry inputs (2-step onboarding staples, 1-tap recipe ingredient stock toggle, free voice capture, paste/text batch, barcode, manual, optional 3-tier Camera/Gallery e-receipt OCR), personal-price-first costing & UK/EU/AU/US/CA/ID store export |
| **Guided Cooking Mode & Plates** | *How do I cook and share my result?* | `[Status: Implemented]` Ad-free step-by-step cook mode, step embeds, timers, voice help, Metric/Imperial toggle, & 5-second post-cook **`SharePlateSheet`** publishing a **Plate (`Sajian`)** |
| **Activity & Chat** | *How do I plan meals and share recipes?* | `[Status: Implemented]` Cooking calendar tab & scoped top-bar Household Chat specifically for sharing in-app recipes/lists without leaving Slera (not a general messenger; calls/ephemeral media parked outside build) |
| **Profile & Settings** | *How do I manage my social kitchen, Sparks, and plans?* | `[Status: Implemented]` 3-tab social Profile (**`Recipes \| Plates \| Reposts`**), 2-tab Saved (**`Recipes \| Collections`**), guest sign-in CTA, Slera Sparks ledger, household invite sync, subscription paywall, Crashlytics & `support@slera.app` |

### Parked / Feature-Gated Off in Phase 1 (Future Goals)

Prototype code for dormant Horizon 2/3 surfaces is parked outside the active build under [`../../deferred_features/README.md`](../../deferred_features/README.md):

| Surface | Parked Location / Gate | Target Phase |
| :--- | :--- | :--- |
| **Bites Video Feed & Creator Uploads** | `deferred_features/bites_video_feed/` · `feature_bites_video_feed = false` | Phase 2–3 (`Future Goal`) |
| **Live Video / Audio Calls in Chat** | `deferred_features/chat_calls/` · `FeatureFlags.enableChatCalls = false` | Phase 3 (`Future Goal`) |
| **Ephemeral View-Once Chat Media** | `deferred_features/chat_ephemeral/` · `FeatureFlags.enableEphemeralMedia = false` | Phase 3 (`Future Goal`) |
| **Market Radar & Multi-Store Optimization** | `deferred_features/market_radar/` · `feature_market_radar_trends = false` | Phase 2–3 (`Future Goal`) |
| **WhatsApp / Telegram Receipt Forwarder** | `deferred_features/messaging_receipt_bot/` · `FeatureFlags.enableMessagingReceiptForwarder = false` | Phase 3 (`Future Goal`) |
| **B2B Catering Quotations & HPP Tools** | `deferred_features/b2b_catering/` · `FeatureFlags.enableB2BCatering = false` | Phase 4 (`Future Goal`) |

---

## 4. Consumer Monetization & Slera Sparks Model

`[Status: Implemented]`

| Tier | Accounts / Kitchens | Monthly Slera Sparks | Daily Limit | Ads |
| :--- | :--- | :--- | :--- | :--- |
| **Free** | `1` account / `1` kitchen | `10` (not pooled) | `3` | Enabled |
| **Slera Plus** | `2` accounts / `1` kitchen | `60` (pooled) | `15` | Ad-free |
| **Slera Pro** | `6` accounts / `2` kitchens | `180` (pooled) | `35` | Ad-free |

**Rollover Consumable Top-Up Packs (`AiCreditPolicy` & `functions/src/config.js`, Firestore `ai_credit_accounts`):**
- `slera_credits_25`: `+25` rollover bonus Sparks
- `slera_credits_75`: `+75` rollover bonus Sparks

**Non-Disruptive Ad-Funded Sparks & Native Discovery (`AdService`, `SleraNativeAdCard`, `EarnAiCreditsAdButton`, `functions/src/ad_rewards.js`):**
- **Pre-Release Ads Kill-Switch**: `feature_ads_enabled` defaults to `"false"` in [`../../remote_config.json`](../../remote_config.json) pre-launch so live native/rewarded ad units stay collapsed cleanly until store IDs and AdMob IDs are provisioned.
- **Ad-Free Kitchen Execution**: Zero mid-cook or post-cook interstitial ads; Cooking Mode and step guides remain completely interruption-free.
- **Low-Density Native Feed Ads (When Enabled)**: Free-tier feeds show theme-matched `SleraNativeAdCard` units only after the 3rd recipe (`>= 4` items) and every 6 recipes thereafter (max 3 per feed), plus a compact native card below recipe detail ingredients (`Ad-free` for Plus/Pro).
- **Opt-In Rewarded Slera Sparks (`admobssvcallback`, When Enabled)**: Signed-in Free users can choose `EarnAiCreditsAdButton` (`+1` rollover bonus Spark per verified ad, capped at `2`/day UTC and `15`/month UTC via Google ECDSA SSV).

**Action Spark Schedule (`AiCreditPolicy` & `functions/src/config.js`):**
- `recipe_translation`: `0` Sparks (always free)
- `recipe_text_import`, `recipe_web_import`, `receipt_ocr`, `recipe_adaptation`, `recipe_price_estimate`, `pantry_meal_suggestion`, `cooking_voice_help`, `taste_rescue_ai`: `1` Spark
- `recipe_video_import`: `3` Sparks

---

## 5. Monetization Lifecycle & Billing Sync

`[Status: Implemented]`

- RevenueCat SDK (`purchases_flutter`) + server-side `revenuecatwebhook` (`functions/src/billing.js`) handle Google Play RTDN and App Store Server Notifications V2 lifecycle events (`INITIAL_PURCHASE`, `RENEWAL`, `CANCELLATION`, `BILLING_ISSUE`, `EXPIRATION`, `REFUND`, and consumable `NON_RENEWING_PURCHASE` credit packs) idempotently, with `subscriptionExpiresAtMillis` enforcement across backend and client.
- Validate free-to-Plus/Pro conversion, consumable pack purchases, and Day-30 household retention before introducing creator monetization or B2B plans.

---

## 6. Document Navigation

- [Master README](../README.md)
- [Master Roadmap: Current Phases vs. Future Goals](./MASTER_ROADMAP.md)
- [Master Rights & Legal Policy](./MASTER_RIGHTS_RISK.md)
- [Technical Architecture](../technical/TECH_ARCHITECTURE.md)
- [Technical Security Rules](../technical/TECH_SECURITY_RULES.md)
