# Slera — Execution Layer for Food Content

> **"See it. Cook it." (Lihat. Masak.)**
> *The execution and utility layer for food content that turns any recipe or social video into a reliable, personalized, shoppable, and cookable kitchen experience.*

---
**[ 📚 Documentation Portal ](./docs/README.md)** | **[ 👑 Master Product ](./docs/master/MASTER_PRODUCT.md)** | **[ 🗺️ Roadmap ](./docs/master/MASTER_ROADMAP.md)** | **[ ⚖️ Rights & Risk ](./docs/master/MASTER_RIGHTS_RISK.md)** | **[ 🏗️ Tech Architecture ](./docs/technical/TECH_ARCHITECTURE.md)** | **[ 🔒 Security Rules ](./docs/technical/TECH_SECURITY_RULES.md)** | **[ ⚡ Feed Engine ](./docs/technical/TECH_FEED_MODERATION.md)** | **[ 📜 Dev Gates ](./docs/technical/TECH_DEV_RULES_GATES.md)**
---

## Current Stage & Product Reality

`[Status: Pre-Release B2C Development — Do Not Misclassify Future Prototypes]`

| Dimension | Ground-Truth State in Codebase |
| :--- | :--- |
| **Lifecycle Stage** | **Pre-release B2C consumer development** (internal/beta build `0.1.4+8`, not yet publicly launched). B2B catering, SaaS/POS, government, and DaaS remain strictly **future phases**. |
| **Target Market** | **International / Global-First** (full English & Indonesian localization, global currency & region-aware store export, inline Metric/Imperial toggle). Indonesian sample datasets reflect developer familiarity, not a regional market cap. |
| **Navigation Shell** | **4-tab `FloatingNavBar`** (`Home`, `Kitchen`, `Activity`, `Profile`) + iOS-style floating **Search** button beside the pill bar, with **Household Chat** placed in the Home top bar. Home features a **`For You \| Following` social feed** blending public recipes from creators with **Plates** (`Sajian` cook check-ins) from accounts you follow; Profile uses 3 tabs (`Recipes \| Plates \| Reposts`). |
| **Core Differentiator** | **Legal, ToS-safe social & web recipe capture**: official YouTube, TikTok (`player/v1`), and Instagram (`/embed/captioned/`) step video embeds + 1-tap guided fallback (30 MB / 3 min local video upload / screenshots / caption paste); imported recipes default to `private`; third-party scrapers and duplicate client social scrapers removed. |
| **Multi-Input Pantry** | **Zero receipt lock-in**: users fill their pantry via 2-step first-run onboarding + starter staples, **1-tap Pantry Stock Toggle** on recipe ingredients, **free Voice Capture** (all tiers), quick paste/text batch add, barcode scan, manual entry, and optional **3-tier global receipt OCR** (camera + gallery image). |
| **Scoped Household Chat** | Lightweight in-app utility in the Home top bar for sharing recipes and lists without leaving Slera (**not** competing with WhatsApp/Telegram; WebRTC calls & ephemeral media parked in [`deferred_features/`](./deferred_features/README.md)). |
| **Monetization Brand** | **Slera Sparks** (`15` Free / `120` Plus / `300` Pro monthly, rollover packs `+25`/`+75`, regional paywall emphasis, ad-free cooking). Pre-release native/rewarded ad units default off (`feature_ads_enabled = "false"` in [`remote_config.json`](./remote_config.json)) until store IDs are published. Backend Firestore collections retain `ai_credit_accounts` for schema compatibility. |
| **Seamless Guest Access** | First-time visitors enter automatically via **Firebase Anonymous Auth** with free non-AI kitchen features and **1 backend-enforced guest AI preview** (hardened via `guest_device_quotas` hashed token + fingerprint/IP-prefix ledger, App Check, and `feature_guest_ai_enabled` Remote Config kill-switch). Linking Google or Email/Password upgrades the `uid` with zero data loss, offers a **3-option account conflict flow** (merge guest data / sign in without merging / cancel), and cleans up inactive guests after **180 days (6 months)** via daily cron (`cleanupinactiveguests`). |
| **Parked Modules & Dormant Flags** | Unused Horizon 2/3 prototypes are parked outside the active build in [`deferred_features/`](./deferred_features/README.md) (`chat_calls`, `chat_ephemeral`, `bites_video_feed`, `b2b_catering`, `market_radar`, `messaging_receipt_bot`) with kill-switches in [`remote_config.json`](./remote_config.json) & [`FeatureFlags`](./lib/app/config/feature_flags.dart). |

## Strategic Positioning

Slera is **the execution and utility layer for food content**, not an open social video platform. Mainstream platforms (TikTok, Instagram, YouTube) own top-of-funnel discovery. Slera complements them by capturing the moment a user decides: *"See a food video anywhere → make it reliable, personalized, shoppable, and cookable."*


```
       ┌────────────────────────────────────────────────────────┐
       │                 1. CAPTURE & PARSE                     │
       │    Import Web URLs, Short-Form Videos, Text, OCR       │
       └───────────────────────────┬────────────────────────────┘
                                   │
                                   ▼
       ┌────────────────────────────────────────────────────────┐
       │                2. COMPARE WITH PANTRY                  │
       │  Canonical ID matching, confidence scoring & warnings  │
       └───────────────────────────┬────────────────────────────┘
                                   │
                                   ▼
       ┌────────────────────────────────────────────────────────┐
       │                 3. SHOP & PUT AWAY                     │
       │     Auto-generated gap list, price estimates, OCR      │
       └───────────────────────────┬────────────────────────────┘
                                   │
                                   ▼
       ┌────────────────────────────────────────────────────────┐
       │                 4. GUIDED COOKING MODE                 │
       │ Hands-free timers, step checklists, recovery & reviews │
       └───────────────────────────┬────────────────────────────┘
                                   │
                                   ▼
       ┌────────────────────────────────────────────────────────┐
       │               5. REVIEW & LEARN (LOOP)                 │
       │ Leftover tracking, pantry deduction, price data rewards│
       └────────────────────────────────────────────────────────┘
```

---

## Brand & Core Principles

- **Practical**: Solves everyday kitchen problems before chasing novelty.
- **Warm**: Provides supportive assistance for home cooks of all skill levels.
- **Honest**: Displays uncertainty (`AppColors.probabilisticBorder`) instead of pretending every AI extraction is 100% correct.
- **Local**: Respects regional ingredient aliases (e.g., "telur" vs. "chicken_egg"), local grocery pricing, and regional units.
- **Calm**: Reduces cooking anxiety with touch-friendly controls, step video syncing, and safety alerts.

---

## Tech Stack

| Layer | Technology | Purpose / Details |
| --- | --- | --- |
| **Frontend Mobile** | Flutter `3.38.1+` / Dart `3.10+` | Cross-platform iOS/Android client codebase |
| **State Management** | Flutter Riverpod `^3.4.2` | Dependency injection & reactive state (`Notifier`, `AsyncValue`) |
| **Navigation** | GoRouter `^17.2.2` | Declarative routing, auth state guards, adaptive shell |
| **Local Cache** | Hive `^2.2.3` & Secure Storage | Fast local key-value storage & encrypted tokens |
| **Networking** | Dio `^5.11.0` & HTTP | Network client with retry interceptors |
| **Backend DB** | Cloud Firestore `^6.7.1` | NoSQL database for recipes, pantries, social graph, and credits |
| **Cloud Functions** | Node.js (`functions/src/`) | Serverless microservices for recipes, households, credits, and social |
| **AI Engine** | Gemini API (`firebase_ai: ^3.14.1`) | Multimodal LLM for recipe parsing, receipt OCR, translation, adaptation |
| **Security** | Firebase App Check & Firestore Rules | Token verification, anti-tampering, granular ownership checks |

---

## Folder Structure

```
slera/
├── .agents/                      # Custom skill definitions and agent instructions
├── android/                      # Native Android configuration & manifests
├── assets/                       # Images, logos, icons, Lottie animations
├── docs/                         # Consolidated, standardized project documentation
│   ├── AI_CONTEXT.md             # Permanent AI session memory & non-negotiable rules
│   ├── APP_CHECK_TROUBLESHOOTING.md # Firebase App Check setup & debugging guide
│   ├── AUDIT.md                  # Comprehensive living codebase audit (16 categories)
│   ├── CHANGELOG.md              # Version release history (Keep a Changelog format)
│   ├── DESIGN_SYSTEM.md          # Design tokens (colors, typography, spacing, widgets)
│   ├── DEVELOPMENT_RULES.md      # Engineering handbook, conventions & PR checklist
│   ├── FIRESTORE_RULES_MATRIX.md # Firestore Security Rules test cases & matrix
│   ├── master/                   # Product strategy, roadmap, and rights-risk policy
│   ├── technical/                # Architecture, security, feed, and engineering rules
│   └── README.md                 # Documentation portal and operational references
├── deferred_features/            # Parked Horizon 2/3 prototypes excluded from build
├── functions/                    # Node.js Firebase Cloud Functions backend
│   ├── src/                      # Microservices (recipes, household, credits, social, price)
│   └── index.js                  # Functions entry point
├── ios/                          # Native iOS XCode workspace & configs
├── lib/                          # Main Flutter application codebase
│   ├── app/                      # Bootstrap, theme, router (`app_router.dart`), shell
│   ├── core/                     # Base abstractions, network, errors, constants, performance
│   ├── features/                 # 16 Feature modules (Clean Architecture)
│   ├── infrastructure/           # Data mappers & repository implementations
│   ├── l10n/                     # Localization & translation resources
│   ├── services/                 # Firebase, Gemini AI, Ads, Billing, Grocery services
│   ├── shared/                   # Shared UI library (`buttons`, `modals`, `layout`, `widgets`)
│   └── main.dart                 # Application entry point
├── test/                         # Unit tests, widget tests, and Firestore emulator tests
└── pubspec.yaml                  # Flutter package definition & dependencies
```

---

## How to Run

### Prerequisites
- Flutter SDK `>= 3.38.1` & Dart SDK `>= 3.10.0 < 4.0.0`
- Node.js `>= 18.x` & Firebase CLI (`npx -y firebase-tools@latest`)

### Quick Setup

1. **Clone & Install Dependencies**:
   ```bash
   git clone https://github.com/izier/sleraapp.git slera
   cd slera
   flutter pub get
   npm --prefix functions install
   ```

2. **Configure Firebase & Environment**:
   - Connect to your own Firebase project (`sleraapp` for production; keep `firebase_options.dart`, `google-services.json`, `GoogleService-Info.plist`, and signing keystores strictly local and gitignored).
   - Enable **Anonymous**, **Email/Password**, and **Google** providers in Firebase Authentication.
   - Copy `.env.example` to `.env` for local overrides and configure `GEMINI_API_KEY` as a Firebase Secret (`firebase functions:secrets:set GEMINI_API_KEY`).

3. **Generate Localizations**:
   ```bash
   flutter gen-l10n
   ```

4. **Launch Application**:
   ```bash
   flutter run
   ```

5. **Run Tests & Checks**:
   ```bash
   flutter test
   npm --prefix functions run lint
   npm --prefix functions test
   ```

## Security & Privacy Notes

- Never commit `.env`, `*.jks`, `*.keystore`, `android/key.properties`, `serviceAccountKey*.json`, `google-services.json`, `GoogleService-Info.plist`, or `lib/firebase_options.dart`.
- Client writes to guest quota and subscription tier fields (`isGuest`, `guestAiUsed`, `guestAiLimit`, `tier`, `subscriptionTier`) and `guest_device_quotas` are blocked in [`firestore.rules`](./firestore.rules).

---

## Documentation

The authoritative product and technical documentation is in the [documentation portal](./docs/README.md). It also links the retained operational runbooks, audit history, changelog, design system, and rules-test matrix.

---
**[ ⬆ Back to top ](#slera--execution-layer-for-food-content)**
