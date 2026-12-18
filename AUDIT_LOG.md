# Slera — 5-Cycle Cross-Project Audit Log

- **Branch:** `audit/5-cycle-polish` (branched from `main` at `eedcf4d`; working tree baseline snapshot `7f30d71` after removing stray `-` duplicate config artifact)
- **Product Scope:** Smart recipe organizer, pantry tracker, missing-item shopping list, household kitchen sync, and guided cooking companion (Flutter Web/Android/iOS + Firebase Cloud Functions). Strictly independent of Kalre (zero calorie/macro tracking on landing, zero cross-app auth or handoff links).

## Prioritized Audit Backlog (Baseline)
1. **[Cycle 1 — Done]** Remove all unauthorized calorie, macro, and Kalre content from `landing_page.dart`, ARB l10n files, unused `SleraMacroBar`, `'kalre_catalog'`/`'Kalre'` source labels, and cross-app docs; fix zoom-blocking viewport meta in `web/index.html` and analyzer info in `nutrition_facts_card_test.dart`.
2. **[Cycle 2 — Pending]** Align `AppAnimations.spring`/`springCurve` to `Cubic(0.22, 1.0, 0.36, 1.0)`, systematically replace hardcoded `Color(0x...)` / `Colors.*` across shared DS widgets and core screens (`slera_button.dart`, `slera_icon_button.dart`, `slera_badge.dart`, `recipe_card.dart`, `recipe_detail_page.dart`, `cooking_mode_page.dart`, `activity_page.dart`, `auth_page.dart`, `landing_page.dart`, `chat_page.dart`, `pantry_ready_to_cook_shelf.dart`), strip decorative non-scrim gradients, and clean cross-brand comments.
3. **[Cycle 3 — Pending]** Add `AppAnimations.resolve(context, duration)` for `disableAnimationsOf`, smooth `AnimatedSize`/`AnimatedSwitcher` transitions on `LandingPage` stage switches, FAQ chevron `AnimatedRotation`, `FloatingNavBar` & `SleraSegmentedControl` reduced-motion parity, and inspect live Flutter Web renders across `320px–1600px+` (Light/Dark, ID/EN) via Chrome DevTools.
4. **[Cycle 4 — Pending]** Prune verified-unused audition assets from `assets/sounds/` (`11.08 MB` across 72 files -> keep only active referenced audio cues), audit widget rebuild efficiency (`const`, `RepaintBoundary`, selective `ref.watch`), and verify form/guest/auth UX friction & accessibility.
5. **[Cycle 5 — Pending]** Full regression sweep across domain-wall scans, `flutter analyze`, full `flutter test` suite, `flutter build web`, `functions` tests, and final multi-viewport visual verification.

---

## Cycle 1 — Discovery, Domain Cleanup & Foundational Fixes

### Findings & Root Causes
1. **Unauthorized calorie/macro/Kalre content on Slera landing page:** `landing_page.dart` (`_StageDish` / `_stageDishes`), `app_en.arb`, and `app_id.arb` injected `calories`, `proteinG`, `carbsG`, `fatG`, `Calories` & `Protein` KPI tiles, `"Cook & Macros"` mode with 3 `SleraMacroBar`s, and a `"Works alongside Kalre"` closing card advertising calorie/macro handoff links.
2. **Unused macro widget & Kalre catalog leakage:** `SleraMacroBar` in `slera_metric_tile.dart` had zero callers outside the landing page; `nutrition_info.dart` and `nutrition_facts_card.dart` referenced `'kalre_catalog'` / `'Kalre'`.
3. **Web viewport zoom lock (`web/index.html:33`):** Contained `maximum-scale=1.0, user-scalable=no`, preventing pinch-zoom (WCAG 1.4.4).
4. **Stray untracked root file `-`:** Duplicate export of `remote_config.json` removed before committing baseline snapshot.

### Files Changed
- `lib/features/auth/presentation/pages/landing_page.dart`: Removed calorie/macro fields, `Calories`/`Protein` tiles, `SleraMacroBar`s, and Kalre ecosystem card; replaced with pure kitchen metrics (`Cook time`, `Servings`, `Est. cost`, `In stock`), guided step summary in `Cook` mode, and `_buildTrustAndClosingBand`.
- `lib/l10n/app_en.arb`, `lib/l10n/app_id.arb`, regenerated `lib/l10n/app_localizations*.dart`: Updated `landingStageModeCook` (`"Cook"` / `"Masak"`), removed `landingEcosystem*` keys, and added `landingClosingKicker`/`Title`/`Body` with pure Slera kitchen copy.
- `lib/shared/widgets/ds/slera_metric_tile.dart`: Removed unused `SleraMacroBar` and cross-brand doc reference.
- `lib/features/nutrition/domain/entities/nutrition_info.dart` & `lib/features/nutrition/presentation/widgets/nutrition_facts_card.dart`: Removed `'kalre_catalog'` and `'Kalre'` provenance mapping while preserving Slera's pre-existing recipe nutrition entity/card.
- `web/index.html`: Removed `maximum-scale=1.0, user-scalable=no`, updated `<meta name="description">`, and aligned splash colors (`#f5f5f7` / `#09090b`).
- `test/features/auth/presentation/pages/landing_page_test.dart`: Updated to `landingClosingTitle` and added regression test asserting zero `kcal`/`kkal`/`Kalre`/`Macros`/`Calories`/`Kalori` strings across all 3 stage modes in EN & ID.
- `test/features/nutrition/domain/entities/nutrition_info_test.dart` & `nutrition_facts_card_test.dart`: Added `'kalre_catalog'` rejection check and fixed `prefer_const_constructors` / `prefer_const_literals_to_create_immutables`.
- `docs/ECOSYSTEM_DESIGN_SYSTEM.md` & `docs/design-tokens.json`: Removed `handoff=v1`, `MealHandoffPayload`, and `kalre_catalog` cross-app contracts.

### Baseline Metrics Captured
- `assets/sounds/` baseline: `72` files, `11.08 MB` total.
- Hardcoded `Color(0x...)` / `Colors.*` outside `lib/app/theme/`: `785` occurrences; `BackdropFilter` / blur: `8`; `LinearGradient`/`RadialGradient`: `17`.

### Verification Matrix
| Surface / Check | Status | Evidence |
|---|---|---|
| Domain-wall static scan (`lib/`, `web/`, `docs/`) | `VERIFIED (runtime/visual)` | `0` hits on `landing_page.dart` for `calor\|kalori\|kcal\|kkal\|macro\|kalre`; `0` hits across `lib/`, `web/`, `docs/` for `kalre_catalog\|SleraMacroBar\|handoff=v1\|MealHandoffPayload\|landingEcosystem`. |
| Localization Generation (`flutter gen-l10n`) | `VERIFIED (runtime/visual)` | Exit `0`; `arb_key_parity_test.dart` passed. |
| Static Analysis (`flutter analyze --no-pub`) | `VERIFIED (runtime/visual)` | Exit `0` (`No issues found!` in 25.3s). |
| Targeted Flutter Unit & Widget Tests | `VERIFIED (runtime/visual)` | `29/29` tests passed across `landing_page_test.dart`, `nutrition_info_test.dart`, `nutrition_facts_card_test.dart`, `arb_key_parity_test.dart`. |
| Native Android/iOS Device Runtime | `UNVERIFIED_RUNTIME` | No physical device or Android/iOS emulator running in this session; validated via Flutter static checks and widget tests (Flutter Web live render scheduled in Cycle 3). |
