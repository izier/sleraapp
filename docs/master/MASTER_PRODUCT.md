# Slera — Master Product Vision & Consumer Kitchen Architecture

> **Product Direction:** Customer-First (B2C Home Kitchen Companion)
>
> **Strategic Rule:** Prove single-player and household consumer kitchen retention (**Phase 1–2**) before activating creator video networks, messaging bots, B2B catering, or food-intelligence DaaS (**Future Goals**).

---

## 1. Core Kitchen Loop (Customer-First Phase 1)

`[Status: Implemented]`

Slera closes the daily consumer loop between discovering food and getting dinner on the table:

```
┌──────────────────────────────────────────────────────────────────────┐
│                       1. BROWSE / CAPTURE                            │ [Status: Implemented]
│  Explore public recipes as Guest; sign in free to import text/links  │
└──────────────────────────────────┬───────────────────────────────────┘
                                   ▼
┌──────────────────────────────────────────────────────────────────────┐
│                       2. UNDERSTAND & MATCH                          │ [Status: Implemented]
│  Match ingredients against Pantry stock; free recipe translation     │
└──────────────────────────────────┬───────────────────────────────────┘
                                   ▼
┌──────────────────────────────────────────────────────────────────────┐
│                       3. SHOP & BUDGET                               │ [Status: Implemented]
│  Consolidate missing gaps into shopping lists & local price baseline │
└──────────────────────────────────┬───────────────────────────────────┘
                                   ▼
┌──────────────────────────────────────────────────────────────────────┐
│                       4. COOK GUIDED MODE                            │ [Status: Implemented]
│  Step-by-step cook mode, parallel timers, voice help, pantry deduct  │
└──────────────────────────────────────────────────────────────────────┘
```

---

## 2. Active Consumer Personas (Phase 1–2)

`[Status: Implemented]`

1. **First-Time Visitor (Guest Mode)**: Browses public recipes, inspects ingredients and costs, and opens Guided Cook Mode immediately from Landing without mandatory sign-up (`guestModeProvider`). Prompted to sign in free when saving recipes, scanning receipts, or spending AI credits.
2. **Solo Home Cook & Budget Planner (Free)**: Manages personal recipes, pantry staples, shopping lists, and tests AI imports/receipt OCR using a monthly starter allowance (`10` credits/month, `3`/day guardrail, ad-supported).
3. **Serious Home Cook / Couple (Plus)**: Coordinates 2 accounts across 1 shared kitchen with `180` pooled monthly AI credits, `20`/day guardrail, recipe adaptation, voice item capture, unlimited offline recipe cache, and ad-free cooking.
4. **Multi-Cook Household (Pro)**: Coordinates up to `6` accounts across `2` shared kitchens with `600` pooled monthly AI credits, `50`/day guardrail, and priority support.

---

## 3. Core App Surfaces

### Active in Phase 1 (Customer-First Default)

| Surface | User Question Answered | Current Implementation Status |
| :--- | :--- | :--- |
| **Landing & Guest Entry** | *Can I try Slera before creating an account?* | `[Status: Implemented]` Interactive walkthrough + `"Browse as Guest"` CTA |
| **Home Discovery** | *What can I cook right now?* | `[Status: Implemented]` Public recipe feed + pantry readiness filter |
| **AI Recipe Import** | *How do I save recipes from links or text?* | `[Status: Implemented]` URL/text parser + translation (`0` credits) |
| **Kitchen (Pantry & Shopping)** | *What do I have, and what do I need to buy?* | `[Status: Implemented]` Probabilistic pantry, barcode/receipt OCR, consolidated shopping list |
| **Guided Cooking Mode** | *How do I cook without losing my place?* | `[Status: Implemented]` Step-by-step view, timers, TTS/voice help |
| **Activity & Chat** | *How do I plan meals and share recipes?* | `[Status: Implemented]` Cooking calendar & basic kitchen chat (calls/ephemeral media gated off) |
| **Profile & Settings** | *How do I manage household, credits, and plans?* | `[Status: Implemented]` Guest sign-in CTA, AI credits ledger, household sync, subscription paywall |

### Deferred / Feature-Gated Off in Phase 1 (Future Goals)

| Surface | Flag / Gate | Target Phase |
| :--- | :--- | :--- |
| **Bites Video Feed & Creator Uploads** | `feature_bites_video_feed = false`, `feature_bites_upload = false` | Phase 2–3 (`Future Goal`) |
| **Live Video / Audio Calls in Chat** | `FeatureFlags.enableChatCalls = false`, `feature_live_*_calling = false` | Phase 3 (`Future Goal`) |
| **Market Radar & Multi-Store Optimization** | `feature_market_radar_trends = false`, `feature_basket_optimization = false`, `feature_store_price_comparison = false` | Phase 2–3 (`Future Goal`) |
| **WhatsApp / Telegram Receipt Forwarder** | `FeatureFlags.enableMessagingReceiptForwarder = false` (`receipt_webhook.js` stub only) | Phase 3 (`Future Goal`) |
| **B2B Catering Quotations & HPP Tools** | `FeatureFlags.enableB2BCatering = false` | Phase 4 (`Future Goal`) |

---

## 4. Consumer Monetization & AI Credit Model

`[Status: Implemented]`

| Tier | Accounts / Kitchens | Monthly AI Credits | Daily Guardrail | Ads |
| :--- | :--- | :--- | :--- | :--- |
| **Free** | `1` account / `1` kitchen | `10` (not pooled) | `3` | Enabled |
| **Slera Plus** | `2` accounts / `1` kitchen | `180` (pooled) | `20` | Ad-free |
| **Slera Pro** | `6` accounts / `2` kitchens | `600` (pooled) | `50` | Ad-free |

**Action Credit Schedule (`AiCreditPolicy` & `functions/src/config.js`):**
- `recipe_translation`: `0` credits (always free)
- `recipe_text_import`, `recipe_web_import`, `receipt_ocr`, `recipe_adaptation`, `recipe_price_estimate`, `pantry_meal_suggestion`: `1` credit
- `recipe_video_import`: `3` credits

---

## 5. Pending Monetization & Funnel Hardening

`[Status: Planned]`

- Add Google Play Real-Time Developer Notifications (RTDN) and App Store Server Notifications V2 webhooks to `functions/src/billing.js` (replacing on-demand legacy Apple `verifyReceipt` checks alone).
- Validate free-to-Plus conversion and Day-30 household retention before introducing creator monetization or B2B plans.

---

## 6. Document Navigation

- [Master README](../README.md)
- [Master Roadmap: Current Phases vs. Future Goals](./MASTER_ROADMAP.md)
- [Master Rights & Legal Policy](./MASTER_RIGHTS_RISK.md)
- [Technical Architecture](../technical/TECH_ARCHITECTURE.md)
- [Technical Security Rules](../technical/TECH_SECURITY_RULES.md)
