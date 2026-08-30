# Slera Release Gate & Pre-Flight Validation

> **Operational checklist:** This file contains the executable commands and smoke tests. Engineering policy is in [TECH_DEV_RULES_GATES.md](./technical/TECH_DEV_RULES_GATES.md).

---
**[ 📚 Docs Portal ](./README.md)** | **[ 👑 Master Product ](./master/MASTER_PRODUCT.md)** | **[ 📜 Dev Gates ](./technical/TECH_DEV_RULES_GATES.md)** | **[ 🏗️ Tech Architecture ](./technical/TECH_ARCHITECTURE.md)**
---


## Release Validation Overview

Use this checklist before any public build, rules deployment, or production schema cutover.

---

## 1. Required Execution Commands

Run these commands from the repository root:

```powershell
flutter analyze lib test
flutter test
npm.cmd run check:indexes
npm.cmd run check:functions
npm.cmd run check:rules
npx.cmd -y firebase-tools@latest deploy --only firestore:rules,firestore:indexes --project slera-351fc --dry-run
git diff --check
```

For non-Flutter backend checks only:

```powershell
npm.cmd run check:release:nonflutter
```

---

## 2. Continuous Integration (GitHub Actions)

GitHub Actions executes `.github/workflows/release-gate.yml` on pull requests and pushes to `main`:

- **Flutter Job**: Installs Flutter, runs `flutter analyze lib test`, `flutter test`, and checks trailing whitespaces.
- **Backend Job**: Installs Node/Java dependencies and runs `npm.cmd run check:release:nonflutter`.

---

## 3. Manual Smoke Test Checklist

- [ ] **Auth / Profile**: Sign up, sign in, verify email gate, reset password, logout, edit display fields, verify handle reservation constraints.
- [ ] **Onboarding / Preferences**: Complete flow in English and Indonesian; verify region, dietary rules, allergies, and household state.
- [ ] **Recipes**: Create manual recipe, import URL recipe, open detail, save, plan, like, comment, rate, translate, adapt, verify media preservation.
- [ ] **AI Credits**: Confirm visible cost/denial/refund behavior for recipe import, adaptation, receipt OCR, and price estimation.
- [ ] **Pantry & Shopping**: Add/edit/delete pantry line, add missing recipe ingredients to shopping list, scan receipt, put away bought items.
- [ ] **Guided Cooking Mode**: Start cooking, use step timers, review deductions, finish cooking, record leftovers, undo deduction.
- [ ] **Notifications & Activity**: Receive/open pantry, cooking, social, and system notifications; verify correct route context opening.
- [ ] **Social & Chat**: Search/open profile, follow/unfollow, report/block, send chat text/photo/recipe, mark room read.
- [ ] **Privacy & Security**: Signed-out users cannot open app-only routes; non-owners cannot read private recipes, pantries, or chats.
- [ ] **Localization & Accessibility**: Repeat core paths in English and Indonesian; inspect text bounds on small screens.

---
**[ ⬆ Back to top ](#slera-release-gate--pre-flight-validation)**
