# Slera

**Slera** is a social-first cooking and food intelligence platform designed to streamline the entire cooking experience — from discovering recipes to executing them efficiently in the kitchen.

---

## Overview

Slera transforms fragmented cooking workflows into a unified ecosystem. It combines AI-powered recipe parsing, personalized content, and social interaction into a single platform optimized for speed, clarity, and usability.

---

## Core Principles

- **Convenience-first**: Minimize friction across all cooking-related tasks
- **Automation-driven**: Reduce manual input wherever possible
- **Clarity-focused**: Ensure every recipe is structured and easy to follow
- **Personalized**: Adapt to user preferences, restrictions, and context
- **Performance-oriented**: Fast, responsive, and scalable

---

## Key Features

### 1. AI Recipe Parsing
- Input: URL (video, image, or text-based recipes)
- Output: Structured, standardized recipe data
- Deduplication: Same URL returns cached parsed result
- Editable: Users can refine parsed recipes

### 2. Dynamic Recipe System
- Version-controlled recipes
- Community-driven improvements
- Structured data model:
    - Ingredients
    - Steps
    - Timings
    - Media references

### 3. Short-Form Video Feed
- Scrollable cooking content
- Direct conversion from video → recipe
- Integrated save and cook actions

### 4. Cooking Mode
- Step-by-step execution interface
- Video synchronization per step
- Timer automation
- Minimal interaction design

### 5. Probabilistic Pantry
- Tracks likely available ingredients
- Learns from user behavior
- Reduces manual inventory input

### 6. Smart Shopping List
- Auto-generated from recipes
- Consolidated ingredient list
- Localization support (availability, pricing)
- Store-aware optimization (future scope)

### 7. Personalization Engine
- Adapts to:
    - Dietary preferences
    - Restrictions
    - Cooking habits
    - Location
- Influences:
    - Recipe recommendations
    - Ingredient substitutions
    - UI prioritization

### 8. Social Layer
- Follow users
- Share recipes
- Interact via saves, likes, and edits
- Collaborative cooking data

---

## System Architecture (High-Level)

```
Client (Flutter)
│
├── Presentation Layer
├── Domain Layer
└── Data Layer
    ├── Repositories
    ├── Data Sources
    └── Models

Backend (Firebase + AI Services)
│
├── Firestore (Database)
├── Cloud Functions
├── Storage (Media)
└── AI Parsing Service
```

---

## Tech Stack

### Frontend
- Flutter (Dart)

### Backend
- Firebase
    - Firestore
    - Cloud Functions
    - Firebase Auth
    - Storage

### AI / Processing
- LLM-based parsing system
- Media understanding (video/image/text)

---

## Data Model (Simplified)

### Recipe
```json
{
  "id": "string",
  "source_url": "string",
  "title": "string",
  "ingredients": [],
  "steps": [],
  "media": [],
  "created_by": "user_id",
  "version": "int",
  "created_at": "timestamp"
}
```

### User

```json
{
  "id": "string",
  "preferences": {},
  "pantry": {},
  "activity": {}
}
```

---

## Development Setup

### Prerequisites

* Flutter SDK
* Dart
* Firebase CLI
* Node.js

### Installation

```bash
git clone https://github.com/your-username/slera.git
cd slera
flutter pub get
```

### Run

```bash
flutter run
```

---

## Environment Configuration

Create a `.env` or use Firebase config:

```
FIREBASE_PROJECT_ID=
API_BASE_URL=
AI_SERVICE_ENDPOINT=
```

---

## Project Structure

```
lib/
├── core/
├── features/
│   ├── recipe/
│   ├── pantry/
│   ├── shopping/
│   └── social/
├── shared/
└── main.dart
```

---

## Roadmap

* [ ] AI parsing accuracy improvements
* [ ] Offline cooking mode
* [ ] Advanced pantry prediction
* [ ] Marketplace integration
* [ ] Creator monetization tools
* [ ] Cross-platform expansion

---

## Contributing

1. Fork the repository
2. Create a feature branch
3. Commit changes
4. Open a pull request

---

## License

MIT License

---

## Vision

Slera aims to become the default operating system for cooking — where discovery, preparation, and execution exist in a single, intelligent workflow.