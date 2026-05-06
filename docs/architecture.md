# Bumbu Architecture Documentation

## Overview

Bumbu follows Clean Architecture principles with a feature-driven modular structure. This ensures separation of concerns, testability, and maintainability.

## Architecture Layers

### 1. Presentation Layer
Located in `lib/app/` and feature-specific UI components
- **App Configuration**: Bootstrap, routing, theme, providers
- **UI Components**: Screens, widgets, state management (Riverpod)
- **Navigation**: Go Router configuration

### 2. Domain Layer
Located in `lib/features/{feature}/domain/`
- **Entities**: Core business objects
- **Use Cases**: Application business rules
- **Repository Interfaces**: Contracts for data access

### 3. Data Layer
Located in `lib/features/{feature}/data/` and `lib/infrastructure/`
- **Models**: Data transfer objects
- **Repository Implementations**: Concrete data access
- **Data Sources**: Remote (Firebase) and local storage

## Core Components

### Core (`lib/core/`)
- **Base Classes**: Entity, Repository, UseCase
- **Constants**: App-wide constants
- **Errors**: Custom exceptions and error handling
- **Network**: HTTP client and connectivity
- **Storage**: Cache and secure storage
- **Utils**: Logging, validation, utilities

### Infrastructure (`lib/infrastructure/`)
- **Mappers**: Entity ↔ Model conversion
- **Repository Implementations**: Data access layer

### Shared (`lib/shared/`)
- **Widgets**: Reusable UI components
- **Extensions**: Dart extensions
- **Themes**: App theming system

## Feature Structure

Each feature follows this pattern:
```
features/{feature}/
├── domain/
│   ├── entities/
│   ├── repositories/
│   └── usecases/
├── data/
│   ├── models/
│   ├── repositories/
│   └── datasources/
└── presentation/
    ├── pages/
    ├── widgets/
    └── providers/
```

## State Management

Bumbu uses **Riverpod** for state management:
- **Providers**: Dependency injection and state management
- **Notifiers**: Business logic and state updates
- **AsyncValue**: Handling asynchronous operations

## Data Flow

1. **UI Event** → Provider/Notifier
2. **Use Case** → Repository Interface
3. **Repository Implementation** → Data Source
4. **Data Source** → External Service (Firebase/Local Storage)
5. **Response** flows back through the same layers

## Key Patterns

### Repository Pattern
- Abstracts data access logic
- Enables easy testing with mocks
- Supports multiple data sources

### Use Case Pattern
- Encapsulates single business operations
- Ensures reusability and testability
- Clear separation of concerns

### Provider Pattern (Riverpod)
- Dependency injection
- State management
- Testability with overrides

## Firebase Integration

- **Authentication**: Firebase Auth
- **Database**: Firestore
- **Storage**: Firebase Storage
- **Analytics**: Firebase Analytics
- **Messaging**: Firebase Cloud Messaging

## Performance Considerations

- **Lazy Loading**: Isolate runner for heavy operations
- **Memory Optimization**: Memory optimizer utilities
- **Caching**: Local cache manager
- **Debouncing**: Input debouncing for search/filter

## Security

- **Secure Storage**: Sensitive data in flutter_secure_storage
- **Firebase Rules**: Firestore security rules
- **Environment Variables**: Configuration management
- **Error Handling**: Proper error boundaries and logging
