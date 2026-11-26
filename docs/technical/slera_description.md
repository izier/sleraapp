# slera

> **Last verified against code: 2026-11-26**  
> See it. Cook it. (Lihat. Masak.)

SLERA is a **pre-release, international-first consumer kitchen companion** for planning, shopping, cooking, and organizing everyday food decisions. It connects recipes, pantry inventory, shopping lists, guided cooking, scoped household recipe-sharing chat, and AI assistance into one continuous kitchen loop.

This file describes SLERA as a brand, an app, a service, and a company. Active roadmaps and engineering rules live in [`MASTER_ROADMAP.md`](../master/MASTER_ROADMAP.md) and [`AI_CONTEXT.md`](../AI_CONTEXT.md).

## At A Glance

| Dimension | Description |
| --- | --- |
| Brand | A warm, practical kitchen intelligence brand that helps people cook with confidence. |
| App | A Flutter mobile kitchen companion for recipes, pantry, shopping, cooking mode, household sharing, and food discovery. |
| Service | A Firebase and AI-backed food data service that powers parsing, personalization, regional prices, credits, rewards, notifications, and trusted backend operations. |
| Company | A consumer-first food technology company building the operating layer between home kitchens, groceries, recipes, and local food knowledge. |
| North star | Help people cook better with less effort. |

## Table Of Contents

- [Brand](#brand)
- [App](#app)
- [Service](#service)
- [Company](#company)
- [Core Product Loop](#core-product-loop)
- [Product Pillars](#product-pillars)
- [Intelligence Model](#intelligence-model)
- [Trust, Privacy, And Safety](#trust-privacy-and-safety)
- [Business Model](#business-model)
- [Future Ecosystem](#future-ecosystem)

## Brand

SLERA is the feeling of a kitchen that remembers.

The brand should feel calm, capable, useful, and local. It should not feel like a cold productivity tool or a flashy AI gimmick. SLERA belongs beside real cooking: rice cookers, half-used onions, family preferences, budget choices, substitutions, forgotten pantry items, and the small decisions that happen before dinner.

### Brand Promise

slera helps people turn what they see into what they can cook: "See it. Cook it." (Lihat. Masak.)

### Brand Personality

| Trait | Meaning |
| --- | --- |
| Practical | SLERA solves real kitchen problems before chasing novelty. |
| Warm | It feels like help from someone who understands everyday cooking. |
| Honest | It shows uncertainty instead of pretending every AI guess is correct. |
| Local | It respects regional ingredients, local prices, local product names, and household habits. |
| Calm | It reduces cooking anxiety instead of adding more decisions. |

### Brand Language

SLERA should speak in clear, helpful language:

- "You have most of this."
- "Use this soon."
- "We are not sure about this ingredient."
- "Review before adding to pantry."
- "This may conflict with your allergy settings."
- "These prices are estimates for your region."

It should avoid vague AI language like:

- "Magically optimize your food journey."
- "Autonomous kitchen intelligence."
- "Fully automated cooking decisions."

The brand is intelligent, but the user stays in control.

## App

SLERA as an app is the daily kitchen surface. It should answer the questions people ask before, during, and after cooking:

| User Question | SLERA App Answer |
| --- | --- |
| What can I cook? | Pantry-aware recipe recommendations and saved recipes. |
| What do I already have? | Household pantry with quantity, confidence, and expiration awareness. |
| What do I need to buy? | Recipe-driven shopping lists and receipt review. |
| How do I cook this? | Guided cooking mode with steps, timers, checklists, and recovery. |
| What changed after cooking? | Pantry deduction review, leftovers, history, and future recommendations. |
| Is this safe for me? | Allergy, dietary, food prohibition, and personalization warnings. |
| Can my household share this? | Shared pantry, shared shopping, scoped Home top-bar chat for recipe sharing, and pooled Slera Sparks. |

### App Experience

```mermaid
flowchart LR
    A["Capture recipe"] --> B["Parse and structure"]
    B --> C["Compare with pantry"]
    C --> D["Generate shopping list"]
    D --> E["Cook step by step"]
    E --> F["Review pantry changes"]
    F --> G["Learn for next time"]
    G --> C
```

### Main App Surfaces

`[Status: Implemented]`

> **Pre-Release B2C Navigation & Scope:** Bottom navigation uses a clean 4-tab `FloatingNavBar` (**Home**, **Kitchen**, **Activity**, **Profile**) with an iOS-style floating **Search** button beside it and **Household Chat** in the Home top bar (scoped strictly to sharing in-app recipes and lists). Landing includes **Guest Mode** (`Browse as Guest`). Home leads with **Kitchen OS & Pantry Rescue** (`HomeDailyFocusCard`, `HomePantryRescueStrip`, `HomeKitchenPulseStrip`, `HomeQuickActionBar`, and Saved/Imported Recipes shelf) above **"Your Cook Log & Friends' Plates"**. Experimental `Bites` feeds, live WebRTC calls, Market Radar, WhatsApp forwarder pairing, and B2B catering quotes stay disabled behind `false` feature flags until B2C retention is proven.

| Surface | Purpose |
| :--- | :--- |
| Home | Leads with single-player Kitchen OS, Pantry Rescue, and Saved/Imported Recipes above **"Your Cook Log & Friends' Plates"** and top-bar Household Chat. |
| Recipes & Search | Create, capture (deterministic Schema.org `0`-Spark web import, `.paprikarecipes`/JSON `0`-Spark import, unstructured text/web `1`-Spark parse, video `2`-Spark parse with TikTok/IG/YouTube official embeds), adapt, translate (`0` Sparks), and export (`.json` / `.md` `0` Sparks). |
| Pantry (Multi-Input) | Fill inventory effortlessly via onboarding starter staples, free voice capture, quick paste/text batch, barcode scan, manual entry, or optional 3-tier receipt OCR. |
| Shopping | Convert recipe gaps into region-aware store searches or 1-tap full clipboard copy. |
| Cooking Mode | Ad-free guided cooking with step video embeds, Metric/Imperial toggle, timers, checklists, repeat-cook `tweakNote`/rating banner on Recipe Detail, and deduction review. |
| Profile | Identity, Slera Sparks ledger, 14-day Reverse Trial / subscription status, 1-tap JSON/Markdown library backup export, rewards, personalization, household settings, and subscription paywall. |
| Activity & Chat | Shared meal planning calendar and scoped top-bar chat for in-app recipe/list sharing. |

### App UX Principles

- Show why a recommendation appears.
- Make corrections one tap away.
- Review AI and OCR output before applying it.
- Never silently change pantry state when confidence is low.
- Keep cooking controls large, readable, and recoverable.
- Make partial failure visible without blocking the whole task.
- Explain Slera Sparks costs before spending.
- Keep the user in control of household, pantry, and safety decisions.

## Service

SLERA as a service is the trusted intelligence layer behind the app. It stores structured kitchen data, performs sensitive operations, protects privacy, and powers AI-assisted workflows.

### Service Responsibilities

| Responsibility | What It Powers |
| --- | --- |
| Authentication and identity | Email, username, OAuth, username reservation, public profiles. |
| Household data | Shared pantry, shopping, plans, member limits, and pooled account behavior. |
| Recipe intelligence | Parsing, indexing, adaptation, translation, source preservation, search. |
| Pantry intelligence | Ingredient IDs, confidence, expiration, quantity updates, event history. |
| Shopping intelligence | Missing ingredients, item merging, receipt OCR, put-away flows, regional prices. |
| Cooking intelligence | Active sessions, timers, pantry deduction review, undo, leftovers, history. |
| AI credits | Monthly budgets, daily guardrails, pooled spending, refunds, and ledgers. |
| Rewards | Pending contribution events, accepted points, trust levels, redemption paths. |
| Notifications | Cooking timers, pantry reminders, social messages, system events. |
| Safety and privacy | Firestore rules, backend-only writes, public/private data separation. |

### Technical Shape

| Layer | Current Direction |
| --- | --- |
| Client | Flutter mobile app with Riverpod state management. |
| Auth | Firebase Authentication with email, username lookup, Google, and Apple sign-in. |
| Database | Cloud Firestore for users, households, recipes, pantry, shopping, credits, rewards, and social data. |
| Storage | Firebase Storage for user-uploaded media. |
| Backend | Cloud Functions for trusted identity, credits, household membership, aggregation, and notifications. |
| AI | Gemini-backed parsing, receipt OCR, recipe adaptation, translation, and price estimation. |
| Protection | Firebase App Check and Firestore Security Rules. |

### Service Contract

The SLERA service should be strict about trust boundaries:

- Clients can edit their own safe profile fields.
- Identity fields use trusted backend paths.
- Household membership changes use trusted backend paths.
- AI credit spends and refunds use backend ledgers.
- Public shared data is validated, anonymized, or aggregated.
- Contribution rewards start pending until validated.
- Firestore rules validate schemas, ownership, membership, types, and field limits.

## Company

SLERA as a company is a consumer-first food intelligence company.

The company thesis:

Home cooking is fragmented. Recipes live in one place, pantry memory in another, shopping in another, cooking instructions in another, and local price knowledge often lives only in people's heads. SLERA can become the connective layer between those moments.

### Company Mission

Help households cook better, waste less, shop smarter, and learn from everyday food behavior.

### Strategic Advantages

| Advantage | Why It Matters |
| --- | --- |
| Closed kitchen loop | Each action improves the next recommendation, shopping list, and pantry state. |
| Local food data | Regional ingredient names, products, prices, and substitutions become defensible knowledge. |
| Trust-first AI | Users review uncertain AI output instead of being forced to accept it. |
| Household graph | Pantry, shopping, and cooking are naturally collaborative. |
| Consumer-first path | The app can grow from real household usage before expanding into commercial tools. |

### Company Values

- Respect the real kitchen.
- Keep users in control.
- Protect private household data.
- Make AI explainable and reversible.
- Build local food intelligence with community validation.
- Prefer useful workflows over novelty.

## Core Product Loop

The heart of SLERA is a self-reinforcing loop:

| Step | User Action | SLERA Intelligence |
| --- | --- | --- |
| 1. Capture | Import, create, save, or scan a recipe. | Parses structure, ingredients, media, timers, and tags. |
| 2. Understand | Compare the recipe with pantry and preferences. | Detects availability, uncertainty, warnings, and substitutions. |
| 3. Shop | Generate and manage missing ingredients. | Merges duplicates, estimates cost, and prepares pantry put-away. |
| 4. Cook | Follow guided cooking mode. | Runs timers, checklists, session recovery, and step focus. |
| 5. Learn | Review pantry deductions and leftovers. | Updates inventory, history, ratings, recommendations, and price knowledge. |

The loop creates compounding value. SLERA gets better when people cook, not only when they browse.

## Product Pillars

### Recipe Intelligence

SLERA turns recipes into usable cooking data:

- Manual recipe creation.
- Raw text import.
- Web recipe extraction.
- Structured ingredients and steps.
- Step timers.
- Serving scaling.
- Media and source preservation.
- Search fields and tags.
- Recipe adaptation.
- Recipe translation.
- Saved and planned recipes.
- Public, private, and draft visibility.

AI should extract only what the evidence supports. If details are missing, SLERA should ask for review instead of inventing.

### Pantry Intelligence

SLERA treats pantry state as living knowledge:

- Ingredient identity.
- Quantity and unit.
- Expiration and freshness.
- Confidence and uncertainty.
- Product mappings.
- Household ownership.
- Corrections and history.
- Transaction-safe updates.

The pantry should admit uncertainty. A real kitchen is full of partial amounts, vague units, substitutions, and forgotten items.

### Shopping Intelligence

SLERA turns cooking intent into grocery action:

- Missing ingredient detection.
- Smart duplicate merging.
- Household shopping collaboration.
- Receipt OCR.
- Product-to-ingredient mapping.
- Bought-to-pantry sync.
- Regional price estimates.
- Put-away retry and review.

Shopping should feel like reconciliation. The user should know what SLERA extracted, what it guessed, and what needs confirmation.

### Cooking Intelligence

SLERA supports execution:

- Guided steps.
- Large touch-friendly controls.
- Timers and local alarms.
- Active session restore.
- Ingredient checklists.
- Pantry deduction review.
- Undo paths.
- Leftovers.
- Cooking history.

Cooking mode should reduce cognitive load while protecting pantry accuracy.

### Personalization

SLERA adapts to people and households:

- Allergies.
- Food prohibitions.
- Dietary preferences.
- Cuisine preferences.
- Budget sensitivity.
- Appliance availability.
- Household size.
- Local region.

Personalization should be explainable. Users should see why something is recommended, warned, hidden, or marked uncertain.

### Community Food Data

SLERA can grow regional food knowledge through users:

- Local ingredient aliases.
- Branded product mappings.
- Barcode aliases.
- Receipt-derived price observations.
- Accepted recipe corrections.
- Reports and moderation signals.
- Trust levels and contribution rewards.

Community knowledge should be validated before it becomes canonical.

## Intelligence Model

### Data That Learns

| Signal | Future Value |
| --- | --- |
| Recipe imports | Better parsing, tags, cuisine, and ingredient normalization. |
| Pantry corrections | Better product and ingredient matching. |
| Shopping behavior | Better missing-item and staple predictions. |
| Receipt scans | Better regional prices and product aliases. |
| Cooking completion | Better pantry deduction and recommendation accuracy. |
| Leftovers | Better meal planning and waste reduction. |
| Ratings and saves | Better discovery and trusted social signals. |
| Reports | Better moderation and quality control. |

### Confidence Over Certainty

SLERA should track confidence for:

- Ingredient identity.
- Quantity.
- Unit conversion.
- Pantry freshness.
- Product mapping.
- AI extraction.
- Price estimate.
- Recommendation fit.

When confidence is low, the product should show review controls instead of pretending the result is final.

## Trust, Privacy, And Safety

SLERA handles sensitive behavior: household habits, food preferences, allergies, receipts, grocery patterns, and account data.

### Privacy Principles

- Private household data stays private.
- Public profiles never expose private email addresses.
- Username lookup uses backend-controlled paths.
- Shared food intelligence avoids unnecessary raw user IDs.
- Regional price data should be aggregated and anonymized.
- Account deletion should remove or anonymize user-owned data reliably.
- Reports and moderation data should be validated and protected.

### AI Safety Principles

- Evidence first.
- No unsupported recipe invention.
- Preserve IDs, timers, media, units, and source fields unless the user requests a change.
- Show uncertainty.
- Let the user approve impactful changes.
- Treat allergy and dietary warnings as safety-critical UI.

## Business Model

SLERA's business model should align with practical kitchen value, not artificial lock-in. The free product should be useful enough to build trust in the kitchen loop; paid tiers should unlock higher-intensity AI, household coordination, and convenience for people who cook with SLERA regularly.

The model has four monetization layers:

| Layer | Role |
| --- | --- |
| Consumer subscription | The main recurring revenue stream for AI budgets, household sharing, and advanced companion workflows. |
| AI credits | A transparent usage budget for costly generative actions, with guardrails and refunds when generation produces no usable result. |
| Contribution rewards | Slera Points encourage users to improve ingredient, product, recipe, and regional price data without confusing rewards with cash. |
| Future commercial product | A separate SLERA for Kitchens line can serve restaurants and food businesses later, without bloating consumer Pro. |

### Tier Philosophy

The user tier system should be easy to understand:

- Free is for trust and habit formation.
- Plus is for the serious home cook or couple.
- Pro is for households that coordinate together.
- Credits meter expensive AI work; core kitchen memory and translation should not feel held hostage.
- Paid value should come from saving time, reducing repeated review, sharing kitchen context, and giving better local intelligence.
- SLERA should avoid dark patterns: users should see what costs credits before spending, what is pooled, and what remains available if they downgrade.

### Consumer Tiers

`[Status: Implemented]`

The app models three consumer tiers: Free (plus an automatic no-card **14-day Plus Reverse Trial** on eligible new accounts), Plus (*Generous / Unlimited Everyday AI*), and Pro (*Generous / Unlimited Everyday AI*).

| Tier | Primary User | Household Scope | Slera Sparks Budget | Core Promise |
| --- | --- | --- | --- | --- |
| Free | Curious solo cook, student, new user, light planner. | One private kitchen account. | Starter monthly allowance with daily guardrail: `15` monthly Slera Sparks, `5`/day limit, 1 account, 1 kitchen, not pooled (+ opt-in rewarded ads `+1` Spark, max `2`/day & `15`/month; eligible new sign-ups start with a 14-day Plus Reverse Trial). | Try the complete kitchen loop without lock-in: save recipes, import deterministic Schema.org URLs & Paprika archives free (`0` Sparks), export full JSON/Markdown backups (`0` Sparks), track pantry basics (free voice capture & staples), cook ad-free with repeat-cook notes, translate free, and spend Sparks on heavy AI. |
| Plus | Regular home cook, couple, budget-conscious household starter. | Shared kitchen for up to two accounts. | Pooled monthly allowance (**Generous / Unlimited Everyday AI**): `120` monthly Slera Sparks, `25`/day guardrail, 2 accounts, 1 kitchen, pooled, ad-free. | Make SLERA a weekly habit: generous everyday AI imports, receipt OCR, recipe adaptation, price estimates, pantry suggestions, unlimited offline cache, and shared kitchen Spark usage. |
| Pro | Family, housemates, multi-cook household, power user. | Larger household sharing and multiple kitchen contexts. | Highest pooled consumer allowance (**Generous / Unlimited Everyday AI**): `300` monthly Slera Sparks, `50`/day guardrail, 6 accounts, 2 kitchens, pooled, ad-free. | Coordinate the whole household: shared pantry responsibility, more planning depth, more automation, richer history, and abundant Sparks capacity for frequent multi-cook workflows. |

### Tier Boundary

SLERA should keep the boundary between tiers practical:

| Capability Area | Free | Plus | Pro |
| --- | --- | --- | --- |
| Recipe saving, manual recipes, basic cooking mode | Included | Included | Included |
| Pantry and shopping basics | Included | Included | Included |
| Public recipe browsing and community discovery | Included with sensible limits | Included | Included |
| AI recipe import, receipt OCR, adaptation, price estimation | Limited by small credit allowance | Frequent use through pooled credits | Heavy household use through larger pooled credits |
| Recipe translation | Free | Free | Free |
| Household sharing | Private solo kitchen | Couple or two-account kitchen | Family or housemate kitchen |
| Meal planning and activity history | Basic personal history | Shared planning and household history | Deeper household coordination and multiple kitchen contexts |
| Regional price intelligence | Basic estimates when available | More frequent estimates and saved price reuse | Richer household-level budgeting and repeated price workflows |
| Support and recovery | Standard self-serve | Priority issue routing later | Highest consumer support priority later |

### Upgrade Triggers

Users should upgrade when SLERA is already helping them:

| Trigger | Likely Tier |
| --- | --- |
| "I import recipes every week and want less manual cleanup." | Plus |
| "My partner and I share shopping and pantry decisions." | Plus |
| "We scan receipts and rely on price estimates for budgeting." | Plus |
| "My family needs shared pantry, meal plans, and more AI capacity." | Pro |
| "We have multiple cooks, repeated shopping loops, or more than one kitchen context." | Pro |
| "I only need saved recipes, occasional AI, and basic cooking support." | Free |

### What Should Stay Free

Free should remain a real product, not only a trial:

- Manual recipe creation.
- Saved recipes and public browsing.
- Basic pantry and shopping list workflows.
- Guided cooking mode.
- Basic personalization and safety warnings.
- Limited monthly AI credits.
- Contribution earning paths.

This matters because SLERA needs kitchen trust before subscription pressure. A user who trusts Free is more likely to upgrade when household sharing, receipt OCR, price estimates, or frequent AI imports become part of daily life.

### Slera Sparks (AI Allowance) & 14-Day Reverse Trial

`[Status: Implemented]`

Slera Sparks are a monthly usage budget for costly AI actions (backed by the `ai_credit_accounts` Firestore ledger). They should be visible, explainable, and reversible when possible. Recipe translation, deterministic Schema.org/JSON-LD web imports (including CORS-blocked server `schemaOnly: true` checks via `scrapevideometadata`), deterministic Paprika/JSON imports, 1-tap JSON/Markdown backups, and voice pantry entry are intentionally free (`0` Sparks) so core kitchen memory never feels held hostage behind an upgrade wall.

- Deterministic Schema.org / JSON-LD web import (`0` Sparks, zero Gemini calls).
- Paprika (`.paprikarecipes` / `.paprikarecipe`) & Slera JSON import (`0` Sparks, saved `private` by default) and 1-tap `.json` / `.md` backup export (`0` Sparks).
- Unstructured web import, raw/bulk text import, photo scan, receipt OCR, adaptation, price estimation, pantry chef, voice cook help, and taste rescue (`1` Spark).
- Video recipe import (`2` Sparks, lowered from `3`).
- Translation (`0` Sparks).

Daily guardrails (`5` Free / `25` Plus / `50` Pro) protect cost and abuse. Paid tiers pool Slera Sparks across household members so a shared kitchen feels like one account of cooking context instead of separate silos.

Eligible new accounts also receive a **server-granted 14-day Plus Reverse Trial** (`onUserCreatedGrantReverseTrial` + idempotent `claimreversetrial`, toggled via `feature_reverse_trial_enabled` and `reverse_trial_days: 14` in `functions/src/config.js` and [`../../remote_config.json`](../../remote_config.json)) using client-immutable `users/{uid}` fields (`subscriptionStatus: "trialing"`, `subscriptionProvider: "reverse_trial"`, `subscriptionProductId: "slera_reverse_trial_14d"`), normalized-email SHA-256 & UID anti-abuse markers in `billing_events/` (skipped on empty/anonymous emails; never overwriting active paid RevenueCat/store subscriptions), and zero-grace reversion to `free` at `now >= subscriptionExpiresAtMillis`.

Sparks design principles:

- Show the Spark cost before spending (auto-confirm 1-Spark actions on paid tiers or balance `> 3`).
- Check deterministic Schema.org / cached results before charging or calling Gemini.
- Refund automatically when generation returns no usable result.
- Keep translation (`0` Sparks), deterministic Schema.org (`0` Sparks), Paprika/JSON import & backup (`0` Sparks), and on-device receipt regex (`0` Sparks) free.
- Never spend Sparks silently for safety-critical warnings.
- Let rollover Spark packs (`+25` / `+75`) and opt-in rewarded ads grant bonus Sparks without changing subscription tier.

### Slera Points

Slera Points are contribution rewards, not cash and not the same as AI credits. They support the food knowledge graph by rewarding validation work.

Users can earn points for validated contributions:

- Mapping products to ingredients.
- Submitting regional prices from receipts.
- Correcting parsed recipe data.
- Adding useful barcode aliases.
- Reporting incorrect food data.

Points should start pending, then become accepted after validation. Future redemption can unlock bonus credits, short access perks, badges, contributor status, or discounts.

Points should not create pressure to share private household data. Good contribution paths use sanitized, user-approved observations: ingredient aliases, product mappings, barcode aliases, regional price observations, and recipe corrections.

### Pricing Posture

The description should not hardcode store prices until billing products are configured. Pricing should be localized by market and tuned after observing:

- AI cost per active user.
- Household sharing conversion.
- Receipt OCR and recipe import frequency.
- Regional willingness to pay.
- Retention difference between solo, couple, and household use.
- Contribution quality and moderation cost.

The strategic posture is:

- Free builds trust and data quality.
- Plus converts regular solo/couple usage.
- Pro captures household coordination value.
- Slera Points reduce data-acquisition cost while rewarding helpful users.
- B2B stays separate until consumer workflows and data quality are proven.

### Future Commercial Line

> **Current Phase Status:** Deferred / Future Goal (`FeatureFlags.enableB2BCatering = false`).

B2B should be separate from consumer Pro. Pro is still a household plan, not a restaurant plan.

Possible future product: SLERA for Kitchens.

Potential customers:

- Restaurants.
- Cafes.
- Caterers.
- Ghost kitchens.
- Cooking classes.
- Meal-prep sellers.

Potential capabilities:

- Batch recipe scaling.
- Menu costing.
- Supplier price tracking.
- Prep lists.
- Staff roles.
- Multi-location inventory.
- Procurement planning.
- Export and reporting.

This should wait until the consumer loop and data foundation are mature.

## Future Ecosystem

SLERA can become a wider cooking ecosystem:

```mermaid
flowchart TD
    A["Consumer kitchen app"] --> B["Regional ingredient graph"]
    A --> C["Household pantry and shopping"]
    A --> D["Guided cooking history"]
    B --> E["Price intelligence"]
    C --> E
    D --> F["Recommendation engine"]
    E --> F
    F --> A
    B --> G["Future B2B tools"]
```

### Long-Term Direction

- Recipes become structured, adaptable, and safety-aware.
- Pantry becomes an uncertainty-aware source of truth.
- Shopping becomes the bridge between planned meals and real groceries.
- Cooking becomes an execution flow that updates the whole system.
- Regional price intelligence improves budget planning.
- Community contributions improve local ingredient and product knowledge.
- Households coordinate through shared state.
- B2B grows later from proven consumer data and workflows.

## Product North Star

SLERA succeeds when a user can open the app and quickly answer:

- What can I cook now?
- What should I use before it expires?
- What do I need to buy?
- How much might it cost?
- Is this safe for my household?
- How do I cook it without losing track?
- What changed in my kitchen after cooking?

The best version of SLERA feels like a calm kitchen companion: it remembers, explains, suggests, and helps the user recover when real life is messy.
