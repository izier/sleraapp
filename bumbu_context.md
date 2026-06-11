# BUMBU Context - Full-Codebase Audit And Current Plan

Last updated: 2026-06-11, Asia/Jakarta.

This file is the active working context for the next BUMBU implementation pass. It replaces the older device-testing plan with the latest full-codebase audit findings, targeted bug risks, and a current implementation plan.

Execution note for this update: the user asked not to change app/rules code in this turn. Only this context file was intentionally updated. The next implementation turn may change code and Firestore rules, but rules changes must be backed by emulator tests first.

## 2026-06-11 Full-Codebase Audit Update

Scope of this audit: `bumbu_description.md` was read as the product source of truth, the `lib` tree was reviewed beyond the outline/file list, and `firestore.rules`, `firestore.indexes.json`, AI prompt `.txt` files, and the privacy policy text were inspected. No app code, rules, prompt, function, localization, test, or policy files were intentionally changed in this turn; only this context file was updated.

Progress status from the current codebase:

- The product direction in `bumbu_description.md` still matches the app being built: BUMBU should be a calm kitchen companion and cooking ecosystem that understands recipes, pantry state, shopping gaps, cooking guidance, price context, household learning, and trust.
- The June 6 implementation work is visible across the codebase: automatic parser import, generated price sidecars/fallbacks, free recipe translation, improved cooking voice commands, compact price provenance copy, and the reworked recipe variation model all have corresponding app, rules, and test files.
- Step 3 remains the most important validation debt because the previous context says runtime validation was blocked by escalation limits. Treat generated parser price persistence as implemented but not fully closed until focused Flutter tests, rules tests, analyzer, and device smoke are rerun.
- The rules file is generally strict and validation-heavy, with clear user/household ownership checks and query-aware public recipe access. Any future rules relaxation still needs emulator coverage for both the allowed app action and cross-user/cross-household denial.

Bug risks found during the read-through:

- `RecipeRemoteDataSourceImpl.getRecipe` still contains a legacy embedded `_var_` variation path that casts `parent.variations[varKey]` to `RecipeModel`. If variation storage/deserialization returns a domain `Recipe` or map instead, this can throw at runtime and conflicts with the newer standalone personalized recipe model.
- Search and public recipe discovery still do substantial client-side filtering after limited Firestore queries. With `limit(60)` or fallback limits, strong matching recipes may never reach the local relevance/allergy/personalization filters.
- The shopping product mapping sheet loads the full `ingredients` collection before the user searches. This will get slower and more expensive as the ingredient graph grows.
- Activity history can create many per-item live note/rating lookups. Long histories should not require a stream per visible row.
- Active cooking sessions store large recipe snapshots, and cooking count reads currently depend on document counts rather than an aggregate. Very large imported recipes or heavy users can increase sync cost and Firestore document pressure.
- Parser/import, pantry, shopping, cooking, and activity flows still have many async edges where navigation, mounted context, or disposed providers need careful guarding. These are most likely to show up on slow networks or when users background the app mid-flow.
- There are many `print`/`debugPrint` calls across services and providers. Some are useful during development, but production behavior should move toward structured logging, Crashlytics breadcrumbs, and redacted diagnostics.
- Several domain/usecase/shared files are empty or commented legacy placeholders, while some older remote data sources still model paths differently from the active household/user data model. This increases the chance of future work wiring into stale abstractions.
- The privacy policy text contains mojibake apostrophe sequences in words such as Google and Children; this is not a runtime app bug, but it hurts trust and brand polish.
- `recipe_generated_price_sidecars` are public read-only. That matches the current generated fallback strategy, but the payload must remain sanitized because listable/generated cost metadata can become product-sensitive over time.

Performance improvements worth prioritizing:

- Replace full-collection ingredient/product lookup surfaces with indexed, paginated search and local recent/frequent caches.
- Move recipe search toward server/query-friendly indexes, pagination, and predictable ranking rather than local filtering after small public query windows.
- Denormalize or aggregate high-frequency counters and latest-note summaries for activity/cooking surfaces.
- Split the largest widgets/providers (`recipe_detail_page.dart`, `cooking_provider.dart`, `shopping_list_provider.dart`, `pantry_list_content.dart`, `activity_page.dart`, `recipe_parser_provider.dart`) around stable subcontrollers and widgets so rebuilds, tests, and regression fixes stay smaller.
- Add robust isolate/error handling for heavy parsing or transformation work before moving more CPU-heavy kitchen intelligence to background processing.
- Keep generated price sidecars and trusted regional/community price indexes clearly separated, cached, and currency/region aware.

UX and kitchen-companion improvements:

- Make every AI or inferred action explainable in small language: why BUMBU suggested it, what source it used, what changed, confidence, price currency/region, and how to undo.
- Turn ambiguous pantry, receipt, and voice additions into reviewable batches with stable ingredient IDs, quantity/unit normalization, and clear conflict resolution.
- Keep onboarding and personalization as progressive correction rather than a long questionnaire; let the app learn from pantry edits, shopping behavior, ratings, substitutions, and cooking completion.
- Treat price context as a companion feature, not just a label: show whether a number came from pantry purchase history, trusted local data, community/regional index, or AI national estimate.
- Make household behavior first-class: shared pantry ownership, shopping responsibility, cook history, and privacy scope should be visible without feeling administrative.
- Add device smoke scripts/checklists for the core loop: parse/import recipe, reopen generated prices, search public recipes, add pantry/shopping items by voice, cook hands-free, mark leftovers/depletion, and view activity history.

Brand, service, and ecosystem improvements:

- BUMBU should keep leaning into practical local trust: provenance, halal/allergen caution, Indonesian/English language quality, currency/region clarity, and no overconfident AI claims.
- The service layer should become a durable food knowledge graph: canonical ingredients, product identities, regional price intelligence, recipe normalization, household pantry memory, and user corrections feeding safer recommendations.
- Community and public recipe features need moderation, source attribution, duplicate/source merging, and transparent generated-vs-verified labeling before they become core brand surfaces.
- Trust documents, app copy, and support flows should be polished as carefully as the cooking UI. Broken encoding or vague privacy/AI language weakens the "Your kitchen, understood" promise.

## Product Direction

BUMBU is a consumer kitchen companion and cooking ecosystem, not a generic recipe app or a flashy AI wrapper.

The core loop remains:

1. Capture or create recipes.
2. Import trusted recipe and ingredient data into the database automatically.
3. Understand what the household already has.
4. Turn gaps into a shopping list.
5. Guide cooking hands-free.
6. Learn from leftovers, depletion, prices, ratings, and corrections.

The app should feel calm, local, useful, honest, and kitchen-native. It should show uncertainty, source, confidence, privacy scope, currency, and reversible actions. Overstrict rules or hidden AI flows are not useful if they break basic cooking and shopping tasks.

## Current Implementation Plan

### Step 1. Close Validation Debt For Generated Recipe Prices

Goal: make the parser-generated national price path trustworthy before building more cost features on top of it.

Tasks:

- Rerun focused price sidecar, recipe cost provider, parser import, and generated price fallback tests.
- Rerun Firestore rules coverage for read-only `recipe_generated_price_sidecars` and any related recipe/import collections.
- Rerun focused analyzer on the parser import, recipe cost, shopping price, and recipe detail surfaces.
- Device-smoke the full price loop: parse/import a recipe, reopen the app, open recipe detail, and confirm parser-region generated prices appear without a new AI spend.
- Confirm every generated price label includes region/currency/provenance and still falls behind pantry last-purchase and trusted regional/community price data.

Validation:

- Focused Flutter tests for recipe cost sidecars, parser import, shopping price estimates, and recipe detail cost fallback.
- `npm.cmd run check:rules` or the narrow relevant rules gate.
- Focused analyzer for the touched price/import/detail files.
- Real-device smoke for reopen-after-import generated prices.

Status: not started in this audit turn. The code appears implemented from the June 6 slice, but the previous context recorded blocked runtime validation, so this remains the first active implementation/validation step.

### Step 2. Stabilize The Recipe Variation Model

Goal: keep old variation routes from crashing while preserving the newer standalone personalized recipe model.

Tasks:

- Audit every route/source that can still produce embedded `_var_` recipe IDs.
- Remove or safely migrate the legacy `RecipeRemoteDataSourceImpl.getRecipe` embedded variation cast path.
- Add a compatibility path for old links that either redirects to the canonical standalone recipe or fails soft with a clear message.
- Ensure custom/personalized AI recipes remain user-owned standalone recipes with original recipe context.
- Ensure variation-derived recipes cannot generate further variations.

Validation:

- Unit tests for legacy `_var_` lookup compatibility and non-crashing behavior.
- Recipe adaptation provider tests for no variation-ception.
- Route/navigation tests for old variation IDs and new inspired recipe IDs.
- Device smoke for template chip reuse, custom personalized recipe creation, original recipe linkback, and user recipe list visibility.

Status: not started in this audit turn.

### Step 3. Scale Recipe, Ingredient, And Activity Queries

Goal: remove the highest-risk query patterns before the knowledge graph grows.

Tasks:

- Replace full `ingredients` collection reads in shopping/product mapping with indexed, paginated, searchable lookup.
- Move public recipe search/discovery toward indexed query windows and deterministic pagination instead of local filtering after small limits.
- Add provider-level caching or denormalized summaries for activity latest notes and rating snippets instead of per-row live streams.
- Add or confirm Firestore indexes before changing query shapes.
- Keep fallback UI useful when social/author/profile hydration fails.

Validation:

- Focused tests for ingredient lookup pagination/search.
- Search/discovery tests for duplicate suppression, pagination, and fallback behavior.
- Activity tests for latest-note rendering without one stream per visible row.
- Rules/index checks for any new query path.

Status: not started in this audit turn.

### Step 4. Harden Async, Logging, And Large-State Surfaces

Goal: reduce slow-network and background/resume bugs without broad cleanup churn.

Tasks:

- Review parser/import, pantry, shopping, cooking, activity, and notification flows for mounted/disposed/provider lifecycle gaps.
- Convert scattered `print`/`debugPrint` diagnostics into a small structured logging pattern with redaction and Crashlytics breadcrumbs where appropriate.
- Add error propagation and cleanup to isolate/background work before using it for heavier parsing or transformation.
- Reduce document growth pressure from active cooking snapshots and cooking counts where practical.
- Start extracting only the largest pages/providers when extraction improves testability or reduces visible risk.

Validation:

- Focused tests around cancellation, background/resume, and provider disposal where feasible.
- Analyzer on touched files.
- Device smoke on slow network/background-resume paths for parser import, shopping add, cooking session, and activity history.

Status: not started in this audit turn.

### Step 5. Deepen The Kitchen Companion Experience

Goal: make BUMBU feel trustworthy, local, and useful as a cooking ecosystem, not just a set of AI features.

Tasks:

- Add compact "why this" explanations for AI/inferred actions: source, confidence, pantry impact, price region/currency, and undo path.
- Make pantry, receipt, and voice additions reviewable as batches with stable ingredient IDs, quantity/unit normalization, and clear ambiguity handling.
- Treat household state as first-class: shared pantry ownership, shopping responsibility, privacy scope, and cooking history should be visible but calm.
- Polish public/community recipe trust signals: attribution, generated-vs-verified labels, moderation hooks, duplicate/source merging, and provenance.
- Fix trust-document polish issues such as the privacy policy mojibake before external testing.

Validation:

- Device smoke across the complete companion loop: parse/import, pantry match, shopping gap, cook hands-free, leftovers/depletion, activity history, and price provenance.
- Localization checks for English and Indonesian companion copy.
- UX review on real small-screen and kitchen-use scenarios.

Status: not started in this audit turn.

## Validation Rules For Next Code Pass

- Do not loosen Firestore rules without emulator tests that reproduce the failing app action and deny cross-user/cross-household abuse.
- Prefer focused tests for each fixed flow before broader `flutter test`.
- For Flutter/Dart commands, follow `AGENTS.md`: run important commands with `sandbox_permissions: "require_escalated"`, short justification, and narrow prefix rule.
- After any substantive implementation, update this context with what changed, what passed, and what remains.

## Deferred

- B2B/commercial kitchen features.
- Video-source parsing from YouTube/TikTok/Reels.
- Heavy Bumbu Points gamification.
- Broad visual redesigns unrelated to the current reliability failures.
- Cleanup-only refactors that do not reduce current user-visible risk.
