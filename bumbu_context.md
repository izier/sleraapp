# BUMBU — Compact AI Agent Context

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

---

# Core Features

## 1. AI Recipe Import

Users can import recipes from:
- TikTok
- Instagram
- YouTube
- Websites
- Images
- PDFs
- Text
- Voice

AI converts content into structured recipe data.

Parsed fields:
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

Duplicate imports should reuse cached parsed recipes.

---

## 2. Dynamic Recipes

Recipes are editable structured objects.

Features:
- serving scaling
- unit conversion
- ingredient substitutions
- dietary adaptation
- regional ingredient replacement
- recipe versioning
- AI-assisted modifications

---

## 3. Social Feed

Short-form vertical cooking feed.

Content includes:
- recipe videos
- cooking clips
- food photos
- creator posts
- AI recommendations

Feed ranking signals:
- user preferences
- watch history
- pantry inventory
- dietary restrictions
- cooking habits
- location

---

## 4. Smart Pantry

Probabilistic pantry system.

Pantry sources:
- manual input
- receipt scanning
- shopping history
- recipe usage
- barcode scan
- AI inference

Features:
- expiration tracking
- recipe suggestions
- waste reduction
- restock prediction

---

## 5. Shopping System

Features:
- auto-generated shopping lists
- pantry-aware ingredient filtering
- grouped ingredients
- regional product matching
- collaborative lists
- price estimation

---

## 6. Cooking Mode

Interactive cooking interface.

Features:
- step-by-step cooking
- voice control
- timers
- video-step sync
- hands-free navigation
- dynamic ingredient scaling

---

## 7. Personalization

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

---

# Technical Stack

## Frontend
- Flutter
- Dart
- Riverpod
- GoRouter

## Backend
- Firebase Auth
- Firestore
- Cloud Functions
- Firebase Storage
- OpenAI / Vertex AI APIs

---

# Architecture Principles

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

---

# Recommended Flutter Structure

```text
lib/
 ├── core/
 ├── shared/
 ├── features/
 │    ├── auth/
 │    ├── recipe/
 │    ├── feed/
 │    ├── pantry/
 │    ├── shopping/
 │    ├── cooking/
 │    ├── profile/
 │    └── ai/
 ├── services/
 ├── theme/
 └── app/
```

---

# Core Collections

```text
users
recipes
recipe_versions
pantry_items
shopping_lists
feed_posts
interactions
ingredient_catalog
substitutions
```

---

# Recipe Object Example

```json
{
  "id": "recipe_id",
  "title": "Creamy Garlic Pasta",
  "ingredients": [
    {
      "name": "Garlic",
      "quantity": 4,
      "unit": "cloves"
    }
  ],
  "instructions": [
    {
      "step": 1,
      "text": "Mince garlic"
    }
  ],
  "servings": 2,
  "cook_time": 20,
  "tags": ["pasta"]
}
```

---

# AI Agent Coding Rules

When generating code:

Prioritize:
- production-ready architecture
- null safety
- loading states
- error handling
- reusable widgets
- smooth animations
- strong typography
- clean spacing
- responsive layouts

UI style:
- modern 2026 mobile design
- minimal but expressive
- content-focused
- edge-to-edge layouts
- large media previews
- soft rounded corners

UX goal:
Minimize cognitive load and user effort.

Automation should be default.
Manual input should be fallback.

