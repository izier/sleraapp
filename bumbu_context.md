# BUMBU — AI Agent Product Context

## Product Overview

BUMBU is an AI-powered social cooking ecosystem designed to reduce friction across the entire cooking journey.

The platform combines:

* AI recipe parsing
* Structured recipe intelligence
* Personalized cooking workflows
* Smart pantry management
* Automated shopping systems
* Social food discovery
* Interactive cooking assistance

BUMBU is not just a recipe app.
It is intended to become a full cooking operating system where users can discover, organize, adapt, shop for, cook, and share food within one unified ecosystem.

---

# Product Principles

## Core UX Priorities

Every feature should prioritize:

1. Convenience
2. Automation
3. Minimal typing
4. Low cognitive load
5. Fast interactions
6. Personalization
7. Mobile-first modern UX
8. Clear visual hierarchy
9. Friction reduction
10. Context-aware workflows

---

# Design System Rules

## UI Rules

* Use design tokens only.
* Avoid hardcoded styling values.
* Maintain consistent spacing, radius, elevation, and typography.
* Prioritize clean layouts and modern mobile interaction patterns.
* Bottom navigation should feel lightweight and immersive.
* Motion should be subtle and purposeful.
* Minimize visual clutter.

---

# Current Development Completeness

Status as of 2026-05-18.

 | Module                                   | Estimated Progress | Notes                                                                               |
 |------------------------------------------|--------------------|-------------------------------------------------------------------------------------|
 | Foundation, Routing, Theme, Localization | 90%                | Stable app shell, localization, tokenized theme system, complex shell routing.      |
 | Auth & Profiles                          | 90–95%             | Full flow including registration, verification, forgot password, and social fields. |
 | Personalization                          | 75%                | Onboarding and preference capture complete; adaptive outputs are still shallow.     |
 | Recipe CRUD & Editor                     | 85–90%             | Structured models, Firestore sync, editor with sub-widgets, detail with ratings.    |
 | AI Recipe Import                         | 80%                | YouTube transcript extraction and grounding rules integrated. Share Intent ready.   |
 | Smart Pantry                             | 65–70%             | Probabilistic logic and projection exists; scanning/OCR systems pending.            |
 | Shopping List                            | 80%                | Pantry-aware filtering and sync when items are bought. Collaboration pending.       |
 | Social Feed                              | 40%                | Basic list exists; requires ranked media feed and video-first interaction.          |
 | Activity & Chat                          | 75%                | Functional date-grouped chat with read receipts; full plan/history dashboards.      |
 | Cooking Mode                             | 70%                | Step navigation, ingredient checklist, timers, PiP overlay, and finishing flow.     |
 | Testing & Release Readiness              | 20%                | Basic widget tests; requires integration, scalability, and coverage expansion.      |

---

# Product Completeness Estimate

Estimated progress:

* MVP / functional prototype: ~80%
* Full product vision: ~60%

---

# Recommendations & Next Priorities

## 1. Social Feed Expansion (Priority: High)
Transition the Home feed from a static recipe list to a **ranked media feed**.
- Implement short-form video auto-play.
- Add engagement-based ranking algorithms.
- Build "Creator-follow" specific feed logic.

## 2. Advanced Pantry Systems (Priority: High)
Bridge the gap between probabilistic logic and physical inventory.
- Implement **Barcode Scanning** (Google ML Kit or similar).
- Implement **Receipt OCR** for bulk-adding grocery items.
- Add "Smart Depletion" logic based on recipe usage.

## 3. Personalization Engine Depth (Priority: Medium)
Connect user preferences to actual app behavior.
- Use `personalizationProvider` data to **filter/re-rank** search results.
- Auto-tag recipes that match "Halal", "Vegan", or "Budget" preferences.
- Proactively suggest ingredient substitutions in the recipe detail view.

## 4. Collaboration & Social Scaling (Priority: Medium)
Enable household-level workflows.
- Implement shared shopping lists with real-time sync.
- Add household pantry sharing.
- Enable direct "Send Recipe to Room" in Chat.

## 5. Testing & Hardening (Priority: Essential for Release)
- Increase unit test coverage for AI parsing and pantry projection logic.
- Perform platform-specific UX checks on both iOS and Android.
- Validate Firebase Security Rules against the latest schema additions.

---

# Long-Term Vision

BUMBU should evolve into:

* a food intelligence platform
* a cooking workflow operating system
* a social food network
* a personalized kitchen assistant

The long-term competitive advantage comes from:

* structured food intelligence
* personalization depth
* friction reduction
* ecosystem integration
* AI-assisted cooking workflows
* socially reinforced food discovery
