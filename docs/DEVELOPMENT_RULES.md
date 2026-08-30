# Slera Engineering Handbook & Development Rules (Consolidated)

> [!NOTE]  
> **CANONICAL LOCATION**: Developer standards, agent constraints, relative link rules, and release gates have been consolidated into **[TECH_DEV_RULES_GATES.md](./technical/TECH_DEV_RULES_GATES.md)**.  
> Please refer to **[docs/README.md](./README.md)** for the complete documentation index.

---
**[ 📚 Docs Portal ](./README.md)** | **[ 👑 Master Product ](./master/MASTER_PRODUCT.md)** | **[ 📜 Dev Gates ](./technical/TECH_DEV_RULES_GATES.md)** | **[ 🏗️ Tech Architecture ](./technical/TECH_ARCHITECTURE.md)**
---


## 1. Coding & Architecture Conventions

- **Dart 3 & Lints**: Enforce Dart 3.10+ language features and `flutter_lints: ^6.0.0` rules configured in `analysis_options.yaml`.
- **Zero Analyzer Warnings**: Code MUST compile cleanly with `flutter analyze` returning zero warnings or errors.
- **Immutability**: Domain entities and state models MUST be immutable using `@freezed` (`freezed_annotation: ^3.1.0`) or `Equatable`.
- **Null Safety**: Avoid non-null assertion operators (`!`). Provide fallbacks for optional parameters.
- **Clean Architecture Boundaries**: Presentation components cannot import data mappers or datasources directly. Domain logic MUST have zero Flutter SDK dependencies.

---

## 2. Naming Conventions

- **Files & Folders**: `snake_case` (e.g. `recipe_pantry_matcher.dart`, `adaptive_button.dart`).
- **Classes & Enums**: `PascalCase` (e.g. `RecipePantryMatcher`, `CookingNotifier`).
- **Variables & Methods**: `camelCase` (e.g. `pantryIngredients`, `calculateMissingItems()`).
- **Component Prefixes**:
  - `Adaptive` prefix for platform-switching widgets (e.g. `AdaptiveButton`, `AdaptiveDialog`).
  - `App` prefix for token classes and application wrapper widgets (e.g. `AppColors`, `AppSpacing`, `AppScaffold`).
  - `Slera` prefix for project-specific signature components (e.g. `SleraBreakpoints`, `SleraBackButton`).

---

## 3. Clean Architecture Directory Rules

Every feature module added to `lib/features/{feature_name}/` MUST adhere to this directory layout:

```
lib/features/{feature_name}/
├── domain/
│   ├── entities/                 # Immutable domain objects
│   ├── repositories/             # Repository contract interfaces
│   └── usecases/                 # Encapsulated single business operations
├── data/
│   ├── models/                   # DTOs & JSON serialization mappers
│   ├── datasources/              # Remote (Firestore/HTTP) & Local (Hive) data sources
│   └── repositories/             # Concrete repository implementations
└── presentation/
    ├── pages/                    # Complete screen views
    ├── widgets/                  # Private feature widgets
    └── providers/                # Riverpod Notifiers, StateNotifiers & Providers
```

---

## 4. Component Reuse & UX Rules

> [!IMPORTANT]
> **REUSE FIRST**: Always inspect [`lib/shared/widgets/`](file:///c:/Users/ASUS/StudioProjects/slera/lib/shared/widgets/) before writing a new widget.

1. **Stateless over Stateful**: Manage state exclusively via Riverpod providers. Use `ConsumerWidget` or `HookConsumerWidget`.
2. **Design Tokens Only**: Do NOT hardcode colors (e.g. `Color(0xFFFF383C)`), margins, paddings, or font sizes. Reference `AppColors`, `AppSpacing`, `AppRadius`, and `AppTypography`.
3. **Adaptive Width**: Wrap main page views in `AdaptiveContentWidth` and calculate horizontal margins via `SleraBreakpoints.contentSidePaddingForWidth(width)`.
4. **Scroll Physics**: Set `physics: const BouncingScrollPhysics()` on all scrollable list views.

---

## 5. Security & AI Trust Boundaries

- **Firebase App Check**: Enforce Firebase App Check on all Firestore database access and Cloud Function triggers.
- **Strict Firestore Rules**: All client operations MUST pass [`firestore.rules`](file:///c:/Users/ASUS/StudioProjects/slera/firestore.rules). Clients cannot modify identity handles, credit ledgers, or member limits directly.
- **Backend-Controlled AI Credits**: AI credit balances and quota spending MUST execute through trusted backend endpoints (`functions/src/ai_credits.js`).
- **Secure Token Storage**: Persist sensitive tokens, user credentials, and session keys in `flutter_secure_storage`.
- **Environment Isolation**: Access API keys exclusively via `.env` files via `flutter_dotenv`. Never commit private credentials.

---

## 6. Accessibility Checklist

- [ ] Minimum touch target size of **44 x 44 pt** for all interactive buttons, timers, and list controls.
- [ ] Contrast ratio of at least 4.5:1 for body text and 3:1 for large headers across Light and Dark modes.
- [ ] Provide explicit `semanticLabel` attributes for icon-only buttons and image assets.
- [ ] Support dynamic font scaling without content clipping or overflow errors (`TextOverflow.ellipsis`).

---

## 7. Pull Request Review Checklist

Before requesting code review or submitting code changes, verify:

- [ ] `flutter analyze` completes with **0 warnings** and **0 errors**.
- [ ] `flutter test` executes cleanly with **100% passing tests**.
- [ ] No hardcoded colors, pixel offsets, or magic numbers introduced.
- [ ] Reused existing components from `lib/shared/widgets/`.
- [ ] Updated corresponding documentation in `docs/` if features or architecture changed.

---
**[ ⬆ Back to top ](#slera-engineering-handbook--development-rules)**
