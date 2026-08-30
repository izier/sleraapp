# Firebase App Check Troubleshooting Guide

> **Firebase App Check & Play Integrity Troubleshooting**  
> *Diagnostic guide for setting up and debugging Firebase App Check, Google Play Integrity API, and SHA-256 certificate fingerprints.*

---
**[ 📚 Docs Portal ](./README.md)** | **[ 🔒 Security Rules ](./technical/TECH_SECURITY_RULES.md)** | **[ 🏗️ Tech Architecture ](./technical/TECH_ARCHITECTURE.md)**
---

## Overview

Firebase App Check protects Slera backend resources (Cloud Firestore, Storage, Cloud Functions) from abuse, unauthorized API callers, and bot traffic by verifying that requests originate from authentic app builds.

---

## Key Concepts: Certificate Keys

1. **Upload Key**: The key created on your local machine to sign the AAB/APK before uploading to Google Play.
2. **App Signing Key**: The key Google Play uses to sign the actual APK delivered to users.
3. **Debug Provider Key**: Local secret token used during development and emulator testing.

---

## Action Plan: Fixing Play Integrity Failures

1. Open **Google Play Console** > Select your App.
2. Navigate to **Setup** > **App Integrity**.
3. Go to the **App signing** tab.
4. Copy the **SHA-256 certificate fingerprint** under **"App signing key certificate"**.
5. Open **Firebase Console** > **App Check** > **Apps**.
6. Select your Android App > **Play Integrity**.
7. Ensure the copied SHA-256 fingerprint is registered. (If only the Upload Key or Debug Key is present, App Check will fail for Play Store users).

---

## Debug Provider Setup (Development)

During local development, enable the App Check Debug Provider:

```dart
await FirebaseAppCheck.instance.activate(
  androidProvider: AndroidProvider.debug,
  appleProvider: AppleProvider.debug,
);
```

Check logcat for the debug token:
`Enter this debug secret into the Firebase Console -> App Check -> Apps -> Manage debug tokens:`

---
**[ ⬆ Back to top ](#firebase-app-check-troubleshooting-guide)**
