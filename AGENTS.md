# Agent Notes

- Run Flutter commands that need to work reliably via `sandbox_permissions: "require_escalated"`, always include a short justification, and request a narrow `prefix_rule` for the exact command such as `flutter --version`, `flutter analyze`, `flutter test`, or `dart format`.
