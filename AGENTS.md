# Agent Notes & Architecture Guidelines

- Primary technical specifications, database security schemas, and system architecture rules are documented in the Technical Documentation Track:
  - **[TECH_ARCHITECTURE](./docs/technical/TECH_ARCHITECTURE.md)**
  - **[TECH_SECURITY_RULES](./docs/technical/TECH_SECURITY_RULES.md)**
  - **[TECH_FEED_MODERATION](./docs/technical/TECH_FEED_MODERATION.md)**
  - **[TECH_DEV_RULES_GATES](./docs/technical/TECH_DEV_RULES_GATES.md)**
- Run Flutter commands that need to work reliably via `sandbox_permissions: "require_escalated"`, always include a short justification, and request a narrow `prefix_rule` for the exact command such as `flutter --version`, `flutter analyze`, `flutter test`, or `dart format`.
- Always maintain relative Markdown links (`[Label](./path/file.md)`) and section-level status tags in documentation updates.
