# BUMBU Context - Full-Codebase Audit And Current Plan

Last updated: 2026-06-13, Asia/Jakarta.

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

Status on 2026-06-12: The active plan is replaced with the quality, reliability, and cooking-companion issues discussed with the user. No app code was intentionally changed while drafting this plan. The next code pass should prioritize trust, speed, and route/state correctness over new feature breadth.

### Step 1. Fix Onboarding And Personalization Gating

Goal: onboarding and personalization should appear only when genuinely needed, never flash after login, and never reappear after a completed save unless the user explicitly opens personalization from settings.

Tasks:

- Audit the router redirect logic, auth state loading, profile loading, and personalization provider loading states.
- Replace any boolean-only onboarding decision with a tri-state gate: unknown/loading, needs onboarding, completed.
- Ensure the app waits for the required user/profile/personalization state before redirecting after login.
- After personalization save, update local/provider state before navigation so the router cannot briefly see stale incomplete data.
- Keep settings-driven personalization editing separate from first-run onboarding.

Validation:

- Route/provider tests for first login, returning login, slow personalization load, post-save redirect, and settings-opened personalization.
- Manual smoke for login, logout/login, app restart, and slow network.

Status on 2026-06-12: Step 1 implementation completed. Personalization state is now tagged with the user ID it was loaded for, so stale guest or previous-user personalization data cannot be treated as known for the newly signed-in user. The router now uses an explicit `PersonalizationGateState` with `unknown`, `needsOnboarding`, and `completed` states. Signed-in users with verified email and username stay on splash when personalization is still unknown instead of flashing onboarding or home from a guest/auth route. The dismissed/current-save path is treated as completed for routing, and `PersonalizationController` now publishes a local completed/skipped/seen state after the Firestore write so post-save navigation does not wait on a second read before the router sees the updated gate. Added focused tests for unknown personalization routing, dismissed personalization gate completion, and user-owned personalization state. Validation: `dart format` passed for the touched router, personalization provider, and tests; focused `flutter test test\app\router\app_router_test.dart test\features\flow\app_feature_flow_contract_test.dart test\features\personalization\presentation\providers\personalization_provider_test.dart` passed with 17 tests; focused `flutter analyze lib\app\router\app_router.dart lib\features\personalization\presentation\providers\personalization_provider.dart lib\features\personalization\presentation\pages\onboarding_flow_page.dart test\app\router\app_router_test.dart test\features\flow\app_feature_flow_contract_test.dart test\features\personalization\presentation\providers\personalization_provider_test.dart` passed with no issues. Remaining Step 1 work: real-device smoke for first login, returning login, slow personalization load, save-and-redirect from onboarding, settings-opened personalization, logout/login as another user, and app restart.

### Step 2. Repair Parser Cache Permissions And Generated Price Persistence

Goal: a successful recipe parse/import must not lose cache or generated-price data because of Firestore permissions, and generated prices should be durable for recipe region and parser/user region.

Tasks:

- Reproduce the observed error: `Cache write failed (silently): [cloud_firestore/permission-denied] Missing or insufficient permissions`.
- Identify whether the parser cache is user-owned, import-job-owned, or shared/server-owned.
- If the cache is shared/global, move writes behind a trusted backend path instead of loosening client rules.
- If the cache is user-owned, align document path, owner fields, and Firestore rules with the actual client write.
- Stop treating cache-write failures as silent development-only noise; surface structured diagnostics while keeping the user flow non-blocking when parse output itself succeeded.
- Automatically generate and save ingredient price sidecars for recipe region and parser/user region during import when price data is missing.
- Ensure recipe cost lookup can resolve generated prices by ingredient row ID, stable ingredient ID, normalized name, region, and currency.

Validation:

- Firestore emulator tests for allowed parser cache/sidecar writes and denied cross-user writes.
- Focused parser import tests for successful parse, cache write, sidecar write, and permission failure fallback.
- Device smoke: parse Cookpad URL, import recipe, reopen app, open recipe detail, confirm generated prices persist without new AI spend.

Status on 2026-06-12: Step 2 implementation completed for local code paths. The observed `parsed_cache` permission failure was traced to the client writing `RecipeModel.toMap()` data that still contained newer nullable relationship fields such as `parentRecipeId`, `variationKind`, `goalKey`, `relationshipGrade`, and inspired-recipe metadata; `validParsedCacheCreate` intentionally rejects those fields. Added `parsedRecipeCachePayload` so parser cache writes now use a cache-specific sanitized payload instead of ad hoc removals, and replaced the silent debug print with structured `Logger.error` metadata. Parser price enrichment now resolves distinct price targets for the user's personalization region and the recipe `originRegion`, with currency inference for common regions, so a Cookpad/Japan recipe parsed by an Indonesia user can generate both Indonesia/IDR and Japan/JPY estimates when needed. `RecipeImportService` now groups generated estimates by region/currency and writes one user recipe cost sidecar per group after import. The `importparsedrecipe` Cloud Function now cleans multi-region generated estimates and writes one public parser-generated recipe sidecar per region/currency group instead of filtering everything through a single `priceRegion`/`priceCurrency`. Added parser provider tests for sanitized cache payloads and price target selection, plus a Firestore rules test that allows sanitized `parsed_cache` create, blocks updates, and rejects relationship metadata in cache documents. Validation: `dart format` passed for touched Dart files; focused `flutter test test\features\recipe_parser\presentation\providers\recipe_parser_provider_test.dart test\features\recipe\data\services\recipe_cost_sidecar_service_test.dart` passed with 12 tests; focused `flutter analyze lib\features\recipe_parser\presentation\providers\recipe_parser_provider.dart lib\features\recipe_parser\data\services\recipe_import_service.dart test\features\recipe_parser\presentation\providers\recipe_parser_provider_test.dart` passed with no issues; `npm --prefix functions run lint` passed; `node --check functions\index.js` passed; full H5 Firestore emulator suite `npx.cmd -y firebase-tools@latest emulators:exec --only firestore "mocha test/firestore_rules/h5_data_mismatch_rules.test.cjs"` passed after stopping a stale local Java emulator process on port 8085. Remaining Step 2 work: real-device smoke for the original Cookpad URL, confirmation that parser cache writes no longer log permission-denied, confirmation that user and public generated sidecars are created for every generated region/currency group, and reopen-after-import recipe detail cost display without another AI spend.

### Step 3. Build Unit-Aware Ingredient Price Conversion

Goal: BUMBU should understand the difference between recipe-use price and shopping-purchase price.

Tasks:

- Separate price facts into recipe-use unit, canonical base unit, shopping purchase unit, yield/conversion, region, currency, source, and confidence.
- Support conversions such as `1 tbsp lemon juice` for recipe costing and `1 lemon` or `1 bottle lemon juice` for shopping.
- Use pantry history, trusted regional/community indexes, generated parser prices, and AI fallback in a clear priority order.
- Show provenance for converted prices so the user understands whether BUMBU used pantry history, trusted local data, or generated estimates.
- Keep conversions reviewable when confidence is low.

Validation:

- Unit tests for volume, weight, count, and ambiguous unit conversions.
- Shopping-list generation tests that verify recipe-use quantities become realistic purchasable units.
- Localization checks for currency, unit labels, and provenance in English and Bahasa Indonesia.

Status on 2026-06-12: Step 3 implementation completed for the local resolver and shopping-list pricing path. `IngredientCostResolution` and `ShoppingItemPriceEstimate` now carry explicit requested quantity/unit, priced quantity/unit, canonical quantity/unit, conversion kind, confidence, and review metadata so price provenance can distinguish recipe-use math from shopping-purchase math. The cost resolver now scales only safe same-family units, supports recipe spoon/volume conversions such as `1 tbsp` to `15 ml`, marks density-based mass/volume conversions as lower-confidence review candidates, and refuses unsafe package-yield guesses such as `1 tbsp lemon` from `1 pcs lemon` or `2 cloves` from `1 bulb`; those now fall through to better generated/pantry/index data instead of hallucinated conversion math. `PurchaseUnitResolver` now treats `lemon juice`/`lime juice` spoon amounts as `1 bottle` purchases and small citrus needs as `1 pcs`, while still preserving the separate recipe-needed coverage quantity on shopping rows. Shopping row price display now treats resolved estimates as total estimates for the requested shopping quantity instead of multiplying them by quantity a second time. Validation: `dart format` passed for touched Dart files; focused `flutter test test\features\shopping\domain\services\regional_price_index_service_test.dart test\features\shopping\domain\services\purchase_unit_resolver_test.dart test\features\shopping\domain\services\price_trust_summary_test.dart test\features\shopping\presentation\providers\shopping_list_provider_test.dart` passed with 36 tests; focused `flutter analyze` on the touched shopping pricing files passed with no issues. Remaining Step 3 work: device/data smoke with imported parser recipes that have user-region and origin-region sidecars, confirmation that the UI trust copy feels clear in English and Bahasa Indonesia, and future yield metadata for known package relationships such as garlic clove-to-bulb, lemon juice-per-fruit, and bottle volume.

### Step 4. Make Receipt Parsing Conservative And Reviewable

Goal: receipt parsing should stop hallucinating items, prices, or quantities and should avoid long stuck states.

Tasks:

- Treat receipt parsing as a pipeline: OCR/raw text, deterministic line extraction, AI normalization, validator, review sheet.
- Constrain AI normalization to raw observed receipt lines; missing data should become `needsReview`, not invented values.
- Validate subtotal/tax/total reconciliation where receipt data allows it.
- Add visible stages, timeout/cancel/retry, and structured errors for OCR/AI/network delays.
- Keep ambiguous receipt additions in a batch review with stable ingredient IDs, normalized units, editable quantities, and confidence/source labels.

Validation:

- Parser tests with messy receipts, missing prices, subtotal mismatches, duplicate lines, and bilingual item names.
- Timeout/cancel tests for slow AI/OCR paths where feasible.
- Device smoke with poor lighting, cropped receipts, and long receipts.

Status on 2026-06-12: Step 4 implementation completed for the local receipt parser and import path. `receipt-parser.txt` and the direct Gemini fallback prompt now require conservative extraction from visibly supported receipt lines, including `rawLine`, confidence, `needsReview`, and review reasons; the prompt explicitly tells the model not to infer, complete, translate, or add unsupported items. `GeminiReceiptParser` now applies a post-parse validator that drops subtotal/total/tax/payment/noise rows, preserves missing quantity/unit/price as review reasons instead of filling confident values, marks low-confidence or raw-line-unsupported items for review, validates line totals against receipt total and subtotal/tax/total where available, and applies model-attempt plus whole-parse timeouts so the flow cannot hang indefinitely on one AI call. Receipt shopping imports now receive stage callbacks, keep stable local ingredient IDs even when catalog mapping is unresolved, put uncertain receipt items into the shopping list unchecked with review warnings instead of marking them as confirmed purchases, and still refund the AI credit if no usable items are produced or the parse fails. The kitchen receipt action now shows localized stage messages for image preparation, credit check, visible-line reading, review, and add phases, and the in-progress affordance uses `CupertinoActivityIndicator` instead of a Material circular loader; nearby kitchen action icons were moved to Cupertino icons. Validation: `dart format` passed for touched Dart files; focused `flutter test test\services\ai\gemini_receipt_parser_test.dart` passed with 4 validator tests; focused `flutter test test\features\shopping\presentation\providers\shopping_list_provider_test.dart` passed with 10 tests; focused `flutter analyze lib\services\ai\gemini_receipt_parser.dart lib\features\shopping\presentation\providers\shopping_list_provider.dart lib\features\kitchen\presentation\pages\kitchen_page.dart lib\l10n\app_localizations.dart lib\l10n\app_localizations_en.dart lib\l10n\app_localizations_id.dart test\services\ai\gemini_receipt_parser_test.dart` passed with no issues. Remaining Step 4 work: real-device smoke with poor lighting/cropped/long receipts, a true editable batch review sheet before writing items, cancellation UI for in-flight parsing, and localized user-facing review reason text instead of internal reason codes.

### Step 5. Speed Up Batch Delete For Pantry And Shopping

Goal: deleting many pantry or shopping items should feel immediate and should not run repeated single-item UI/provider refresh loops.

Tasks:

- Audit pantry and shopping delete paths for repeated single-document operations, per-item provider invalidation, and per-item summary recalculation.
- Use optimistic UI removal with a rollback path if a batch fails.
- Use Firestore batch writes or chunked batch writes under Firestore limits.
- Recalculate summaries once per batch, not after every item.
- Keep one guarded batch operation state so duplicate taps cannot start overlapping deletes.

Validation:

- Repository/provider tests for multi-delete success, partial failure, empty selection, and large selection chunking.
- Manual smoke with 1, 10, 100, and limit-adjacent item selections.

Status on 2026-06-12: Step 5 implementation completed for the local pantry and shopping selected-delete paths. Firestore database edition was checked with `npx.cmd -y firebase-tools@latest firestore:databases:list`; the active database is `projects/bumbu-351fc/databases/(default)`, Standard edition, Firestore Native. Pantry now has a repository-level `deleteLines` API backed by chunked Firestore write batches in `PantryRemoteDataSource`, so selected pantry deletes no longer loop through one single-document delete per item. Shopping now has `ShoppingListController.deleteItems`, which de-duplicates selected IDs, fetches selected item snapshots once per chunk, deletes the item docs in Firestore write batches, and applies the shopping-list `itemCount`/`checkedCount` summary delta once per chunk instead of recalculating through repeated single-item transactions. Both pantry and shopping selected-delete UI paths now use one guarded `_isDeletingSelected` state, clear the selection optimistically for immediate feedback, and restore the selection if the batch write fails. Added a focused shopping provider test for mixed checked/open batch-delete summary deltas. Validation: `dart format` passed for touched Dart files; focused `flutter test test\features\shopping\presentation\providers\shopping_list_provider_test.dart` passed with 11 tests; focused `flutter analyze lib\features\pantry\domain\repositories\pantry_repository.dart lib\infrastructure\repositories\pantry_repository_impl.dart lib\infrastructure\data_sources\remote\firebase\pantry_remote_ds.dart lib\features\pantry\presentation\widgets\pantry_list_content.dart lib\features\shopping\presentation\providers\shopping_list_provider.dart lib\features\shopping\presentation\widgets\shopping_list_tab_content.dart test\features\shopping\presentation\providers\shopping_list_provider_test.dart` passed with no issues. Remaining Step 5 work: emulator or device smoke for actual pantry/shopping batch deletes at 1, 10, 100, and 450+ selected items, plus a failure-injection test or fake Firestore integration test for selection rollback on partial/failed writes.

### Step 6. Replace Static Shopping Essentials With Personalized Recommendations

Goal: the shopping tab's add essentials action should never create a static template list. It should suggest what this household is likely to need.

Tasks:

- Rename or clarify the action as personalized restock/essentials suggestions if needed.
- Generate suggestions from user personalization, pantry gaps, cooking history, planned recipes, household size, region, language, and common replenishment behavior.
- Use localized item names and explanations in the user's app language.
- Show "why this" reasons such as low pantry stock, frequent cooking use, planned recipe gap, or household staple.
- Keep cold-start defaults as fallback candidates only, clearly marked as generic suggestions.
- Route the suggestions through the same reviewable batch-add flow instead of writing directly.

Validation:

- Tests for personalized inputs, cold-start fallback, language selection, and no hardcoded template-only output.
- Device smoke for English and Indonesian users with different pantry/history states.

Status on 2026-06-12: Step 6 implementation completed for the local shopping empty-state recommendation path. Firestore database edition was checked with `npx.cmd -y firebase-tools@latest firestore:databases:list`; the active database remains `projects/bumbu-351fc/databases/(default)`, Standard edition, Firestore Native. The previous static `seedEssentials()` template has been replaced by a deterministic personalized restock builder that uses `UserPersonalization.computedStaples`, region, cuisine preferences, shopping habits, household size, current pantry lines, and current open shopping items. Recommendations now skip items already in pantry or already planned, respect vegan diet settings, food prohibitions, and allergies, use localized English/Bahasa item names and localized "why this" reasons, and fall back to clearly marked starter staples only when personalization/pantry inputs produce no candidates. The empty-state action copy now says `Suggest restock` / `Sarankan restock`, and the generated rows use a positive `shopping_recommendation:` badge with sparkles instead of a red warning badge. The write path still uses the existing shopping merge transaction, so recommendations are reviewable open shopping items and not direct pantry mutations. Validation: `dart format` passed for touched Dart files; focused `flutter test test\features\shopping\presentation\providers\shopping_list_provider_test.dart` passed with 14 tests including localized Indonesian recommendations, pantry/current-shopping filtering, and vegan filtering; focused `flutter analyze lib\features\shopping\presentation\providers\shopping_list_provider.dart lib\features\shopping\presentation\widgets\shopping_list_tab_content.dart lib\l10n\app_localizations.dart lib\l10n\app_localizations_en.dart lib\l10n\app_localizations_id.dart test\features\shopping\presentation\providers\shopping_list_provider_test.dart` passed with no issues. Remaining Step 6 work: device smoke for English and Bahasa users with different pantry states, richer cooking-history/planned-recipe signals beyond pantry/computed staples, and a future preview/review sheet before adding suggested restock items.

### Step 7. Enrich Cooking Mode Voice Commands And Add Text-To-Speech

Goal: cooking mode should become genuinely hands-free: BUMBU can hear commands from the kitchen and speak steps, confirmations, and timer updates aloud in English and Bahasa Indonesia.

Tasks:

- Expand speech intent recognition beyond exact phrase matching. Equivalent phrases should map to the same intent, including mixed-language commands.
- Support core navigation intents: next step, previous step, repeat step, read current step, read ingredients, go to a numbered step, start/pause/finish cooking.
- Support timer intents: set/start/pause/resume/stop timer, ask remaining time, add time, and name a timer.
- Support cooking-help intents: explain a technique, ask how something should look, request substitutions, scale servings, and reduce spice.
- Support pantry/shopping intents during cooking: out of an ingredient, add to shopping, mark used, save leftovers, and remove from pantry.
- Support safety/recovery intents: stop listening, cancel, undo, what did you hear, repeat last command, help, and what can I say.
- Add text-to-speech for current step, repeated step, current-step ingredients, timer announcements, and voice-action confirmations.
- Add voice guide settings: voice guide on/off, auto-read next step, confirm actions aloud, timer announcements, voice language, and speech rate.
- Prefer the recipe language when reading original recipe text, but respect the app language and allow translated voice guidance when available.
- Keep spoken responses short and kitchen-useful: "Next step", "Timer set for five minutes", "Added garlic to shopping", or "I am not sure. Did you mean add garlic to shopping?"

English command examples:

- "Next step", "Previous step", "Repeat this step", "Read the current step", "Read the ingredients", "Go to step three".
- "Set timer for five minutes", "How much time is left?", "Add two minutes", "Name this timer rice".
- "What does simmer mean?", "Can I substitute butter?", "How should this look?", "Scale this for four people".
- "I am out of garlic", "Add garlic to shopping", "Mark eggs as used", "I used half the onion", "Save leftover rice".
- "Stop listening", "Cancel that", "Undo", "What did you hear?", "What can I say?"

Bahasa Indonesia command examples:

- "Langkah berikutnya", "Langkah sebelumnya", "Ulangi langkah ini", "Bacakan langkah sekarang", "Bacakan bahan", "Ke langkah tiga".
- "Atur timer lima menit", "Sisa waktunya berapa?", "Tambah dua menit", "Namai timer ini nasi".
- "Apa arti simmer?", "Bisa ganti butter?", "Harusnya kelihatan seperti apa?", "Sesuaikan untuk empat orang".
- "Bawang putih habis", "Tambahkan bawang putih ke belanja", "Tandai telur sudah dipakai", "Aku pakai setengah bawang bombai", "Simpan sisa nasi".
- "Berhenti mendengarkan", "Batalkan", "Undo", "Kamu dengar apa?", "Aku bisa bilang apa?"

Validation:

- Intent parser tests for English, Bahasa Indonesia, and mixed-language commands.
- Widget/provider tests for text-to-speech toggles and cooking-mode side effects.
- Device smoke from across a room, with kitchen noise, timers, and hands-free mode enabled.

Status on 2026-06-13: Step 7 voice implementation continued. Cooking voice command recognition was moved out of the widget into a pure Dart parser at `lib/features/cooking/domain/services/cooking_voice_command_parser.dart`, preserving existing hands-free commands while adding structured English/Bahasa intents for repeat/read current step, read ingredients, go to numbered step, remaining timer, add timer time, stop timer, cooking-help requests, pantry/shopping requests, stop listening, cancel, undo, what-heard, repeat last response, and help. `VoiceControl` now parses structured commands, keeps duplicate-command cooldown protection, and forwards commands to `CookingPage` for recipe/session-aware handling. Cooking mode can now speak current steps, ingredients, timer status, timer confirmations, help, and short fallback responses through a new `CookingVoiceGuideService` platform channel. Android uses native `TextToSpeech`; iOS uses `AVSpeechSynthesizer`; unsupported platforms fail silently with logging instead of blocking cooking mode. `CookingNotifier` gained `goToStep` so spoken numbered-step navigation resets step timers consistently with next/previous navigation. The cooking toolbar also replaced the remaining Material glyphs for large type and hands-free mode with Cupertino icons. A second slice added persistent voice guide settings to the existing Hive-backed `AppSettingsState`: voice guide on/off, auto-read next step, confirm actions aloud, timer announcements, voice language (`app`, English, or Bahasa Indonesia), and speech rate. Preferences now exposes these controls using localized copy, Cupertino switches, a segmented language control, and a Cupertino speech-rate slider. Cooking mode now respects these settings before speaking, uses the selected voice language for phrase text and TTS locale, and sends speech-rate data through the platform channel. Android debug native compile validation now passes for the TTS channel. A third slice added `cooking_voice_recipe_text.dart`, a cached-translation selector that lets spoken step and ingredient reading use `Recipe.translations[targetLanguage]` when available and safely fall back to original recipe text for missing or partial translation fields. This means a Bahasa voice guide can read cached Bahasa instructions/ingredients without triggering AI or Firestore, while English/original-language recipes stay untouched when the target language already matches the recipe. A fourth slice implemented conservative pantry/shopping voice actions after confirming the active Firestore database is Standard / Native at `projects/bumbu-351fc/databases/(default)`: "add garlic to shopping" / "tambahkan bawang putih ke belanja" now writes through the existing `ShoppingListController.addItem` merge path, "mark eggs as used" / "tandai telur sudah dipakai" checks the matching recipe ingredient in the active cooking session so normal finish-cooking pantry deduction can handle it, and "save leftover rice" / "simpan sisa nasi" appends a pantry line through `PantryRepository.appendSmartParseAdd`. The parser now extracts item subjects for common English and Bahasa shopping, used-ingredient, and leftover phrases, while the cooking page speaks concise success, unauthenticated, not-sure, or failure responses instead of the old unsupported-inventory fallback. A fifth slice fulfilled the deferred AI cooking-help voice intents: "explain this step", substitution help, scale-servings help, and reduce-spice help now build a short spoken Gemini request from the active recipe title, current step, ingredients, serving count, requested subject, and selected voice language. `CookingVoiceHelpService` uses Firebase AI direct Gemini fallback plumbing, sanitizes markdown/long output for text-to-speech, and `CookingPage` speaks a brief thinking phrase followed by the grounded answer or a graceful failure. A sixth slice extracted voice inventory subject cleanup and recipe-ingredient matching into `cooking_voice_inventory_matcher.dart`, so shopping/used/leftover commands can be tested against original and cached translated ingredient names without depending on widget-private methods. It strips filler words and trailing punctuation from spoken subjects, returns the original recipe ingredient row after translated matching, and keeps quantity labels centralized for shopping additions. A seventh slice extracted `cooking_voice_inventory_planner.dart`, which builds the exact write payloads for voice shopping additions, used-ingredient toggles, and leftover pantry drafts before the page calls the existing controllers/repositories. The planner tests caught and fixed a leftover naming bug from the old inline flow: spoken leftovers now save the dish name as the pantry draft name with `1 serving` as quantity/unit, instead of letting `serving` become part of the item name. Validation: `dart format` passed for touched Dart files; `flutter gen-l10n` regenerated checked-in localization classes earlier in Step 7; focused `flutter test test\features\cooking\cooking_voice_inventory_planner_test.dart test\features\cooking\cooking_voice_inventory_matcher_test.dart test\features\cooking\voice_control_test.dart test\features\cooking\cooking_voice_recipe_text_test.dart test\services\ai\cooking_voice_help_service_test.dart test\shared\providers\app_settings_provider_test.dart` passed with 33 tests; focused `dart analyze lib\features\cooking\domain\services\cooking_voice_inventory_planner.dart lib\features\cooking\domain\services\cooking_voice_inventory_matcher.dart lib\features\cooking\presentation\pages\cooking_mode_page.dart test\features\cooking\cooking_voice_inventory_planner_test.dart test\features\cooking\cooking_voice_inventory_matcher_test.dart lib\services\ai\cooking_voice_help_service.dart lib\services\ai\ai_providers.dart test\services\ai\cooking_voice_help_service_test.dart` passed; `flutter build apk --debug` passed earlier and produced `build\app\outputs\flutter-apk\app-debug.apk` with only the existing Kotlin Gradle Plugin migration warning from dependencies. Remaining Step 7 work: device smoke on Android/iOS for real microphone plus TTS from across a room and iOS native compile validation on a Mac.

### Step 8. Remove Material Back Buttons And Circular Loading From BUMBU Surfaces

Goal: BUMBU should consistently use Cupertino-style back affordances and iOS-style loading indicators.

Tasks:

- Audit `BackButton`, default Material app-bar back affordances, `Icons.arrow_back`, and `CircularProgressIndicator`.
- Replace them with the app's Cupertino icon/back-button pattern and existing iOS-style loading components.
- Centralize reusable loading/back controls so new pages do not reintroduce Material defaults.
- Include empty/error/loading states, dialogs, sheets, and route-level pages in the audit.

Validation:

- Static grep checks before and after implementation.
- Focused analyzer and representative widget tests for pages with replaced controls.
- Visual smoke on auth, settings, parser/import, recipe detail, shopping, pantry, and cooking mode.

Status on 2026-06-13: Step 8 cleanup completed for static code offenders and the shared app-bar path. Added `BumbuBackButton` as the shared Cupertino back affordance and switched the barcode scanner simulation app bar from `Icons.arrow_back` to that shared button. `AppleLoadingIndicator` now renders a `CupertinoActivityIndicator`, so BUMBU's existing loading wrapper no longer delegates to `CircularProgressIndicator.adaptive`. Replaced the remaining direct circular loaders in barcode scanner permission/camera initialization and report submission with `AppleLoadingIndicator`, and replaced the landing walkthrough's previous-command Material arrow with `CupertinoIcons.chevron_left`. A second slice made `AdaptiveAppBar` route-aware: when no custom leading is provided, it now supplies `BumbuBackButton` only if `Navigator.canPop()` is true, keeping root shell/workspace pages back-button-free while preventing pushed `AdaptiveAppBar` pages from falling back to Material's implied leading. Static grep now finds no `Icons.arrow_back`, no `CircularProgressIndicator(`, and no Material `BackButton(` usage in `lib` after excluding the shared `BumbuBackButton` class name. Added `bumbu_navigation_controls_test.dart` to verify the shared back button uses `CupertinoIcons.back` and the shared loading indicator renders `CupertinoActivityIndicator` rather than `CircularProgressIndicator`; extended `adaptive_layout_test.dart` to verify `AdaptiveAppBar` does not imply back on root routes and does use `BumbuBackButton` on pushed routes. Validation: `dart format` passed for touched Step 8 files; focused `flutter test test\shared\widgets\layout\adaptive_layout_test.dart test\shared\widgets\navigation\bumbu_navigation_controls_test.dart` passed with 10 tests; focused `dart analyze lib\shared\widgets\layout\adaptive_app_bar.dart lib\shared\widgets\navigation\bumbu_back_button.dart lib\shared\widgets\loading\apple_loading_indicator.dart lib\shared\widgets\media\barcode_scanner_view.dart lib\features\social\presentation\widgets\report_sheet.dart lib\features\auth\presentation\pages\landing_page.dart test\shared\widgets\layout\adaptive_layout_test.dart test\shared\widgets\navigation\bumbu_navigation_controls_test.dart` passed; static grep checks passed. Remaining Step 8 work: visual smoke on auth/landing, barcode scanner simulation and device camera states, report sheet submission, and a manual route walkthrough for any remaining default-implied backs not covered by `AdaptiveAppBar`.

### Step 9. Deduplicate Menus And Finish Real Settings Pages

Goal: settings should have one source of truth and no duplicated, dead, or placeholder-like menu actions.

Tasks:

- Create or use a settings registry so labels, icons, routes, embedded panes, and availability live in one place.
- Remove duplicated settings actions or route them to the same functional detail page.
- Implement missing settings functions or hide them until they are real.
- Keep tier/plan copy aligned with the existing tier rules: translation remains free, credit-metered actions stay explicit, and hardcoded subscription prices are avoided until store products exist.
- Preserve adaptive split-pane settings behavior while making phone routes and wide embedded panes consistent.

Validation:

- Tests for settings registry parity, route availability, and wide embedded selection.
- Manual smoke for every settings menu item on phone and tablet/desktop widths.

Status on 2026-06-13: Step 9 structural registry and informational-row cleanup completed. Added `profile_settings_registry.dart` as the source of truth for settings pane IDs, sections, routes, icons, auth requirements, and menu title/subtitle resolution. `ProfileMenuPage` now consumes that registry for the quick AI Credits/Bumbu Points cards and the grouped Account/Kitchen plus Trust/Plan menu rows, instead of repeating private enum values, route names, icons, titles, and subtitles directly in the menu builder. A second slice added `profile_settings_page_factory.dart`, which maps registered panes/routes to the real settings detail page widgets. The wide split-pane now uses `profileSettingsPageForPane`, and `app_router.dart` now builds every registered settings detail route through `profileSettingsPageForRoute(state.matchedLocation)`, so phone routes and embedded panes share one page mapping. A third slice made the remaining privacy/safety informational rows more honest: blocked users now reads the real `blockedUsersProvider` count and shows it in the subtitle, reports explain that submitted reports are stored for moderation review, privacy policy copy no longer implies an in-app policy link exists, and notification future-controls copy now distinguishes connected inbox actions from not-yet-connected device push switches. Added and expanded `profile_settings_registry_test.dart` and `settings_detail_copy_test.dart` to verify settings destination parity, route/page factory parity, unknown-route failure, and blocked-user count copy. Validation: `dart format` passed for touched settings/router/localization files; `flutter gen-l10n` regenerated checked-in localization classes after ARB updates; focused `flutter test test\features\profile\presentation\settings\settings_detail_copy_test.dart test\features\profile\presentation\settings\profile_settings_registry_test.dart test\features\profile\presentation\pages\profile_menu_adaptive_test.dart test\features\flow\app_feature_flow_contract_test.dart` passed with 16 tests; focused `dart analyze lib\features\profile\presentation\pages\settings_detail_pages.dart lib\l10n\app_localizations.dart lib\l10n\app_localizations_en.dart lib\l10n\app_localizations_id.dart test\features\profile\presentation\settings\settings_detail_copy_test.dart` passed, and the earlier focused registry/router analyzer passed. Remaining Step 9 work: smoke every settings item in phone and split-pane modes, and consider a future real blocked-user management page if unblock controls should become accessible from settings rather than only from social surfaces.

### Step 10. Redesign Batch Adding Review To Match BUMBU

Goal: pantry, shopping, receipt, and voice batch review should feel native to BUMBU rather than a mismatched utility sheet.

Tasks:

- Use design tokens for spacing, radius, typography, colors, and state styling.
- Reuse unified elements such as ingredient rows, confidence/provenance chips, quantity/unit controls, and primary/secondary action buttons.
- Avoid hardcoded colors, dimensions, copy, and ad hoc row styling.
- Show confidence, source, normalized quantity/unit, duplicate/conflict status, and clear edit/remove controls.
- Keep batch save as one guarded write path, not a loop through single-item add methods.

Validation:

- Widget tests for batch review states: valid item, low confidence item, duplicate, missing quantity, remove item, save batch.
- Visual smoke in pantry voice add, shopping voice add, and receipt import.

Status on 2026-06-13: Step 10 first implementation slice completed for the shared voice pantry/shopping batch review sheet. `VoiceItemBatchReviewSheet` now uses BUMBU design tokens and theme extension values for card surfaces, spacing, radius, typography, input borders, state chips, and primary/secondary actions instead of the old plain row-plus-divider form. Review rows now expose localized add/remove, ready/review, and voice-source chips; quantity and unit fields wrap responsively in narrow sheets; item names can wrap to two lines; the remove affordance uses a Cupertino icon and tooltip; confirmation keeps returning the existing `UnifiedItemData` contract while preserving original metadata such as note, shelf life, location, price, currency, and region fields. Added localized English and Bahasa batch-review strings and regenerated checked-in localization classes. Added `voice_item_batch_review_sheet_test.dart` covering localized state chips, edited values, removed rows, and returned reviewed data. Validation: `dart format` passed for the touched sheet, generated localization files, and test; focused `flutter test test\shared\widgets\inputs\voice_item_batch_review_sheet_test.dart` passed with 2 tests; focused `dart analyze lib\shared\widgets\inputs\voice_item_batch_review_sheet.dart test\shared\widgets\inputs\voice_item_batch_review_sheet_test.dart lib\l10n\app_localizations.dart lib\l10n\app_localizations_en.dart lib\l10n\app_localizations_id.dart` passed with no issues. Remaining Step 10 work: wire the same reviewed-card model into receipt import before writes, add upstream duplicate/conflict metadata so the sheet can show real duplicate/conflict chips instead of only confidence/source/action state, and revisit pantry/shopping reviewed-save internals so every confirmed batch is persisted through a true bulk write path rather than guarded per-item loops where repositories/controllers still force them.

Status on 2026-06-13: Step 10 receipt-review slice completed. Receipt scanning now splits into a charged/parsed pending batch and a separate reviewed commit path: `ShoppingListController.prepareReceiptImage` optimizes the image, spends the receipt OCR credit, parses with `GeminiReceiptParser`, builds `ReceiptShoppingDraft` rows with receipt confidence/status, warning, ingredient mapping, price, currency, category, and storage metadata, and returns a `PendingReceiptShoppingBatch` without writing to Firestore. `KitchenPage` now opens `VoiceItemBatchReviewSheet` with those receipt drafts before saving; canceling the sheet, losing the context before review, or confirming zero usable rows refunds the AI credit through `refundReceiptBatch`. Confirmed rows are committed with `commitReviewedReceiptBatch`, which preserves original receipt metadata by matching reviewed rows through the new optional `UnifiedItemData.sourceId`, so deleting one review row cannot accidentally commit another row's ingredient ID or warning. The old `processReceiptImage` method remains as a compatibility wrapper that prepares and immediately commits the original reviewed rows. Added a focused pure test for `buildReviewedReceiptShoppingItems` to verify edited/removed receipt review rows map by source ID and preserve receipt warning/ingredient metadata, and reran the shared batch-review widget test to confirm the new `sourceId` survives edits/removals. Validation: `dart format` passed for the touched shopping controller, kitchen page, shared item model, review sheet, and test; focused `flutter test test\features\shopping\presentation\providers\shopping_list_provider_test.dart test\shared\widgets\inputs\voice_item_batch_review_sheet_test.dart` passed with 17 tests; focused `dart analyze lib\features\shopping\presentation\providers\shopping_list_provider.dart lib\features\kitchen\presentation\pages\kitchen_page.dart lib\shared\widgets\inputs\unified_item_sheet.dart lib\shared\widgets\inputs\voice_item_batch_review_sheet.dart test\features\shopping\presentation\providers\shopping_list_provider_test.dart test\shared\widgets\inputs\voice_item_batch_review_sheet_test.dart` passed with no issues. Remaining Step 10 work: device smoke the full camera receipt flow including cancel/refund, all-items-removed refund, edited low-confidence rows, and successful commit; add real duplicate/conflict metadata chips; and later revisit pantry/shopping reviewed-save internals for true bulk write paths where controllers still force per-item operations.

Status on 2026-06-13: Step 10 reviewed shopping voice-save follow-up completed. `ShoppingListTabContent._addReviewedShoppingItems` no longer loops through `ShoppingListController.addItem` or `deleteItem` for each reviewed row. It now passes the reviewed batch and current shopping rows to `ShoppingListController.applyReviewedShoppingItems`, which resolves all reviewed removals into one de-duplicated `deleteItems` call and builds all reviewed additions into `ShoppingListItem` rows before one `_mergeShoppingItems` call. The controller now shares a `_needsMappingFor` helper between manual add and reviewed batch add so ingredient mapping behavior stays consistent. Added `reviewedShoppingRemovalIds` as a pure helper and covered duplicate/case-insensitive removal matching in `shopping_list_provider_test.dart`. Validation: `dart format` passed for the touched shopping provider, shopping tab widget, and test; focused `flutter test test\features\shopping\presentation\providers\shopping_list_provider_test.dart` passed with 16 tests; focused `dart analyze lib\features\shopping\presentation\providers\shopping_list_provider.dart lib\features\shopping\presentation\widgets\shopping_list_tab_content.dart test\features\shopping\presentation\providers\shopping_list_provider_test.dart` passed with no issues. Remaining Step 10 work is now narrower: device smoke for voice review add/remove batches, receipt camera review/refund/commit, duplicate/conflict metadata chips, and a future pantry reviewed-save bulk path if pantry repository APIs need more than the current guarded loop.

### Step 11. Polish Activity History Expansion And Monthly Stats

Goal: activity history should feel cohesive and accurate for the selected month and year.

Tasks:

- Remove line separators that make expanded history items feel visually broken.
- Use spacing, grouped content, or subtle surfaces for expanded details instead of divider lines inside the card.
- Make history stats derive from the selected month/year, not global or current-month-only data.
- Share one selected year-month state between the calendar, history list, and stats.
- Use timezone-aware month start/end boundaries.

Validation:

- Provider tests for selected month/year stats and timezone boundaries.
- Widget tests for expanded history item structure where feasible.
- Manual smoke for changing month/year, long histories, empty months, and expanded rows.

Status on 2026-06-13: Step 11 implementation completed for the local activity history/monthly stats path. `_MonthlyActivityStats` now receives the same `_visibleMonth` used by the calendar header/grid, shows that selected month/year in the stats header, and computes shopping spend, cooking cost, cooked count, average cost per serving, missing-price count, and currency from that selected month instead of `DateTime.now()`. Added `ActivityMonthRange`, `activityDateFallsInMonth`, and public `ActivityMonthlyStatsData` helpers so the selected-month behavior and local month-boundary handling are testable without a Firestore-backed widget pump. Expanded shopping history rows now use rounded `ExpansionTile` shapes and a grouped detail surface for item rows instead of plain child list rows that read like separators. Cooking history pantry deductions now use the same grouped detail surface, keeping expanded content visually inside the card. History date rows also use a simple ASCII time separator to avoid the older mojibake bullet showing in expanded history content. Validation: `dart format` passed for the touched activity page and new test; focused `flutter test test\features\activity\presentation\pages\activity_monthly_stats_test.dart test\features\activity\presentation\pages\activity_page_adaptive_test.dart test\features\activity\domain\services\activity_calendar_builder_test.dart` passed with 6 tests; focused `dart analyze lib\features\activity\presentation\pages\activity_page.dart test\features\activity\presentation\pages\activity_monthly_stats_test.dart test\features\activity\presentation\pages\activity_page_adaptive_test.dart test\features\activity\domain\services\activity_calendar_builder_test.dart` passed with no issues after a longer rerun. Remaining Step 11 work: manual smoke on device/emulator for changing month/year, empty selected months, expanded shopping/cooking cards, long item names, and real Firestore timestamp data around local month boundaries.

## Tier And Settings Implementation Correction

Status on 2026-06-11: Tier audit confirmed recipe translation is already implemented as a free action: `AiCreditPolicy.costFor(AiCreditAction.recipeTranslation)` is `0`, `recipeTranslationProvider` does not spend credits, and the focused policy test expects translation to remain free. The product plan is corrected accordingly: translation belongs in the baseline kitchen companion experience for all tiers. Credit-metered actions remain recipe import, receipt OCR, recipe adaptation, recipe price estimation, pantry meal suggestions, and video import when supported. Current tier entitlements in code are Free = 10 monthly credits, 3 daily guardrail, 1 account, 1 kitchen, not pooled; Plus = 180 monthly credits, 20 daily guardrail, 2 accounts, 1 kitchen, pooled; Pro = 600 monthly credits, 50 daily guardrail, 6 accounts, 2 kitchens, pooled. Settings implementation should expose these real entitlements and useful actions instead of placeholder-only menus.

Corrected implementation plan:

- Keep recipe translation free across Free, Plus, and Pro unless a future explicit pricing decision changes both policy and copy.
- Do not add `confirmAiCreditSpend` or `AiCreditService.spend` to the translation flow.
- Keep tier limits centralized in `AiCreditPolicy` and mirrored in Firestore household-member limits.
- Make settings pages functional: notification unread counts/actions, current tier/plan comparison, privacy data boundaries, account/profile navigation, AI credits, rewards, household settings, language/theme, and personalization.
- Avoid hardcoded subscription prices until App Store and Play Store products are connected.
- Add tests when tier policy changes so translation cost, pooled credit behavior, and account/kitchen limits cannot drift silently.

## Adaptive Layout Implementation Plan

Status on 2026-06-12: Product direction clarified. BUMBU does not need a broad visual redesign right now; the current design language should be preserved and made more capable. The next layout work should focus on adaptive architecture so the same kitchen companion experience works across small phones, regular phones, foldables, tablets, desktop/web, and watch-like companion surfaces without making the app feel like a stretched phone UI or a foreign redesign.

Status on 2026-06-12: Adaptive layout first implementation slice completed. Added shared responsive primitives without migrating the whole app shell yet: `BumbuBreakpoints` for mini/compact/medium/expanded/large screen classes and navigation modes, `AdaptiveContentWidth` for bounded desktop/web content, `AdaptiveTwoPaneLayout` for width-driven master-detail surfaces, `AdaptiveNavigationScaffold` for bottom navigation vs rail/extended rail rendering, and `AdaptiveRecipeGrid` for bounded feed/grid column counts. This deliberately preserves existing phone behavior and avoids app-wide layout churn until the primitives can be adopted screen-by-screen. Added focused tests covering breakpoint classification, phone vs rail navigation mode, grid column bounds, desktop content max width, compact vs expanded two-pane behavior, phone bottom navigation, larger-screen rail navigation, and mini-width grid rendering without layout exceptions. Validation: `dart format` passed for the new layout files and tests; focused `flutter test test\shared\widgets\layout\bumbu_breakpoints_test.dart test\shared\widgets\layout\adaptive_layout_test.dart` passed with 9 tests; focused `flutter analyze` passed for the new primitives and tests. Remaining adaptive layout work: apply the primitives to the app shell, then migrate home/search, recipe detail, pantry, shopping, cooking mode, and settings/profile one surface at a time with screenshot or widget coverage for small phone, regular phone, tablet, and desktop widths.

Status on 2026-06-12: Adaptive app-shell slice completed. `AppShell` now renders the existing floating bottom navigation on mini/compact phone widths, a `NavigationRail` on tablet/expanded widths, and an extended rail on desktop/large widths while preserving the existing `StatefulNavigationShell` branches and route behavior. Navigation destinations are centralized through `appShellNavigationItems` so bottom nav and rail stay in sync, including activity/chat badges. `FloatingNavBar.totalHeight(context)` is now breakpoint-aware and returns `0` when the shell uses rail navigation, preventing tablet/desktop screens from reserving empty phone-nav space at the bottom. The floating nav also uses tighter horizontal/bottom padding on mini widths to reduce overflow risk with five destinations. Added focused shell tests for compact phone bottom nav, mini-width floating nav, tablet rail, desktop extended rail, and phone-only bottom padding. Validation: `dart format` passed for shell/nav files and tests; focused `flutter test test\app\shell\app_shell_navigation_frame_test.dart test\shared\widgets\layout\bumbu_breakpoints_test.dart test\shared\widgets\layout\adaptive_layout_test.dart` passed with 14 tests; focused `flutter analyze` passed for shell, floating nav, adaptive primitives, and tests after removing a dead `activeIcon` fallback; rerun `flutter test test\app\shell\app_shell_navigation_frame_test.dart` passed with 5 tests. Remaining adaptive layout work: screen-level adoption of bounded content/two-pane/grid helpers, starting with home/search and recipe detail; manual or screenshot verification in a real Flutter viewport is still needed because these tests validate structure and overflow exceptions, not full visual polish.

Status on 2026-06-12: Home/search adaptive feed slice completed. Home now uses adaptive side padding and a responsive recipe sliver that preserves the existing one-column phone list while switching to a bounded multi-column fixed-height recipe grid on wider screens. Search now uses adaptive side padding, a bounded search/filter header, bounded account rows, phone list behavior for compact recipe results, and a multi-column recipe grid on wider screens. `BumbuBreakpoints` now exposes `contentSidePaddingForWidth` so feature screens can share the same compact/medium/expanded/large padding logic instead of inventing one-off desktop spacing. This slice intentionally does not add recipe-detail two-pane behavior yet; it only prevents home/search from feeling like stretched phone lists on tablet/desktop. Validation: `dart format` passed for touched breakpoint, home, search, and test files; focused `flutter test test\shared\widgets\layout\bumbu_breakpoints_test.dart test\shared\widgets\layout\adaptive_layout_test.dart test\app\shell\app_shell_navigation_frame_test.dart` passed with 15 tests; focused `flutter analyze` passed for `bumbu_breakpoints.dart`, `home_page.dart`, `search_page.dart`, and the breakpoint test; `flutter test test\features\home\recipe_card_test.dart` passed with 2 tests. Remaining adaptive layout work: visual/screenshot smoke for home/search at small phone, regular phone, tablet, and desktop widths; recipe detail two-pane layout; pantry/shopping split-pane workspaces; cooking mode tablet/foldable layout; settings/profile side-by-side menus.

Status on 2026-06-12: Recipe detail adaptive-width slice completed. Recipe detail now uses `AdaptiveContentWidth` and shared breakpoint side padding for the main recipe metadata/ingredients/cost body and for the steps section. Phone layout order and behavior remain unchanged, while tablet/desktop no longer stretch the entire detail column edge-to-edge. This is a low-risk foundation before a deeper two-pane recipe detail reorganization; it does not yet split ingredients/steps/provenance into separate desktop panes. Validation: `dart format` passed for `recipe_detail_page.dart`; focused `flutter analyze lib\features\recipe\presentation\pages\recipe_detail_page.dart lib\shared\widgets\layout\adaptive_content_width.dart lib\shared\widgets\layout\bumbu_breakpoints.dart` passed; focused `flutter test test\shared\widgets\layout\bumbu_breakpoints_test.dart test\shared\widgets\layout\adaptive_layout_test.dart test\features\home\recipe_card_test.dart` passed. Remaining recipe-detail adaptive work: visual/screenshot smoke at phone/tablet/desktop widths, then a true wide-screen two-pane pass that keeps media/title/actions, ingredients/cost, and steps readable without disrupting cooking-mode navigation.

Status on 2026-06-12: Kitchen pantry/shopping adaptive workspace slice completed. `KitchenPage` now preserves the existing tabbed `NestedScrollView` on mini/compact/medium widths, while expanded/tablet/desktop widths switch to a side-by-side pantry and shopping workspace with shared app-bar actions. The embedded `PantryListContent` and `ShoppingListTabContent` gained an optional `primary` scroll override so two wide-screen panes can scroll independently without competing for the route primary scroll controller. Added a focused adaptive decision test for the kitchen split breakpoint. Validation: `dart format` passed for touched kitchen, pantry, shopping, and test files; focused `flutter test test\features\kitchen\presentation\pages\kitchen_page_adaptive_test.dart test\shared\widgets\layout\bumbu_breakpoints_test.dart test\shared\widgets\layout\adaptive_layout_test.dart` passed with 12 tests; focused `flutter analyze lib\features\kitchen\presentation\pages\kitchen_page.dart lib\features\pantry\presentation\widgets\pantry_list_content.dart lib\features\shopping\presentation\widgets\shopping_list_tab_content.dart test\features\kitchen\presentation\pages\kitchen_page_adaptive_test.dart` passed. Remaining kitchen adaptive work: real viewport smoke at phone, tablet, desktop, high text scale, and long pantry/shopping item names; then deeper wide-screen refinements for filters, item-group panels, price/provenance summary placement, and mapping/review sheets.

Status on 2026-06-12: Cooking mode adaptive station slice completed. `CookingPage` now keeps the existing draggable ingredients sheet on phone/medium widths, while expanded/tablet/desktop widths move ingredients into a persistent right-side station panel so the active step, timers, voice controls, and next/back actions no longer reserve phone-sheet space. The step instruction is width-bounded on wide layouts, the app-bar recipe title/progress now ellipsize instead of overflowing, and checked ingredient deduction controls now wrap with `AmountAdjuster` instead of forcing a single long row. Added a focused breakpoint test for cooking station behavior. Validation: `dart format` passed for the cooking page and new test; focused `flutter test test\features\cooking\cooking_mode_adaptive_test.dart test\features\cooking\cooking_state_test.dart test\shared\widgets\layout\bumbu_breakpoints_test.dart` passed with 15 tests; focused `flutter analyze lib\features\cooking\presentation\pages\cooking_mode_page.dart test\features\cooking\cooking_mode_adaptive_test.dart` passed. Remaining cooking adaptive work: real viewport smoke for regular phone, tablet, desktop, high text scale, hands-free mode, alarm state, multiple timers, and long ingredient names; later polish can tune the wide panel width, keyboard focus order, and voice command affordances.

Status on 2026-06-12: Profile/settings adaptive split-pane slice completed. `ProfileMenuPage` now keeps the existing route-based settings menu on phone/medium widths, while expanded/tablet/desktop widths render a persistent left settings menu and an embedded right detail pane. The shared settings detail scaffold now supports embedded rendering, so account, preferences, notifications, privacy/safety, billing/plans, AI credits, and Bumbu Points are real functional detail pages in the right pane instead of placeholders. The household settings tile still opens its dedicated route because that page has its own Firestore/invite workflow and should get a separate adaptive pass. Settings tiles and compact metric cards now support selected states, long titles/subtitles are ellipsized, and the wide menu keeps a visible back action. Added a focused breakpoint test for profile/settings split behavior. Validation: `dart format` passed for touched profile/settings files and the new test; focused `flutter test test\features\profile\presentation\pages\profile_menu_adaptive_test.dart test\shared\widgets\layout\bumbu_breakpoints_test.dart` passed with 6 tests; focused `flutter analyze lib\features\profile\presentation\pages\profile_menu_page.dart lib\features\profile\presentation\pages\settings_detail_pages.dart test\features\profile\presentation\pages\profile_menu_adaptive_test.dart` passed. Remaining profile/settings adaptive work: real viewport smoke for phone/tablet/desktop, high text scale, unauthenticated state, long email/username values, keyboard focus traversal, and a dedicated household-settings adaptive pass.

Status on 2026-06-12: Household settings adaptive embedding slice completed. `HouseholdSettingsPage` now respects the shared embedded settings-pane scope, so the wide profile/settings layout can show household info, members, and owner invite controls in the right pane while preserving the standalone route and app bar on phone/medium widths. The no-household and unauthenticated states now render correctly in both standalone and embedded modes, and household member names/owner labels now ellipsize to reduce narrow-pane overflow risk. `ProfileMenuPage` now includes household as a selectable wide-screen pane instead of forcing a route transition on tablet/desktop. Added a focused breakpoint test for household settings split-pane behavior. Validation: `dart format` passed for touched household/profile files and the new test; focused `flutter test test\features\profile\presentation\pages\profile_menu_adaptive_test.dart test\features\profile\presentation\pages\household_settings_adaptive_test.dart test\shared\widgets\layout\bumbu_breakpoints_test.dart` passed with 8 tests; focused `flutter analyze lib\features\profile\presentation\pages\profile_menu_page.dart lib\features\profile\presentation\pages\household_settings_page.dart lib\features\profile\presentation\pages\settings_detail_pages.dart test\features\profile\presentation\pages\household_settings_adaptive_test.dart` passed. Remaining household/settings adaptive work: real viewport smoke for member lists, owner invite flow, no-household state, unauthenticated state, long household/member names, keyboard focus traversal, and Firestore-backed stream behavior on slow networks.

Status on 2026-06-12: Activity, notifications, chat, recipe editor, profile/social, auth, onboarding, and standalone pantry/shopping adaptive slices completed. Activity now keeps the tabbed phone flow on compact/medium widths and uses a split plan/history workspace on expanded widths. Notifications, chat room lists, chat bubbles, and the message composer now use adaptive side padding and bounded content widths so tablet/desktop screens do not stretch rows and bubbles edge-to-edge. Recipe editor content is bounded from medium widths upward; recipe detail keeps its earlier bounded-width adaptive body and now has a tested breakpoint helper for the planned true two-pane pass. Profile, edit profile, public user profiles, and follower/following lists now use bounded content frames, adaptive side padding, and ellipsized long names/usernames/websites/handles. Auth, forgot password, username setup, verification waiting, landing, and onboarding flows now bound their form/card/walkthrough regions on medium+ widths while preserving the current phone-first visual design. Standalone pantry and shopping routes now wrap their embedded list content in `AdaptiveContentWidth`, complementing the main kitchen split workspace. Added focused adaptive tests for activity, chat, recipe/editor helpers, profile/social helpers, auth/onboarding helpers, and standalone pantry/shopping helpers. Validation: `dart format` passed for touched final-slice files; focused adaptive tests passed with `flutter test test\features\profile\presentation\pages\profile_detail_adaptive_test.dart test\features\auth\presentation\pages\auth_adaptive_test.dart test\features\activity\presentation\pages\activity_page_adaptive_test.dart test\features\chat\presentation\pages\chat_adaptive_test.dart test\features\recipe\presentation\pages\recipe_adaptive_test.dart test\shared\widgets\layout\bumbu_breakpoints_test.dart`; route wrapper rerun passed with `flutter test test\features\kitchen\presentation\pages\kitchen_page_adaptive_test.dart test\features\profile\presentation\pages\profile_detail_adaptive_test.dart test\features\auth\presentation\pages\auth_adaptive_test.dart test\shared\widgets\layout\bumbu_breakpoints_test.dart`; targeted `flutter analyze` passed for the final pantry/shopping/profile/auth/onboarding pages and tests. Remaining adaptive work before calling the initiative externally complete: user smoke test across small phone, regular phone, foldable/tablet/desktop widths, high text scale, long localized strings, and real data. The main known refinement is the deeper recipe-detail wide-screen reorganization into true structured panes for media/title/actions, provenance/cost/ingredients, and steps; current recipe detail is bounded and safer on wide screens but not yet a full desktop two-pane composition.

Principles:

- Preserve the current BUMBU design language, navigation intent, typography scale, trust/provenance language, and calm kitchen-companion feel.
- Treat adaptive layout as product behavior, not decoration: wider screens should reveal more useful kitchen context, not just add empty space.
- Use shared responsive primitives before touching many feature screens, so future screens inherit the same breakpoint and pane logic.
- Keep phone layouts as the baseline; no large-screen change should make the small-screen app heavier or less readable.
- For watch-sized surfaces, do not attempt to fit the full app. Treat them as companion remotes for cooking steps, timers, shopping checks, and quick voice actions.
- Validate by device class and orientation, including text scale and foldable hinge/posture assumptions where Flutter APIs allow it.

Target device behavior:

- Small phone: single-column layout, stricter chip limits, wrapped titles, compact headers, reduced horizontal stat rows, and no reliance on side-by-side controls.
- Regular phone: current bottom-navigation and single-column flows remain the default.
- Foldable closed: regular phone layout.
- Foldable open: two-pane layouts where useful, such as recipe/search list plus detail, pantry category plus item list, or shopping groups plus selected group details.
- Tablet: navigation rail or side navigation, wider detail layouts, persistent context panels, larger cooking-mode controls, and split pantry/shopping workspaces.
- Desktop/web: sidebar navigation, bounded content width, multi-column recipe/search/filter surfaces, persistent filters, split panes for operational flows, and keyboard/mouse-friendly hit targets.
- Smartwatch/watch companion: cooking step viewer, timer controls, next/previous step, shopping checklist glance, mark-done actions, voice note/quick pantry add, and active-cooking status only.

Implementation slices:

1. Add shared adaptive primitives:
   - `BumbuBreakpoints` for compact, medium, expanded, large, and watch/mini thresholds.
   - `AdaptiveScaffold` for bottom nav vs navigation rail/sidebar selection.
   - `AdaptiveNavigation` so route destinations are defined once and rendered appropriately per screen class.
   - `ResponsivePane` / `AdaptiveTwoPaneLayout` for master-detail surfaces.
   - `AdaptiveContentWidth` so desktop/web content is bounded instead of stretched edge-to-edge.
   - `AdaptiveRecipeGrid` / reusable responsive list-grid helpers for recipe feeds and cards.

2. Apply the primitives to the app shell:
   - Keep bottom navigation on compact phones.
   - Use navigation rail/sidebar on tablet and desktop widths.
   - Preserve existing route names and deep links.
   - Keep floating/bottom nav padding relationships intact for screens that already depend on `FloatingNavBar.totalHeight(context)`.
   - Add focused layout tests for destination parity across compact and expanded shells.

3. Adapt the highest-impact core-loop screens:
   - Home/search: one-column feed on phones, grid or list-detail split on tablet/desktop, persistent filters on wide screens.
   - Recipe detail: single scroll on phones, media/title/actions plus ingredients/steps/provenance in wider structured sections on tablet/desktop.
   - Pantry: category/storage filters and item list can become side-by-side on tablet/desktop.
   - Shopping: shopping groups, item list, price/provenance summary, and mapping/review panels can use split panes on wide screens.
   - Cooking mode: tablet/foldable layout should prioritize large step text, timers, ingredients, hands-free controls, and next action visibility.
   - Profile/settings: settings menus and detail pages should become side-by-side on wide screens instead of stacked placeholder-like routes.

4. Add foldable and very-small-screen handling:
   - Audit horizontal rows, chips, trust labels, badges, stat rows, and action bars for overflow at narrow widths and higher text scale.
   - Add compact variants for recipe trust labels, user badges, pantry/shopping list rows, calendar/activity headers, and settings cards.
   - Prepare foldable two-pane behavior with a hinge-safe layout boundary when platform support is available; until then, use width-driven master-detail as the practical baseline.

5. Define watch companion scope separately:
   - Do not port the whole Flutter app to watch-sized UI.
   - Create a companion interaction model for active cooking, timers, shopping checklist, and quick voice capture.
   - Defer native watch implementation details until the main adaptive Flutter surfaces are stable.

Validation:

- Widget/layout tests for shared breakpoints, adaptive scaffold destination parity, and two-pane selection behavior.
- Golden or screenshot checks for representative compact phone, small phone, tablet, and desktop widths for home/search, recipe detail, pantry, shopping, cooking mode, and settings.
- Focused analyzer on each adaptive slice.
- Manual smoke on at least one small phone size, one regular phone size, tablet/desktop viewport, and rotated orientation before treating the work as complete.
- Accessibility checks for text scale, touch target sizes, focus/keyboard traversal on web/desktop, and no important actions hidden behind hover-only behavior.

## Validation Rules For Next Code Pass

- Do not loosen Firestore rules without emulator tests that reproduce the failing app action and deny cross-user/cross-household abuse.
- Prefer focused tests for each fixed flow before broader `flutter test`.
- For Flutter/Dart commands, follow `AGENTS.md`: run important commands with `sandbox_permissions: "require_escalated"`, short justification, and narrow prefix rule.
- After any substantive implementation, update this context with what changed, what passed, and what remains.

## Deferred

- B2B/commercial kitchen features.
- Video-source parsing from YouTube/TikTok/Reels.
- Heavy Bumbu Points gamification.
- Broad visual redesigns unrelated to the current reliability or adaptive-layout work. Adaptive layout is active product infrastructure, not deferred decoration.
- Cleanup-only refactors that do not reduce current user-visible risk.
