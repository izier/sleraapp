# BUMBU

> Your kitchen, understood.

BUMBU is a consumer kitchen companion for planning, shopping, cooking, and learning from everyday food decisions. It connects recipes, pantry inventory, shopping lists, guided cooking, household collaboration, regional prices, and AI assistance into one continuous kitchen loop.

This file describes BUMBU as a brand, an app, a service, and a company. Active engineering status, audits, and implementation plans live separately in `bumbu_context.md`.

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

BUMBU is the feeling of a kitchen that remembers.

The brand should feel calm, capable, useful, and local. It should not feel like a cold productivity tool or a flashy AI gimmick. BUMBU belongs beside real cooking: rice cookers, half-used onions, family preferences, budget choices, substitutions, forgotten pantry items, and the small decisions that happen before dinner.

### Brand Promise

BUMBU helps people turn what they have into what they can cook.

### Brand Personality

| Trait | Meaning |
| --- | --- |
| Practical | BUMBU solves real kitchen problems before chasing novelty. |
| Warm | It feels like help from someone who understands everyday cooking. |
| Honest | It shows uncertainty instead of pretending every AI guess is correct. |
| Local | It respects regional ingredients, local prices, local product names, and household habits. |
| Calm | It reduces cooking anxiety instead of adding more decisions. |

### Brand Language

BUMBU should speak in clear, helpful language:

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

BUMBU as an app is the daily kitchen surface. It should answer the questions people ask before, during, and after cooking:

| User Question | BUMBU App Answer |
| --- | --- |
| What can I cook? | Pantry-aware recipe recommendations and saved recipes. |
| What do I already have? | Household pantry with quantity, confidence, and expiration awareness. |
| What do I need to buy? | Recipe-driven shopping lists and receipt review. |
| How do I cook this? | Guided cooking mode with steps, timers, checklists, and recovery. |
| What changed after cooking? | Pantry deduction review, leftovers, history, and future recommendations. |
| Is this safe for me? | Allergy, dietary, food prohibition, and personalization warnings. |
| Can my household share this? | Shared pantry, shared shopping, shared plans, and pooled AI credits. |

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

| Surface | Purpose |
| --- | --- |
| Home | Shows what to cook next, with reasons. |
| Recipes | Create, import, save, adapt, translate, and browse recipes. |
| Pantry | Track household ingredients, quantity, freshness, and uncertainty. |
| Shopping | Convert recipe gaps into grocery actions and pantry updates. |
| Cooking Mode | Guide cooking with timers, steps, checklists, and deduction review. |
| Profile | Identity, credits, rewards, personalization, household settings, and social identity. |
| Social | Shared recipes, follows, comments, ratings, messages, and activity. |

### App UX Principles

- Show why a recommendation appears.
- Make corrections one tap away.
- Review AI and OCR output before applying it.
- Never silently change pantry state when confidence is low.
- Keep cooking controls large, readable, and recoverable.
- Make partial failure visible without blocking the whole task.
- Explain AI credit costs before spending.
- Keep the user in control of household, pantry, and safety decisions.

## Service

BUMBU as a service is the trusted intelligence layer behind the app. It stores structured kitchen data, performs sensitive operations, protects privacy, and powers AI-assisted workflows.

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

The BUMBU service should be strict about trust boundaries:

- Clients can edit their own safe profile fields.
- Identity fields use trusted backend paths.
- Household membership changes use trusted backend paths.
- AI credit spends and refunds use backend ledgers.
- Public shared data is validated, anonymized, or aggregated.
- Contribution rewards start pending until validated.
- Firestore rules validate schemas, ownership, membership, types, and field limits.

## Company

BUMBU as a company is a consumer-first food intelligence company.

The company thesis:

Home cooking is fragmented. Recipes live in one place, pantry memory in another, shopping in another, cooking instructions in another, and local price knowledge often lives only in people's heads. BUMBU can become the connective layer between those moments.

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

The heart of BUMBU is a self-reinforcing loop:

| Step | User Action | BUMBU Intelligence |
| --- | --- | --- |
| 1. Capture | Import, create, save, or scan a recipe. | Parses structure, ingredients, media, timers, and tags. |
| 2. Understand | Compare the recipe with pantry and preferences. | Detects availability, uncertainty, warnings, and substitutions. |
| 3. Shop | Generate and manage missing ingredients. | Merges duplicates, estimates cost, and prepares pantry put-away. |
| 4. Cook | Follow guided cooking mode. | Runs timers, checklists, session recovery, and step focus. |
| 5. Learn | Review pantry deductions and leftovers. | Updates inventory, history, ratings, recommendations, and price knowledge. |

The loop creates compounding value. BUMBU gets better when people cook, not only when they browse.

## Product Pillars

### Recipe Intelligence

BUMBU turns recipes into usable cooking data:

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

AI should extract only what the evidence supports. If details are missing, BUMBU should ask for review instead of inventing.

### Pantry Intelligence

BUMBU treats pantry state as living knowledge:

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

BUMBU turns cooking intent into grocery action:

- Missing ingredient detection.
- Smart duplicate merging.
- Household shopping collaboration.
- Receipt OCR.
- Product-to-ingredient mapping.
- Bought-to-pantry sync.
- Regional price estimates.
- Put-away retry and review.

Shopping should feel like reconciliation. The user should know what BUMBU extracted, what it guessed, and what needs confirmation.

### Cooking Intelligence

BUMBU supports execution:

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

BUMBU adapts to people and households:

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

BUMBU can grow regional food knowledge through users:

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

BUMBU should track confidence for:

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

BUMBU handles sensitive behavior: household habits, food preferences, allergies, receipts, grocery patterns, and account data.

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

BUMBU's business model should align with practical kitchen value.

### Consumer Tiers

| Tier | Best For | Kitchen Sharing | AI Credits | Positioning |
| --- | --- | --- | --- | --- |
| Free | Solo users trying BUMBU | Private solo kitchen | Small monthly budget | Basic recipes, pantry, shopping, social, and cooking mode. |
| Plus | Solo cooks or couples | Shared kitchen up to 2 accounts | Larger pooled budget | The main paid plan for AI imports, receipt OCR, adaptation, translation, pantry automation, and price estimates. |
| Pro | Families or housemates | Larger household sharing | Highest pooled budget | More coordination, richer planning, deeper automation, and household-level value. |

### AI Credits

AI credits are a monthly usage budget for costly AI actions:

- Recipe import.
- Receipt OCR.
- Recipe adaptation.
- Recipe translation.
- Price estimation.
- Pantry-based meal suggestions.

Daily guardrails protect cost and abuse. Paid tiers can pool credits across household members.

### Bumbu Points

Bumbu Points are contribution rewards, not cash and not the same as AI credits.

Users can earn points for validated contributions:

- Mapping products to ingredients.
- Submitting regional prices from receipts.
- Correcting parsed recipe data.
- Adding useful barcode aliases.
- Reporting incorrect food data.

Points should start pending, then become accepted after validation. Future redemption can unlock bonus credits, short access perks, badges, or discounts.

### Future Commercial Line

B2B should be separate from consumer Pro.

Possible future product: BUMBU for Kitchens.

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

BUMBU can become a wider cooking ecosystem:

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

BUMBU succeeds when a user can open the app and quickly answer:

- What can I cook now?
- What should I use before it expires?
- What do I need to buy?
- How much might it cost?
- Is this safe for my household?
- How do I cook it without losing track?
- What changed in my kitchen after cooking?

The best version of BUMBU feels like a calm kitchen companion: it remembers, explains, suggests, and helps the user recover when real life is messy.
