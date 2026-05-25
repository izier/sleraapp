# Troubleshooting Firebase App Check (403 / Attestation Failed)

If your release build or Play Store version returns a `403` error or `app attestation failed`, it means Firebase is rejecting the request because it cannot verify the app's integrity.

Even if you have added SHA-256 fingerprints, several "hidden" configuration steps are often missed. Follow this checklist in order.

---

## 1. Google Play Console: App Signing Key vs. Upload Key

This is the **#1 most common mistake**.

*   **Upload Key**: Used to sign the APK/Bundle you upload to the Play Console.
*   **App Signing Key**: The key Google uses to sign the actual APK delivered to users.

**Action:**
1.  Go to **Google Play Console** > Select your App.
2.  Navigate to **Setup** > **App Integrity**.
3.  Go to the **App signing** tab.
4.  Copy the **SHA-256 certificate fingerprint** from the **"App signing key certificate"** section.
5.  Go to **Firebase Console** > **App Check** > **Apps**.
6.  Select your Android App > **Play Integrity**.
7.  Ensure the SHA-256 you just copied is listed there. If you only see your "Upload Key" or "Debug Key", App Check **will fail** for Play Store users.

---

## 2. Google Cloud: API Key Restrictions

If you have restricted your API keys in the Google Cloud Console (which is a best practice), you might have inadvertently blocked App Check.

**Action:**
1.  Go to [Google Cloud Console - Credentials](https://console.cloud.google.com/apis/credentials).
2.  Find the API Key used by your Flutter app (check `google-services.json` or `firebase_options.dart`).
3.  Click on the key to edit it.
4.  Under **API restrictions**, if you have "Restrict key" selected, ensure **"Firebase App Check API"** is checked in the list of allowed APIs.
5.  If it is not in the list, the token exchange will return a 403.

---

## 3. Google Cloud: Play Integrity API Enablement

The Play Integrity API must be explicitly enabled in the Google Cloud project linked to Firebase.

**Action:**
1.  Go to [Google Cloud Console - Library](https://console.cloud.google.com/apis/library).
2.  Search for **"Play Integrity API"**.
3.  Ensure it is **Enabled**.

---

## 4. Firebase: Linking Google Play

Firebase must be linked to your Google Play account to validate Integrity tokens.

**Action:**
1.  Go to **Firebase Console** > **Project Settings** > **Integrations**.
2.  Ensure **Google Play** is linked and that "App Check" is enabled for that integration.

---

## 5. iOS: App Attest Configuration

For iOS, ensure you have:
1.  Added the **App Attest** capability in Xcode.
2.  Uploaded your **Apple Developer Auth Key (.p8)** to Firebase App Check.
3.  Verified the **Team ID** and **Key ID** in Firebase match your Apple Developer account.
4.  Ensured the `.entitlements` file has `App Attest Environment` set to `production` for release builds.

---

## 6. Rate Limiting ("Too many attempts")

If you see "Too many attempts", Google Play Integrity has rate-limited your device/IP. 
*   This can happen if the app tries to initialize App Check too many times in a short window.
*   The code in `RecipeParserController` now includes a guard `if (state is AsyncLoading) return;` to prevent duplicate simultaneous requests which helps mitigate this.
*   **Fix:** Wait 5-10 minutes and try again. Ensure you are testing on a real device with Google Play Services installed.
