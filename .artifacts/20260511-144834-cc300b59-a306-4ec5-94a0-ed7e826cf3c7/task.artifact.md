# Task Management

- [x] Research existing AI implementation in the codebase
- [x] Analyze recipe data model and editor logic
- [/] Prepare AI Recipe Parsing Implementation
	- [x] Create implementation plan (Gemini + Vertex AI)
	- [/] Get user approval on API and security choices
- [ ] Implement AI Recipe Parsing
	- [ ] Add `firebase_vertexai` dependency
	- [ ] Implement `GeminiRecipeParser` with system prompts
	- [ ] Set up Riverpod providers for AI services
	- [ ] Refactor Recipe Editor to use real AI service
	- [ ] Add error handling and "Magic" loading states
- [ ] Security Implementation
	- [ ] Integrate Firebase App Check (Guidance only, requires user console actions)
- [ ] Verify AI Parsing
	- [ ] Create unit tests for parser logic
	- [ ] Manual verification with real recipe data
