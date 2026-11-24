# iOS Share Extension Setup (TikTok / Instagram / Safari -> Slera)

The Flutter layer (`receive_sharing_intent` + `lib/services/sharing/shared_recipe_intent_provider.dart`) is already wired on Dart. Because this repo is authored on Windows without Xcode, follow this 5-minute checklist on macOS before the first App Store build:

1. **Create the Share Extension Target in Xcode**
   - Open `ios/Runner.xcworkspace` in Xcode.
   - Select **File -> New -> Target... -> iOS -> Share Extension**.
   - Name it `ShareExtension`, set Language to **Swift**, and set Bundle Identifier to `app.slera.ShareExtension`.

2. **Configure App Groups (Both Targets)**
   - Select the `Runner` target -> **Signing & Capabilities -> + Capability -> App Groups** -> enable `group.app.slera`.
   - Select the `ShareExtension` target -> **Signing & Capabilities -> + Capability -> App Groups** -> enable `group.app.slera`.

3. **Register the URL Scheme on `Runner`**
   - In `ios/Runner/Info.plist`, add `CFBundleURLTypes` with `CFBundleURLSchemes` containing `ShareMedia-$(PRODUCT_BUNDLE_IDENTIFIER)` (plus `AppGroupId = group.app.slera` on `Runner` and `ShareExtension`).

4. **Replace Generated Extension Files with This Template**
   - Copy `ios/ShareExtension/ShareViewController.swift` and `ios/ShareExtension/Info.plist` into the Xcode-created `ShareExtension` group (and ensure `ios/Runner/Runner.entitlements` + `ShareExtension.entitlements` match `group.app.slera`).
   - Make sure `ShareExtension` deploys against the same minimum iOS version as `Runner`.

5. **Wire Pods for `ShareExtension`**
   - In `ios/Podfile`, add inside `target 'Runner'`:
     ```ruby
     target 'ShareExtension' do
       inherit! :search_paths
     end
     ```
   - Run `cd ios && pod install` and verify sharing a link or video from Safari/TikTok opens Slera's AI Recipe Importer directly.
