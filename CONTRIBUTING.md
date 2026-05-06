# Contributing to Bumbu

Thank you for your interest in contributing to Bumbu! This document provides guidelines and information for contributors.

## Development Setup

### Prerequisites
- Flutter SDK (>= 3.11.4)
- Dart
- Firebase CLI
- Node.js

### Installation
```bash
git clone https://github.com/your-username/bumbu.git
cd bumbu
flutter pub get
```

### Running the App
```bash
flutter run
```

## Code Style

We use the following lint rules (configured in `analysis_options.yaml`):
- `prefer_single_quotes`
- `prefer_const_constructors`
- `prefer_const_literals_to_create_immutables`
- `prefer_const_declarations`
- `avoid_unnecessary_containers`
- `sized_box_for_whitespace`
- `use_key_in_widget_constructors`
- `require_trailing_commas`

### Code Organization

Follow the clean architecture pattern:
```
lib/
├── core/           # Shared utilities, constants, base classes
├── features/       # Feature modules (recipe, pantry, etc.)
├── infrastructure/ # Data implementations, mappers
├── app/            # App-level configuration, routing, theme
├── shared/         # Shared widgets and utilities
└── services/       # External service integrations
```

## Submitting Changes

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/your-feature-name`
3. Commit your changes with descriptive messages
4. Push to your fork: `git push origin feature/your-feature-name`
5. Open a pull request

## Pull Request Guidelines

- Ensure all tests pass
- Follow the existing code style
- Update documentation if needed
- Include screenshots for UI changes
- Describe the problem and solution clearly

## Testing

Run tests before submitting:
```bash
flutter test
flutter analyze
```

## Issues

- Use the GitHub issue tracker for bug reports and feature requests
- Provide clear, reproducible steps for bugs
- Include device information and Flutter version

## License

By contributing, you agree that your contributions will be licensed under the MIT License.
