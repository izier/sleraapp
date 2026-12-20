# Kalre × Slera — Ecosystem Design System v3.0 (Liquid Native)

> **Last verified against code: 2026-12-19**  
> **Visual Philosophy:** **Liquid Native** (90% Monochrome / 10% Brand Accent) — Apple-inspired spatial hierarchy, specular Liquid-Glass floating chrome across Native & Web, continuous squircle geometry, calibrated spring physics, and clean pluggable ambient `BrandBackdropSlot` surfaces.  
> **Typeface:** `Plus Jakarta Sans` everywhere with lowercase geometric wordmarks (`kalre`, `slera`) and mandatory `tabular-nums` (`FontFeature.tabularFigures()`) on every numeric figure.  
> **Apps:** **Kalre** (`kalreapp`, `https://kalre.web.app`, Eat & Track) and **Slera** (`sleraapp`, `https://slera.web.app`, Plan & Cook).

---

## 1. Architectural Separation & Non-Goals

[Status: Implemented]

- **Strict Domain Separation & Zero Integration:** `kalreapp` (Kalre) and `sleraapp` (Slera) remain completely separate Firebase projects with independent databases, security rules, authentication models, and zero cross-app links, handoffs, or shared backend hooks.
- **Sister-Brand Visual DNA Only:** Both apps share neutral surface tokens, `Plus Jakarta Sans` typographic hierarchy, continuous squircle radii, specular Liquid-Glass material definitions, calibrated spring physics, and app-first interactive demo patterns while preserving distinct brand accents and independent product scopes.

---

## 2. Brand Identities & Bilingual Taglines

[Status: Implemented]

| App | Wordmark | Domain | Tagline (EN) | Tagline (ID) | Primary Accent |
|---|---|---|---|---|---|
| **Kalre** | `kalre` | Eat & Track | `Snap it. Track it.` | `Foto. Catat.` | `#FF861A` (Tangerine Orange, `#09090B` ink on fill) |
| **Slera** | `slera` | Plan & Cook | `See it. Cook it.` | `Lihat. Masak.` | `#FF383C` (Vermilion Red, `#FFFFFF` ink on fill) |

- **Default Theme & Parity:** Both apps default to **Light Mode** on first visit and expose an instant `Light | Dark` (`Sun`/`Moon`) toggle and gliding `ID | EN` `SegmentedControl` in both the public floating bar and in-app sidebar/settings.

---

## 3. Liquid Native Palette (90% Monochrome / 10% Brand Accent)

[Status: Implemented]

### 3.1 Monochrome Neutrals

| Token Role | CSS / JSON Key | Light Mode | Dark Mode |
|---|---|---|---|
| Canvas | `bg` (`--bg`) | `#FFFFFF` | `#09090B` |
| Grouped Canvas | `bgGrouped` (`--bg-grouped`) | `#F5F5F7` | `#121215` |
| Surface / Card | `surface` (`--surface`) | `#FFFFFF` | `#18181B` |
| Recessed / Pill | `surfaceMuted` (`--surface-muted`) | `#EFEFF2` | `#242429` |
| Elevated Surface | `surfaceElevated` (`--surface-elevated`) | `#FFFFFF` | `#27272C` |
| Hairline Border | `border` (`--border`) | `rgba(9, 9, 11, 0.08)` | `rgba(255, 255, 255, 0.10)` |
| Strong Border | `borderStrong` (`--border-strong`) | `rgba(9, 9, 11, 0.14)` | `rgba(255, 255, 255, 0.16)` |
| Primary Text | `textPrimary` (`--text`) | `#09090B` | `#FAFAFA` |
| Secondary Text | `textSecondary` (`--muted`) | `#52525B` | `#A1A1AA` |
| Tertiary Text | `textTertiary` (`--text-tertiary`) | `#71717A` | `#8E8E95` |

### 3.2 Brand Accents (10% Accent Discipline)

| App | Role | Light Mode | Dark Mode |
|---|---|---|---|
| **Slera** | Primary Fill / Indicator | `#FF383C` | `#FF383C` |
| **Slera** | Accessible Text (WCAG AA) | `#C81E24` | `#FF8E91` |
| **Slera** | Soft Tinted Surface | `rgba(255, 56, 60, 0.12)` | `rgba(255, 56, 60, 0.16)` |
| **Kalre** | Primary Fill / Indicator | `#FF861A` | `#FF861A` |
| **Kalre** | Accessible Text (WCAG AA) | `#B84A00` | `#FF9436` |
| **Kalre** | Soft Tinted Surface | `rgba(255, 134, 26, 0.12)` | `rgba(255, 134, 26, 0.14)` |

---

## 4. Typography, Continuous Radii & Calibrated Spring Physics

[Status: Implemented]

- **Type Scale (`Plus Jakarta Sans`):**
  - `Hero Display`: `clamp(34px, 4.8vw, 56px)` / `w800` / `-0.04em` / `1.06`
  - `Large Title`: `32px` / `w800` / `-0.035em` / `1.15`
  - `Title 1 / 2 / 3`: `24px (w700)` / `20px (w700)` / `17px (w600)`
  - `Body / Callout / Subhead`: `16px (w400)` / `15px (w500)` / `14px (w500)`
  - `Caption / Overline`: `12px (w500)` / `11px (w700, +0.06em)`
  - **Numeric Figures:** `font-variant-numeric: tabular-nums` (CSS) and `FontFeature.tabularFigures()` (Flutter) on all figures, prices, timers, counts, and macros.
- **Continuous Squircle Radii (`RoundedSuperellipseBorder` on Native):** `12px` controls, `20px` cards/grouped sections, `28px` stage & detached floating sheets, `999px` capsules/pills/nav bar/chips.
- **Spring Physics Presets:**
  - `snappy`: `mass: 1, stiffness: 420, damping: 32` — button press (`0.965`), chips, segmented thumb glide, toggles.
  - `fluid`: `mass: 1, stiffness: 320, damping: 30` — tab cross-slide, card morphs, detached sheets, HUD toasts.
  - `gentle`: `mass: 1, stiffness: 240, damping: 28` — expandable surfaces and ambient transitions.
  - Duration fallbacks: `fast: 160ms`, `base: 240ms`, `medium: 280ms`, `ease: cubic-bezier(0.22, 1, 0.36, 1)`.
  - **Reduced Motion:** Always honor OS `prefers-reduced-motion` / `MediaQuery.maybeDisableAnimationsOf`. Never pass `Duration.zero` directly into Flutter `AnimatedSize` or `AnimatedCrossFade`.

---

## 5. Liquid-Glass Material & Spatial Chrome

[Status: Implemented]

| Property | Light Mode | Dark Mode | Notes |
|---|---|---|---|
| Glass Chrome Fill (`glassBg`) | `rgba(255, 255, 255, 0.76)` | `rgba(24, 24, 27, 0.74)` | Floating AppBar, dock pill, action orb, detached sheets, HUD toast |
| Top Specular Rim (`glassSpecularTop`) | `rgba(255, 255, 255, 0.72)` | `rgba(255, 255, 255, 0.16)` | Subtle inner vertical top highlight giving optical lens depth |
| Glass Border (`glassBorder`) | `rgba(9, 9, 11, 0.08)` | `rgba(255, 255, 255, 0.13)` | Crisp `1px` rim separation |
| Backdrop Blur | `24px` + `saturate(180%)` | `24px` + `saturate(180%)` | Enabled on both Native and Web via GPU-isolated `RepaintBoundary` |
| Detached Sheet | `28px` radius, `10px` edge inset | `28px` radius, `10px` edge inset | Interactive swipe-down dismiss; centered glass dialog on desktop |
| Floating HUD Toast | Capsule top HUD | Capsule top HUD | Spring entrance + animated spring exit, swipe-up dismiss |
| Desktop (`≥1024px` / `≥1200px`) | `252px` frosted left sidebar | `252px` frosted left sidebar | Wordmark + 4 destinations + bottom dock (`Theme`, `ID\|EN`, `Profile`) |
| Tablet | `76px` compact icon rail | `76px` compact icon rail | Icon-only rail with tooltips |
| Mobile | Floating pill + Action/Search orb | Floating pill + Action/Search orb | Gliding active capsule; `104px + safe-area` bottom clearance |

---

## 6. Clean Ambient `BrandBackdropSlot` (Future Batik Pattern Ready)

[Status: Implemented]

- Broken hand-coded SVG/CustomPainter logo grids have been retired.
- Auth views and empty states render inside `BrandBackdropSlot` — a calm grouped canvas (`bgGrouped`) with an ultra-subtle ambient top halo (`ambientGlow`) and an optional `patternOverlay` slot (`Widget?` / `ReactNode`).
- **Future enhancement (`[Status: Planned]`):** Plug the exact 4-way mirrored Batik Kawung / Medallion tessellation traced from the brand masters directly into `patternOverlay` without refactoring page layouts.

---

## 7. App-First Interactive Demo Landing Blueprint

[Status: Implemented]

1. **Floating `LiquidAppBar`:** `[BrandMark lowercase]` | `[ID|EN gliding SegmentedControl] [Theme orb] [Sign in] [Desktop Primary Pill]`.
2. **Above-the-Fold Interactive Product Stage (`28px` radius):** Concise display headline + interactive live app demo built with real v3.0 primitives (Kalre 4-mode demo: `Log` / `Check` / `Chat` / `Plan`; Slera 3-mode demo: `Capture` / `Pantry` / `Cook`) — zero multi-thousand-pixel prose walls!
3. **Compact 3-Tile Transparency Strip + Detached Glass Sheets:** Replaces dense landing sections with tappable cards opening `BottomSheetModal` / `DetachedGlassSheet` views (Beta/Sparks Tiers, Calculation/Portability Trust, FAQ).
4. **Sticky Mobile Floating CTA Dock:** Liquid-Glass bottom bar keeping primary actions effortless on phones.
5. **Minimalist Legal Footer:** `Privacy` · `Terms` (opening sheets/routes) · tagline · `BrandMark`.
6. **Unified Single-Card Auth:** Centered `420px` single `SurfaceCard` (`28px` radius, zero card-in-card nesting) inside `BrandBackdropSlot`, gliding `Sign in | Create account` control, sleek rounded controls, and localized Privacy/Terms sheets.

---

## 8. Canonical 14-Primitive UI Kit

[Status: Implemented]

Both `kalre/flutter_app/lib/design_system/`, `kalre/webapp/src/components/ui/`, and `slera/lib/shared/widgets/ds/` implement aligned equivalents of:
1. `BrandMark` & `BrandBackdropSlot`
2. `LiquidGlass` (frosted specular material surface)
3. `LiquidAppBar` (floating glass top header)
4. `AdaptiveAppShell` (floating pill dock + action/search orb, icon rail, sidebar)
5. `DetachedGlassSheet` / `BottomSheetModal` (detached floating sheet + desktop modal)
6. `LiquidToast` (spring enter/exit top HUD capsule)
7. `GlassSegmentedControl` (physically gliding thumb)
8. `FilterChipBar`
9. `SurfaceCard` (standard, stage, muted)
10. `GroupedSection` & `ListRow`
11. `Button` (`primary`, `secondary`, `ghost`, `iconCircle`)
12. `MetricTile` (plus animated `MacroProgressBar` in Kalre)
13. `UniversalCaptureBar` & `LiquidTextField`
14. `EmptyStateView` & `StatusBanner`

---

## 9. Shared Design Token Spec

[Status: Implemented]

Machine-readable visual tokens live in [`./design-tokens.json`](./design-tokens.json). Each product owns its domain data contracts independently.
