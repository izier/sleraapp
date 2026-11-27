# Slera — 2027 Global Business Strategy, Market Research & Phased Execution Plan

> **`[Status: Active — 2027 Launch Strategy]`**<br>
> **Last verified against code: 2026-11-27**<br>
> **Target Launch Window:** Early–Mid 2027 (Global-First B2C Launch)<br>
> **Founder Context:** Solo developer pre-launch (bootstrapped), preserving clean investor/donor optionality post-traction<br>
> **Last Updated:** November 27, 2026<br>
> **Related Docs:** [Docs Index](./README.md) · [Master Product](./master/MASTER_PRODUCT.md) · [Master Roadmap](./master/MASTER_ROADMAP.md) · [Rights & Risk](./master/MASTER_RIGHTS_RISK.md) · [Slera Description](./technical/slera_description.md) · [AI Context](./AI_CONTEXT.md) · [Archived Food Intelligence Memo](./archive/slera_food_intelligence_blueprint.md)

---

## 1. Executive Verdict: Beat vs. Complement in 2027

`[Status: Active]`

**Brutal reality check:** As a solo developer launching in early-to-mid 2027, Slera **cannot** beat Instagram, TikTok, ChatGPT, Gemini, or VC-backed importers like ReciMe head-on at the *short-form video discovery* or *one-tap US delivery checkout* layer. Trying to compete as "an AI recipe saver + another food social feed" will get Slera crushed.

Between 2025 and late 2026, the "see a recipe video → get a grocery list" loop became commoditized by trillion-dollar **agentic commerce**:
- **Meta Muse inside Instagram DMs** (rolled out across the US, Canada, Mexico, Japan, and Singapore, with saved-content organization launching in the US and Canada) reads saved Instagram Reels, scales portions, deduplicates ingredients, remembers basic staples, and connects directly to **Gopuff (15-minute delivery), Instacart, Walmart (Agent Gateway), and Loblaw**.
- **OpenAI (ChatGPT + Instacart)** and **Google (Gemini + Instacart)** turn conversational meal prompts into in-chat grocery carts with local store availability and checkout.
- **TikTok + Instacart** closed the loop on shoppable videos (`#CartIt`) and CPG retail media ads.
- **ReciMe** (VC-backed) scaled to ~500,000–600,000 monthly downloads and an estimated \$1M–\$2M/month in App Store/Google Play revenue by aggressively gating free users at 5 saved/imported recipes/week and charging ~\$39.99/year after a 7-day credit-card trial.

**However, Big Tech's move created a durable, high-value wedge that Slera is already architected to own:**

> **Core Positioning Thesis:** **Complement** Instagram, TikTok, and YouTube at the *Discovery Layer*. **Beat** them at the *Kitchen Execution, Anti-Waste Economics, Household Multiplayer OS, and Authentic Cooking Memory Layers*—where Big Tech's business model actively prevents them from winning.

### Five Structural Reasons Meta Muse Cannot Kill a Properly Positioned Slera
`[Status: Active]`

1. **Incentive Misalignment:** Meta, Instacart, Walmart, and Gopuff profit when households **buy more groceries**. They have zero commercial incentive to track expiring fridge items, leftovers, or real home budgets and tell a user: *"Don't order anything tonight—cook what's already in your kitchen for \$2.80."*
2. **Walled-Garden Blindness:** Meta Muse lives inside Meta's ecosystem. Real cooks save recipes from TikTok, YouTube, Instagram, NYT Cooking, blogs, WhatsApp family chats, and physical cookbooks.
3. **Chat Threads Are Awful Kitchen UIs:** Cooking with wet, oily hands inside an Instagram DM or ChatGPT thread fails in practice. Guided step-by-step execution, inline Metric/Imperial toggles, multi-step timers, voice assistance, and post-cook pantry deductions require a dedicated, calm native Kitchen OS.
4. **North America Delivery Bias:** Meta Muse's delivery connectors and ChatGPT/Gemini's Instacart pipelines are heavily **US/Canada delivery-centric**. Globally—and for budget-conscious shoppers in the US, UK, EU, AU, and SEA buying at Aldi, Lidl, Tesco, Trader Joe's, Asian/Latin grocers, or wet markets—over 80% of grocery spend remains physical or multi-merchant.
5. **Privacy & Trust Erosion:** Meta's mid-2026 *Muse Image* auto-opt-in controversy (rapidly rolled back after creator/union backlash) and cross-app data bug reports reinforced consumer skepticism toward Meta AI. Combined with **Yummly's abrupt shutdown on December 20, 2024** (erasing saved recipe boxes overnight) and **Paprika 4's subscription backlash**, trustworthy, private-by-default, exportable kitchen tools have real user demand.

---

## 2. 2026–2027 Competitive Landscape & Deep UI/UX Gap Analysis

`[Status: Active]`

### 2.1 High-Level Archetype Matrix
`[Status: Active]`

| Archetype & Key Players | 2026 Strengths & Traction | Structural Weaknesses & User Pain Points | Slera Strategy (Beat vs. Complement) |
| :--- | :--- | :--- | :--- |
| **Big Tech AI Agents**<br>Meta Muse (IG DMs), ChatGPT + Instacart, Gemini + Instacart | Zero friction inside daily super-apps; 1-tap US/CA checkout (Gopuff, Instacart, Walmart). | Walled gardens; incentivize *overbuying*; zero real-time pantry/leftover tracking; poor messy-hands cooking UI; privacy distrust; weak outside North America & non-Western cuisines. | **Complement discovery; beat execution.** Slera is the neutral home where saved inspiration becomes cheaper, waste-free meals. |
| **Social-to-Recipe Importers**<br>ReciMe, Spillt, Deglaze, Peel, Pluck | Strong TikTok/IG growth; ReciMe pulls ~\$1M–\$2M/mo; Spillt taps Gen-Z friend recipe activity. | Heavy user backlash against tight free paywalls (ReciMe 5-recipe limit, ~\$39.99/yr); grocery unit-merging bugs; shallow pantry & guided cooking depth; sparse friend feeds. | **Beat on value-per-dollar & depth.** `0`-Spark deterministic Schema.org/Paprika imports + real household pantry/costing + fairer PPP pricing. |
| **Ecosystem / Hardware Apps**<br>Samsung Food (ex-Whisk), Instacart Clementine | Free core features; large backing; appliance and grocery catalog hooks. | Frequent Instagram/TikTok parse failures & blank templates; redirects back to ad-heavy blogs for directions; rigid Mon–Sun calendar; Vision AI locked to Samsung Bespoke hardware. | **Beat on UX reliability, neutrality & pantry realism.** Works equally across iOS, Android, and Web with zero hardware lock-in. |
| **Indie Power-User Managers**<br>Paprika 4, Pestle, Crouton, Mela, Umami | Loyal power users; clean local-first clipping; strong iOS reputation; Umami's cross-OS Family Sharing & exports. | Paprika 4 angered longtime buyers with recurring subscriptions & dated UI; Pestle/Crouton/Mela are Apple-only (Crouton faced an early-2026 App Store removal scare); minimal pantry/price AI. | **Beat on cross-platform + multiplayer household sync + modern AI.** Offer `0`-Spark `.paprikarecipes` migration & 1-tap JSON/MD export. |
| **Legacy UGC & Media**<br>Cookpad, Yummly (Shut Down), Mob, NYT Cooking | Hyper-local UGC communities & Cooksnaps (Cookpad); high-production video & decision-fatigue filters (Mob). | Yummly shut down Dec 2024; Cookpad revenue declining (~\$31.8M TTM) under subscription fatigue; Mob gates previously free recipes at ~\$59.99/yr; static recipes ignore pantry/allergies/prices. | **Beat on personalization & closed loop.** Adapt *any* recipe to a household's pantry, budget, and dietary safety rules. |

### 2.2 Detailed Competitor UI/UX Benchmark (2025–2026 Live Flows)
`[Status: Active]`

Live market benchmarking across **13 competitor entries** reveals exactly where Slera already leads and where UI/UX friction must be closed before Q2 2027 public launch:

| Competitor | Concrete UI/UX Patterns | Onboarding & Retention Hooks | Localization & Commerce Practices | Slera Comparison & Gap |
| :--- | :--- | :--- | :--- | :--- |
| **Meta Muse** (IG DMs) | Native IG DM threads; saving a Recipe Reel triggers a prompt to organize into Collections or forward to Muse (*"Turn this saved pasta recipe into a grocery list for four"*); compiles cart inside DM with 1-tap approval gate. | Zero-app-install friction inside daily IG habit; one-time staple exclusion memory (olive oil, oat milk). | **Gopuff**, **Instacart**, **Walmart**, **Loblaw**; heavily North America-biased. | **Slera wins** on multi-source capture, guided Cooking Mode, pantry/expiry tracking, and non-NA regions. **Gap:** Slera requires Share Extension / paste step outside IG. |
| **ChatGPT + Instacart** | Conversational meal-plan generation + `@Instacart` cart building via OpenAI Instant Checkout; supports fluid dietary/serving swaps (*"Swap beef for vegetarian and recalc for 4"*). | Leverages daily AI chat habit; instant weekly meal planning with zero extra app setup. | Instacart maps abstract recipe phrases (*"1 bunch dill"*) to local US/CA store SKUs, live prices, and stock. | **Slera wins** on persistent household pantry state (`RecipePantryMatcher`), timers, and zero-prompt repeat-cook memory. **Gap:** Slera's US/CA `createinstacartrecipelink` is implemented behind `feature_instacart_idp_enabled` (pending live IDP key). |
| **Gemini + Instacart** | Conversational meal-plan and recipe cart assembly inside Google `AI Mode` / Gemini search journeys, bridging search intent directly to Instacart cart creation. | Embedded inside default Android/Google search surfaces; zero extra app onboarding. | US/CA Instacart store catalog & SKU matching; limited non-NA cart checkout. | **Slera wins** on private household vault, Cooking Mode execution, and anti-waste savings economics. **Gap:** Google Search intent captures top-of-funnel unless Slera wins post-save retention. |
| **ReciMe** | Share-sheet import from IG, TikTok, YouTube, FB, Pinterest + cookbook photo OCR; standardized recipe card, aisle-sorted grocery list, and calendar meal planner. | **15–30 screen interactive onboarding** (pain points, goals, frequency sliders, contextual pre-permission notification prompt *"When do you think about what to cook?"*); ~20–22% trial activation; **5 free imports/wk** cap + ~\$39.99/yr after 7-day CC trial. | Multilingual social NLP extraction, Standard-to-Metric toggles, and regional grocery delivery links. | **Slera wins** on `0`-Spark Schema.org/Paprika imports, no-CC 14-day Reverse Trial, and deeper pantry/costing. **Gap:** Slera's 2-step onboarding lacks ReciMe's contextual meal-time notification hook & immediate "Import your first recipe" aha flow. |
| **Spillt** | Browser & share-sheet "Quick Save" linking back to creators; AI handwritten/family card OCR; friend **Activity Feed**, **Collaborative Collections** (potlucks), no-sleep cooking mode. | Social proof (*"My friend made this and gave it 5 stars"*) and collaborative group planning hooks. | Primarily English / US-centric grocery links (Instacart, Amazon Fresh, Whole Foods). | **Slera wins** on clean 4-tab `FloatingNavBar`, in-app recipe parsing (never dumping cooks onto ad-heavy food blogs), and pantry economics. **Gap:** Slera shares Spillt's sparse-feed risk when a user's friend circle is empty. |
| **Samsung Food** (ex-Whisk) | Massive web clipper + community + Mon–Sun meal planner + shopping list + Samsung Food+ (\$59.99/yr) Vision AI pantry & Bespoke fridge sync. | Free broad recipe catalog + seamless cross-device web/mobile account (`app.samsungfood.com`). | Multi-language community across NA/EU/Asia; NLP unit conversion; regional retail links with local currencies. | **Slera wins** on reliable parsing, in-app guided steps, and hardware neutrality. **Gap:** Samsung Food users also complain about rigid Mon–Sun calendars—confirming Slera needs an undated "Cook Next Queue" alongside its calendar. |
| **Paprika 4** | Offline-first vault; built-in browser clipper; Cook Mode with wakelock, step highlighting, **inline step-ingredient cross-off**, tap-to-start auto-timers, hands-free voice, and 0.5x/2x scaling. | Free up to 50 recipes (single device); ~\$14.99/yr unlocks unlimited recipes, cross-platform sync, social/OCR imports, nutrition, and family sharing. | Built-in Metric/Imperial toggle, aisle-sorted lists, local currency expense tracking, and `.paprikarecipes` backup format. | **Slera wins** on modern UI, pantry rescue, price intelligence, and `0`-Spark `.paprikarecipes` migration. **Gap:** Slera lacks Paprika's inline step-ingredient cross-off inside active Cooking Mode steps. |
| **Pestle** | Ultra-clean iOS/iPadOS big-text step UI, auto-timers, SharePlay/Live Activities, hands-free control, and clean meal calendar. | Apple-ecosystem polish and native iOS Share Sheet ergonomics. | Apple-only lock-in; basic US/Metric recipe scaling; limited AI pantry/price intelligence. | **Slera wins** on iOS + Android + Web parity, household multiplayer sync, and budget tracking. **Gap:** Pestle's calm typography and spacious card cadence beat Slera's dense Home stack. |
| **Crouton** | Minimalist iOS/iPadOS cooking interface with large step typography, hands-free navigation, quick meal planner, and fast URL capture. | Calm zero-bloat UX and low-friction iPad stand cooking experience. | Apple-only lock-in (faced a brief early-2026 App Store removal scare); minimal AI pantry or regional pricing depth. | **Slera wins** on cross-platform portability, Android/Web support, and household savings. **Gap:** Crouton proves Home/Cook surfaces feel calmer with fewer stacked widgets above the fold. |
| **Mela** | Minimalist RSS/food-blog reader + clean Safari/web recipe viewer and markdown-friendly recipe manager. | Zero clutter; respects editorial blogs while extracting clean ingredient/step views. | Apple-only; no grocery checkout or multi-region price baselines. | **Slera wins** on full closed-loop pantry/shopping/social workflows. **Gap:** Mela's clean RSS/blog discovery pattern avoids the empty social feed problem entirely. |
| **Umami** | Modern cross-platform UI + web app (`umami.recipes`) + **cross-OS built-in Family Sharing** (up to 5 iOS+Android members under 1 sub without auto-exposing private cookbooks) + multi-format export (PDF, MD, HTML, TXT, JSON Schema). | 30-day trial + monthly/annual/lifetime + explicit cross-OS family sharing (`Settings > Family > Add Member`). | Clean JSON Schema & multi-format portability; URL + Chrome extension clipping. | **Slera wins** on `120`/`300` pooled Sparks, Pantry Rescue, In-Store Mode, and price tracking. **Gap:** Umami communicates cross-OS Family Sharing and export trust far more clearly on its paywall and onboarding surfaces. |
| **Cookpad** | Everyday peer-to-peer UGC; **Cooksnaps** (post-cook photo + note feedback loop to authors); URL + cookbook OCR import; simple recipe-linked shopping lists. | Free publishing & Cooksnaps sustain supply; **Cookpad Premium** (\$1.99–\$4.99/mo localized) highlights popularity filters and explicit ***"Ad-free. Always"*** cooking UX. | Hyper-localized regional communities (JP, ID, ES, UK, US, Arabic) + automatic cross-cultural recipe translation. | **Slera wins** on pantry matching, substitution intelligence, price estimation, and 9:16 `SleraCookCardCanvas`. **Gap:** Slera's `AppPaywallSheet` should echo Cookpad's crisp ***"Ad-free cooking, always"*** promise and surface Plates as a structured Cooksnaps-style memory loop. |
| **Mob** | Chef-video-first discovery; fridge-ingredient & dietary/macro filters; dynamic portion sizing + aisle-sorted shopping + weekly meal planner. | Weekly free recipe rotation; **7-day free trial** → ~\$9.99/mo or ~\$59.99/yr paywall gates full archive, macros, and collections. | Strong UK/EN editorial framing (British ingredients, metrics, supermarket aisles). | **Slera wins** on universal personal recipe vault (`0`-Spark imports) and fairer pricing. **Gap:** Mob's UK-native ingredient terminology and decision-fatigue filters show what Tier-1 localization quality looks like. |

### 2.3 Flow-by-Flow UI/UX Audit: Slera Live Chrome Mobile vs. Market Leaders
`[Status: Active]`

Combining Survey 2's code inspection with M1's live `390x844` Chrome Mobile CDP audit highlights six concrete UI/UX gaps:

1. **Onboarding & Trial Framing (`onboarding_flow_page.dart`, `app_paywall_sheet.dart`):**
   - *Current Slera:* Fast 2-step onboarding (`_QuickSetupStep` + `_KitchenStaplesStep`, `Skip` available) and automatic server-granted 14-day Plus Reverse Trial (`onUserCreatedGrantReverseTrial` / `claimreversetrial`).
   - *Gap:* Unlike ReciMe's goal framing + contextual meal-time notification prompt, Slera drops new cooks straight onto `HomePage` without prompting a "first recipe import" aha moment or meal-time reminder opt-in. `AppPaywallSheet` is mostly reactive (shown on quota/gate hits) and lacks Umami's prominent cross-OS household sharing clarity and Cookpad's *"Ad-free cooking, always"* framing.
2. **Home Information Density vs. Empty-Feed Trap (`home_page.dart`):**
   - *Current Slera:* Leads with 5 vertical Kitchen OS modules (`HomeQuickActionBar`, `HomeKitchenPulseStrip`, `HomeDailyFocusCard`, `HomePantryRescueStrip`, `_HomeSavedLibraryShelf`) followed by `SleraSectionHeader`, `For You | Following` `SleraTabBar`, filter chips (`All`, `Recipes`, `Plates`, `Ready to Cook`, `Pantry Match`), and `_HomeContextNudge` before the first feed card.
   - *Gap:* On a `390x844` mobile screen, stacking 5 dashboard strips + tabs + filters + nudge pushes the primary feed/cook cards well below the fold compared to Crouton/Umami/Paprika's calm focus. Furthermore, in fresh Tier-1 markets without dense local creators, the `For You | Following` feed still risks Spillt's sparse-feed look unless foregrounded behind personal Kitchen OS / Cook Log.
3. **Capture & Portability Discoverability (`recipe_import_sheet.dart`, `saved_recipes_page.dart`, `storage_management_page.dart`):**
   - *Current Slera:* `0`-Spark deterministic Schema.org/JSON-LD, `.paprikarecipes`/`.json` import, and 1-tap `.json`/`.md` backup export match Umami's trust bar and beat ReciMe/Paprika backlash.
   - *Gap:* Live Chrome QA observed that video file upload (`_pickAndParseVideo`) only surfaces inside `_ImportStatus` after a `needsMoreContent` fallback rather than as a top-level import option, and backup/export entry points live inside `SavedRecipesPage` / `StorageManagementPage` rather than being highlighted as a trust promise during onboarding/profile.
4. **Cooking Mode & Meal Planning Queue (`cooking_mode_page.dart`, `recipe_detail_page.dart`):**
   - *Current Slera:* `WakelockPlus`, horizontal step `PageView`, synced embeds, `StepTimerParser` auto-timers, `CookingVoiceGuideService`, `TasteRescueSheet`, `DraggableScrollableSheet` ingredients drawer, `RepeatCookBanner` (`tweakNote` + `rating`), and post-cook `DeductionReviewSheet` → `SharePlateSheet` are strong parity with Paprika 4 / Crouton.
   - *Gap:* Slera lacks Paprika 4's inline ingredient cross-off directly inside individual cooking steps (requiring users to pull up the bottom ingredient sheet) and uses a date-bound cooking calendar in Activity without an undated flexible **"Cook Next Queue"** (a top complaint against Samsung Food's rigid Mon–Sun calendar).
5. **Pantry Realism, Grocery Normalization & Non-IDP Store Export (`shopping_list_tab_content.dart`, `shopping_aisle_sorter.dart`, `grocery_ecommerce_service.dart`):**
   - *Current Slera:* Phase 2 `ShoppingAisleSorter` (`InStore` mode: `Produce → Protein → Dairy → Pantry → Beverages → Frozen → Other` + collapsed `In Cart`), 1-tap `_ActualPriceCaptureSheet`, and US/CA `createinstacartrecipelink` IDP proxy close the North American and physical-shopper gaps.
   - *Gap:* Outside US/CA IDP, Tesco/Carrefour/Woolworths/Coles/Sayurbox still fall back to clipboard copy + searching `items.first.name` only. Additionally, ReciMe's #1 user complaint (broken quantity unit merging like `1 cup + 2 cups`) underscores that Slera must keep `UnitConverter`-backed grocery consolidation razor-sharp across UK/AU/US volume definitions.
6. **Cook Cards & Social Feedback Loops (`slera_cook_card_canvas.dart`, `kitchen_savings_card.dart`, `share_plate_sheet.dart`):**
   - *Current Slera:* 9:16 `SleraCookCardCanvas` (`RepaintBoundary` → `85,720`-byte Web PNG via `ShareCardService.shareStoryImage`), `KitchenSavingsCard`, `RepeatCookBanner`, and `rendersharecard` strict `visibility === "public"` enrichment give Slera a differentiated "Strava for Home Cooking" artifact.
   - *Gap:* Post-cook sharing can learn from Cookpad's **Cooksnaps** loop—attributing private/public Plate feedback cleanly back to recipe authors/friends without forcing users into a noisy public social network.

### 2.4 Competitor-Inspired UI/UX Redesign Backlog (Pre-Beta / Phase 3–4)
`[Status: Planned]`

Per M1/M2 scope discipline, broader UI/UX redesigns are logged here for Phase 3–4 execution rather than expanding pre-QA bug-fix code scope:

1. **Tighten Home Above-the-Fold Density (`home_page.dart`):** Collapse or merge redundant top strips (`HomeKitchenPulseStrip` + `HomeDailyFocusCard` + `HomeQuickActionBar`) into a crisp 2-tier Kitchen OS hero so first-screen `390x844` viewports immediately surface actionable `Ready to Cook` / `Saved` cards without vertical fatigue.
2. **Eliminate Empty-Feed Risk in Cold Markets (`home_page.dart`):** Re-weight default Home view toward personal **Cook Next Queue + Pantry Rescue + Your Cook Log** when `Following` is empty, keeping public `For You` discovery secondary until localized cohort density exists.
3. **Post-Onboarding "Aha" Import + Meal-Time Reminder Hook (`onboarding_flow_page.dart`, `notification_service.dart`):** Add an optional final onboarding card offering **1-tap "Import your first recipe"** (paste link or `.paprikarecipes`) plus ReciMe-style contextual meal-time notification framing (*"When do you usually decide what's for dinner?"*).
4. **Upgrade Paywall & Trust Copy (`app_paywall_sheet.dart`):** Add Cookpad-style ***"Ad-free cooking, always"*** badge, Umami-style **cross-OS Household Sharing (`2` accounts on Plus / `6` on Pro across iOS, Android & Web)** callout, and surface `0`-Spark `.json`/`.md` portability reassuringly in Profile/Onboarding.
5. **Undated "Cook Next Queue" & Inline Step-Ingredient Cross-Off (`activity_page.dart`, `cooking_mode_page.dart`):** Add an undated flexible meal queue alongside the calendar (beating Samsung Food) and tap-to-strike inline step ingredients inside Cooking Mode (matching Paprika 4).
6. **Surface Video Upload & Consolidated Grocery Polish (`recipe_import_sheet.dart`, `shopping_list_tab_content.dart`):** Promote local video upload (`2` Sparks) to a top-level import chip alongside Paste Link / Photo / Backup, verify unit-merged grocery aggregation across UK/AU/US/metric units, and improve multi-item export ergonomics for non-IDP retailers.

---

## 3. Codebase Status, Strategic Risk Audit & Chrome Mobile QA Findings

`[Status: Active]`

### 3.1 Reconciled Strategic Risks (Post-Phase 1 & Phase 2 Verification)
`[Status: Active]`

Inspection of Slera's codebase and live `sleraapp` deployment confirms six premature Horizon 2/3 modules remain cleanly parked in [`deferred_features/README.md`](../deferred_features/README.md), unofficial social scrapers are removed per [MASTER_RIGHTS_RISK.md](./master/MASTER_RIGHTS_RISK.md), and **Phase 1 + Phase 2 engineering deliverables are now implemented and verified live**. Seven strategic risks remain tracked as follows:

1. **The "Empty Social Network" Trap (`home_page.dart` / `MASTER_PRODUCT.md`) — `[Status: Partially Mitigated]`:**
   - [`home_page.dart`](../lib/features/home/presentation/pages/home_page.dart) now leads with single-player Kitchen OS (`HomeQuickActionBar`, `HomeKitchenPulseStrip`, `HomeDailyFocusCard`, `HomePantryRescueStrip`, `_HomeSavedLibraryShelf`) above `For You | Following`. Further density tightening and cold-start de-emphasis of `For You` remain in the §2.4 Pre-Beta UX Backlog.
2. **Slera Sparks Credit Anxiety & Preview Pricing Discrepancy (`config.js` / `ai_credit_policy.dart` / `regional_pricing_service.dart`) — `[Status: Mitigated in Code — Pricing Finalization Needed]`:**
   - **Verified Implemented:** [`config.js`](../functions/src/config.js) and [`ai_credit_policy.dart`](../lib/core/monetization/ai_credit_policy.dart) implement **`15` Free / `120` Plus / `300` Pro** monthly Sparks (`5` / `25` / `50` daily guardrails), lower `recipe_video_import` to **`2` Sparks**, keep `recipe_translation: 0`, grant **`0`-Spark deterministic Schema.org/JSON-LD** web imports (`schemaOnly: true` server fallback included), **`0`-Spark `.paprikarecipes`/`.json` imports** + **1-tap `.json`/`.md` exports**, and auto-grant a **14-day no-CC Plus Reverse Trial** (`onUserCreatedGrantReverseTrial` / `claimreversetrial` in [`billing.js`](../functions/src/billing.js)).
   - **Pricing Discrepancy Reconciled:** [`regional_pricing_service.dart`](../lib/services/monetization/regional_pricing_service.dart) preview fallback currently displays **\$4.99/mo (\$39.99/yr) for Plus** and **\$9.99/mo (\$79.99/yr) for Pro** in US & EU (`€4.99`/`€9.99`), whereas §5 Phase 1 Tier-1 strategy targets **Plus ~\$3.99/mo (\$29.99/yr)** and **Pro ~\$6.99/mo (\$49.99/yr)**. **Action:** Reconcile preview fallback constants with final RevenueCat/App Store/Play Store SKUs (`slera_plus_*`, `slera_pro_*`) before live billing activation (keeping Tier-1 Plus competitive with ReciMe \$39.99/yr & Cookpad while preserving 40–60% PPP discounts in ID/IN/MX/BR/SEA).
3. **Grocery Store Export Parity (`grocery_ecommerce_service.dart` / `instacart.js` / `shopping_aisle_sorter.dart`) — `[Status: Implemented for US/CA IDP & Global In-Store; Non-IDP Online Search Remains Single-Item]`:**
   - [`grocery_ecommerce_service.dart`](../lib/services/grocery/grocery_ecommerce_service.dart) + [`instacart.js`](../functions/src/instacart.js) now implement `HttpInstacartRecipeLinkAdapter` → `createinstacartrecipelink` behind `feature_instacart_idp_enabled` (gracefully returning HTTP `503 idp_not_configured` `fallbackMode: "search_url"` + full clipboard copy until `INSTACART_IDP_API_KEY` is provisioned), while [`shopping_aisle_sorter.dart`](../lib/features/shopping/domain/services/shopping_aisle_sorter.dart) + `_ActualPriceCaptureSheet` in [`shopping_list_tab_content.dart`](../lib/features/shopping/presentation/widgets/shopping_list_tab_content.dart) deliver global aisle-sorted in-store shopping. Outside US/CA IDP, Tesco/Carrefour/Woolworths/Coles/Sayurbox/etc. still launch `items.first.name` search URLs alongside full clipboard paste.
4. **ToS-Safe Social Parsing Friction (`MASTER_RIGHTS_RISK.md` / `recipe_import_sheet.dart`) — `[Status: Active Monitoring]`:**
   - Unofficial scrapers stay removed. If Meta/TikTok block external oEmbed/caption metadata below `85%` import completion in beta, users will lean on the `2`-Spark local video upload / Share Extension / photo OCR recovery paths (`_pickAndParseVideo` discoverability improvement queued in §2.4).
5. **Category Retention Gravity (2.4% D30 Cliff & Pantry Logging Trap) — `[Status: Active]`:**
   - Food & Drink industry benchmarks sit at **14.5% D1 → 6.4% D7 → 2.4% D30** (top quartile 4%–6%), **2.1%** median freemium conversion (vs **10.7%** trial/hard paywalls), and ~30% Month-1 annual cancellations. Slera must continue delivering immediate value at 0%–30% pantry completeness via `HomePantryRescueStrip`, `RepeatCookBanner`, and 1-tap stock toggles.
6. **"Global Day-1 Marketing" Dilution & Indonesia-Centric Data Leaks — `[Status: Blocked for Global Beta Until Phase 3]`:**
   - Survey 2 identified six concrete codebase layers (`RegionalPriceIndexService` Jakarta fallback, `exports/retail_market_prices.json`, `ingredient_substitution_service.dart`, `GroceryPriceService`, `RegionalPricingService`, `onboarding_flow_page.dart`, `ZeroWasteExpiryService`, `UnitConverter`, `tz.setLocalLocation`) that still skew Indonesian or English-only. Resolving these is the centerpiece of Phase 3 (§5).
7. **Pending Legal/DMCA & Human Credential Gates (`MASTER_ROADMAP.md`) — `[Status: Blocked / Decision Needed]`:**
   - Formal legal/ToS review, staffed DMCA intake (`copyright@slera.app`), RevenueCat/App Store/Play Store SKUs, `INSTACART_IDP_API_KEY`, and Impact.com affiliate IDs remain human-only gates before public launch.

### 3.2 Chrome Mobile QA & Live Web Verification Findings (M1 — `sleraapp`)
`[Status: Implemented — Verified Live]`

Following explicit user authorization (`2026-11-27T05:39:49Z`), Milestone M1 executed three iterations of automated live **Chrome Mobile CDP QA (`390x844`, `dpr=3`, touch enabled)** against Firebase project `sleraapp` using test account `supportslera@gmail.com` (`@slera`), deployed updated backend artifacts, and passed an independent Parallel Verification Wave (`Auditor: CLEAN`, `Reviewer: APPROVE`, `Challenger: PASS`):

#### A. Firebase `sleraapp` Deployment & Clean Verification Summary
`[Status: Implemented — Verified Live]`

- **Deployed to `sleraapp`:** **48** targeted Cloud Functions deployed in M1 Iter 2 out of **62** total exports in [`functions/index.js`](../functions/index.js) (including `onUserCreatedGrantReverseTrial`, `claimreversetrial`, `spendaicredit`, `createinstacartrecipelink`, `rendersharecard`, `scrapevideometadata`, `importparsedrecipe`), audited [`firestore.rules`](../firestore.rules) (`firebase-security-rules-auditor` **5/5**), deduplicated [`firestore.indexes.json`](../firestore.indexes.json), and [`remote_config.json`](../remote_config.json).
- **17 Live Runtime, Rules, Router & Web Defects Fixed in M1:**
  1. Web 9:16 Cook Card download crash (`dart:io` `MissingPluginException`) resolved via `web_download_helper` (`Blob` + `<a download>`), [`share_card_service.dart`](../lib/services/sharing/share_card_service.dart), and [`slera_cook_card_canvas.dart`](../lib/features/plates/presentation/widgets/slera_cook_card_canvas.dart).
  2. `HtmlElementView` inside `RepaintBoundary` resolved via `usePlatformViewOnWeb: false` & `blob:`/`data:` Web image branch in [`slera_cook_card_canvas.dart`](../lib/features/plates/presentation/widgets/slera_cook_card_canvas.dart) and `recipe_image.dart`.
  3. Web `.json` / `.md` library export `MissingPluginException` resolved via `kIsWeb` `XFile.fromData` / `triggerWebFileDownload` / `Clipboard` fallback in [`recipe_library_export_service.dart`](../lib/features/recipe_parser/data/services/recipe_library_export_service.dart).
  4. Eliminated client `parsed_cache` `PERMISSION_DENIED` reads (`recipe_parser_provider.dart`) and direct blog CORS console errors on Web ([`web_recipe_extractor.dart`](../lib/services/ai/web_recipe_extractor.dart)).
  5. Updated retired Gemini 2.5 fallback chain to `'gemini-3.5-flash-lite,gemini-3.8-flash'` across `ai_model_router.dart`, `remote_config_service.dart`, and [`ai_models.js`](../functions/src/ai_models.js).
  6. Restricted debug bypass in [`ai_credit_service.dart`](../lib/core/monetization/ai_credit_service.dart) to transient connection errors (or explicit `SLERA_DEBUG_BYPASS_AI_CREDITS`) so HTTP 401/403/404 fail loudly.
  7. Enforced `BouncingScrollPhysics` across 12 scrollables (sheets, dialogs, Home pulse strip, import sheet, recipe detail, landing, shopping, profile).
  8. Fixed Web `Share Story Card` >10s hang & repeated downloads via `8s` `captureCookCardPng` bound, `4s` Web share timeout, direct `triggerWebFileDownload`, and localized `cookCardDownloaded` toast (`app_en.arb`, `app_id.arb`).
  9. Fixed Web `RecipeLibraryExportService` share hang via `4s` timeout + `triggerWebFileDownload` / `Clipboard` fallback in [`recipe_library_export_service.dart`](../lib/features/recipe_parser/data/services/recipe_library_export_service.dart).
  10. Suppressed floating `CookingPipOverlay` while modals are open (`WebEmbedPointerGuard.modalOpen`) so bottom-sheet taps are never blocked.
  11. Fixed `RecipeParserController.stop()` to cancel busy jobs in 1 tap (`deleteBusyJobs` + `_cancelledJobIds`).
  12. Fixed false empty export toasts during stream hydration in `homeSavedAndImportedRecipesProvider`, `SavedRecipesPage`, and `StorageManagementPage`.
  13. Eliminated `img-global.cpcdn.com` CORS errors on Web (`_probeHeroImageAspectRatio` `kIsWeb` guard in [`recipe_detail_page.dart`](../lib/features/recipe/presentation/pages/recipe_detail_page.dart) and `ProfileCollectionHighlights` switching to `RecipeImage`).
  14. Excluded synthetic `private_<uid>` households in [`ai_credit_snapshot_provider.dart`](../lib/core/monetization/ai_credit_snapshot_provider.dart) and fixed `SleraTabBar` `110px` narrow-screen overflow (`Expanded` layout).
  15. Handled `"no longer available"` retired-model errors in [`ai_models.js`](../functions/src/ai_models.js), deduplicated 4 duplicate `posts` indexes in [`firestore.indexes.json`](../firestore.indexes.json), and added self-owned pre-bootstrap `ai_credit_accounts` read rule in [`firestore.rules`](../firestore.rules).
  16. Resolved `.paprikarecipe`/`.json` backup import `PERMISSION_DENIED` & stranded busy jobs via `validRecipeImportJob` schema parity (`parsedRecipes`, `importedRecipeIds`, immutable `createdAt`) and `try/catch` guards.
  17. Resolved `Duplicate GlobalKey<StatefulNavigationShellState>` across rapid `<100ms` `#/profile/*` ↔ shell transitions and `history.back()`/`forward()` via `StatefulShellBranch` nesting + `NoTransitionPage` + 5 shell `.push()` guards in [`app_router.dart`](../lib/app/router/app_router.dart).
- **Live Phase 1 & 2 Verification (`supportslera@gmail.com` on `sleraapp`):** Sparks (`119/120` monthly, `24/25` daily, `15/120/300` & `5/25/50`), `claimreversetrial` (`200 already_claimed_uid`), `0`-Spark URL / `.paprikarecipe` / `.json` / translation (`Sayap Ayam Kecap Pedas Manis`), `2`-Spark video cost badge, `1`-tap `Cancel`, Home Kitchen OS + Pantry Rescue strips (`0` overflows at `390px`/`350px`), `RepeatCookBanner`, `.json`/`.md` export, US Instacart `503 idp_not_configured` fallback vs Indonesia `Sayurbox` `0`-IDP fallback, In-Store Aisle Mode + `_ActualPriceCaptureSheet` (`Rp25.000`), `85,720`-byte 9:16 Cook Card PNG download, `KitchenSavingsCard`, `rendersharecard` HTTP `200`, and clean test-account (`1` recipe, `0` temp shopping items, `IDR`/`Metric` restored) & headless browser teardown.
- **Verification Gate Results:** `flutter analyze lib test` (`0` issues), `flutter test` (`937/937` passed), `npm.cmd run check:release:nonflutter` (`firestore.indexes.json ok`, `eslint .` clean, `68` rules tests passing), `npm.cmd --prefix functions test` (`121/121` across `25` suites), and `plates_rules.test.cjs` (`10/10` passing).

#### B. Remaining Low-Priority UI/UX Polish & Code Hygiene Backlog
`[Status: Planned]`

Captured during M1 live Chrome QA (non-blocking at `390x844`, queued for Phase 3):
1. **Ultra-Narrow `320px` Overflow:** At `320px` width (clean at `350px`/`390px`), `#/profile` `Recipes` tab shows `20px` right overflow in [`recipe_card.dart`](../lib/features/home/presentation/widgets/recipe_card.dart) (duration/servings `_Metric` row) and `5.6px` right overflow on Profile header stats.
2. **`.json` Backup Import Toast & Build-Phase Log:** One non-fatal `setState() or markNeedsBuild() called during build.` console log fires during `.json` upload, and completion toast says `"Recipe imported to community collection"` even though `.paprikarecipe`/`.json` imports save privately (`visibility: "private"`).
3. **Mixed Language Leak in Kitchen Pantry Chips:** Kitchen → Pantry quick-action chips displayed `"+ Belanja <ingredient>"` during an English (`en`) UI session.
4. **Web `AppPaywallSheet` Currency Display:** Web [`app_paywall_sheet.dart`](../lib/shared/widgets/modals/app_paywall_sheet.dart) displays USD `\$3.33/mo` / `\$6.66/mo` debug preview prices regardless of user currency (`IDR`) and lacks a Web checkout link or explicit mobile-store subscription guidance.
5. **Minor Modal & Scroll Ergonomics:** `AppPaywallSheet` benefits card has slight top-edge scroll fade/clipping before scrolling; [`shopping_page.dart`](../lib/features/shopping/presentation/pages/shopping_page.dart) appends newly added items below the fold when `>= 4` items exist without auto-scrolling; [`recipe_import_sheet.dart`](../lib/features/recipe_parser/presentation/widgets/recipe_import_sheet.dart) only reveals `_pickAndParseVideo` inside `_ImportStatus` after a `needsMoreContent` fallback instead of as a top-level import option.
6. **Non-Blocking Code Hygiene:** [`notification_page.dart`](../lib/features/activity/presentation/pages/notification_page.dart) (`lines 332–336`) omits `|| isShellBranchLocation(target.location)` (safe today because shell targets pass `replace: true`); [`firestore.indexes.json`](../firestore.indexes.json) retains 1 pre-existing duplicate `recipes` index from `HEAD`.

#### C. Remaining Human-Only Credentials & Out-of-Chrome-Scope Validations
`[Status: Blocked / Decision Needed]`

- **Human Credentials / External Vendor Setup:**
  1. `INSTACART_IDP_API_KEY` Cloud Functions secret + flipping `feature_instacart_idp_enabled = "true"` in [`remote_config.json`](../remote_config.json) (currently verified in `503 idp_not_configured` fallback).
  2. Impact.com affiliate publisher IDs (`impact_partner_id`) and live retail partner agreements.
  3. Apple App Store / Google Play / RevenueCat subscription SKUs (`slera_plus_monthly`, `slera_plus_annual`, `slera_pro_monthly`, `slera_pro_annual`, `slera_credits_25`, `slera_credits_75`) and webhook secrets.
  4. Legal/ToS sign-off & staffed DMCA takedown workflow (`copyright@slera.app`) before broad US/global public UGC launch.
- **Physical Device / Fresh-Account Flows Outside Chrome Web Scope:**
  - Brand-new account signup `onUserCreatedGrantReverseTrial` / first-time `claimreversetrial` `granted: true` end-to-end flow (covered by backend unit tests & `200 already_claimed_uid` live probe without polluting `sleraapp` with disposable accounts).
  - Native iOS/Android capabilities: ML Kit offline translation, camera receipt OCR, physical-device cooking/grocery runs, and live RevenueCat IAP purchase/renewal webhooks.

---

## 4. Strategic Repositioning: The 4 Defensible Pillars

`[Status: Active — Core Implemented / Expanding Global Depth]`

### Pillar A: Anti-Waste, Budget-First Kitchen OS (Anti-Big-Tech Incentive)
`[Status: Implemented — Expanding Global Price Baselines in Phase 3]`

Position Slera directly against overconsumption: **smaller grocery bills and zero wasted produce**. Phase 1 & 2 shipped [`HomePantryRescueStrip`](../lib/features/home/presentation/widgets/home_pantry_rescue_strip.dart), `personal-price-first` costing, 1-tap `_ActualPriceCaptureSheet` in Shopping, and [`KitchenSavingsCard`](../lib/features/profile/presentation/widgets/kitchen_savings_card.dart) (*"This month: X meals cooked · Y ingredients rescued · Est. saved vs. takeout"*), making Plus/Pro value transparent. Phase 3 replaces Indonesia-centric price fallbacks with global open-data baselines.

### Pillar B: "Strava / Letterboxd for Home Cooking" (`Plates` / `Sajian`)
`[Status: Implemented]`

Reframe [`PlatePost`](../lib/features/plates/domain/entities/plate_post.dart) and [`SharePlateSheet`](../lib/features/plates/presentation/widgets/share_plate_sheet.dart) as a **Personal Cooking Journal first, Intimate Friend Circle second**:
- **Zero-Follower Utility:** `RepeatCookBanner` in [`recipe_detail_page.dart`](../lib/features/recipe/presentation/pages/recipe_detail_page.dart) surfaces past cook count, rating, and `tweakNote` right at the top of a recipe on repeat cooks—building compounding personal memory lock-in that Instagram DMs never provide.
- **Viral IG Story Trojan Horse:** [`SleraCookCardCanvas`](../lib/features/plates/presentation/widgets/slera_cook_card_canvas.dart) (`RepaintBoundary` 9:16 PNG via [`share_card_service.dart`](../lib/services/sharing/share_card_service.dart)) and [`rendersharecard`](../functions/src/social.js) (enforcing strict `visibility === "public"` enrichment) export vertical Cook Cards with dish photo, cook time, cost/serving vs. takeout, rescued items, tweak note, and `slera.app` branding—turning Instagram Stories, TikTok, and WhatsApp into Slera's free acquisition funnel.

### Pillar C: Cross-Cultural & Diaspora Culinary Intelligence
`[Status: Planned — Phase 3 Global Priority]`

Turn Slera's Indonesian + English roots into a global superpower that US-centric apps ignore:
- **Cook Any Cuisine Anywhere:** Combine `0`-Spark translation and inline Metric/Imperial/UK/AU conversion with locale- & region-aware supermarket substitutions ([`ingredient_substitution_service.dart`](../lib/services/ai/ingredient_substitution_service.dart))—mapping Indonesian, Thai, Japanese, Korean, Mexican, Indian, and Middle Eastern ingredients to realistic swaps at Aldi, Tesco, Walmart, Carrefour, or Woolworths.
- **Open-Data Regional Price Baselines + Personal Receipts:** Anchor [`retail_market_prices.json`](../exports/retail_market_prices.json) and [`grocery_price_service.dart`](../lib/services/grocery/grocery_price_service.dart) to public government food-price indexes (USDA/BLS, ONS, Eurostat, ABS, StatsCan, PIHPS/Bapanas) layered underneath each household's actual logged prices.
- **Climate-Aware Shelf-Life Decay:** Calibrate [`zero_waste_expiry_service.dart`](../lib/services/ai/zero_waste_expiry_service.dart) defaults for tropical vs. temperate storage norms and localize expiry labels.

### Pillar D: True Multiplayer Household OS
`[Status: Implemented — Paywall Clarity Expanding in Phase 3]`

Couples, families, and roommates are structurally ignored by Instagram DMs, ChatGPT, and single-seat managers. Live shared pantry, shared shopping lists, shared meal calendar, combined **household allergy/dietary warnings**, and pooled Sparks (`2` accounts on Plus / `6` accounts on Pro across iOS, Android, and Web) make Slera sticky and drive organic $K$-factor invites (`1` user → `2–6` accounts).

---

## 5. Concrete Phased Execution Plan (Nov 2026 → 2028+)

`[Status: Active]`

### Phase 1: Foundation, Monetization & Positioning Reset (Dec 2026 – Jan 2027)
`[Status: Implemented — Human Store SKUs & DMCA Staffing Pending]`

- **Objective:** Eliminate credit anxiety, lead Home with single-player Kitchen OS, lock in anti-lock-in trust (`0`-Spark deterministic imports & exports), and harden backend/auth/rules gates.
- **Delivered Engineering (Verified on `sleraapp` in M1):**
  1. **Monetization & Sparks Redesign** ([`ai_credit_policy.dart`](../lib/core/monetization/ai_credit_policy.dart), [`config.js`](../functions/src/config.js), [`ai_credits.js`](../functions/src/ai_credits.js), [`billing.js`](../functions/src/billing.js), [`app_paywall_sheet.dart`](../lib/shared/widgets/modals/app_paywall_sheet.dart)):
     - `0` Sparks for deterministic Schema.org/JSON-LD web imports (including server `schemaOnly: true`), manual recipes, and `recipe_translation`; `1` Spark for LLM unstructured web/text/photo/OCR/adaptation/price/pantry/voice/rescue; `2` Sparks for `recipe_video_import`.
     - Monthly/daily allowances shipped as **Free `15`/`5`**, **Plus `120`/`25`** (`2` accounts, pooled), **Pro `300`/`50`** (`6` accounts, pooled) + rollover packs (`+25`/`+75`) + opt-in rewarded ads (`feature_ads_enabled = "false"` pre-release).
     - **14-day no-CC Plus Reverse Trial** (`onUserCreatedGrantReverseTrial` / `claimreversetrial`) with zero-grace expiry and SHA-256 email + UID anti-abuse markers.
  2. **Home & Plates Reframe** ([`home_page.dart`](../lib/features/home/presentation/pages/home_page.dart), [`home_quick_action_bar.dart`](../lib/features/home/presentation/widgets/home_quick_action_bar.dart), [`home_kitchen_pulse_strip.dart`](../lib/features/home/presentation/widgets/home_kitchen_pulse_strip.dart), [`home_daily_focus_card.dart`](../lib/features/home/presentation/widgets/home_daily_focus_card.dart), [`home_pantry_rescue_strip.dart`](../lib/features/home/presentation/widgets/home_pantry_rescue_strip.dart), [`recipe_detail_page.dart`](../lib/features/recipe/presentation/pages/recipe_detail_page.dart)):
     - Home leads with Kitchen OS + Pantry Rescue + `_HomeSavedLibraryShelf`; `RepeatCookBanner` surfaces past cook count, rating, and `tweakNote` on Recipe Detail.
  3. **Anti-Lock-In & Refugee Importers** ([`paprika_import_service.dart`](../lib/features/recipe_parser/data/services/paprika_import_service.dart), [`recipe_library_export_service.dart`](../lib/features/recipe_parser/data/services/recipe_library_export_service.dart)):
     - `0`-Spark `.paprikarecipes`/`.paprikarecipe`/`.json` backup imports (private by default) and 1-tap `.json`/`.md` library/recipe export (including Chrome Web downloads).
  4. **Docs Alignment:** Synced across [MASTER_PRODUCT.md](./master/MASTER_PRODUCT.md), [slera_description.md](./technical/slera_description.md), and [MASTER_ROADMAP.md](./master/MASTER_ROADMAP.md).
- **Remaining Human-Only Dependencies:** Reconcile [`regional_pricing_service.dart`](../lib/services/monetization/regional_pricing_service.dart) preview fallback (`\$4.99/\$9.99`) vs target Tier-1 pricing (`\$3.99/\$6.99`), provision live App Store / Google Play SKUs & RevenueCat webhook secrets, complete legal/ToS review, and staff `copyright@slera.app` DMCA intake.

### Phase 2: Commerce Parity & Viral Distribution Engine (Feb – Mar 2027)
`[Status: Implemented — Feature-Gated / Human-Key Pending]`

- **Objective:** Match Big Tech's multi-item grocery checkout UX in North America, win physical in-store shoppers globally, and launch Slera's viral IG Story growth loop.
- **Delivered Engineering (Verified on `sleraapp` in M1):**
  1. **Instacart Developer Platform (IDP) Proxy & Regional Fallbacks** ([`grocery_ecommerce_service.dart`](../lib/services/grocery/grocery_ecommerce_service.dart), [`instacart.js`](../functions/src/instacart.js), [`remote_config.json`](../remote_config.json)):
     - `createinstacartrecipelink` proxy gated behind `feature_instacart_idp_enabled` with verified `503 idp_not_configured` → search URL + full clipboard fallback in US/CA and non-IDP regional platforms (`Sayurbox`/`Astro`/`Tokopedia`/`Shopee` for ID, `Tesco`/`Amazon UK` for UK, `Carrefour`/`Amazon EU` for EU, `Woolworths`/`Coles` for AU).
  2. **Aisle-Sorted In-Store Shopping Mode & 1-Tap Actual Price Capture** ([`shopping_aisle_sorter.dart`](../lib/features/shopping/domain/services/shopping_aisle_sorter.dart), [`shopping_list_tab_content.dart`](../lib/features/shopping/presentation/widgets/shopping_list_tab_content.dart)):
     - `InStore` walk-order grouping (`Produce → Protein → Dairy → Pantry → Beverages → Frozen → Other` + collapsed `In Cart`) and `_ActualPriceCaptureSheet` logging actual paid price + store back into household estimates.
  3. **Viral 9:16 "Slera Cook Card" & Kitchen Savings Counter** ([`slera_cook_card_canvas.dart`](../lib/features/plates/presentation/widgets/slera_cook_card_canvas.dart), [`share_card_service.dart`](../lib/services/sharing/share_card_service.dart), [`kitchen_savings_card.dart`](../lib/features/profile/presentation/widgets/kitchen_savings_card.dart), [`social.js`](../functions/src/social.js)):
     - 9:16 `RepaintBoundary` story card export (dish photo, cook time, per-serving cost vs. takeout, up to 4 rescued items, tweak note, rating, `slera.app`), Profile `KitchenSavingsCard`, and `rendersharecard` enforcing strict `visibility === "public"` enrichment.
- **Remaining Human-Only Dependencies:** Obtain `INSTACART_IDP_API_KEY` + Impact.com affiliate IDs, flip `feature_instacart_idp_enabled = "true"`, and test multi-item IDP checkout + 9:16 Cook Card sharing + In-Store mode on physical iOS/Android devices during real grocery runs.

### Phase 3: Global Multicultural Localization, International Launch Readiness & UX Polish (Early–Mid 2027)
`[Status: Planned]`

- **Objective (Solo-Dev Top Priority Before Public Beta):** Eliminate every remaining Indonesia-centric data/service leak uncovered in Survey 2, localize Tier-1/beachhead experiences, and ship the M1 Chrome polish + highest-ROI Competitor UX upgrades.
- **Engineering & Product Changes (Ordered by Global Launch Impact):**
  1. **Eliminate Global Jakarta Price Fallback & Seed Open-Data Baselines** ([`regional_price_index_service.dart`](../lib/features/shopping/domain/services/regional_price_index_service.dart), [`retail_market_prices.json`](../exports/retail_market_prices.json), [`update_verified_prices.js`](../tools/scrapers/update_verified_prices.js)):
     - Remove global `id_dki_jakarta_<ingredientId>` fallback from `RegionalPriceIndexService.candidateDocIds` (`lines 254–256`) so non-ID regions (`UK`, `US`, `CA`, `EU`, `AU`, `SG`) never silently query Indonesian IDR market prices.
     - Expand `exports/retail_market_prices.json` (currently `777` lines / `43` 100% Indonesian SKUs) with curated public-data staple baselines from **USDA/BLS (US)**, **ONS (UK)**, **Eurostat (EU)**, **ABS (AU)**, and **StatsCan (CA)** layered underneath household receipt prices.
  2. **Refactor Cross-Cultural Substitution Engine** ([`ingredient_substitution_service.dart`](../lib/services/ai/ingredient_substitution_service.dart)):
     - Add `locale` / `region` parameters to `getSubstitutions` and decouple English keys (`'beef'`, `'shallot'`, `'butter'`, `'egg'`, `'parmesan'`) from Indonesian-mixed display strings (`'Paha Ayam Fillet (Chicken Thigh)'`, `'Tempe / Tahu Bacem'`, `'Bawang Goreng Tabur'`, `'Tahu Sutra Halus (Silken Tofu)'`).
     - Add authentic cross-cultural pantry swaps mapping ID, TH, JP, KR, MX, IN, and ME ingredients to accessible US/UK/EU/AU/SG supermarket equivalents (Aldi, Tesco, Walmart, Carrefour, FairPrice).
  3. **Expand Regional PPP Pricing & Unified Currency Formatting** ([`regional_pricing_service.dart`](../lib/services/monetization/regional_pricing_service.dart), [`grocery_price_service.dart`](../lib/services/grocery/grocery_price_service.dart), [`kitchen_savings_calculator.dart`](../lib/features/profile/domain/services/kitchen_savings_calculator.dart)):
     - Expand `RegionalPricingService` beyond `ID`, `IN`, `MX`, `EU`, `US` to configure **`UK` (`GBP`)**, **`CA` (`CAD`)**, **`AU` (`AUD`)**, **`SG` (`SGD`)**, **`MY` (`MYR`)**, and **`BR` (`BRL`)**, and align preview pricing with finalized Tier-1 SKUs.
     - Fix `GroceryPriceService.formatCurrency` (`lines 27–57`) to replace the default `'IDR'` fallback with locale/region-inferred currency (`USD` neutral fallback), add proper symbols for `CAD`, `AUD`, `SGD`, `NZD`, `JPY`, `KRW`, `MXN`, `INR`, and `MYR`, and localize `'Free'` / `'/serv'` via `AppLocalizations`; add `SGD`, `MYR`, `MXN`, `JPY`, and `INR` takeout baselines in `KitchenSavingsCalculator`.
  4. **Internationalize Onboarding & Fix Mixed-String Leaks** ([`onboarding_flow_page.dart`](../lib/features/personalization/presentation/pages/onboarding_flow_page.dart), `lib/l10n/`):
     - Add **`Canada`**, **`Singapore`**, and **`Malaysia`** to `_RegionStep._regions` (`lines 666–677`); replace the Indonesian `district`/`subdistrict` (`Kecamatan`/`Kelurahan`) mental model for non-ID regions with postal-code/country-code normalization; add UK/EU/AU/CA/SG city presets; expose explicit currency & measurement overrides in Preferences Settings.
     - Fix the Kitchen → Pantry `"+ Belanja <ingredient>"` Indonesian string leak on `en` sessions, add Tier-1/beachhead ARB locales (`en_GB`/`en_AU`, `es`, `fr`, `de`, `ja`, `zh`/`ms`), and deduplicate case-colliding `logout`/`logOut` ARB keys (`2,439` synchronized keys).
  5. **Localize Expiry Decay, Grocery Export & Non-IDP Multi-Item Ergonomics** ([`zero_waste_expiry_service.dart`](../lib/services/ai/zero_waste_expiry_service.dart), [`grocery_ecommerce_service.dart`](../lib/services/grocery/grocery_ecommerce_service.dart)):
     - Localize `ZeroWasteExpiryService.getExpiryBadgeLabel` (`lines 33–46`) via `AppLocalizations` and parameterize spoilage curves by climate/storage context (tropical ambient vs. temperate vs. fridge/freezer).
     - Localize `GroceryEcommerceService.generateCartText` (`lines 337–350`), add `SG`/`MY` storefronts (`FairPrice`, `RedMart`, `GrabMart`), and improve non-IDP export UX (item-by-item deep-link launcher / structured share sheet alongside full clipboard export).
  6. **Regional Unit Distinctions & Device Timezone Initialization** ([`unit_converter.dart`](../lib/shared/utils/unit_converter.dart), [`culinary_quantity_formatter.dart`](../lib/shared/utils/culinary_quantity_formatter.dart), [`notification_service.dart`](../lib/services/firebase/notification_service.dart)):
     - Extend `UnitConverter` beyond US Imperial (`240 ml` cup, `473.176 ml` pint, `15 ml` tbsp) to support **UK Imperial pint (`568.26 ml`)** and **Australian `20 ml` tablespoon / `250 ml` cup** conventions; add `Canada`, `Australia`, `Singapore`, and `Korea` to `CulinaryQuantityFormatter.metricNormForRegion`.
     - Invoke `tz.setLocalLocation(...)` using the device timezone in [`notification_service.dart`](../lib/services/firebase/notification_service.dart) so scheduled wall-clock meal-plan & pantry-rescue reminders fire in local time instead of `UTC`.
  7. **Chrome QA Polish & Highest-ROI Competitor UX Upgrades:**
     - Fix M1's remaining low-priority polish items (`320px` overflow in `recipe_card.dart` & Profile stats, `.json` toast wording & `setState` build log, Web `AppPaywallSheet` currency/guidance, Shopping add-item auto-scroll, top-level video upload discovery, `notification_page.dart` shell check, duplicate `recipes` index hygiene).
     - Ship §2.4 Pre-Beta Competitor UX items: Home above-the-fold tightening, post-onboarding first-import + meal-time reminder prompt, Paywall *"Ad-free cooking, always"* & cross-OS Household Sharing clarity, undated "Cook Next Queue", and inline step-ingredient cross-off.
- **Exit Gate:** Cross-cultural QA matrix passes across 8+ cuisines and 6+ target regions (`US`, `UK`, `CA`, `EU`, `AU`, `SG`/`ID`) with zero Jakarta IDR leaks outside `ID`, accurate UK/AU/US/Metric unit conversions, localized expiry/substitution/cart strings, and zero `320px`–`390px` layout overflows.

### Phase 4: Controlled Beta, Retention Hardening & Q2 2027 Global Launch (Apr – Jun 2027)
`[Status: Planned]`

- **Objective:** Validate consumer retention on physical iOS/Android devices and real kitchens before broad public marketing; launch publicly with founder-led organic distribution (`$0` paid UA).
- **Solo-Dev Execution Priorities:**
  1. **Human External Provisioning Gate:** Finalize App Store / Play Store / RevenueCat SKUs, `INSTACART_IDP_API_KEY` + Impact.com IDs, legal/ToS & `copyright@slera.app` DMCA workflow, and test fresh-signup `onUserCreatedGrantReverseTrial` + physical-device camera OCR / ML Kit / In-Store grocery runs.
  2. **Closed Beta (100–300 Real Households) Across 3 Global Beachheads:**
     - *Beachhead 1:* Budget-conscious couples & roommates (`US` / `UK` / `CA` / `AU` / `EU`).
     - *Beachhead 2:* Global diaspora, international students & multicultural home cooks (`SG` / `UK` / `US` / `AU`).
     - *Beachhead 3:* Urban bilingual cooks in `Indonesia` / `Singapore` / `Malaysia`.
  3. **Instrument & Fix Friction:** Track `Import-to-Recipe Completion %` (`> 85%`), `Recipe-to-Cooking Start %`, `Day-7 / Day-30 Retention`, and `Household Invite K-factor` via `KitchenMetricsTracker`.
  4. **Q2 2027 Organic Launch Blitz:**
     - Submit Apple App Store & Google Play editorial pitches 6–8 weeks pre-launch (highlighting anti-waste Pantry Rescue + cross-cultural accessibility).
     - Publish founder-led short-form contrast videos on TikTok/Reels/Shorts (*"Meta Muse wants \$41 on delivery for this pasta; Slera checked my fridge and cooked it for \$4.80"*).
     - Launch on Product Hunt and post transparent, non-spammy migration walkthroughs in recipe-manager refugee threads (`r/Cooking`, `r/MealPrepSunday`, `r/EatCheapAndHealthy`, `r/PaprikaApp`).
- **Exit Gate:** Crash-free rate `> 99.5%`, Import completion `> 85%`, D7 retention `> 20%`, positive blended unit economics per paying household.

### Phase 5: Investor-Ready Traction & Unit Economics Optimization (H2 2027)
`[Status: Planned]`

- **Objective:** Compound retention and monetization to reach optional angel/seed readiness on terms of leverage—without diluting focus into B2B/DaaS prematurely.
- **Execution Steps:** Optimize 14-day reverse-trial conversion, expand multi-item affiliate/cart connectors (`UK`/`EU`/`AU`/`SG`), and build an internal cohort dashboard tracking LTV:CAC, gross margin after Gemini/Firebase costs, and multi-seat retention.
- **Investor Proof Gates (Target 6 Months Post-Launch):**
  - **Day-30 Retention:** `> 10%` overall; `> 20%` for 2+ member households (vs. `2.4%` category median).
  - **Weekly Cooking Completion:** `> 35%` of WAU complete ≥1 Guided Cook or Plate log per week.
  - **Organic Viral Loop ($K$-factor):** `> 0.25` via household invites and 9:16 Cook Card shares.
  - **Blended Gross Margin:** `> 70%` (Subscriptions + Instacart IDP commissions covering LLM and infra costs).

### Phase 6: Post-Traction Upside — Creator Cookbook Drops & Selective Deferred Modules (2028+)
`[Status: Planned — Future Goal]`

- **Creator "Cookbook Drops" (80/20 Revenue Share):** Unlike Meta Muse (which scrapes creators' Reels to sell groceries without paying them), let mid-tier IG/TikTok food creators publish interactive, pantry-aware meal plans and seasonal cookbooks on Slera with an ~80/20 split—turning creators into active Slera promoters.
- **Selective Deferred Activation:** Only *after* Phase 5 gates pass, evaluate un-parking [`deferred_features/messaging_receipt_bot/`](../deferred_features/messaging_receipt_bot/) or hyperlocal [`deferred_features/market_radar/`](../deferred_features/market_radar/) in high-density cities. Keep [`deferred_features/b2b_catering/`](../deferred_features/b2b_catering/) and institutional Food Intelligence DaaS strictly separated as a future Series A+ business line.

---

## 6. Operating Model: The "Gated Startup Swarm" of AI Agents

`[Status: Active — Recommended Workflow]`

### Should a Swarm of Agents Execute All Phases Fully Automatically?
`[Status: Active]`

**Brutal answer:** **Partially yes, fully automatic no.** Running an autonomous multi-agent swarm **within a single scoped phase** (as validated across Milestones M1 and M2) is a massive force multiplier for a solo developer. Letting agents **automatically plan and execute Phases 1 → 6 continuously without human gates** will burn tokens, accumulate subtle UX/security defects, and ship features nobody wants.

### Five Failure Modes of Unattended Multi-Phase Autonomy
`[Status: Active]`

1. **External Human-Only Blockers:** Agents cannot sign up for Instacart IDP / Impact.com, configure Apple/Google Play SKUs, complete legal/DMCA reviews, recruit beta cooks, or film real-kitchen TikToks.
2. **Compounding UX Drift:** Cooking UX (sticky timers, thumb targets with wet hands, Share Extension handoffs) cannot be validated by unit tests alone—it requires real physical-device cooking sessions between phases.
3. **Zero Real-User Feedback Loop:** Phase 3–5 priorities depend on real activation and churn telemetry. Executing Phase 4 blindly on unvalidated assumptions wastes months.
4. **Security & Cost Blast Radius:** Autonomous edits touching [`firestore.rules`](../firestore.rules), [`ai_credits.js`](../functions/src/ai_credits.js), [`billing.js`](../functions/src/billing.js), or Gemini model routing carry real financial and data-leak risk without strict human sign-off.
5. **Merge Conflicts & UI Duplication:** Uncoordinated coding agents frequently reinvent widgets instead of reusing `lib/shared/widgets/` (violating [AI_CONTEXT.md](./AI_CONTEXT.md)).

### Recommended Model: The 4-Role "Gated Startup Swarm" (1 Phase at a Time)
`[Status: Active]`

Run a focused 4-agent squad **per approved phase**, with **you acting as CEO / Gatekeeper between phases**:

| Swarm Role | Workspace & Permissions | Responsibilities |
| :--- | :--- | :--- |
| **1. `strategist`** (Product & Market Analyst) | Read-only (`inherit`) | Re-reads `docs/`, codebase, and latest telemetry/market notes; writes a crisp 1-page Phase PRD + explicit **"Do Not Build"** cut list for founder sign-off. |
| **2. `client-eng`** (Flutter / Riverpod) | Isolated (`branch` or `share`) | Implements UI, Riverpod providers, l10n, and widget/unit tests strictly reusing `lib/shared/widgets/`. |
| **3. `backend-eng`** (Functions / Data) | Isolated (`branch` or `share`) | Implements `functions/src/`, AI prompts/routing, and price/ontology scripts + Node tests; delegates any [`firestore.rules`](../firestore.rules) updates to `firestore-rules-author`. |
| **4. `qa-auditor`** (Release & Security Gate) | Read-only (`inherit`) | Runs `flutter analyze`, `flutter test`, `check:release:nonflutter`, Firestore rules tests, and audits diffs against [AI_CONTEXT.md](./AI_CONTEXT.md) and [TECH_SECURITY_RULES.md](./technical/TECH_SECURITY_RULES.md). |

**Operating Cadence:**
1. **Strategist** analyzes current docs + real user data → proposes **1 Phase PRD** → **Human Approves**.
2. **Client-Eng + Backend-Eng** execute in parallel isolated workspaces → **QA-Auditor** verifies all gates → **Human Reviews Diff & Tests on Physical Phone**.
3. **Human Executes External Tasks** (store SKUs, IDP partnership, beta launch, founder videos) and collects real metrics → feeds data back to **Strategist** to start the next phase.
