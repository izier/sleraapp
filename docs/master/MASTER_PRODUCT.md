# Slera Master Product Specification & Product Vision

> **Last verified against code: 2026-08-06**  
> **Target Audience: Product Manager, Founders, Stakeholders**

---

## 1. Executive Summary & Strategic Wedge

[Status: Implemented]

Slera is **the execution and utility layer for food content**, not an open social video platform.

Mainstream social platforms (TikTok, Instagram, YouTube) excel at top-of-funnel content discovery. Slera complements them by capturing the high-intent moment when a user decides:

> **"See a food video anywhere → make it reliable, personalized, shoppable, and cookable."**

Slera avoids fighting mainstream social media apps on their home ground (endless video scrolling or generic content feeds). Instead, it acts as the kitchen execution engine that turns passive media consumption into active cooking success.

```
       ┌────────────────────────────────────────────────────────┐
       │                       CAPTURE                          │ [Status: Implemented]
       │  Import shared links, scan recipes, record native Bites│
       └───────────────────────────┬────────────────────────────┘
                                   │
                                   ▼
       ┌────────────────────────────────────────────────────────┐
       │                      UNDERSTAND                        │ [Status: Implemented]
       │ Compare with household pantry, dietary & health rules  │
       └───────────────────────────┬────────────────────────────┘
                                   │
                                   ▼
       ┌────────────────────────────────────────────────────────┐
       │                        SHOP                            │ [Status: Implemented]
       │   Consolidate gaps, estimate costs & scan receipts     │
       └───────────────────────────┬────────────────────────────┘
                                   │
                                   ▼
       ┌────────────────────────────────────────────────────────┐
       │                        COOK                            │ [Status: Implemented]
       │ Step guidance, timers, checklists & session recovery   │
       └───────────────────────────┬────────────────────────────┘
                                   │
                                   ▼
       ┌────────────────────────────────────────────────────────┐
       │                        LEARN                           │ [Status: Implemented]
       │ Leftovers, pantry deduction, price & rating updates    │
       └────────────────────────────────────────────────────────┘
```

---

## 2. Brand Personality & Language

[Status: Implemented]

Slera is the feeling of a kitchen that remembers. The brand is intelligent, calm, local, practical, and honest.

| Trait | Meaning | Brand Language Example |
| --- | --- | --- |
| **Practical** | Solves daily kitchen friction before adding novel features. | *"You have 4 of 6 ingredients for this dish."* |
| **Warm** | Helpful, supportive guidance from a seasoned kitchen companion. | *"Use your spinach soon — expiring in 2 days."* |
| **Honest** | Explicitly shows uncertainty instead of presenting AI guesses as fact. | *"We extracted this quantity with 70% confidence. Please review."* |
| **Local** | Respects regional ingredients, local prices, and dialect unit aliases. | *"Prices estimated using Surabaya regional averages."* |
| **Calm** | Minimizes decision fatigue during meal prep. | *"This recipe contains peanuts, matching your kitchen allergy setting."* |

> [!IMPORTANT]
> **Forbidden Jargon**: Slera strictly avoids vague marketing buzzwords like *"Magically revolutionize your culinary journey"* or *"Autonomous AI chef"*. AI output must remain explainable, evidence-first, and user-reversible.

---

## 3. Target User Personas

[Status: Implemented]

1. **Curious Solo Cook / Student**: Budget-conscious solo cook seeking quick URL imports, automated single-portion grocery lists, and simple hands-free cooking mode.
2. **Couples & Starter Households**: Shared responsibilities with real-time synchronized pantry state, collaborative shopping lists, and joint AI budgets.
3. **Multi-Cook Families**: High-volume households managing pooled credit budgets, multi-kitchen setups, strict allergy rules, and meal prep scaling.
4. **Culinary Creators & Home Chefs**: Cooks publishing structured, tested recipe "Bites" with verifiable outcome signals (cooked count, pantry match rate, save-to-cook ratio).

---

## 4. Main App Surfaces & Capabilities

| Surface | Primary User Goal | Slera Core Utility | Status |
| --- | --- | --- | --- |
| **Home** | *What can I cook right now?* | Displays pantry-matched recipes, expiring ingredients, and quick actions. | `[Status: Implemented]` |
| **Recipes** | *How do I save, adapt, or translate recipes?* | AI link import, structured recipe extraction, scaling, translation, custom tags. | `[Status: Implemented]` |
| **Pantry** | *What ingredients do I have in stock?* | Household inventory tracking with quantity, unit, confidence score, and expiry dates. | `[Status: Implemented]` |
| **Shopping** | *What do I need to buy & how much will it cost?* | Automatic ingredient gap extraction, duplicate merging, receipt put-away, price estimates. | `[Status: Implemented]` |
| **Cooking Mode**| *How do I cook without losing my place?* | Step guidance, video syncing, interactive timers, checklists, session recovery, leftover logging. | `[Status: Implemented]` |
| **Social / Creator Bites**| *What tested recipes are creators cooking?* | A prototype video upload/feed exists, but public Creator Bites require P0 security, moderation, and outcome metrics. | `[Status: Planned — blocked by P0]` |
| **Profile & Settings**| *How do I manage household & AI credits?* | AI credit allocation, household permissions, dietary/allergy guardrails, contribution ledger. | `[Status: Implemented]` |

---

## 5. Consumer Tiers & Monetization Strategy

[Status: Implemented]

Slera's business model aligns with practical utility. Core kitchen memory (saving recipes, guided cooking mode, basic pantry tracking, free translation) remains free forever to build daily trust. Subscription tiers unlock pooled household coordination and higher AI credit quotas.

### Subscription Tiers

| Dimension | Free Tier | Plus Tier (Couples) | Pro Tier (Families) |
| --- | --- | --- | --- |
| **Primary Scope** | Solo cook, student | Couple / 2 accounts | Multi-cook family / up to 6 accounts |
| **Monthly AI Credits** | **10 credits** | **180 credits** (Pooled) | **600 credits** (Pooled) |
| **Daily Guardrail** | 3 credits / day | 20 credits / day | 50 credits / day |
| **Kitchen Scope** | 1 private kitchen | 1 shared kitchen | Up to 2 shared kitchens |
| **Guided Cooking & Timers** | Included | Included | Included |
| **Recipe Translation** | **Free** | **Free** | **Free** |

### Ad & Monetization Rules

[Status: Planned]

- **No Generic In-Feed Video Ads**: Third-party video ads (such as hardcoded brand banners) are removed from the early retention feed.
- **Affiliate Grocery Handoffs**: Monetization focuses on subscription upgrades, affiliate grocery handoffs (direct cart checkout integration), and premium creator tooling once high weekly cooking retention is proven.

---

## 6. Document Navigation

- [Master README](../README.md)
- [Master Roadmap & P0 Safety Gate](./MASTER_ROADMAP.md)
- [Master Rights & Legal Policy](./MASTER_RIGHTS_RISK.md)
- [Technical Architecture](../technical/TECH_ARCHITECTURE.md)
- [Technical Security Rules](../technical/TECH_SECURITY_RULES.md)
