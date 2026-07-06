# Implementation Plan - UI/UX Refinements, Chat States, and Notifications

This plan addresses a fourth set of 10 items focused on UI polishing, chat message states, expanded notifications, and button unification.

## User Review Required

- **Button Unification (Item 10):** I will migrate all custom-styled buttons to use standard Material 3 `FilledButton`, `OutlinedButton`, and `TextButton` using theme tokens.
- **Chat States (Item 3):** "Sending" state will be tracked locally. "Sent" means the message exists in Firestore. "Read" means `isRead` is true.

## Proposed Changes

### UI & UX Polish

#### [search_page.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/search/presentation/pages/search_page.dart)
- **Item 1:** Remove the follow button from `_SearchUserTile` to prevent overflow and clutter.

#### [cooking_pip_overlay.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/cooking/presentation/widgets/cooking_pip_overlay.dart)
- **Item 4:** Add `BackdropFilter` with blur to the PiP background.

#### [app_router.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/app/router/app_router.dart)
- **Item 5:** Ensure `notifications` route is correctly registered and accessible. I will use named routes more consistently.

---

### Chat Module

#### [chat_provider.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/chat/presentation/providers/chat_provider.dart)
- **Item 3:** Add `pendingMessagesProvider` to track messages currently being uploaded.
- **Item 3:** Update `sendMessage` to manage pending state.
- **Item 6:** Implement notification trigger for new messages.

#### [chat_page.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/chat/presentation/pages/chat_page.dart)
- **Item 7:** Ensure user avatars are displayed in the chat list.
- **Item 7:** Update time display to include date groupings (Today, Yesterday, etc.).

#### [chat_room_page.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/chat/presentation/pages/chat_room_page.dart)
- **Item 3:** Display different icons for sending (clock), sent (single check), and read (double check).

---

### Expanded Notifications

#### [social_provider.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/profile/presentation/providers/social_provider.dart)
- **Item 6:** Trigger notifications when a user is followed.

#### [social_actions_provider.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/social/presentation/providers/social_actions_provider.dart)
- **Item 6:** Trigger notifications for recipe likes and comments.

---

### Recipe Module

#### [rating_list_sheet.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/recipe/presentation/widgets/rating_list_sheet.dart)
- **Item 8:** Sort ratings in memory to prioritize current user and followed users.

---

### Infrastructure

#### [firestore.rules](file:///C:/Users/ASUS/StudioProjects/slera/firestore.rules)
- **Item 9:** Update rules to allow users to write notifications for others (limited to specific fields/types like follows/chats) or use a system collection.

#### [Button Unification](file:///C:/Users/ASUS/StudioProjects/slera/lib/shared/widgets/buttons/slera_buttons.dart)
- **Item 10:** Audit all pages and ensure standard theme-based buttons are used.

## Verification Plan

### Manual Verification
1. **Search Overflow:** Verify search page account tiles no longer overflow.
2. **PiP Blur:** Verify PiP has a blurred background.
3. **Chat States:** Send a message, verify "sending" -> "sent" transition. Open on another device, verify "read" indicator.
4. **Notifications:** Follow a user, like a recipe; verify notifications appear in the recipient's list.
5. **Rating Priority:** Review a recipe from a followed user; verify it appears at the top of the list.
6. **Button Consistency:** Audit various pages to ensure buttons look uniform.
