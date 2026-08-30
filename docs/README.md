# Slera Documentation Portal & Navigation Index

> **Last verified against code: 2026-08-06**  
> **Welcome to the Slera Documentation Hub**

Slera's documentation is organized into two specialized tracks to support both human product strategy management and technical implementation by software engineers and AI agents.

---

## 1. Master Track — Product Strategy & Business (PM View)

Humane, strategic, and business-focused documentation designed for Product Managers, Founders, and Stakeholders.

| Document | Description | Target Audience | Status |
| --- | --- | --- | --- |
| **[MASTER_PRODUCT.md](./master/MASTER_PRODUCT.md)** | Product vision, strategic wedge ("See it → Cook it"), 5-step loop, brand voice, personas, consumer tier limits. | Product Manager, Stakeholders | `[Status: Implemented]` |
| **[MASTER_ROADMAP.md](./master/MASTER_ROADMAP.md)** | Phase 0 P0 Safety Gate & Pass/Fail Matrix, 4-phase feature backlog, and metric instrumentation plan. | Product Manager, Team Leads | `[Status: Implemented]` |
| **[MASTER_RIGHTS_RISK.md](./master/MASTER_RIGHTS_RISK.md)** | Target social-content ingestion and takedown policy; current-code gaps are stated explicitly. | Product Manager, Legal, Ops | `[Status: Planned]` |

---

## 2. Technical Track — System Architecture & Engineering (Dev/Agent View)

Precise technical specifications, API contracts, security rule schemas, feed algorithms, and engineering conventions for Developers and AI Agents.

| Document | Description | Target Audience | Status |
| --- | --- | --- | --- |
| **[TECH_ARCHITECTURE.md](./technical/TECH_ARCHITECTURE.md)** | Client/backend system topology, directory structure, Gemini `gemini-2.5-flash` engine spec, controller lifecycle fixes. | Developers, Architects, Agents | `[Status: Implemented]` |
| **[TECH_SECURITY_RULES.md](./technical/TECH_SECURITY_RULES.md)** | Cloud Functions Auth & App Check contract, hardened Firestore rules (`/video_posts`), Storage rules (`bites/$userId/$fileName`). | Backend Engineers, Auditors, Agents | `[Status: Implemented]` |
| **[TECH_FEED_MODERATION.md](./technical/TECH_FEED_MODERATION.md)** | Paginated pantry-aware feed engine algorithm, upload review pipeline (`pending`, `approved`, `flagged`), abuse reporting queue. | Backend/Feed Engineers, Agents | `[Status: Implemented]` |
| **[TECH_DEV_RULES_GATES.md](./technical/TECH_DEV_RULES_GATES.md)** | Engineering standards, AI agent core constraints, relative Markdown link rules, automated release gates. | Developers, QA, AI Agents | `[Status: Implemented]` |

---

## 3. Retained Operational Runbooks & Historical Logs

Dedicated operational tools, test matrices, design tokens, and logs retained alongside the strategic layer.

| Document | Operational Purpose |
| --- | --- |
| **[AI_CONTEXT.md](./AI_CONTEXT.md)** | Agent constraints, forbidden behaviors, and prompt boundaries. |
| **[APP_CHECK_TROUBLESHOOTING.md](./APP_CHECK_TROUBLESHOOTING.md)** | Device, emulator, and token debug runbook for Firebase App Check. |
| **[AUDIT.md](./AUDIT.md)** | Living security audit history log and remediation tracking. |
| **[CHANGELOG.md](./CHANGELOG.md)** | Version release history and change log. |
| **[DESIGN_SYSTEM.md](./DESIGN_SYSTEM.md)** | UI design tokens, typography, radius tokens, and core components. |
| **[FIRESTORE_RULES_MATRIX.md](./FIRESTORE_RULES_MATRIX.md)** | Executable Firestore rules unit test coverage matrix. |
| **[DEVELOPMENT_RULES.md](./DEVELOPMENT_RULES.md)** | Detailed engineering conventions and PR checklist. |
| **[RELEASE_GATE.md](./RELEASE_GATE.md)** | Current executable release commands and smoke-test checklist. |

---

## 4. Documentation Principles

1. **Explicit Status Labels**: Every roadmap item, feature section, and security control is tagged with `[Status: Implemented]`, `[Status: Planned]`, `[Status: Blocked]`, or `[Status: Deprecated]`.
2. **Relative Markdown Links**: All documentation links use relative paths for universal portability across git platforms and local IDEs.
3. **Repository Source of Truth**: Technical parameters are checked against repository source. Deployment state requires a separate release verification.
