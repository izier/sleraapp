# BUMBU - Compact AI Agent Context

## What BUMBU Is

BUMBU is an AI-powered social cooking ecosystem.

The platform combines:
- AI recipe parsing
- Personalized cooking
- Smart pantry management
- Automated shopping workflows
- Social food discovery
- Interactive cooking assistance

Main goal:
Reduce friction across the entire cooking journey.

Core UX priorities:
- Convenience
- Automation
- Minimal typing
- Fast interactions
- Personalization
- Modern mobile UX

## Core Product Rules

- Imported recipes must preserve their original language at rest.
- Users should be able to translate recipe display into their app language when reading, adding ingredients to shopping/pantry, or cooking.
- Link imports must check for an existing `sourceUrl` before calling AI.
- Recipe parsing should run asynchronously in app state so the import UI can be minimized while users keep using BUMBU.
- Recipe import should be available as a modal/bottom sheet from Home, not a required full page.
- Shared links from other apps should open the same recipe import flow.
- Bottom sheets must use the root navigator and safe-area padding so they are not obstructed by the floating bottom nav bar.

## Core Features

### 1. AI Recipe Import

Users can import recipes from:
- TikTok
- Instagram
- YouTube
- Websites
- Images
- PDFs
- Text
- Voice

Current implementation focuses on text/link parsing through Firebase AI/Gemini. Image, PDF, voice, and platform-specific rich media extraction are not complete.

AI converts content into structured recipe data.

Parsed fields planned:
- title
- ingredients
- quantities
- units
- instructions
- servings
- cook time
- tags
- nutrition
- allergens
- original language
- source URL
- source author

Duplicate imports should reuse cached parsed recipes by `sourceUrl`.

### 2. Dynamic Recipes

Recipes are editable structured objects.

Features:
- serving scaling
- unit conversion
- ingredient substitutions
- dietary adaptation
- regional ingredient replacement
- recipe versioning
- AI-assisted modifications

Current implementation has structured recipe CRUD, editor/detail views, source metadata, and original language storage. Dynamic transformations are still mostly planned.

### 3. Social Feed

Short-form vertical cooking feed.

Content includes:
- recipe videos
- cooking clips
- food photos
- creator posts
- AI recommendations

Current implementation is closer to a paginated Firestore recipe list than a ranked media feed.

### 4. Smart Pantry

Probabilistic pantry system.

Pantry sources:
- manual input
- receipt scanning
- shopping history
- recipe usage
- barcode scan
- AI inference

Current implementation supports smart manual add, confidence states, Firestore-backed pantry projection, and shopping-list sync. Receipt/barcode scanning is still pending.

### 5. Shopping System

Features:
- auto-generated shopping lists
- pantry-aware ingredient filtering
- grouped ingredients
- regional product matching
- collaborative lists
- price estimation

Current implementation supports Firestore-backed lists, quick add, pantry-aware missing recipe ingredients, and pantry sync when items are bought. Collaboration, product matching, and price estimation are pending.

### 6. Cooking Mode

Interactive cooking interface.

Features:
- step-by-step cooking
- voice control
- timers
- video-step sync
- hands-free navigation
- dynamic ingredient scaling

Current implementation is a placeholder route with some planned widgets present.

### 7. Personalization

Inputs:
- dietary preferences
- allergies
- budget
- cuisine preferences
- cooking skill
- available tools
- location
- language

Outputs:
- personalized recipes
- smart recommendations
- adaptive feed
- ingredient substitutions

Current implementation has onboarding/settings UI and localized preference capture. Recommendation and adaptation engines are still shallow.

## Technical Stack

Frontend:
- Flutter
- Dart
- Riverpod 3
- GoRouter

Backend:
- Firebase Auth
- Firestore
- Firebase Storage
- Firebase App Check
- Firebase AI / Gemini

Planned or partial:
- Cloud Functions
- OpenAI / Vertex AI APIs
- richer caching/offline flows

## Architecture Principles

Prioritize:
- performance
- scalability
- modular architecture
- reusable components
- clean UI
- low-friction UX
- offline resilience
- aggressive caching

Avoid:
- cluttered interfaces
- unnecessary dialogs
- deep navigation
- excessive user input

## Current Development Completeness

Status as of 2026-05-12.

Build health:
- `dart analyze lib test` is expected to be run after major edits.
- Before the latest parser-provider cleanup, the main blocker was Riverpod 3 incompatibility in `recipe_parser_provider.dart`.
- Test coverage is still thin for the product surface.

| Module | Estimated Progress | Notes |
| :--- | :--- | :--- |
| Foundation, Routing, Theme, Localization | 80-85% | Strong app shell, generated localization, theme tokens, and GoRouter structure. |
| Auth & Profiles | 70-80% | Firebase Auth and profile UI exist; social graph depth varies by screen. |
| Personalization | 70-80% | Onboarding/settings flow exists; recommendation outputs are still shallow. |
| Recipe CRUD, Editor, Detail | 70-75% | Structured model, source metadata, original language, Firestore CRUD, shopping integration. |
| AI Recipe Import | 45-55% | Gemini text/link parser, duplicate link check, async provider state, modal UI, shared-link listener. Media extraction and parse cache hardening pending. |
| Smart Pantry | 60-70% | Smart add, confidence projection, Firestore stream, UI states. Scan/receipt/barcode pending. |
| Shopping List | 60-70% | Firestore list, quick add, recipe missing ingredients, pantry sync. Collaboration/product matching pending. |
| Social Feed | 35-45% | Recipe list exists; not yet ranked short-form media feed. |
| Activity & Chat | 20-30% | Mostly mock UI. |
| Cooking Mode | 10-15% | Placeholder route; widgets exist but not integrated into a real flow. |
| Tests & Release Readiness | 15-25% | A few widget/unit tests; needs broad coverage, platform checks, and Firebase rules validation. |

Overall completeness:
- MVP app shell/product prototype: about 55-60%.
- Full BUMBU product vision: about 35-45%.

## Recommended Next Work

1. Keep the app build-clean with Riverpod 3 patterns (`Notifier`, `AsyncNotifier`, `Provider`, `StreamProvider`).
2. Finish recipe import as a background job with persisted parse status, not only in-memory provider state.
3. Add platform configuration for shared links/files on Android and iOS, then verify with real share intents.
4. Add translation-on-read for recipes while keeping stored recipe data in `originalLanguage`.
5. Add recipe parse caching/indexing for normalized URLs.
6. Expand tests around recipe import, duplicate URL checks, pantry-aware shopping, and recipe detail actions.
7. Replace mock Activity/Chat with real Firestore streams or hide behind feature flags.
8. Implement Cooking Mode around recipe steps, timers, voice controls, and translated step display.
