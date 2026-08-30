# Slera Design System Specification

> **Warm, Calm, Premium & Kitchen-Native Visual Language**  
> *Complete design token system (`AppColors`, `AppTypography`, `AppSpacing`, `AppRadius`, `AppAnimations`), adaptive layout specifications, and reusable component guidelines.*

---
**[ 📚 Docs Portal ](./README.md)** | **[ 👑 Master Product ](./master/MASTER_PRODUCT.md)** | **[ 🏗️ Tech Architecture ](./technical/TECH_ARCHITECTURE.md)** | **[ 📜 Dev Gates ](./technical/TECH_DEV_RULES_GATES.md)**
---

## Design System Overview

The **Slera Design System** delivers a warm, calm, and practical user experience tailored for kitchen environments (cooking steam, wet fingers, distant viewing, multi-tasking). All design elements are defined as code tokens in [`lib/app/theme/tokens/`](file:///c:/Users/ASUS/StudioProjects/slera/lib/app/theme/tokens/).

---

## 1. Color Palette (`AppColors`)

Defined in [`lib/app/theme/tokens/app_colors.dart`](file:///c:/Users/ASUS/StudioProjects/slera/lib/app/theme/tokens/app_colors.dart). Hardcoding raw hex values in UI widgets is strictly prohibited.

```dart
// ── Primary Brand (Logo Red) ──
AppColors.primary        // #FF383C (Brand Logo Red)
AppColors.primaryLight   // #FF6B6E
AppColors.primaryDark    // #CC1E22
AppColors.primarySurface // #FFF0F0 (Tinted card surface)

// ── Secondary Accent (Warm Amber) ──
AppColors.secondary      // #FF8C00 (Ratings, flame icon, active badges)
AppColors.star           // #FFB800 (Star ratings)

// ── Neutrals ──
AppColors.bgLight        // #F2F2F7 (Light background)
AppColors.surfaceLight   // #FFFFFF (Light surface)
AppColors.bgDark         // #000000 (Dark background)
AppColors.surfaceDark    // #1C1C1E (Dark surface)

// ── AI & Probabilistic (Slera 2026 UX) ──
AppColors.aiMagic        // #5856D6 (iOS Purple for AI extractions)
AppColors.aiProcessing   // #8E8E93 (Processing spinner)
AppColors.probabilisticBorder // #4D8E8E93 (Dashed border for low-confidence AI items)
```

### Color Token Table

| Category | Token | Hex Code | Purpose |
| --- | --- | --- | --- |
| **Primary Brand** | `AppColors.primary` | `#FF383C` | Primary buttons, active nav items, brand elements |
| **Secondary Accent** | `AppColors.secondary` | `#FF8C00` | Rating stars, cooking flame icons, emphasis badges |
| **Semantic Success** | `AppColors.success` | `#2DB66B` | Verified ingredients, completed steps, healthy stock |
| **Semantic Warning** | `AppColors.warning` | `#FFB800` | Expiring items, dietary conflicts, low credit alerts |
| **Semantic Error** | `AppColors.error` | `#FF383C` | Destructive actions, validation failures, severe allergy warnings |
| **AI Extraction** | `AppColors.aiMagic` | `#5856D6` | AI action buttons, recipe parsing chips, receipt OCR badges |
| **Probabilistic UI** | `AppColors.probabilisticBorder` | `#4D8E8E93` | Dashed border outline for low-confidence pantry items |

---

## 2. Typography (`AppTypography`)

Tokens reside in [`lib/app/theme/tokens/app_typography.dart`](file:///c:/Users/ASUS/StudioProjects/slera/lib/app/theme/tokens/app_typography.dart). Uses native platform typography (SF Pro / Roboto):

| Typography Token | Size / Weight | Line Height | Application Scope |
| --- | --- | --- | --- |
| `AppTypography.displayLarge` | 34pt / Bold | 1.2 | Feature hero banners, onboarding titles |
| `AppTypography.headlineLarge` | 22pt / Bold | 1.3 | Page titles, recipe detail titles |
| `AppTypography.headlineMedium` | 20pt / SemiBold | 1.3 | Section headers, card titles |
| `AppTypography.titleLarge` | 17pt / SemiBold | 1.3 | List item titles, dialog headers |
| `AppTypography.bodyLarge` | 17pt / Regular | 1.4 | Recipe step instructions, cooking mode text |
| `AppTypography.bodyMedium` | 15pt / Regular | 1.4 | Standard body text, descriptions |
| `AppTypography.labelLarge` | 15pt / Medium | 1.2 | Button labels, chip text |
| `AppTypography.labelSmall` | 11pt / Medium | 1.2 | Badges, timestamps, credit costs |

---

## 3. Spacing & Border Radius

### Spacing Tokens (`AppSpacing`)
Defined in [`lib/app/theme/tokens/app_spacing.dart`](file:///c:/Users/ASUS/StudioProjects/slera/lib/app/theme/tokens/app_spacing.dart):

```dart
static const double unit = 4.0;
static const double xs = 4.0;
static const double sm = 8.0;
static const double base = 12.0;
static const double md = 16.0;
static const double lg = 24.0;
static const double xl = 32.0;
static const double xxl = 44.0;
static const double screenPadding = 16.0;
```

### Corner Radius Tokens (`AppRadius`)
Defined in [`lib/app/theme/tokens/app_radius.dart`](file:///c:/Users/ASUS/StudioProjects/slera/lib/app/theme/tokens/app_radius.dart):

- `cardRadius`: **12px** (Standard content cards)
- `buttonRadius`: **10px** (Buttons & input fields)
- `sheetRadius`: **12px** (Top corners of modal sheets)
- `heroImageRadius`: **20px** (Recipe hero header images)
- `pillRadius`: **999px** (Filter chips & status badges)

---

## 4. Reusable UI Components

### Buttons (`AdaptiveButton`)
Located at [`lib/shared/widgets/buttons/adaptive_button.dart`](file:///c:/Users/ASUS/StudioProjects/slera/lib/shared/widgets/buttons/adaptive_button.dart):
- Platform-adaptive rendering (`CupertinoButton` on iOS, `ElevatedButton` on Android).
- Enforces a minimum touch target of **44 x 44 pt**.

### Cards & Layout Containers
Located at [`lib/shared/widgets/layout/`](file:///c:/Users/ASUS/StudioProjects/slera/lib/shared/widgets/layout/):
- `GlassContainer`: Glassmorphic card container with backdrop blur filter (`ImageFilter.blur`).
- `AdaptiveContentWidth`: Restrains page width on desktop/tablet to prevent stretched text lines.
- `AppEmptyState`: Standardized view with illustration, title, description, and action button.

### Dialogs & Bottom Sheets
Located at [`lib/shared/widgets/modals/`](file:///c:/Users/ASUS/StudioProjects/slera/lib/shared/widgets/modals/):
- `AdaptiveDialog`: Platform-native alert dialog for confirmations.
- `AppBottomSheet`: Standard modal bottom sheet wrapper with draggable handle bar.
- `AppPaywallSheet`: AI credit quota and tier upgrade sheet.

---

## 5. Animation Rules (`AppAnimations`)

Defined in [`lib/app/theme/tokens/app_animations.dart`](file:///c:/Users/ASUS/StudioProjects/slera/lib/app/theme/tokens/app_animations.dart):

| Duration Token | Value | Purpose |
| --- | --- | --- |
| `AppAnimations.micro` | 120 ms | Instant feedback (icon color swap, ripple effect) |
| `AppAnimations.fast` | 180 ms | Button press feedback, chip selection, switch toggle |
| `AppAnimations.base` | 200 ms | Nav indicator slide, card lift, input border focus |
| `AppAnimations.medium` | 280 ms | Bottom sheet entrance, dialog slide-up |
| `AppAnimations.slow` | 350 ms | Route transitions, theme mode switch |
| `AppAnimations.shimmer` | 1400 ms | Skeleton loader animation cycle |

---

## 6. Component Reuse Rules

> [!CAUTION]
> **REUSE MANDATE**: Developers MUST inspect [`lib/shared/widgets/`](file:///c:/Users/ASUS/StudioProjects/slera/lib/shared/widgets/) before building new UI components.

1. **Check Catalog First**: If a component exists in `lib/shared/widgets/` (e.g. `AdaptiveButton`, `GlassContainer`, `AppEmptyState`), creating a private replacement is strictly prohibited.
2. **Scroll Physics**: Set `physics: const BouncingScrollPhysics()` on all scrollable lists.
3. **Adaptive Width**: Screen layouts MUST wrap content in `AdaptiveContentWidth` for desktop compatibility.

---
**[ ⬆ Back to top ](#slera-design-system-specification)**
