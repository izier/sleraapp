# Social Features Robustness & Comment Tree Fix

This plan improves social interactions by allowing users to manage their own content (edit/delete) and reporting problematic content. It also addresses visual issues in the comment tree.

## Proposed Changes

### Social Logic

#### [social_actions_provider.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/social/presentation/providers/social_actions_provider.dart)

- **Task 1: Content Management Logic**
    - Add `editComment`, `deleteComment`.
    - Add `deleteRating`.
    - Add `blockUser`, `unblockUser`.
    - `deleteComment` should decrement `commentsCount` or `replyCount`.
- **Task 2: Reporting Logic**
    - Add a `reportContent` method that writes to a new `reports` collection in Firestore.

#### [notification_provider.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/activity/presentation/providers/notification_provider.dart)

- **Task 6: Individual Notification Actions**
    - Ensure `markAsRead` and `deleteNotification` are correctly implemented and used in the UI.

---

### UI Enhancements

#### [recipe_detail_page.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/recipe/presentation/pages/recipe_detail_page.dart)

- **Task 3: Comment Tree Fix & Enhancements**
    - Improve `_CommentItem` visual hierarchy (better indentation, connection lines).
    - Add `...` menu for comments:
        - Owner: Edit (opens inline editor or sheet), Delete (with confirmation).
        - Others: Report, Block User.
    - Handle nested replies more gracefully (visual distinction between direct replies and deep nesting).
- **Task 7: Real-time Like Updates**
    - Use optimistic UI updates for likes in `_SocialInteractionRow` and `_CommentItem`.

#### [rating_list_sheet.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/recipe/presentation/widgets/rating_list_sheet.dart)

- **Task 4: Rating Management**
    - Add `...` menu for ratings:
        - Owner: Edit (reopens `RatingSheet` with initial data), Delete.
        - Others: Report, Block User.

#### [rating_sheet.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/recipe/presentation/widgets/rating_sheet.dart)

- **Task 8: Rating Edit Support**
    - Add `initialRating` parameter to support editing.
    - Update Firestore logic to update existing rating instead of always adding new.

#### [activity_page.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/activity/presentation/pages/activity_page.dart)

- **Task 9: Notification UI Polish**
    - Add swipe-to-delete or individual "mark as read" actions for notifications.

#### [NEW] [report_sheet.dart](file:///C:/Users/ASUS/StudioProjects/slera/lib/features/social/presentation/widgets/report_sheet.dart)

- **Task 5: Reporting UI**
    - Create a bottom sheet for reporting content with common reasons (Spam, Inappropriate, Harassment, etc.).

---

### Visibility Filtering

- **Task 10: Blocked User Filtering**
    - Update `recipe_provider.dart` and `social_provider.dart` (creators) to filter out content from blocked users.
    - *Note*: For Firestore queries, this might need client-side filtering if the list of blocked users is small, or a more advanced query structure.

## Verification Plan

### Manual Verification
- **Edit Comment**: Edit a comment and verify it updates in Firestore and UI.
- **Delete Comment**: Delete a comment/reply and verify `commentsCount`/`replyCount` decrements.
- **Delete Rating**: Delete a rating and verify it's removed from the list.
- **Report Content**: Report a comment/rating and verify it appears in the `reports` collection.
- **Comment Tree**: Post a reply to a reply and verify visual indentation and hierarchy.
