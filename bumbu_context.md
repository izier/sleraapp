# BUMBU Context - Current Development Baseline

Last updated: 2026-06-03, Asia/Jakarta.

This file is the working memory for continuing BUMBU development. It replaces the older long-form phase notes with a concise current baseline, latest audit findings, and the next implementation direction.

## Product Direction

BUMBU is a consumer kitchen companion, not a generic recipe app.

The core loop is:

1. Capture or create recipes.
2. Understand what the household already has.
3. Turn gaps into a shopping list.
4. Guide cooking.
5. Learn from leftovers, depletion, prices, ratings, and corrections.

The consumer kitchen loop stays first. B2B and commercial kitchens can be developed later after the consumer data model, reliability, pricing loop, and household collaboration are strong.

## Current Verified Status

Recent completed work:

- Phase 6A: Direct subcollection cutovers for saved recipes, cooking plans, active cooking sessions, parser jobs, adaptations, translations, blocked users, and shopping list items.
- Phase 6B: Pantry-aware home recommendations, missing-ingredient scoring, and profile-based warnings.
- Phase 6C: Shopping list subcollection model, regional price contribution path, price index aggregation, and related functions/rules deployment.
- Phase 6D: Cooking session resilience, cached active sessions, pantry deduction review/undo, leftovers, PiP controls, local timer alarms, and related rules deployment.
- Phase 6E first slice: Shared image optimization for recipe image upload and receipt OCR.
- Phase 6F Workstream A: Username identity correctness implemented and deployed. Username reservations are now authoritative, username profile edits go through a backend transaction, OAuth-created profiles reserve usernames, and rules block direct client username mutations.
- Phase 6F Workstream B first slice: Firestore rules hardening deployed for users updates, preferences, household meal plans, comments/replies/comment likes, recipe ratings, media, reports, histories, activities, chat rooms/messages, follows, collections, and deletion request docs.
- Phase 6F Workstream C first slice: Video-based parsing intentionally skipped for now while `scrapevideometadata` is preserved for future development. Recipe import is URL-only, and supported text/web pages use layered recipe evidence across JSON-LD, Next/Nuxt-style application JSON, schema microdata, common recipe containers, heading/list fallbacks, and relative image resolution.
- Phase 6F Workstream D first slice: Ingredient identity preservation started across recipe serialization, import reuse, adaptation/translation payloads and caches, shopping generation, cooking deductions, and price lookup. Root `.txt` prompt templates are the source of truth; the old prompt artifact was removed.
- Blocker fix slice: Parsed recipe import now uses a backend `importparsedrecipe` function path so source-imported recipes are written as public `sourceType: imported` recipes with `authorId: external_source`, not as requester-owned recipes. The parse sheet still preserves the requested flow: paste/open URL, parse, preview, then user taps import. Step image handling was tightened by trimming image URLs, filtering parser image URLs to HTTP(S), and avoiding duplicate web platform-view IDs. Email registration now pauses the auth bootstrap listener while the explicit username/profile transaction completes. Onboarding, verification, and auth copy were moved through localization, and profile AI credits now show visible Free/Plus/Pro plan options.

Latest known validation from Phase 6E:

- `flutter analyze lib test` passed.
- `dart analyze lib test` passed.
- Full `flutter test -r expanded` passed with 56 tests.
- Function lint passed during the Phase 6C deploy path.
- Firestore rules were deployed during Phase 6D.
- JSON/ARB parsing and `git diff --check` passed.

Latest Workstream A validation:

- Firestore default database checked with Firebase CLI: `(default)` is `STANDARD` / `FIRESTORE_NATIVE`.
- `flutter analyze lib test` passed.
- Full `flutter test -r expanded` passed with 61 tests.
- `npm.cmd --prefix functions run lint` passed.
- `firebase deploy --only firestore:rules --dry-run` compiled rules successfully.
- `git diff --check` passed.
- Workstream A was deployed to Firebase project `bumbu-351fc` on 2026-06-01: Firestore rules released, `resolveusername(asia-southeast2)` updated, and `updateusername(asia-southeast2)` created.
- Workstream B first-slice rules were deployed to Firebase project `bumbu-351fc` on 2026-06-01. The instance was still empty, so no production data migration/backfill was needed.
- Workstream C text/web extraction slice passed focused Dart analysis and focused extractor tests.
- Workstream C/D follow-up tightened recipe import to accept exactly one URL, preserved the future video parsing function surface, and started ingredient identity/prompt-contract hardening.
- Blocker fix validation on 2026-06-01: focused `dart analyze` passed for the touched parser/import, auth, personalization, media, profile, and localization files; `npm.cmd --prefix functions run lint` passed; focused `flutter test` passed 25 tests across parser URL input, recipe model serialization, shopping list behavior, and web extractor coverage; `git diff --check` passed for touched files.
- `importparsedrecipe(asia-southeast2)` was deployed to Firebase project `bumbu-351fc` on 2026-06-01, then redeployed with a backend source-URL duplicate check. The client uses `https://asia-southeast2-bumbu-351fc.cloudfunctions.net/importparsedrecipe`.

No data migration is needed because Firestore is empty.

Deployment note: parsed source imports now use the deployed backend-owned function. Firestore rules did not need to be loosened for this path.

## Latest Audit Scope

2026-06-01 audit reread:

- `bumbu_description.md`
- `bumbu_context.md`
- All 301 files under `lib`: 298 Dart files, 2 ARB localization files, and 1 l10n YAML file
- `firestore.rules`
- `firestore.indexes.json`
- Prompt templates: `recipe-parser.txt`, `receipt-parser.txt`, `recipe-adapter.txt`, `recipe-translator.txt`, `recipe-price-estimator.txt`
- Related Cloud Functions files: `functions/index.js`, `functions/price_intelligence.js`, `functions/package.json`

The audit found a solid consumer app foundation, but also several correctness, security, cost-control, and scale risks that should be handled before adding another major product surface.

## Current Product Progress Read

BUMBU is beyond outline/scaffold stage. The current app has real implementations for:

- Firebase auth, username reservations, public/private profile separation, onboarding, and personalization.
- Recipe creation, editing, image upload, social hydration, comments, ratings, saves, cooking plans, adaptation, translation, price estimates, and parser jobs.
- Pantry lines, pantry events, confidence fields, smart parser additions, expiry metadata, household scoping, and shopping put-away.
- Shopping list groups/items, generated recipe shopping lists, item mapping, price estimates, receipt OCR, shopping history, and regional price contribution flows.
- Cooking sessions, step progress, ingredient deductions, leftovers, undo/review, local timer alarms, active session persistence, and cooking history.
- Activity feeds, notifications, chat rooms, follows, blocked users, reward summaries, reports, and public profile discovery.
- Firebase Functions for username identity, AI credits, video metadata scraping, household membership, price intelligence, and contribution aggregation.

The codebase also still carries old clean-architecture placeholder files and unused service wrappers. They are mostly harmless at runtime, but they make audits harder and can mislead future work.

## Priority Bug Risks

P0 - Parsed recipe save/import ownership model was wrong.
Latest observed runtime error: `UPLOAD/CREATE ERROR: [cloud_firestore/permission-denied] Missing or insufficient permissions.` The deployed fix preserves the existing user flow: URL arrives from external intent or is pasted manually, BUMBU parses it, shows the parsed result, then the user taps import. The imported source recipe is created by a trusted backend path with `authorId: external_source`, so it is not authored by the requesting user and does not appear in the user's owned recipe list. Remaining work: add emulator/integration coverage for manual recipe create versus source import.

P0/P1 - `scrapevideometadata` is an expensive public function.
`functions/index.js` still exposes the handler with CORS, high memory, long timeout, and Gemini/video scraping work. The client no longer calls it from the main parser flow after the Workstream C text-web pivot, but the function is intentionally preserved because video parsing is still planned. It should be protected before wider testing because it remains the highest abuse/SSRF/cost-risk surface.

P1 - Firestore rules hardening still needs broader emulator tests.
Rules now have deployed validators for recipes, pantry lines, shopping items, parser jobs, adaptations, translations, notifications, AI credit docs, users updates, preferences, household meal plans, comments/replies, ratings, media, reports, histories, activities, chat rooms, follows, collections, and deletion request docs. The H2 price/history subset now has an executable rules-unit harness, but the broader allow/deny matrix still needs emulator coverage before public release.

P1 - Private user legacy counters still need product cleanup.
`validPrivateUserUpdate()` is now whitelist-based locally and blocks identity/plan/points mutation. The app still carries legacy client paths for `dailyAiUsage` reset/increment, even though the backend AI credit ledger is the stronger model. Remove the dead legacy methods and UI dependency before tightening that field further.

P1 - AI credit spending can be triggered too invisibly.
Recipe detail watches recipe cost state, and the recipe cost controller can automatically call the AI price-estimate spend path when local prices are missing. Because the provider is keyed by the full `Recipe` object, stream rebuilds or equivalent recipe instances may create new controller instances. AI costs should be explicit, previewed, and cached by stable keys such as recipe ID, servings, location, and ingredient version.

P1 - Parsed/adapted recipe ingredient identity can be lost.
The parser can extract `ingredientId`, but `RecipeModel.toMap()` only serializes that field when an ingredient is an `IngredientModel`. Parser, adaptation, and translation paths often create plain domain `Ingredient` objects, so saved/cache payloads can drop `ingredientId`. This weakens pantry matching, shopping generation, price intelligence, and cooking deductions even when the AI output was correct.

P1 - Public/comment/rating moderation surfaces are too trust-based.
Comment and rating writes rely mostly on user ownership. Text length, image count, schema, and moderation fields are not consistently constrained by rules. Reports are write-only to clients, which is good, but report payload shape still needs validation to prevent noisy/oversized data.

P1 - Client-generated global knowledge graph entries can drift in quality.
Recipe and pantry flows can create `/ingredients` documents from client-side heuristics. Rules limit shape, but not semantic quality. This is useful while Firestore is empty, but should move toward contribution queues, backend moderation, or canonical seed data before real user scale.

P2 - Shopping list mutations rewrite the whole item subcollection.
`_mutateItems` reads all current items, mutates in memory, then batch sets/deletes docs. This is okay for small lists, but it can overwrite concurrent changes and gets expensive as household lists grow. Use transactions for single-item edits and targeted batch writes for bulk operations.

P2 - Saved and planned recipe hydration has N+1 reads.
`cookingPlansProvider` and `savedRecipesProvider` stream user docs, then fetch each recipe and hydrate social state. This should move to denormalized recipe summaries or batched `whereIn` fetches.

P2 - Notification spam is possible for expiring pantry items.
`BumbuApp` listens to pantry changes and calls `checkExpiringItems` on each update. Without per-item/day suppression, the same expiring items can trigger repeated local notifications.

P2 - Cooking timer notifications can duplicate or arrive late.
Cooking alarms use `AndroidScheduleMode.inexactAllowWhileIdle`, while the foreground ticker can also show a local notification when a timer reaches zero. Users may see delayed alarms on aggressive battery modes or duplicate alerts when the app is foregrounded around the same moment.

P2 - Hard-coded Cloud Function URLs reduce environment flexibility.
Client code hard-codes `asia-southeast2-bumbu-351fc.cloudfunctions.net` for username resolution, AI credits, household membership, and video metadata scraping. Web extraction also relies on public proxy/video metadata endpoints. Move these to environment config or Remote Config before staging/prod separation.

P2 - Large monolithic files increase regression risk.
The biggest risk files are `recipe_detail_page.dart` at 3464 lines, `cooking_provider.dart` at 1461 lines, `shopping_list_tab_content.dart` at 1354 lines, `chat_room_page.dart` at 1185 lines, `pantry_list_content.dart` at 1149 lines, and `shopping_list_provider.dart` at 994 lines. They mix UI, data loading, mutation orchestration, and state recovery, making small changes harder to test safely.

P2 - Prompt contracts are uneven.
The recipe parser prompt is strong on fidelity, timers, media, and tag safety. Receipt parsing is weaker because the template lacks the fallback schema/example used in Dart. Adaptation and translation prompts should explicitly preserve IDs, timers, media fields, tags, visibility, and ingredient IDs.

P2 - Placeholder and legacy stubs create architectural confusion.
There are 28 empty Dart files in old domain/usecase/shared paths, plus unused services like `CompressionService`, `ImageService`, `VideoService`, `SearchService`, `IndexingService`, and generic Firebase service wrappers. They do not break runtime, but they slow audits and invite accidental imports.

P3 - Debug logs and mojibake comments remain.
Several debug `print`/`debugPrint` calls remain in app paths. Some old comments show encoding artifacts around checkmark/box-drawing text. This is low functional risk, but should be cleaned before release.

## Firestore Rules Audit

Security posture: moderate.

Strong areas:

- Private user subcollections are scoped to `isSelf(userId)`.
- Household pantry and shopping data checks membership.
- Recipe social aggregate fields are protected from direct author updates.
- AI credit account/period/ledger docs are read-only to clients and scoped by owner/member.
- Parser cache creates are hash constrained and immutable after create.
- Product and price contribution flows are write-once client contributions with backend aggregation.

Needs hardening:

- Add emulator rules tests for allowed and denied paths before public release.
- Add deeper list item validation where Firestore rules can support it, especially for IDs, image URL lists, recipe IDs, and user IDs.
- Consider stricter chat room update rules so unread counters and last-message metadata are backed by a corresponding message write.
- Remove legacy client `dailyAiUsage` writes, then make usage/account counters backend-only.
- Consider moving `/ingredients` and `/products_canonical` client creates to contribution collections once seed data exists.

## Cloud Functions Audit

Strong areas:

- Username reservation/update flows use backend transactions and align with the latest identity workstream.
- AI credit account and ledger concepts exist, and Firestore rules keep those docs read-only to clients.
- Price contribution aggregation and regional price indexes are backend-owned, which is the right direction for trust.

Needs hardening:

- Protect `scrapevideometadata` with App Check, Firebase Auth verification, and a server-side credit authorization check.
- Reject private/internal IPs and unsupported URL schemes before any server fetches user-provided URLs.
- Put strict duration, byte, redirect, and content-type limits around remote fetches/video downloads.
- Move function base URLs into environment configuration or Remote Config.
- Keep expensive AI work behind idempotent job IDs so retries do not double-spend credits.

## Prompt Audit

Recipe parser:

- Good fidelity rules.
- Good no-guessing tag policy.
- Good timer extraction instruction.
- Should require `ingredientId` preservation more explicitly for downstream pantry matching, and the app serializer must preserve it for plain domain ingredients.

Receipt parser:

- Good extraction intent.
- Add the explicit JSON schema from the Dart fallback prompt to the template.
- Require `price` to be line total, include receipt date consistently, and make category enum exact.

Recipe adapter:

- Needs stronger "preserve IDs and schema unless intentionally changed" language.
- Should preserve media, tags, timers, source fields, and visibility unless the goal requires changes.

Recipe translator:

- Good basic structure.
- Should say not to translate `ingredientId`, IDs, URLs, visibility, source fields, or numeric timer seconds.
- Fix mojibake in the template text around saute.

Price estimator:

- Good "exact requested quantity" rule.
- Should include a minimum/maximum confidence meaning and require empty/low-confidence behavior instead of confident guesses when market knowledge is weak.

Prompt source of truth:

- The root `.txt` prompt templates are the active source of truth. The older `ai-prompts-master.artifact.md` reference was removed to avoid prompt drift.

## Performance Opportunities

Highest leverage:

- Add cache-first recipe detail/profile providers so back navigation and repeated cards do not refetch.
- Denormalize saved/planned recipe summaries to avoid N+1 recipe reads.
- Batch profile lookups wherever lists show authors, followers, ratings, chat rooms, or notifications.
- Replace full shopping-list rewrites with targeted item-level writes.
- Add pagination or preview limits to comments, replies, ratings, chat search, followers, following, and public profile search.
- Replace full follower/following count snapshots with aggregate counters or count queries before social scale.
- Cache recipe price estimates by recipe/location/serving/ingredient revision and batch regional price-index reads.
- Keep image optimization, and add profiling on low-end Android for receipt OCR and recipe uploads.
- Move expensive local filtering/scoring off the hot build path for large lists.

## UX Opportunities

Kitchen companion UX should emphasize confidence, recovery, and speed:

- Show why a recipe is recommended: ready to cook, use soon, uncertain pantry, allergy/prohibition warning, or price fit.
- Give one-tap correction when pantry matching is wrong.
- Show AI credit cost before spending credits, especially for video scrape, recipe price estimate, parsing, adaptation, and translation.
- Make offline and partial failures visible without blocking the main task.
- Add notification dedupe for pantry expiry and cooking reminders.
- Make shopping put-away failures actionable with retry and "keep checked" states.
- Make receipt OCR review feel like reconciliation, not blind import.
- Improve hands-free cooking with larger next-step controls, timer summaries, and voice later.
- Keep AI features transparent: what was extracted, what was guessed, and what needs user confirmation.

## Ecosystem Opportunities

Consumer-first ecosystem:

- Meal planning should connect pantry urgency, leftovers, shopping burden, budget, and household assignments.
- Regional pricing should graduate from simple estimates to confidence-scored local price bands.
- Pantry should track uncertainty as a first-class state, not only quantity.
- Shopping should become a bridge between meals and pantry, including substitutions and reusable staples.
- Cooking completion should update pantry, leftovers, cook history, ratings, and future recommendations.
- Social should remain supportive and practical: shared recipes, trusted reviews, follows, chat, and household collaboration.
- Brand trust should be explicit in-product: clear confidence labels, source labels, correction history, privacy boundaries, and gentle recovery when AI is unsure.
- BUMBU Points should reward useful corrections and price/pantry contributions, but backend moderation and trust levels should gate impact on canonical data.

Parked for later:

- B2B/commercial kitchen workflows.
- Vendor/store dashboards.
- Restaurant inventory and procurement flows.
- Advanced creator monetization.

## Phase 6F Implementation Plan

Goal: harden the consumer kitchen loop before new product surfaces. B2B stays parked.

## Blocking Regression Plan Before Continuing

Do not continue Workstreams E/F/G or broaden product surfaces until these app regressions are resolved and verified.

Blocker 1: Parsed recipe save and import flow.

- Preserve the current UX loop: user submits exactly one URL, parser processes it, parse sheet shows the parsed result, then the user taps import.
- Imported parsed recipes should be regular recipe documents, but not requester-owned. They should carry source attribution fields and an unclaimed/source-imported ownership state. The requester may be recorded separately as importer/creator of the import action if needed, but not as recipe author.
- The imported recipe must not appear in user-owned recipe lists, which should continue to mean `authorId == currentUserId`.
- The imported recipe may appear in relevant non-owned surfaces such as imported/saved/history/source-library views if those views are intentionally added, but do not fold it into "My recipes" as authored content.
- Fix the permission-denied error by adding the correct source-import write path. Prefer a trusted backend/import service for creating non-requester-owned recipe docs; do not broadly allow clients to create arbitrary recipes with someone else's `authorId`.
- Keep normal manual recipe creation unchanged: user-authored manual recipes still require `authorId == request.auth.uid`.
- Add rules/emulator tests for both paths: manual recipe create requires requester ownership, while parsed source import can create an imported/unclaimed regular recipe only through the approved import path.
- Keep a retry-import action if import persistence fails after parsing, and do not spend AI credits again for the same parsed evidence.

Blocker 2: Parsed step images.

- Verify whether missing step images are lost during extraction, AI parsing, `_recipeFromResult()`, `RecipeModel.toMap()`, cache writes, or parse-sheet rendering.
- Normalize all extracted image URLs to absolute URLs before prompt evidence and before model construction.
- Render per-step `imageUrls` in the parse sheet with the same resilient `RecipeImage` path used by recipe detail/editor.
- If step-level images are unavailable, gracefully fall back to recipe-level supporting images without implying the image belongs to a specific step.
- Add fixtures covering JSON-LD images, lazy-loaded page images, relative step/process images, and AI output with `steps[].imageUrls`.

Blocker 3: Onboarding and personalization localization.

- Audit onboarding/personalization UI for raw strings and hard-coded option labels.
- Store canonical option IDs in user data, but localize all displayed labels/descriptions through ARB.
- Add English and Indonesian copy for dietary preferences, prohibitions, cuisine preferences, region/currency/store habits, budget goals, and empty/error states.
- Add lightweight widget/provider tests or ARB key checks so new options cannot ship without localization.

Blocker 4: Email registration flow.

- Define the expected email flow: create Firebase Auth user, send verification email, reserve username/profile via backend transaction, create `users/{uid}` and `users_public/{uid}`, initialize household/default preferences/AI credits if required, then route to verification waiting.
- Make the flow recoverable: if profile creation/reservation fails after Auth user creation, show a retry path and avoid leaving the user in a half-created state.
- Verify rules allow the intended first-write profile bootstrap and block client mutation of protected identity fields after creation.
- Add tests for email sign-up success, duplicate username/email, weak password, verification resend, sign-in before verification, and profile bootstrap retry.

Blocker 5: Available plan options.

- Add a plan/options surface before advanced monetization UX: Free plus future paid tiers as configured products, with current plan, included AI credits, household/member limits, and renewal/reset behavior.
- Use design tokens and localization for all plan labels, feature rows, empty states, and unavailable/payment-coming-soon states.
- Keep plan display read-only or disabled until billing is actually implemented, but make current limits visible so AI credit and household restrictions feel explainable.
- Back the plan UI with a single local/Remote Config model so plan names, limits, and feature rows do not become scattered literals.

Verification gate for these blockers:

- Focused Dart analysis on touched app/rules test files.
- Firestore rules emulator coverage for imported recipe create and profile bootstrap.
- Focused Flutter tests for parser import state, URL-only parser input, recipe model serialization, onboarding localization mapping, email auth state transitions, and plan option rendering.
- Manual smoke on an empty Firebase instance: register with email, complete/observe verification flow, parse a supported recipe URL, import it, confirm the resulting recipe is a regular recipe document but not requester-owned, confirm it does not appear in the user-owned recipe list, and verify step images/plan options/localized onboarding in English and Indonesian.

Latest blocker resolution notes on 2026-06-01:

- Import error root cause: the parse sheet imported through the backend correctly, then still tried to delete `parsed_cache/{hash}` from the client. Firestore rules intentionally allow parsed cache reads/creates only and deny updates/deletes, so this produced `RecipeParserController: Cache delete failed: [cloud_firestore/permission-denied]`. The client cache delete path was removed; parsed cache remains immutable from clients.
- Home/search permission root cause: recipe feed/search hydration used a broad likes collection-group query. The rules contain several `likes` subcollections and authorize recipe likes through `recipes/{recipeId}/likes/{userId}`, so the collection-group query can be rejected even when the visible recipe query itself is valid. Hydration now reads the signed-in user's like docs directly under each parent recipe, matching existing rules.
- Imported parsed recipes still use the backend import function and remain regular public recipe docs with source/import attribution, not requester-owned authored recipes.
- No Firestore rules or index deployment is required for this specific fix; the app moved back onto paths already permitted by the deployed rules.
- Validation: focused Dart analysis passed for parser, home, search, and recipe provider files; diff whitespace check passed. Focused Flutter test invocations for recipe social hydration and parser provider timed out in this local session before reporting assertions, so emulator/manual smoke remains required.

Workstream A: Identity correctness. Completed locally and deployed on 2026-06-01.

- Make `usernames/{username}` the authoritative username reservation index.
- Add a trusted backend username update endpoint that transactionally updates `usernames`, `users/{uid}`, and `users_public/{uid}`.
- Route profile username edits through the backend endpoint and keep direct client profile updates limited to non-identity fields.
- Reserve usernames for OAuth-created profiles, not only email/password registrations.
- Tighten rules so clients cannot directly mutate username identity fields after creation.
- Add focused tests for username normalization/validation and run Dart, function lint, and rules verification where available.

Workstream B: Firestore rules hardening.

- Add validators for remaining weak client-writable collections: users updates, preferences, comments/replies, ratings, media, reports, chat rooms, follows, collections, histories, activities, meal plans, and deletion requests.
- Add emulator coverage for allowed/denied paths before expanding those surfaces.
- Keep client-writable global knowledge graph creates constrained until canonical seed data or contribution moderation exists.

Status: first rules slice deployed on 2026-06-01 while Firebase Auth/Firestore data were still empty. Emulator and manual smoke coverage are still required before broad release.

Workstream C: Function and AI cost boundaries.

- Lock down `scrapevideometadata` with App Check, Firebase Auth, URL safety checks, fetch limits, idempotent job IDs, and server-side credit authorization.
- Make every AI spend explicit in the UX before it happens.
- Cache expensive AI outputs by stable keys and prevent retries/rebuilds from double-spending credits.
- Move hard-coded Cloud Function URLs and prompt/config identifiers toward environment config or Remote Config.
- Text/web extraction pivot: main parser accepts exactly one URL, skips video-only URLs without spending credits, and reports unsupported links through localization. Non-video recipe links use local layered extraction across JSON-LD, app-state JSON, microdata, recipe-region text, and heading/list fallbacks.

Workstream D: Ingredient identity and prompt contracts.

- Preserve `ingredientId` through parser, recipe save, adaptation cache, translation cache, shopping generation, cooking deduction, and price estimation.
- Tighten prompt templates so IDs, media, timers, visibility, source fields, and schema are preserved unless intentionally changed.
- Add fixture tests for parser, receipt, adaptation, translation, and price JSON handling.

Status: first identity/prompt slice started. Domain `Ingredient.ingredientId` now serializes through `RecipeModel.toMap()`, import reuse keeps ingredient IDs, translation/adaptation payloads include identity/media/source fields, translation caches preserve ingredient IDs and step media/timers, and shopping/cooking/price lookups prefer canonical ingredient IDs before falling back to display-name slugs. Root prompt templates were tightened and the stale artifact was removed.

Workstream E: Read performance and caching.

- Add cache-first recipe detail and public profile providers.
- Batch or denormalize saved/planned recipe hydration to remove N+1 reads.
- Batch profile lookups in followers, ratings, chat rooms, notifications, and recipe cards.
- Add pagination or preview limits to comments, replies, ratings, profile search, chat search, followers, and following.
- Add aggregate counters or count-query usage for social counts.

Workstream F: Shopping and cooking concurrency.

- Replace whole-list shopping rewrites with targeted item-level writes for single-item edits.
- Keep batch writes only for explicit bulk actions.
- Add tests for concurrent shopping edits, pantry put-away retry, and checked-item recovery.
- Add pantry expiry notification dedupe by item/day.
- Prevent duplicate foreground/scheduled timer notifications.

Workstream G: Cleanup and release gate.

- Remove stale placeholder files and unused services after confirming no planned imports depend on them.
- Split large files only when touching their behavior and only with tests around each extraction.
- Keep the release gate: `flutter analyze lib test`, `dart analyze lib test`, full `flutter test`, function lint, rules validation, ARB/JSON parsing, and `git diff --check`.

## Phase 6H Kitchen Ecosystem Plan

Added on 2026-06-02 after product review of units, prices, variations, onboarding, activity, leftovers, shopping, and notification deep links.

Recommendation: modify the implementation plan. Do not treat the requested items as separate UI fixes. They should become a dedicated consumer kitchen-intelligence phase that connects recipe parsing, regional quantities, price intelligence, shopping, pantry, cooking completion, leftovers, activity, and notifications into one loop.

Product principle:

- BUMBU should feel like a kitchen companion that understands local cooking habits, not only a recipe viewer with AI actions.
- The core loop should be: parse or choose recipe -> understand local quantity and cost -> generate practical shopping units -> cook -> record pantry and leftovers -> learn from activity -> improve future recommendations.
- Favor shared services and data contracts over per-screen formatting. Recipe detail, shopping, pantry, activity, and notifications should all consume the same quantity, price, and context-link models.

Current likely bug causes:

- Quantity display is split across `Ingredient.localizedDisplayName`, `UnitConverter`, pantry item UI extensions, and stored shopping-list quantity strings. This makes region-specific unit behavior inconsistent.
- Fraction formatting can still show decimals or denominators larger than desired. It should round to human cooking fractions with denominator capped at 5.
- "As needed" terms are only partially understood. `secukupnya` and `as needed` exist, but terms such as `sesuai selera`, `to taste`, `to season`, `season to taste`, `as desired`, and similar phrases need one shared semantic path.
- Recipe detail has a cost provider, shopping has a trip estimate provider, and pantry lines have last purchase price, but there is no single resolver that prioritizes local price, then generated national fallback, then unknown.
- Recipe cost estimation can be triggered from UI/provider rebuilds. AI price estimation should be explicit, cached by stable keys, and reused across detail and shopping.
- Shopping generation currently converts tiny cooking amounts into some practical purchase labels, but it does not store both recipe-needed quantity and purchase/buying quantity as separate concepts.
- Public variations are blocked by the current data model. Authors can cache canonical variations on recipe docs, while non-author generated adaptations are private under `users/{uid}/recipe_adaptations`.
- Onboarding has eight screens but several screens ask multiple questions. This makes each page feel long and makes personalization data harder to reason about.
- Cooking finish records leftovers immediately, but finish-cooking happens after cooking, not after eating. Leftovers should be editable from history.
- Activity is currently a plan/history list, not yet a kitchen ledger or calendar.
- Notification navigation handles chat, pantry, recipe, and profile, but comment/reply/like deep links need stronger metadata and route contracts.

Workstream H1: Regional quantity and phrase intelligence.

- Add one shared `CulinaryQuantityFormatter` or equivalent service used by recipe detail, shopping list, pantry, receipt review, and activity history.
- Drive display from `UserPersonalization.region`, `unitSystem`, `currency`, and local cooking habits. Indonesia should prefer metric plus local culinary count/spoon terms where appropriate; USA should prefer imperial household units where appropriate; other metric regions should stay metric.
- Keep recipe source quantities available for fidelity, but show user-facing quantities in local habit units.
- Add a user preference for quantity display style: fractions or decimals. Default to fractions for cooking readability.
- Fraction display should cap denominators at 5. Prefer `1/2`, `1/3`, `2/3`, `1/4`, `3/4`, `1/5`, `2/5`, `3/5`, `4/5`; round to the nearest sensible fraction and carry to the next whole number when needed.
- Decimal display should cap to two digits and trim unnecessary `.00` when the number is whole.
- Normalize "as needed" intent into a single semantic state. Recognize at least `secukupnya`, `sesuai selera`, `to taste`, `to season`, `season to taste`, `as needed`, `as desired`, `optional`, `a pinch`, `pinch`, `cubit`, and language variants found in Indonesian/English recipe text.
- Unreleased reset allowance: no migration or backward-compatibility layer is needed. Firebase data can be reset while the app is pre-release, so H1 should prefer a clean canonical quantity/preference contract over preserving legacy schemas. The app should still tolerate empty Firebase state on startup.
- Quantity intelligence must serve operations, not only display. The same normalized quantity model should support shopping coverage, pantry deduction after cooking, leftover quantity updates, expiry decay, receipt reconciliation, and price calculation.
- Add tests for recipe detail formatting, shopping quantity labels, pantry amount labels, fraction rounding, and as-needed phrase parsing.

H1 first implementation slice:

- Introduce shared quantity phrase and display utilities for region-aware labels, denominator-capped fractions, decimal display, and `as needed` normalization.
- Add `quantityDisplayStyle` to personalization data and Firestore preference validation.
- Wire recipe detail, pantry list, and shopping list quantity labels to the shared formatter.
- Keep deeper operational quantity contract changes, purchase-package coverage fields, and activity-history formatting as the next H1/H3 bridge rather than mixing them into the first slice.

H1 continuation status:

- Activity shopping history and cooking deduction history should render quantities through the shared formatter using the user's current region and quantity display style.
- The legacy pantry item UI extension should also use the shared formatter so any remaining surfaces avoid raw decimal labels.
- Receipt OCR/imported shopping quantities should continue to store canonical plain quantity labels for pantry parsing, while all user-facing render paths adapt those labels by region/style.
- Shopping items now carry typed purchase quantity fields (`quantityValue`, `quantityUnit`, `quantityIntent`) alongside the user-facing `quantity` label. Merge and pantry put-away logic should prefer those typed fields and parse labels only as a fallback.
- Generated shopping rows now also carry recipe-needed coverage fields (`recipeNeededQuantityValue`, `recipeNeededQuantityUnit`, `recipeNeededQuantityLabel`) so practical purchase units such as `1 bottle` can stay separate from the recipe coverage amount such as `1 tbsp`.
- H2 should consume these typed quantity fields for local/national price resolution instead of parsing user-facing display labels.

Workstream H2: Local-first price intelligence.

- Add a shared `IngredientCostResolver` that all recipe, shopping, and activity surfaces use.
- Price priority should be:
  1. Household pantry last purchase price when quantity/unit can be converted.
  2. Local contributed/indexed price for the user's city, district, store type, or preferred store.
  3. Regional/national indexed price for the user's selected region.
  4. Generated national AI estimate for the user's region and currency.
  5. Unknown price with a contribution prompt.
- Do not mix generated national estimates directly into trusted community price indexes. Store generated estimates as AI-sourced cache documents with source, confidence, region, currency, unit, generatedAt, expiresAt, and model/template version.
- Recipe parsing should preserve/extract `originRegion` from source evidence. If origin is uncertain, store null/empty rather than guessing.
- After parsing a supported URL, estimate/request the user's national ingredient prices separately from the parser. Attach them to the parse job and, after import, to a recipe cost sidecar keyed by recipe ID, user region, currency, servings, and ingredient revision.
- Recipe detail should show ingredient-level price, total estimated cost, and price per serving. Each price should carry a source label: local pantry, local index, regional index, national generated, or unknown.
- Shopping list should show each item's adapted purchase-unit price and the trip total. Pricing must be calculated after shopping quantity adaptation, not from the original recipe tablespoon/teaspoon amount.
- Activity stats should reuse stored shopping/cooking cost snapshots instead of recalculating old history from moving price indexes.
- Add tests for local-first fallback order, unit conversion, cost-per-serving, generated-price cache reuse, and shopping item price calculation.

H2 first implementation slice:

- Added shared `IngredientCostResolver` for pantry last-purchase, manual shopping, regional index, and generated national estimate cost math.
- Recipe detail cost calculation now uses the resolver for pantry last-purchase pricing and generated/index estimate scaling instead of local ad hoc conversion math.
- Shopping trip estimates now use typed shopping purchase quantity fields (`quantityValue`, `quantityUnit`) before falling back to parsing display labels.
- `RegionalPriceIndexService` now delegates quantity-to-price scaling to the shared resolver and keeps stable shopping estimate source strings (`manual`, `regional_index`).

H2 continuation status:

- Generated national estimates now have a separate user-owned Firestore cache under `users/{userId}/generated_price_estimates/{estimateId}`. These docs are shaped as AI-sourced cache data with source, confidence, region, currency, requested quantity/unit, generatedAt, expiresAt, model, and templateVersion. They are intentionally separate from trusted community price indexes.
- Firestore rules now validate generated estimate docs as self-owned only, fixed `source: generated_national`, bounded numeric prices/confidence, bounded strings, and valid timestamp expiry. The rules dry-run compiled successfully against Firebase project `bumbu-351fc` on 2026-06-02.
- `IngredientCostResolver` now preserves source metadata for pantry last purchase, manual shopping, local index, regional index, and generated national estimates. Local index is distinguished from regional index when the price index has city or store scope.
- Recipe cost calculation now checks pantry, local/regional index, legacy price cache, recipe cost sidecars, and generated national cache without automatically spending AI credits during recipe-detail load.
- Recipe detail now shows per-ingredient price source labels, total estimated cost, and estimated price per serving through localization.
- Recipe detail now exposes missing ingredient prices as an explicit inline action. The user sees the missing-price count and 1-credit national estimate hint, then taps to generate; successful estimates are written back into the user-owned generated cache, and denied/unavailable credit states are shown through snackbar copy.
- Focused Dart analysis passed on 2026-06-03 for the recipe cost provider, recipe detail page, and generated localization files. Focused Flutter test execution for the nearby resolver/sidecar tests timed out in this workspace without returning failures.
- Shopping completion now writes immutable cost snapshot fields onto `shopping_history` docs: snapshot version, total, currency, item count, and priced item count. Activity history prefers these stored totals and falls back to old per-item price summing for older docs.
- Cooking completion now writes immutable recipe cost snapshot fields onto `cooking_history` docs using cache/local recipe-cost resolution only, without AI generation: snapshot version, total, currency, price count, missing-price count, per-serving cost, serving count, and generated-national flag. Activity history displays the stored cooking total when present.
- Activity history now shows a localized monthly kitchen ledger summary above the feed: shopping spend, cooking cost, recipes cooked, average cost per serving, and missing-price coverage for cooked recipes. The summary uses immutable history snapshots and avoids recalculating old history from moving indexes.
- Parsed recipe preview now shows a localized ingredient price preview row when national generated estimates exist, including priced ingredient coverage, priced subtotal, and per-serving estimate. This keeps parse/import price enrichment visible before the user imports the source recipe.
- Firestore rules now validate the new shopping/cooking history cost snapshot fields with explicit field allowlists, numeric bounds, optional currency strings, and immutable create-only history behavior. Rules dry-run compiled successfully, then Firestore rules were deployed to Firebase project `bumbu-351fc` on 2026-06-03.
- Shopping estimates now display per-item inferred prices from local/regional indexes or existing generated national cache estimates after shopping purchase-unit adaptation. Manual item prices still take priority.
- Focused Dart analysis passed for the H2 price/cache/detail/shopping surface. Focused Flutter test execution for the shopping resolver test timed out in this workspace without returning failures.
- Parsed recipe jobs now carry generated national price estimates and a compact price summary when price enrichment succeeds. Price enrichment is non-fatal: parsing still succeeds if price estimation is denied, fails, or has no useful estimate.
- Parsed recipe price enrichment reuses `users/{userId}/generated_price_estimates` first, then spends `recipePriceEstimate` only for missing ingredient quantities. Successful AI estimates are written back to the generated estimate cache.
- Imported parsed recipes now write a requester-owned recipe cost sidecar under `users/{userId}/recipe_cost_sidecars/{sidecarId}` after the backend import returns the public recipe ID. This does not make the requester the recipe owner.
- Recipe cost sidecars are keyed by recipe ID, region, currency, servings, and a SHA-256 ingredient revision. Recipe detail checks sidecars after local/regional/legacy prices and before per-ingredient generated cache or a fresh AI spend.
- Firestore rules now validate recipe import job price payload fields and self-owned recipe cost sidecars. Sidecars are bounded, self-scoped, and treated as generated cache data, not trusted community price index data. Rules dry-run compiled successfully against Firebase project `bumbu-351fc` on 2026-06-02.
- Focused Dart analysis passed for the H2 parser/import/sidecar/cost surface. Focused Flutter test execution for the new sidecar service test timed out in this workspace without returning failures.
- Added the H2 Firestore rules emulator harness at `test/firestore_rules/h2_price_rules.test.cjs` plus `npm.cmd run test:rules:h2`. The harness covers user-owned generated national price estimates, user-owned recipe cost sidecars, shopping history cost snapshots, cooking history cost snapshots, cross-user/anonymous denial, invalid cost bounds, malformed sidecars, extra fields, immutable shopping history, and approved cooking undo updates.
- H2 rules-test dependencies are installed in the root Node workspace: `@firebase/rules-unit-testing`, `firebase`, and `mocha`.
- Local validation on 2026-06-03: `node --check test/firestore_rules/h2_price_rules.test.cjs` passed, `npm.cmd ls @firebase/rules-unit-testing firebase mocha --depth=0` confirmed installed dependencies, and `npm.cmd run test:rules:h2` passed against the Firestore emulator. The emulator output includes expected `PERMISSION_DENIED` logs from `assertFails` denial cases.
- Remaining H2 release-gate work: add broader emulator coverage for the full release matrix.

Workstream H3: Practical shopping-unit generation.

- Split recipe requirement and buying unit in the shopping item model. Example: recipe needs `1 tbsp soy sauce`, shopping item displays `1 bottle soy sauce`, while still retaining recipe coverage metadata.
- Add a `PurchaseUnitResolver` based on ingredient ID, category, storage type, region, and shopping habit.
- Examples: sauce/oil/vinegar -> bottle; spices/salt/pepper -> jar or sachet; garlic -> bulb; eggs -> pack/dozen; rice/flour/sugar -> bag; milk -> carton/bottle/gallon depending on region; herbs -> bunch/ikat; canned goods -> can; fresh produce -> pcs/kg/lb depending on region.
- Keep quantity adaptation explainable in the item details: "Covers 1 tbsp needed for recipe".
- Price shopping items using the buying unit and package size, then optionally show the implied recipe-use cost separately later.
- Preserve both operational quantities and display quantities. Shopping can buy a package, but cooking and pantry deduction must still know the recipe-required quantity and convertible unit.
- Avoid letting package-size shopping labels corrupt pantry math. Pantry should receive a quantity/unit that reflects the purchased package and, when known, a separate coverage amount for recipe usage.

H3 first implementation slice:

- Added a shared `PurchaseUnitResolver` under shopping domain services so recipe-to-shopping package decisions are testable instead of embedded in the shopping controller.
- Generated recipe shopping items now ask the resolver for practical buying units while preserving separate recipe-needed coverage fields. The resolver considers ingredient identity, category, storage type, region, and shopping habits. Examples covered by tests include tablespoon sauce -> bottle, garlic cloves -> bulb, canned goods -> can, small dry staples -> bag, bulk/monthly shopping habits changing staple and egg package choices, milk package habits by region, and ordinary measured ingredients staying measured.
- Expanded the unit converter and regional display formatter with package units used by shopping/pantry handoff: bag, sack, sachet, pouch, carton, box, bulb, head, and dozen. Indonesian display maps common package units such as bag, carton, bulb, and dozen to local labels.
- Shopping item rows now show the purchase quantity and, when different from the recipe requirement, a localized recipe coverage subtitle such as "Covers 1 tbsp". Manual shopping edits also update typed quantity fields so future price and pantry logic do not rely on stale labels.
- Local validation on 2026-06-03: focused Dart analysis passed for the resolver, shopping provider/widget, unit formatter/converter, and focused shopping tests; ARB parsing passed; `dart run test test/features/shopping/domain/services/purchase_unit_resolver_test.dart` passed with 8 tests. `flutter test` and even `flutter --version` timed out in this workspace, so Flutter-runner coverage for the older shopping provider test still needs to be rerun once the Flutter tool is responsive again.

Workstream H4: Public variation ecosystem.

- All signed-in users can generate variations from a public recipe.
- Move public variations out of private user adaptation cache. Generated variations intended for the community should be public without displaying the requesting user as author.
- Prefer a trusted backend/function path for public variation creation so clients cannot create arbitrary public recipes with hidden authors.
- Template variations are canonical slots and should be generated only once per recipe. Each recipe should have at most one public `halal`, one `vegan`, one `low_cal`, one `budget`, and one of each other supported template key.
- Template generation should be idempotent. If a user requests an existing template variation, the backend returns the existing public variation instead of spending credits or creating a duplicate.
- Custom variations can be generated by any user and can be public, anonymous, and discoverable by other users. Public custom variation docs must not show the requesting user as author.
- Recommended model: public variation documents carry parentRecipeId, variationKind (`template` or `custom`), goalKey for templates, generatedGoalSummary for custom requests, title, ingredients, steps, sourceType `variation`, visibility `public`, authorId/source attribution as `bumbu_ai` or `external_source`, and private audit metadata outside the public document if needed.
- Recipe detail should load public variations for a recipe even when the requester did not generate them.
- Search/feed can include variations later, but the first implementation should make them visible from the parent recipe detail and variation sheet.
- Generated variation detail should not show the requesting user as author. It can show a neutral label such as BUMBU variation/adaptation if brand copy supports it.
- Add rules/function tests that only the trusted backend can publish public variations, template slots are unique per recipe, requester identity is not exposed in public variation docs, and custom variations remain public/anonymous.

H4 first implementation slice:

- Recipe documents now support public variation metadata: `parentRecipeId`, `variationKind`, `goalKey`, `generatedGoalSummary`, `relationshipGrade`, and `inspiredByRecipeId`.
- Firestore rules allow `sourceType: variation` as a readable public recipe type but block client-created variation recipe docs. The private `recipe_variation_audits` collection is server-only.
- Added `publishpublicvariation(asia-southeast2)` Cloud Function. It verifies Firebase Auth and App Check, requires a public non-variation parent recipe, sanitizes the generated variation payload, writes public anonymous variation recipes with `authorId: bumbu_ai`, uses deterministic IDs for template slots, and stores requester metadata only in `recipe_variation_audits`.
- Recipe adaptation now checks existing public template variations before spending credits. For public parent recipes, newly generated variations are published through the backend function and then read back from `recipes`; private recipes keep the old private-cache behavior.
- Recipe detail now loads public variation recipe docs by `parentRecipeId` alongside older inline variations, merges duplicate template slots, and shows them in the existing variation sheet without exposing the requesting user.
- Added explicit Firestore indexes for public variation lookups by `parentRecipeId`, `sourceType`, `visibility`, `variationKind`, and `goalKey`.
- Local validation on 2026-06-03: focused Dart analysis passed for recipe model/schema, public variation service, adaptation controller, recipe detail, and model tests; `npm.cmd --prefix functions run lint` passed; JS syntax checks passed for `functions/index.js` and the H4 rules test; JSON parsing passed for `firestore.indexes.json` and `package.json`; `npm.cmd run test:rules:h4` passed against the Firestore emulator; `npx.cmd -y firebase-tools@latest deploy --only firestore:rules,firestore:indexes --project bumbu-351fc --dry-run` compiled rules and indexes successfully. Flutter-runner tests remain blocked by the local Flutter tool timeout noted in H3.
- H4 first slice was deployed to Firebase project `bumbu-351fc` on 2026-06-03: `publishpublicvariation(asia-southeast2)` was created, Firestore rules were released, and Firestore indexes were deployed. Function URL: `https://asia-southeast2-bumbu-351fc.cloudfunctions.net/publishpublicvariation`.
- Remaining H4 work: add function-level tests for template idempotency and payload sanitization, add public custom-variation discovery UX polish, and finish H4A chooser UX for new-recipe candidates.

Workstream H4A: Variation versus new-recipe classification.

- Complex custom variation requests can become so different that they should no longer be treated as variations. BUMBU should classify the output before publishing.
- Keep it as a variation when the dish identity, core technique, and most core ingredients remain recognizably connected to the parent recipe.
- Grade it as a new or inspired recipe when the request changes the cuisine identity, core protein/base, cooking method, structure, or most ingredients/steps. Example: turning fried chicken into vegan lentil curry is not a variation of the same recipe.
- The generator should return a `relationshipGrade`, such as `template_variation`, `custom_variation`, `major_adaptation`, or `new_recipe_candidate`, plus a short reason.
- If the result is a `new_recipe_candidate`, the UI should ask the user whether to publish it as an anonymous inspired recipe, keep it private, or regenerate closer to the original.
- New inspired recipes should carry `inspiredByRecipeId` and optional `inspiredByVariationRequest`, but should not live in the parent recipe's canonical variation slot.
- This protects recipe identity, search quality, and trust: users looking for a halal version of a dish should not find an unrelated recipe just because it was generated from that page.

H4A first implementation slice:

- `recipe-adapter.txt` now requires the AI output to include `relationshipGrade` (`template_variation`, `custom_variation`, `major_adaptation`, or `new_recipe_candidate`) and a short `relationshipReason`.
- Recipe documents now carry `relationshipReason` and optional `inspiredByVariationRequest` through the domain entity, Firestore model, create whitelist, and public variation function payload.
- `RecipeAdaptationService` parses model-provided relationship metadata and falls back conservatively: template goals stay template variations, explicit new/different-dish wording becomes `new_recipe_candidate`, and low ingredient overlap becomes `major_adaptation` or `new_recipe_candidate`.
- `publishpublicvariation` now normalizes relationship metadata server-side. `template_variation`, `custom_variation`, and `major_adaptation` continue to publish as anonymous public `sourceType: variation` docs; `new_recipe_candidate` publishes as an anonymous public inspired recipe with `sourceType: manual`, `authorId: bumbu_ai`, `inspiredByRecipeId`, and `inspiredByVariationRequest`, so it does not pollute the parent recipe's variation list or template slots.
- Firestore rules now enum-check `relationshipGrade` and bound `relationshipReason`/`inspiredByVariationRequest` while keeping client-created `sourceType: variation` docs blocked and variation audit metadata server-only.
- Local validation on 2026-06-03: focused Dart analysis passed for recipe metadata, public variation service, adaptation controller, and adaptation service; model test analysis passed; `npm.cmd --prefix functions run lint` passed; JS syntax checks passed for `functions/index.js` and the H4 rules test; `npm.cmd run test:rules:h4` passed after adding public inspired recipe and invalid relationship-grade cases; `git diff --check` passed for the touched files; `npx.cmd -y firebase-tools@latest deploy --only functions:publishpublicvariation,firestore:rules --project bumbu-351fc --dry-run` compiled rules and packaged the function successfully.
- H4A first slice was deployed to Firebase project `bumbu-351fc` on 2026-06-03: Firestore rules were released and `publishpublicvariation(asia-southeast2)` was updated. Function URL reported by deploy: `https://publishpublicvariation-xr3y7oyjiq-et.a.run.app`.
- Remaining H4A work: build localized UX that explicitly asks what to do with `new_recipe_candidate` outputs: publish as anonymous inspired recipe, keep private, or regenerate closer to the original. Add function-level tests for template idempotency, inspired-recipe branching, and payload sanitization.

Workstream H5: Personalization-driven variation chips and nonblocking loading.

- Replace the fixed quick chips with generated template chips from onboarding/personalization:
  - Dietary: halal, vegan, vegetarian, gluten-free, dairy-free, low sodium, high protein, low carb.
  - Prohibitions/allergies: remove pork, remove alcohol, peanut-free, seafood-free, egg-free.
  - Goals: budget, faster, beginner friendly, meal prep, kid friendly, reduce sugar, use leftovers, pantry friendly.
  - Equipment: air fryer, oven-free, rice cooker, wok, no blender.
  - Household/serving: for one, family size, make leftovers.
  - Cuisine/region: Indonesian style, Japanese style, local pantry swap, etc.
- Template chip generation should be deterministic and localized, not raw prompt strings scattered in UI.
- When generating a variation, use a snackbar or compact inline progress state instead of a full-page takeover. The user should be able to keep reading the recipe.
- If generation succeeds, snackbar action should open the generated variation. If it fails, show retry without losing the current recipe.

H5 first implementation slice:

- Added `VariationGoalCatalog`, a pure Dart catalog that produces deterministic template suggestion keys from onboarding/personalization data. Defaults remain `halal`, `vegan`, `low_cal`, and `budget`, while stored preferences can add dietary, restriction/allergy, goal, equipment, household, cuisine, and local-pantry templates.
- Expanded template uniqueness beyond the original four keys. `RecipeAdaptationController` now delegates goal-key normalization and template detection to `VariationGoalCatalog`, so localized chip prompts still publish to stable template slots such as `gluten_free`, `air_fryer`, `family_size`, or `indonesian_style`.
- Replaced the fixed AI quick-chip list in `VariationSelectionSheet` with generated `VariationGoalSuggestion` chips passed from recipe detail. Chip labels and AI goal prompts are localized through ARB/generated localization files instead of raw text in the widget.
- Recipe detail now builds variation suggestions from `UserPersonalization` fields: dietary preferences, food prohibitions, allergies, cuisine preferences, primary goals, appliances, meal focus, region, and household size.
- Variation generation now shows a floating snackbar progress state instead of silently waiting. On failure it shows a localized retry action; on success it switches to the generated variation and offers an open action when the generated recipe has its own public recipe document.
- Localized the older ingredient-alternative adaptation prompts and fallback copy used by the same variation path.
- Local validation on 2026-06-03: focused Dart analysis passed for the catalog, adaptation controller, variation sheet, recipe detail page, localization files, and catalog test; ARB JSON parsing passed for English and Indonesian; `dart run test test/features/recipe/domain/services/variation_goal_catalog_test.dart` passed with 2 tests. The first test run attempted pub.dev advisory access, then succeeded after `dart pub get --offline` refreshed local package config. Flutter-runner tests remain blocked by the local Flutter tool timeout noted earlier.
- Remaining H5 work: polish the visual ordering/limits of generated chips after real onboarding data exists, add widget tests once Flutter tooling is responsive, and add a chooser UX for H4A `new_recipe_candidate` outputs instead of immediately accepting the backend inspired-recipe branch.

Workstream H6: Shorter onboarding and personalization.

- Redesign onboarding so each step asks one question only. More steps are acceptable if each step is fast and focused.
- Suggested sequence:
  1. Region/country.
  2. City or shopping area, optional.
  3. Household size.
  4. Cooking equipment.
  5. Shopping style/store habit.
  6. Budget priority.
  7. Dietary style.
  8. Food prohibitions.
  9. Allergies.
  10. Favorite cuisines.
  11. Cooking goals.
  12. Meal focus.
- Keep canonical IDs in stored preferences and localize labels/descriptions through ARB.
- Use smaller option sets per step, with search/custom entry only where needed.
- Add a compact progress indicator that does not make the flow feel long.
- Ensure the personalization settings edit path uses the same components and data IDs as onboarding.

Workstream H7: Leftovers, history, calendar, and activity intelligence.

- Move leftover editing into cooking history. Finish cooking should record cooking completion and pantry deductions, then optionally show a snackbar action to add/edit leftovers.
- Cooking history cards should let the user edit leftover servings after eating. Updating leftovers should update both `cooking_history/{id}` and the linked pantry leftover line.
- Add calendar view to Activity for planned meals, cooking completions, shopping trips, leftovers, and pantry expiry reminders.
- Activity should become a kitchen ledger with stats:
  - Monthly cooking count.
  - Shopping spend per month.
  - Estimated cooking cost per month.
  - Average cost per serving.
  - Recipes cooked most often.
  - Cuisines cooked.
  - Pantry items used before expiry.
  - Leftovers created, eaten, or at-risk.
  - Waste avoided estimate when pantry/leftover usage can be inferred.
  - Budget progress if the user selected budget goals.
  - Ingredient price contributions and confidence improvements.
- Keep stats useful and calm. Avoid noisy gamification until the underlying data is trustworthy.
- Store immutable snapshots for completed cooking/shopping activity so historical stats do not change when recipe prices or regional indexes update later.

Workstream H8: Context-aware notifications and deep links.

- The notification page should not include chat notifications. Chat already has its own page and floating-navbar badge.
- The notification page should include social activity such as follows, recipe likes, comments, replies, comment likes, reply likes, ratings/reviews if supported, plus system, pantry, shopping, cooking, activity, and account/credit notifications.
- Define notification metadata contracts with `targetType`, `recipeId`, `commentId`, `replyId`, `ratingId`, `userId`, `pantryLineId`, `shoppingItemId`, `historyId`, `activityId`, `planId`, and optional `highlight`/`scrollTo` fields. Chat metadata can remain in the chat notification stream/provider only.
- Notification taps should route to the exact non-chat context: recipe detail, recipe comment sheet with target comment/reply highlighted, user profile/follow context, pantry item, shopping list item, activity history entry, cooking plan, or system/account page.
- Add backend notifications for comment likes and reply likes, not only counter updates.
- Keep notification docs user-owned and readable only by the recipient; avoid exposing private actor/requester metadata beyond what the UI needs.
- Add route tests and widget tests for notification navigation.

Workstream H9: Data, rules, and release gates for the ecosystem phase.

- Add or update Firestore rules for generated price caches, public variation docs, recipe cost sidecars, activity snapshots, and editable leftover history.
- Add indexes for public variation lookup by parentRecipeId, recipe cost sidecar lookup by recipeId/region/currency, activity calendar date range, and notification target/context queries if needed.
- Add emulator tests for:
  - Public variation creation only through backend/trusted path.
  - Template variation uniqueness per parent recipe and template key.
  - Anonymous public custom variation creation without public requester identity.
  - New inspired recipe creation when a complex variation is graded outside the variation threshold.
  - Generated price cache readable as intended but not client-forgeable as trusted local price.
  - Cooking history leftover update only by owner/household member.
  - Notification read/delete only by recipient and notification-page streams excluding chat notifications.
- Add fixture tests for Indonesian and English recipe parsing, as-needed phrases, regional units, shopping purchase-unit adaptation, local/national price fallback, and public variation visibility.
- Manual smoke should cover: onboarding region choice, quantity display preference, recipe detail units, pantry units, shopping units/prices, parse/import/open detail, template variation idempotency, custom anonymous public variation visibility, complex variation/new-recipe classification, variation generation snackbar, cooking completion, leftover edit from history, calendar activity, monthly stats, notification deep links, and chat notifications staying in chat.

Execution guidance:

- Workstream A is deployed.
- Workstream B first slice is deployed; add emulator/manual smoke coverage before broad release.
- Continue Workstream C by protecting `scrapevideometadata`, making AI spend preview explicit, and adding more extractor fixtures for real recipe sites.
- Continue Workstream D with fixture coverage for parser, receipt, adaptation, translation, and price JSON handling, then verify ingredient identity through save/import/shopping/cooking end-to-end.
- Add Phase 6H as the next product-coherence phase before broadening new surfaces. Its first implementation slice should be H1 plus the H2 resolver skeleton because unit display and price display affect recipe detail, pantry, shopping, and activity together.
- Workstreams E and F can be done separately after B/C/D because they touch different performance and concurrency surfaces.
- Workstream G is safe to pair with nearby tests, but avoid cleanup-only churn when a correctness workstream is pending.
- Under quota pressure, prefer one validated workstream over several half-finished ones.
