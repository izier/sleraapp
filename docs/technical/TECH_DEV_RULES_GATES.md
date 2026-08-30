# Slera Developer Guidelines & Automated Release Gates

> **Last verified against code: 2026-08-06**  
> **Target Audience: Developers, AI Coding Agents, QA Engineers**

---

## 1. Engineering Conventions & Core Guidelines

[Status: Implemented]

### Command Escalation Rules (Flutter / Dart)

- Any Flutter/Dart command requiring elevated permissions MUST request `sandbox_permissions: "require_escalated"` with explicit rationale.
- Use narrow command prefixes such as `flutter analyze`, `flutter test`, `dart format`, or `flutter --version`.

### Code Modification & Error Diagnosis

- **No Superficial Symptom Patches**: Never resolve runtime errors by masking symptoms, swallowing exceptions silently, returning dummy fallbacks, commenting out broken assertions, or deleting failing unit tests.
- **Inspect Logs & Tracebacks First**: Base diagnostic hypotheses strictly on un-truncated log evidence.
- **Preserve API Contracts**: When modifying function signatures, update every invocation site.
- **Responsive UI Work**: Do not perform synchronous CPU, I/O, or platform blocking work during build/paint. `await` and `Future.wait()` are valid asynchronous coordination tools when lifecycle and error handling are explicit.

---

## 2. AI Agent Core Constraints ("Must Never" Rules)

[Status: Implemented]

> [!IMPORTANT]
> The following rules apply unconditionally to all AI agents working on the Slera codebase (migrated from `AI_CONTEXT.md`):

1. **Never Guess Schemas or Definitions**: Inspect authoritative source files before consuming structs, models, or Firestore documents.
2. **Never Infer File Paths**: Verify file existence via directory search tools before making edits.
3. **Never Declare Success Without Verification**: Always execute build/test commands to confirm fixes before claiming completion.
4. **Never Ignore Command Failures**: Acknowledge and resolve non-zero exit codes immediately.
5. **Never Use Hardcoded Machine Paths in Committed Markdown**: Use relative Markdown links to repository files for portability.

---

## 3. Documentation Standards & Maintenance Rules

[Status: Implemented]

1. **Relative Link Rule**: All canonical Markdown cross-file links MUST use relative paths. For example, use `../master/MASTER_PRODUCT.md` or `./TECH_SECURITY_RULES.md`; machine-specific URI links are prohibited.
2. **Section-Level Status Tags**: Significant feature sections, tables, and roadmap items MUST include an explicit status tag:
   - `[Status: Implemented]`
   - `[Status: Planned]`
   - `[Status: Blocked / Decision Needed]`
   - `[Status: Deprecated]`
3. **Header Verification Stamps**: Every canonical documentation file MUST maintain a `> Last verified against code: YYYY-MM-DD` timestamp header.

---

## 4. Release Gates & Deployment Audit Checklist

`[Status: Planned - P0 Requirement]`

Before deploying any release build or updating Cloud Functions/Firestore rules, the following release gates must pass:

```
┌────────────────────────────────────────────────────────┐
│ 1. STATIC ANALYSIS & LINTING                          │
│    Run `flutter analyze` — ZERO errors or warnings     │
└───────────────────────────┬────────────────────────────┘
                            │
                            ▼
┌────────────────────────────────────────────────────────┐
│ 2. AUTOMATED UNIT & WIDGET TESTS                       │
│    Run `flutter test` — All tests pass                 │
└───────────────────────────┬────────────────────────────┘
                            │
                            ▼
┌────────────────────────────────────────────────────────┐
│ 3. SECURITY RULES AUDIT                                │
│    Verify `firestore.rules` & `storage.rules`          │
│    Confirm P0 gate controls pass                       │
└───────────────────────────┬────────────────────────────┘
                            │
                            ▼
┌────────────────────────────────────────────────────────┐
│ 4. CLOUD FUNCTIONS BUILD CHECK                         │
│    `npm run lint` in /functions directory              │
└────────────────────────────────────────────────────────┘
```

---

## 5. Document Navigation

- [Technical Architecture](./TECH_ARCHITECTURE.md)
- [Technical Security Rules](./TECH_SECURITY_RULES.md)
- [Technical Feed Engine & Moderation](./TECH_FEED_MODERATION.md)
- [Master Product Vision](../master/MASTER_PRODUCT.md)
- [Master README](../README.md)
