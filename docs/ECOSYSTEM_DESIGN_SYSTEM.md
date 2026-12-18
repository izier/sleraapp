# Kalre × Slera — Ecosystem Design System v2.0 (Editorial Liquid Minimalism)

> **Visual Philosophy:** **Editorial Liquid Minimalism** (90% Monochrome / 10% Brand Accent) — iOS-grade spatial hierarchy, translucent Liquid-Glass navigation chrome, flat hairline cards, and `4.5%` geometric brand-lattice backdrops.  
> **Typeface:** `Plus Jakarta Sans` everywhere with lowercase geometric wordmarks (`kalre`, `slera`) and mandatory `tabular-nums` (`FontFeature.tabularFigures()`) on every numeric figure.  
> **Apps:** **Kalre** (`kalreapp`, `https://kalre.web.app`, Eat & Track) and **Slera** (`sleraapp`, `https://slera.web.app`, Plan & Cook).

---

## 1. Architectural Separation & Non-Goals

- **Strict Firebase & Auth Separation:** `kalreapp` (Kalre) and `sleraapp` (Slera) remain completely separate Firebase projects with independent databases, security rules, and authentication/UID models.
- **No Auto-Sync / No Shared Auth:** Slera does **not** merge auth with Kalre or automatically write to Kalre's food diary when a user cooks a recipe.
- **Explicit User-Initiated Handoff:** Cross-app transfer uses a passive, client-side `handoff=v1` URL deep-link (`MealHandoffPayload`).

---

## 2. Brand Identities & Bilingual Taglines

| App | Wordmark | Domain | Tagline (EN) | Tagline (ID) | Primary Accent |
|---|---|---|---|---|---|
| **Kalre** | `kalre` | Eat & Track | `Snap it. Track it.` | `Foto. Catat.` | `#FF861A` (Tangerine Orange) |
| **Slera** | `slera` | Plan & Cook | `See it. Cook it.` | `Lihat. Masak.` | `#FF383C` (Vermilion Red) |

- **Default Theme & Parity:** Both apps default to **Light Mode** on first visit and expose an instant `Light | Dark` (`Sun`/`Moon`) toggle and `ID | EN` `SegmentedControl` in both the public header and in-app sidebar/settings.

---

## 3. Editorial Liquid Minimalism Palette (90% Monochrome / 10% Brand Accent)

### 3.1 Monochrome Neutrals

| Token Role | CSS / JSON Key | Light Mode | Dark Mode |
|---|---|---|---|
| Canvas | `bg` (`--bg`) | `#FFFFFF` | `#09090B` |
| Grouped Canvas | `bgGrouped` (`--bg-grouped`) | `#F5F5F7` | `#121215` |
| Surface / Card | `surface` (`--surface`) | `#FFFFFF` | `#18181B` |
| Recessed / Pill | `surfaceMuted` (`--surface-muted`) | `#EFEFF2` | `#242429` |
| Elevated Surface | `surfaceElevated` (`--surface-elevated`) | `#FFFFFF` | `#27272C` |
| Hairline Border | `border` (`--border`) | `rgba(9, 9, 11, 0.08)` | `rgba(255, 255, 255, 0.10)` |
| Primary Text | `textPrimary` (`--text`) | `#09090B` | `#FAFAFA` |
| Secondary Text | `textSecondary` (`--muted`) | `#52525B` | `#A1A1AA` |
| Tertiary Text | `textTertiary` (`--text-tertiary`) | `#8E8E93` | `#71717A` |

### 3.2 Brand Accents (10% Accent Discipline)

| App | Role | Light Mode | Dark Mode |
|---|---|---|---|
| **Slera** | Primary Fill / Indicator | `#FF383C` | `#FF383C` |
| **Slera** | Accessible Text (WCAG AA) | `#C81E24` | `#FF7A7D` |
| **Slera** | Soft Tinted Surface | `rgba(255, 56, 60, 0.12)` | `rgba(255, 56, 60, 0.14)` |
| **Kalre** | Primary Fill / Indicator | `#FF861A` | `#FF861A` |
| **Kalre** | Accessible Text (WCAG AA) | `#B84A00` | `#FF9436` |
| **Kalre** | Soft Tinted Surface | `rgba(255, 134, 26, 0.12)` | `rgba(255, 134, 26, 0.14)` |

---

## 4. Typography, Radii & Motion

- **Type Scale (`Plus Jakarta Sans`):**
  - `Hero Display`: `clamp(36px, 5.5vw, 60px)` / `w800` / `-0.045em` / `1.06`
  - `Large Title`: `32px` / `w700` / `-0.035em` / `1.15`
  - `Title 1 / 2 / 3`: `24px (w700)` / `20px (w700)` / `17px (w600)`
  - `Body / Callout / Subhead`: `16px (w400)` / `15px (w500)` / `14px (w500)`
  - `Caption / Overline`: `12px (w500)` / `11px (w700, +0.06em)`
  - **Numeric Figures:** `font-variant-numeric: tabular-nums` (CSS) and `FontFeature.tabularFigures()` (Flutter) on all calories, macros, Rupiah prices, timers, and counts.
- **Radii:** `12px` inputs/controls, `20px` cards/grouped sections, `28px` stage/sheets, `999px` pills/buttons/nav bar/chips.
- **Motion:** `240ms cubic-bezier(0.22, 1, 0.36, 1)` (`Cubic(0.22, 1.0, 0.36, 1.0)` in Flutter).

---

## 5. Liquid-Glass Spatial Chrome & Responsive Shell

| Property | Light Mode | Dark Mode | Notes |
|---|---|---|---|
| Glass Chrome Fill | `rgba(255, 255, 255, 0.78)` | `rgba(24, 24, 27, 0.76)` | Sticky header, floating tab bar, action orb, bottom sheets |
| Backdrop Blur | `24px` | `24px` | CSS `backdrop-filter: blur(24px) saturate(180%)`; Flutter `BackdropFilter(sigmaX: 24, sigmaY: 24)` |
| Specular Rim | `1px solid rgba(9, 9, 11, 0.08)` | `1px solid rgba(255, 255, 255, 0.12)` | Crisp glass separation |
| Desktop (`≥1024px`) | `252px` frosted left sidebar | `252px` frosted left sidebar | Wordmark + 4 destinations + bottom dock (`Theme`, `ID\|EN`, `Profile/Settings`) |
| Tablet (`768–1023px`) | `76px` compact icon rail | `76px` compact icon rail | Icon-only rail with tooltips |
| Mobile (`<768px`) | Floating pill + `54px` action orb | Floating pill + `54px` action orb | Strictly 1 active brand pill; `104px + safe-area` scroll clearance |

---

## 6. Identical Public Landing & Auth Blueprint

1. **Sticky Frosted Header (`64px`):** `[BrandMark lowercase]` | `[3 desktop anchors]` | `[SegmentedControl ID|EN] [Sun/Moon toggle] [Sign in] [Primary Brand Pill]`.
2. **Editorial Hero:** Subtle `4.5%` brand-lattice backdrop -> Tagline pill -> 2-line display headline (Line 1 ink, Line 2 brand accent) -> concise subtitle -> Primary & Secondary pill CTAs.
3. **Interactive Product Stage (`28px` radius):** Embedded interactive live preview (Kalre Meal Comparator / Slera Live Kitchen Stage) built with shared primitives.
4. **3-Card Bento Grid + Minimalist Footer** (`Privacy` · `Terms` · tagline · `BrandMark`).
5. **Auth Card:** Centered `420px` `SurfaceCard` over `4.5%` lattice backdrop with `BrandMark`, back link, `48px` inputs, and localized Privacy/Terms links.

---

## 7. Canonical 12-Component UI Kit

Both `kalre/webapp/src/components/ui/` and `slera/lib/shared/widgets/ds/` implement 1:1 equivalents of:
1. `BrandMark` & `BrandLatticeBackdrop`
2. `AdaptiveAppShell`
3. `PageHeader`
4. `SurfaceCard`
5. `GroupedSection` & `ListRow`
6. `SegmentedControl`
7. `FilterChipBar`
8. `Button` (`primary`, `secondary`, `ghost`, `iconCircle`)
9. `MetricTile` & `MacroProgressBar`
10. `UniversalCaptureBar`
11. `BottomSheetModal`
12. `EmptyStateView` & `StatusBanner`

---

## 8. Canonical Shared Data & Handoff Contracts

Machine-readable definitions live in [`docs/design-tokens.json`](./design-tokens.json) under `"contracts"` (`NutritionEstimate`, `IngredientItem`, `UserPreferences`, `EntitlementState`, and `MealHandoffPayload` with `handoff=v1` passive deep-link intake).
