# Slera Technical Architecture & System Specifications

> **Last verified against code: 2026-08-06**  
> **Target Audience: Developers, System Architects, AI Agents**

---

## 1. System Topology & Architecture Overview

[Status: Implemented]

Slera follows a layered, domain-driven client architecture connected to Firebase services. This document is verified against repository source, not a live deployment.

```
┌────────────────────────────────────────────────────────────────────────┐
│                        FLUTTER PRESENTATION LAYER                      │ [Status: Implemented]
│   Riverpod 3.4 State Notifiers, ConsumerStatefulWidgets, GoRouter       │
└───────────────────────────────────┬────────────────────────────────────┘
                                    │
                                    ▼
┌────────────────────────────────────────────────────────────────────────┐
│                           DOMAIN & DATA LAYER                          │ [Status: Implemented]
│   Entities, Value Objects, Repositories, Offline Caching (Hive/Prefs)  │
└───────────────────────────────────┬────────────────────────────────────┘
                                    │
                                    ▼
┌────────────────────────────────────────────────────────────────────────┐
│                     FIREBASE BACKEND SERVICES (Node.js)                │ [Status: Implemented]
│ Cloud Functions v2 (asia-southeast2) │ Cloud Firestore │ Cloud Storage │
└───────────────────────────────────┬────────────────────────────────────┘
                                    │
                                    ▼
┌────────────────────────────────────────────────────────────────────────┐
│                        GEMINI AI INGESTION ENGINE                      │ [Status: Implemented]
│    GoogleGenerativeAI (gemini-2.5-flash) │ GoogleAIFileManager        │
└────────────────────────────────────────────────────────────────────────┘
```

---

## 2. Source Code Architecture & Directory Structure

[Status: Implemented]

```
lib/
├── app/                        # App config, routing (GoRouter), theme tokens
├── core/                       # Core utilities, monetization policies, errors
├── features/                   # Feature modules (Domain-driven design)
│   ├── auth/                   # Authentication & user profile
│   ├── chat/                   # Household chat & AI assistance
│   ├── cooking/                # Guided cooking mode, timers, recovery
│   ├── household/              # Shared kitchen state & permissions
│   ├── pantry/                 # Pantry inventory & shelf-life tracking
│   ├── recipe/                 # Recipe domain, scaling, translation
│   ├── recipe_parser/          # AI link import & structured parsing
│   ├── shopping/               # Shopping list consolidation & receipts
│   └── social/                 # Video feed, creator bites, engagement
├── services/                   # Firebase, AI, Ads, Sharing services
└── shared/                     # Shared widgets, dialogs, navigation
```

---

## 3. Backend Functions & Gemini Engine Specification

[Status: Implemented]

The repository configures the backend recipe ingestion pipeline as a Cloud Functions v2 workload in `asia-southeast2`; deployment must be verified separately.

### Gemini Engine Configuration (`functions/src/video.js`)

| Parameter | Authoritative Source Code Value | Description | Status |
| --- | --- | --- | --- |
| **Model Name** | `"gemini-2.5-flash"` | Multi-modal vision and text extraction model (`video.js:14`). | `[Status: Implemented]` |
| **Region** | `"asia-southeast2"` | Region configured in repository source (`video.js:777`). | `[Status: Implemented]` |
| **Function Timeout** | `540 seconds` | Maximum execution window for multi-modal processing (`video.js:775`). | `[Status: Implemented]` |
| **Memory Limit** | `2 GiB` | Allocated RAM for video/transcript evidence building (`video.js:776`). | `[Status: Implemented]` |
| **Secret Manager** | `geminiApiKey` | Encrypted API key resolution via `defineSecret("GEMINI_API_KEY")`. | `[Status: Implemented]` |

### Recipe Extraction Evidence Pipeline

`[Status: Implemented]`

```javascript
// Step 1: Collect Evidence
let promptEvidence = `SOURCE URL: ${normalizedUrl}\n`;
// Tier 1: YouTube Captions, Title, Description, oEmbed
// Tier 2: OpenGraph / JSON-LD HTML Scraped Evidence
// Tier 3: Attached Video Binary (GoogleAIFileManager)

// Step 2: System Prompt Enforcement
// Model enforces evidence-only parsing with strict fallback:
// { "needsMoreContent": true, "reason": "Insufficient readable evidence" }
```

---

## 4. Frontend State & Controller Lifecycle Fixes

`[Status: Planned - P0 Requirement]`

### 1. Reel Page Controller Bug Fix

- **Problem**: In `lib/features/social/presentation/pages/video_feed_page.dart:41`, `_pageController` is declared as `late final PageController _pageController;` and mutated when index changes, triggering compile/runtime exceptions.
- **Specification Fix**: Remove `final` modifier; manage initialization and disposal cleanly inside state lifecycle:
```dart
// Corrected Declaration
late PageController _pageController;

@override
void initState() {
  super.initState();
  _currentIndex = widget.initialIndex;
  _pageController = PageController(initialPage: widget.initialIndex);
}
```

### 2. Video Preload Controller Ownership Fix

- **Problem**: Conflicting ownership of `VideoPlayerController` between `VideoPreloadManager` (`lib/features/social/domain/services/video_preload_manager.dart`) and individual reel item widgets leading to double-disposal.
- **Specification Fix**: Establish `VideoPreloadManager` as the **sole owner** of controller instantiation and disposal. Reel widgets consume cached controllers as `UnmodifiableView` and must never call `.dispose()` directly.

---

## 5. Document Navigation

- [Technical Security Rules](./TECH_SECURITY_RULES.md)
- [Technical Feed Engine & Moderation](./TECH_FEED_MODERATION.md)
- [Technical Developer Rules & Gates](./TECH_DEV_RULES_GATES.md)
- [Master Product Vision](../master/MASTER_PRODUCT.md)
- [Master README](../README.md)
