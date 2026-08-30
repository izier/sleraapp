# Slera — Execution Layer for Food Content

> **"See it. Cook it." (Lihat. Masak.)**
> *The execution and utility layer for food content that turns any recipe or social video into a reliable, personalized, shoppable, and cookable kitchen experience.*

---
**[ 📚 Documentation Portal ](./docs/README.md)** | **[ 👑 Master Product ](./docs/master/MASTER_PRODUCT.md)** | **[ 🗺️ Roadmap ](./docs/master/MASTER_ROADMAP.md)** | **[ ⚖️ Rights & Risk ](./docs/master/MASTER_RIGHTS_RISK.md)** | **[ 🏗️ Tech Architecture ](./docs/technical/TECH_ARCHITECTURE.md)** | **[ 🔒 Security Rules ](./docs/technical/TECH_SECURITY_RULES.md)** | **[ ⚡ Feed Engine ](./docs/technical/TECH_FEED_MODERATION.md)** | **[ 📜 Dev Gates ](./docs/technical/TECH_DEV_RULES_GATES.md)**
---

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
   git clone https://github.com/your-username/slera.git
   cd slera
   flutter pub get
   ```

2. **Configure Environment File**:
   Copy `.env.example` to `.env` and fill in your Firebase credentials:
   ```env
   FIREBASE_PROJECT_ID=slera-production
   API_BASE_URL=https://us-central1-slera-production.cloudfunctions.net
   AI_SERVICE_ENDPOINT=https://firebase.google.com/docs/ai
   ```

3. **Generate Code**:
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

4. **Launch Application**:
   ```bash
   flutter run
   ```

5. **Run Test Suite**:
   ```bash
   flutter test
   ```

---

## Documentation

The authoritative product and technical documentation is in the [documentation portal](./docs/README.md). It also links the retained operational runbooks, audit history, changelog, design system, and rules-test matrix.

---
**[ ⬆ Back to top ](#slera--consumer-kitchen-companion--food-intelligence-platform)**
