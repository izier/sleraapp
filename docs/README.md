# Slera Master Documentation Index

> **Status:** Active Documentation Portal (Last Aligned: November 2026 — **Pre-Release B2C International Beta**)
>
> **Reality Check:** Slera is in **pre-release B2C development** targeting international home cooks. B2B catering, DaaS, government analytics, Bites feeds, and live chat calls are **disabled / future phases** in [`remote_config.json`](../remote_config.json) and [`feature_flags.dart`](../lib/app/config/feature_flags.dart).
>
> **Quick Navigation:** Always keep this index as your starting point before modifying product code or writing new docs.

---

## Strategic & Product Foundations

| Document | Scope & Purpose | Status |
| :--- | :--- | :--- |
| **[MASTER_PRODUCT.md](./master/MASTER_PRODUCT.md)** | Consumer-first international kitchen loop, personas (with Guest browse), core app surfaces, Slera Sparks monetization, and future-horizon exclusions | `[Status: Active — Pre-Release B2C]` |
| **[MASTER_ROADMAP.md](./master/MASTER_ROADMAP.md)** | Honest separation of Current Phases (Phase 0–2 Consumer Kitchen) vs. Future Goals (Phase 3–4 B2B, Bites, DaaS) | `[Status: Active]` |
| **[MASTER_RIGHTS_RISK.md](./master/MASTER_RIGHTS_RISK.md)** | Copyright policy, scraper removal, official YouTube/TikTok/Instagram embeds, guided fallback, and planned DMCA intake | `[Status: Active]` |

---

## Technical Architecture & Engineering Specs

| Document | Scope & Purpose | Status |
| :--- | :--- | :--- |
| **[TECH_ARCHITECTURE.md](./technical/TECH_ARCHITECTURE.md)** | Client/backend topology, Gemini ingestion, Edge OCR, plus accurate status for gated/future Domains 4–8 | `[Status: Active]` |
| **[TECH_SECURITY_RULES.md](./technical/TECH_SECURITY_RULES.md)** | Cloud Firestore Security Rules, Cloud Storage rules, App Check, and AI credit server integrity | `[Status: Implemented]` |
| **[TECH_FEED_MODERATION.md](./technical/TECH_FEED_MODERATION.md)** | Pantry-aware ranking formula, moderation states, and automated flag threshold (`> 3` unique reports in `social_triggers.js`) | `[Status: Active — Bites Gated]` |
| **[TECH_DEV_RULES_GATES.md](./technical/TECH_DEV_RULES_GATES.md)** | Engineering standards, state management rules, relative link conventions, and CI gates | `[Status: Implemented]` |
| **[WORKFLOW_MICRO_MESO_INTELLIGENCE.md](./technical/WORKFLOW_MICRO_MESO_INTELLIGENCE.md)** | Micro (active consumer) vs. Meso/Macro (future B2B & BigQuery goals) pipeline status | `[Status: Active]` |

---

## Strategy & Product Reference

| Document | Scope & Purpose | Status |
| :--- | :--- | :--- |
| **[slera_description.md](./technical/slera_description.md)** | Brand, international B2C kitchen loop, Free/Plus/Pro tier boundaries (Slera Sparks), and multi-input pantry flows | `[Status: Active]` |
| **[BUSINESS_STRATEGY_2027.md](./BUSINESS_STRATEGY_2027.md)** | 2027 global market research (vs. Instagram Meta Muse, ReciMe, Paprika, Samsung Food), codebase risk audit, monetization & localization blueprint, phased launch plan, and Gated Startup Swarm workflow | `[Status: Active — 2027 Launch Strategy]` |

---

## Archived / Historical Memos

| Document | Scope & Purpose | Status |
| :--- | :--- | :--- |
| **[slera_food_intelligence_blueprint.md](./archive/slera_food_intelligence_blueprint.md)** | Early speculative Horizon 2 B2B/Gov DaaS essay — superseded by `MASTER_PRODUCT.md` | `[Status: Archived — Not Active Strategy]` |
| **[CHAT_COMPETITIVE_ANALYSIS.md](./archive/CHAT_COMPETITIVE_ANALYSIS.md)** | Historical messaging benchmark vs WhatsApp/Telegram — chat is scoped strictly to in-app recipe sharing | `[Status: Archived — Scoped Out]` |
| **[slera_context.md](./archive/slera_context.md)** | Historical 2026-07-05 audit log — superseded by `AI_CONTEXT.md` & `MASTER_ROADMAP.md` | `[Status: Archived — Historical]` |

---

## Operational & Developer Logs

| Document | Scope & Purpose | Status |
| :--- | :--- | :--- |
| **[AI_CONTEXT.md](./AI_CONTEXT.md)** | Agent constraints, reusable widgets, core services, active debt, and current priorities | `[Status: Active]` |
| **[APP_CHECK_TROUBLESHOOTING.md](./APP_CHECK_TROUBLESHOOTING.md)** | Device Play Integrity & App Check token setup guide | `[Status: Implemented]` |
| **[AUDIT.md](./AUDIT.md)** | Living security audit history log and remediation checks | `[Status: Implemented]` |
| **[CHANGELOG.md](./CHANGELOG.md)** | Version release history and change logs | `[Status: Implemented]` |
| **[DESIGN_SYSTEM.md](./DESIGN_SYSTEM.md)** | UI design tokens, typography, spacing, and adaptive breakpoints | `[Status: Implemented]` |
| **[FIRESTORE_RULES_MATRIX.md](./FIRESTORE_RULES_MATRIX.md)** | Executable verification matrix for `firestore.rules` | `[Status: Implemented]` |
| **[DEVELOPMENT_RULES.md](./DEVELOPMENT_RULES.md)** | Detailed engineering rules (see canonical summary in `TECH_DEV_RULES_GATES.md`) | `[Status: Reference]` |
| **[RELEASE_GATE.md](./RELEASE_GATE.md)** | Executable release verification commands (`flutter analyze`, `flutter test`, `check:release:nonflutter`) | `[Status: Implemented]` |

---

## Documentation Standards

1. **Explicit Status Labels**: Every roadmap item, feature section, and blueprint capability MUST carry an explicit status tag (`[Status: Implemented]`, `[Status: Implemented — Feature-Gated Off in Phase 1]`, `[Status: Planned]`, `[Status: Planned — Future Goal]`, `[Status: Blocked / Decision Needed]`).
2. **Relative Markdown Links**: Always link across docs using relative paths (`[Label](./path/file.md)`).
3. **Current Phase vs. Future Goal Discipline**: Never describe gated, stubbed, or future-horizon features as active shipped functionality.
