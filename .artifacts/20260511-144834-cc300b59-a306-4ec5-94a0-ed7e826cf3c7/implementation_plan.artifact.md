# AI Recipe Parsing with Google Gemini (Zero-Cost & Secure)

This plan integrates **Google Gemini 1.5 Flash** using the **Vertex AI for Firebase** SDK. This meets the requirement for a free tier (up to 1,500 requests per day) and high security (via Firebase App Check).

## User Review Required

- **Firebase Config**: Have you enabled **Vertex AI** in your Firebase Project (Build > Vertex AI in the Firebase Console)?
- **App Check**: Are you willing to set up **Firebase App Check** (using Play Integrity for Android / DeviceCheck for iOS)? This is the "best security" to prevent others from stealing your API quota.
- **Dependency Update**: I will add `firebase_vertexai` to your `pubspec.yaml`.

## Proposed Changes

### Configuration & Dependencies

#### [pubspec.yaml](file:///C:/Users/ASUS/StudioProjects/bumbu/pubspec.yaml)
- Add `firebase_vertexai: ^1.1.0`
- Add `flutter_dotenv: ^6.0.1` (if not already used, for local dev config)

---

### AI Service Implementation

#### [NEW] [gemini_recipe_parser.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/services/ai/gemini_recipe_parser.dart)
- Implements `AIService`.
- Uses `VertexAI.instance.generativeModel(model: 'gemini-1.5-flash')`.
- Includes a robust **System Prompt** that:
    - Enforces JSON output format.
    - Normalizes units (e.g., standardizing "tbsp", "g", "ml").
    - Extracts `servings` and `prep_time`.
    - Handles raw text, URLs (via content extraction), or informal notes.

#### [ai_providers.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/services/ai/ai_providers.dart)
- Provide the `GeminiRecipeParser` via Riverpod.

---

### Integration into Features

#### [recipe_editor_page.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/recipe/presentation/pages/recipe_editor_page.dart)
- Refactor `_handleSmartParse` to use the `aiServiceProvider`.
- Add a "Magic" animation/loading state during AI processing.

#### [recipe_editor_body.dart](file:///C:/Users/ASUS/StudioProjects/bumbu/lib/features/recipe/presentation/widgets/recipe_editor_body.dart)
- Ensure the "Smart Parse" input field is prominent and supports multi-line text/URLs.

---

## Verification Plan

### Automated Tests
- `flutter test test/services/ai/gemini_parser_test.dart`
- Mock the Gemini response to test parsing logic without consuming quota.

### Manual Verification
1. **Plain Text**: Paste "2 eggs, 100g flour, bake at 200C for 20 mins".
2. **URL**: Paste a link to a recipe blog (Gemini can often "read" the context if the text is provided).
3. **App Check**: Verify that requests fail if App Check is disabled/invalid (optional but recommended for security testing).
