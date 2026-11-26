# Slera — Master Product Vision & Consumer Kitchen Architecture

> **Last verified against code: 2026-11-26**  
> **Stage:** Pre-Release Consumer Development (B2C Beta — Not Yet Publicly Launched)  
> **Target Market:** International / Global-First (English & Indonesian supported; regional pricing & store exports adapt automatically)  
> **Product Direction:** Customer-First (B2C Home Kitchen Companion — Kitchen OS, Pantry Rescue & Personal Cook Log)  
>
> **Strategic Rule:** Prove single-player and household consumer kitchen retention (**Phase 1–2**) before activating creator video networks, messaging bots, B2B catering, or food-intelligence DaaS (**Future Goals**).

---

## 1. Core Kitchen Loop (Customer-First Phase 1)

`[Status: Implemented]`

Slera closes the daily international consumer loop between discovering food online and getting dinner on the table — without requiring receipt scans to populate the pantry or locking users into a closed recipe box:

```
┌──────────────────────────────────────────────────────────────────────┐
│                       1. BROWSE / CAPTURE                            │ [Status: Implemented]
│  Guest browse; deterministic Schema.org / Paprika / JSON (0 Sparks)  │
│  or AI video/text/unstructured web capture; 1-tap JSON/MD backup     │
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
│                       4. COOK GUIDED MODE & COOK LOG                 │ [Status: Implemented]
│  Step embeds, Metric/Imperial toggle, timers, repeat-cook notes      │
└──────────────────────────────────────────────────────────────────────┘
```

---

## 2. Active Consumer Personas (Phase 1–2)

`[Status: Implemented]`

1. **First-Time Visitor (Guest Mode)**: Browses public recipes, inspects ingredients and costs, and opens Guided Cook Mode immediately from Landing without mandatory sign-up (`guestModeProvider`). Prompted to sign in free when saving recipes, scanning receipts, or spending Slera Sparks.
2. **Solo Home Cook & Budget Planner (Free + 14-Day Plus Reverse Trial)**: Eligible new accounts automatically receive a no-credit-card **14-day Plus Reverse Trial** (`subscriptionStatus: "trialing"`, zero-grace revert to Free at expiry). On Free, cooks manage personal/imported recipes, 1-tap JSON/Markdown backups, Paprika imports (`0` Sparks), pantry staples, voice capture, and shopping lists with **`15` monthly Slera Sparks** (`5`/day guardrail, ad-supported when `feature_ads_enabled` is enabled), plus optional one-time rollover Spark packs.
3. **Serious Home Cook / Couple (Plus — *Generous / Unlimited Everyday AI*)**: Coordinates `2` accounts across `1` shared kitchen with **`120` pooled monthly Slera Sparks** (`25`/day fair-use guardrail), recipe adaptation, unlimited offline recipe cache, and ad-free cooking.
4. **Multi-Cook Household (Pro — *Generous / Unlimited Everyday AI*)**: Coordinates up to `6` accounts across `2` shared kitchens with **`300` pooled monthly Slera Sparks** (`50`/day fair-use guardrail) and priority support.

---

## 3. Core App Surfaces

### Active in Phase 1 (Customer-First Default)

`[Status: Implemented]`

| Surface | User Question Answered | Current Implementation Status |
| :--- | :--- | :--- |
| **Landing & Guest Entry** | *Can I try Slera before creating an account?* | `[Status: Implemented]` Interactive walkthrough + `"Browse as Guest"` CTA, 2-step first-run onboarding for new sign-ups (10-step full preferences preserved in Settings), server-granted 14-day Plus Reverse Trial on eligible new accounts, and Guest Kitchen preview |
| **Home Kitchen OS & Cook Log** | *What can I cook with what I have today?* | `[Status: Implemented]` Leads above social discovery with single-player Kitchen OS & Pantry Rescue (`HomeDailyFocusCard`, `HomePantryRescueStrip`, `HomeKitchenPulseStrip`, `HomeQuickActionBar`, Saved/Imported Recipes shelf), followed below by **"Your Cook Log & Friends' Plates"** + floating Search beside 4-tab nav |
| **AI Recipe Import & Portability** | *How do I bring recipes in and back them up?* | `[Status: Implemented]` Deterministic Schema.org / JSON-LD & microdata web import (`0` Sparks, zero Gemini calls, including CORS-blocked server `schemaOnly: true` via `scrapevideometadata`), deterministic Paprika (`.paprikarecipes` / `.paprikarecipe`) & Slera JSON backup imports (`0` Sparks, saved `private` by default), unstructured web/bulk text/photo parse (`1` Spark), video import (`2` Sparks), free translation (`0` Sparks), and 1-tap `.json` / `.md` library & single-recipe export |
| **Kitchen (Pantry & Shopping)** | *What do I have, and what do I need to buy?* | `[Status: Implemented]` 6 pantry inputs (2-step onboarding staples, 1-tap recipe ingredient stock toggle, free voice capture, paste/text batch, barcode, manual, optional 3-tier Camera/Gallery e-receipt OCR), personal-price-first costing & UK/EU/AU/US/CA/ID store export |
| **Guided Cooking Mode & Plates** | *How do I cook and remember what worked?* | `[Status: Implemented]` Ad-free step-by-step cook mode, step embeds, timers, voice help, Metric/Imperial toggle, Recipe Detail repeat-cook banner surfacing past `tweakNote`, `rating`, and cook count, & 5-second post-cook **`SharePlateSheet`** publishing a **Plate (`Sajian`)** |
| **Activity & Chat** | *How do I plan meals and share recipes?* | `[Status: Implemented]` Cooking calendar tab & scoped top-bar Household Chat specifically for sharing in-app recipes/lists without leaving Slera (not a general messenger; calls/ephemeral media parked outside build) |
| **Profile & Settings** | *How do I manage my cook log, Sparks, backups & plans?* | `[Status: Implemented]` 3-tab Profile (**`Recipes \| Plates \| Reposts`**), 2-tab Saved (**`Recipes \| Collections`**), 1-tap JSON/Markdown library backup export, guest sign-in CTA, Slera Sparks ledger, household invite sync, subscription paywall, Crashlytics & `support@slera.app` (`copyright@slera.app` DMCA workflow `[Status: Planned]`) |

### Parked / Feature-Gated Off in Phase 1 (Future Goals)

`[Status: Deferred — Feature-Gated]`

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

| Tier | Accounts / Kitchens | Monthly Slera Sparks | Daily Guardrail | Ads |
| :--- | :--- | :--- | :--- | :--- |
| **Free** | `1` account / `1` kitchen | `15` (not pooled) | `5` | Enabled (when `feature_ads_enabled = true`) |
| **Slera Plus** (*Generous / Unlimited Everyday AI*) | `2` accounts / `1` kitchen | `120` (pooled) | `25` | Ad-free |
| **Slera Pro** (*Generous / Unlimited Everyday AI*) | `6` accounts / `2` kitchens | `300` (pooled) | `50` | Ad-free |

**14-Day Plus Reverse Trial (`onUserCreatedGrantReverseTrial` & `claimreversetrial` in `functions/src/billing.js`, `functions/src/config.js`, [`../../remote_config.json`](../../remote_config.json)):**
- Toggled via `feature_reverse_trial_enabled` (`true` by default) and `reverse_trial_days` (`14` by default).
- Grants eligible new accounts `subscriptionTier: "plus"`, `subscriptionStatus: "trialing"`, `subscriptionProvider: "reverse_trial"`, `subscriptionProductId: "slera_reverse_trial_14d"`, `subscriptionExpiresAtMillis: now + 14d` using only client-immutable whitelisted `users/{uid}` fields (plus `users_public/{uid}.subscriptionTier: "plus"`).
- Enforces anti-abuse idempotency markers in `billing_events/` (`reverse_trial_uid_${uid}` and `reverse_trial_email_${sha256(email.trim().toLowerCase())}`), skipping email markers on empty/anonymous accounts and never overwriting an active paid RevenueCat/store subscription.
- Reverts cleanly to `"free"` at `now >= subscriptionExpiresAtMillis` with **zero grace buffer** for `trialing` unless an active paid RevenueCat subscription is present.

**Rollover Consumable Top-Up Packs (`AiCreditPolicy` & `functions/src/config.js`, Firestore `ai_credit_accounts`):**
- `slera_credits_25`: `+25` rollover bonus Sparks
- `slera_credits_75`: `+75` rollover bonus Sparks
- Store / RevenueCat SKU IDs (`IAP_SLERA_PLUS_*`, `IAP_SLERA_PRO_*`, `IAP_SLERA_CREDITS_*`) remain configurable via environment variables and [`../../remote_config.json`](../../remote_config.json).

**Non-Disruptive Ad-Funded Sparks & Native Discovery (`AdService`, `SleraNativeAdCard`, `EarnAiCreditsAdButton`, `functions/src/ad_rewards.js`):**
- **Pre-Release Ads Kill-Switch**: `feature_ads_enabled` defaults to `"false"` in [`../../remote_config.json`](../../remote_config.json) pre-launch so live native/rewarded ad units stay collapsed cleanly until store IDs and AdMob IDs are provisioned.
- **Ad-Free Kitchen Execution**: Zero mid-cook or post-cook interstitial ads; Cooking Mode and step guides remain completely interruption-free.
- **Low-Density Native Feed Ads (When Enabled)**: Free-tier feeds show theme-matched `SleraNativeAdCard` units only after the 3rd recipe (`>= 4` items) and every 6 recipes thereafter (max 3 per feed), plus a compact native card below recipe detail ingredients (`Ad-free` for Plus/Pro).
- **Opt-In Rewarded Slera Sparks (`admobssvcallback`, When Enabled)**: Signed-in Free users can choose `EarnAiCreditsAdButton` (`+1` rollover bonus Spark per verified ad, capped at `2`/day UTC and `15`/month UTC via Google ECDSA SSV).

**Action Spark Schedule (`AiCreditPolicy` & `functions/src/config.js`):**
- `0` Sparks (Always Free — Zero Gemini Calls): `recipe_translation`, deterministic Schema.org / JSON-LD & microdata web imports (client-side or server `scrapevideometadata` with `schemaOnly: true`), manual recipe creation, Paprika (`.paprikarecipes` / `.paprikarecipe`) & Slera JSON backup imports, and 1-tap JSON/Markdown library exports.
- `1` Spark: `recipe_text_import` (including unstructured bulk recipe text batches), `recipe_web_import` (unstructured LLM fallback), `receipt_ocr`, `recipe_adaptation`, `recipe_price_estimate`, `pantry_meal_suggestion`, `cooking_voice_help`, `taste_rescue_ai`.
- `2` Sparks: `recipe_video_import` (lowered from `3`).

---

## 5. Monetization Lifecycle & Billing Sync

`[Status: Implemented]`

- RevenueCat SDK (`purchases_flutter`) + server-side `revenuecatwebhook` (`functions/src/billing.js`) handle Google Play RTDN and App Store Server Notifications V2 lifecycle events (`INITIAL_PURCHASE`, `RENEWAL`, `CANCELLATION`, `BILLING_ISSUE`, `EXPIRATION`, `REFUND`, and consumable `NON_RENEWING_PURCHASE` credit packs) idempotently, with `subscriptionExpiresAtMillis` enforcement across backend and client.
- Server-granted 14-day Plus Reverse Trial (`onUserCreatedGrantReverseTrial` + `claimreversetrial`) seamlessly upgrades to `"active"` RevenueCat entitlements upon purchase without overwriting active paid subscriptions.
- Validate Reverse Trial-to-Plus/Pro conversion, consumable pack purchases, and Day-30 household retention before introducing creator monetization or B2B plans.

---

## 6. Document Navigation

- [Master README](../README.md)
- [Master Roadmap: Current Phases vs. Future Goals](./MASTER_ROADMAP.md)
- [Master Rights & Legal Policy](./MASTER_RIGHTS_RISK.md)
- [Technical Architecture](../technical/TECH_ARCHITECTURE.md)
- [Technical Security Rules](../technical/TECH_SECURITY_RULES.md)
