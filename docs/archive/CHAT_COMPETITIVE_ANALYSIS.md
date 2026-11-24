> [!WARNING]
> **`[Status: Archived — Superseded Historical Memo]`**
> Slera Chat is **not** competing against WhatsApp, Telegram, or Instagram DM. In the active pre-release B2C app, Household Chat is intentionally scoped as a lightweight utility (accessible from the Home top bar) so household cooks can share in-app recipes and lists without leaving Slera. Calls and ephemeral media remain disabled behind `FeatureFlags.enableChatCalls = false` and `FeatureFlags.enableEphemeralChatMedia = false`.
> Authoritative specs live in **[MASTER_PRODUCT.md](../master/MASTER_PRODUCT.md)** and **[TECH_ARCHITECTURE.md](../technical/TECH_ARCHITECTURE.md)**.

# Slera Chat: Competitive Analysis & Feature Roadmap

> **Target Benchmarks (Historical Exercise Only): WhatsApp, Telegram, Instagram Direct Message**  
> **Last Updated: 2026-09-09**  
> **Target Audience: Engineering, Product Architecture, QA**  
> **Reference Specs: [TECH_ARCHITECTURE](../technical/TECH_ARCHITECTURE.md) | [TECH_SECURITY_RULES](../technical/TECH_SECURITY_RULES.md)**

---

## 1. Executive Summary & Strategic Position

[Status: Active Evaluation]

Slera Chat combines standard peer-to-peer and group messaging with a proprietary domain layer tailored for culinary households (live shared cooking sessions, interactive recipe cards, pantry expiry alerts, and collaborative shopping lists).

To achieve user retention comparable to dedicated messaging giants like **WhatsApp**, **Telegram**, and **Instagram DM**, Slera must bridge specific core messaging experience gaps while accentuating its unique culinary moat.

```
┌─────────────────────────────────────────────────────────────────────────┐
│                        MESSAGING COMPETITIVE MATRIX                     │
├───────────────────┬──────────────┬──────────────┬──────────────┬────────┤
│ Feature Dimension │ WhatsApp     │ Telegram     │ Instagram DM │ Slera  │
├───────────────────┼──────────────┼──────────────┼──────────────┼────────┤
│ Read Receipts     │ Double Blue  │ Single/Double│ "Seen" Status│ Yes (1)│
│ Swipable Media    │ Full Screen  │ Full Screen  │ Story/Grid   │ Yes (2)│
│ Voice Notes       │ 1.5x / 2x    │ 1.5x / 2x    │ 1x Only      │ 1x (3) │
│ Message Drafts    │ Persistent   │ Cloud-synced │ Ephemeral    │ No (4) │
│ Ephemeral Media   │ View Once    │ Timed / Secret│ Vanish Mode  │ Yes    │
│ Global Search     │ Full-text    │ Full-text    │ Partial      │ In-Chat│
│ Message Editing   │ 15m window   │ 48h / Forever│ 15m window   │ 15m    │
│ In-Chat Rich Apps │ None         │ Bot Mini-Apps│ None         │ Native │
└───────────────────┴──────────────┴──────────────┴──────────────┴────────┘
```
- *(1) Single checkmark / double checkmark implemented in UI.*
- *(2) Full chronological room media gallery with video playback, zoom, captions, and outside actions implemented in this sprint.*
- *(3) Slera supports recording with waveform visualization and amplitude scrubbing; speed multiplier pending.*
- *(4) Draft persistence pending implementation.*

---

## 2. In-Depth Comparative Dimensions

### 2.1 Core Messaging & Ergonomics

[Status: Partially Implemented]

| Feature | WhatsApp | Telegram | Instagram DM | Slera Status | Priority |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Double Checkmarks (Delivery vs Read)** | Single grey (sent), Double grey (delivered), Double blue (read). | Single (sent/delivered), Double (read). | "Seen" avatar label. | Supported in UI (`isRead`), room participant unread counters tracked in Firestore. | Medium |
| **Message Drafts** | Automatically saves unsent text per conversation; displays "Draft: ..." badge in chat list. | Real-time cloud-synced draft across all logged-in devices. | Preserved in local controller cache until app restart. | **Missing**. Unsent text is discarded when navigating away or switching tabs. | **High** |
| **Unread Message Separator** | "Unread Messages" green dividing pill when entering a busy room. | Blue divider line with unread pill. | New message divider bar. | Grouped by Date section (`_DateSection`); specific "Unread below" pill not yet shown. | Low |
| **Swipe-to-Reply Gesture** | Horizontal swipe right on any message bubble initiates inline quote reply. | Horizontal swipe left initiates reply. | Horizontal swipe right on bubble. | **Implemented** (horizontal drag threshold triggers `_setReplyingTo`). | Done |
| **Message Reactions** | Emoji tray on long press (quick 6 + full emoji picker). | Emoji reaction tray on tap/double-tap. | Double-tap heart + custom emoji tray. | **Implemented** (smooth bottom sheet reaction bar). | Done |

---

### 2.2 Media Gallery & Asset Handling

[Status: Implemented]

| Feature | WhatsApp | Telegram | Instagram DM | Slera Status | Priority |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Swipable Media Gallery** | Smooth PageView across all chat photos/videos, bottom thumbnail filmstrip. | Fullscreen scrubber, ultra-smooth caching, pinch-to-dismiss. | Fullscreen viewer with reply bar. | **Implemented** (`MediaGalleryViewer` with chronological room gallery, pinch zoom, and video playback). | Done |
| **Pagination Indicator** | Suppressed if single media; shows "X of Y • Date/Time" when multi-item. | Top counter "X of Y" with sender attribution. | Indicator dots for carousel; counter for albums. | **Implemented** (omits "1 of 1"; formats `${idx + 1} of $total • $time`). | Done |
| **Outside Actions vs Dropdown** | Share and Save buttons directly on AppBar; Delete/Details in 3-dots. | Share, Save, Edit in top/bottom bar; More in 3-dots. | Send / Save buttons outside. | **Implemented** (Outside Share button; Contextual 3-dots with "Show in chat", "Copy link", "Delete"). | Done |
| **Disk & Memory Caching** | Immediate local thumbnail disk cache; background progressive load. | Aggressive memory & disk cache; zero loading flicker on revisit. | Media cache with thumbnail placeholder. | **Implemented** (`CachedNetworkImage` with `fadeInDuration: Duration.zero`). | Done |
| **Video Scrubbing & Multiplier** | Inline playback with scrub bar, 10s skip tap. | Fast-forward 2x tap & hold, scrub bar with preview frame. | Scrubber on tap. | **Implemented** (Inline `_GalleryVideoPlayer` with play/pause and progress). | Done |

---

### 2.3 Audio & Voice Messaging

[Status: Partially Implemented]

| Feature | WhatsApp | Telegram | Instagram DM | Slera Status | Priority |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Waveform Visualization** | Dynamic amplitude bars during recording and playback. | Interactive waveform scrubber with micro-bars. | Live waveform with scrub head. | **Implemented** (`VoiceNoteRecorderWidget` and `VoiceNoteBubble`). | Done |
| **Playback Speed Multiplier** | 1x / 1.5x / 2x toggle button on audio bubble. | 1.5x / 2x toggle button in top playback banner. | 1x only. | **Missing** (Currently plays at standard 1.0x speed). | **Medium** |
| **Background Playback** | Voice note continues playing while reading other chats or browsing app. | Global audio player bar pinned at top of app. | Audio stops when exiting chat. | **Missing** (Voice note pauses/stops when popping `ChatRoomPage`). | Low |
| **Voice-to-Text Transcription** | Automatic transcription on supported platforms. | Cloud speech-to-text (Telegram Premium). | Speech-to-text captions. | **Future Roadmap** (Gemini audio transcription integration). | Future |

---

### 2.4 Search, Organization & Navigation

[Status: Partially Implemented]

| Feature | WhatsApp | Telegram | Instagram DM | Slera Status | Priority |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **In-Chat Message Search** | Keyword filter with up/down arrows navigating to matching message index. | Keyword search with counter `1 of 24` and up/down jump buttons. | Search in conversation with scroll jump. | **Implemented** (In-appbar search bar with live text match filtering). | Done |
| **Global Search Across Chats** | Global search bar on Home tab searching contacts, chats, messages, links. | Instant global indexed search across all conversations and channels. | Search user handle and recent messages. | **Missing** (Main `ChatPage` search filters chat room names, but not message contents). | **High** |
| **Shared Media Tabs** | Media, Links, Docs tabs in Contact Info. | Media, Files, Links, Audio, Voice, GIFs in Profile. | Photos & Videos grid. | **Implemented** (`ChatDetailPage` with Media, Recipes, Audio, Links tabs). | Done |
| **Jump to Date Picker** | Calendar modal allowing jumping to any day's chat history. | Calendar date jump in search bar. | Not available. | **Missing** (Requires scrolling through date sections). | Low |

---

### 2.5 Group Management & Safety Controls

[Status: Partially Implemented]

| Feature | WhatsApp | Telegram | Instagram DM | Slera Status | Priority |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Granular Admin Permissions** | "Only Admins Can Send", "Only Admins Can Edit Info". | Fine-grained permissions per member/role. | Basic group owner controls. | Role system in entity (`isAdmin`, `isOwner`), but UI permission gates minimal. | Medium |
| **@Mention Autocomplete** | Typing `@` populates participant suggestions with avatar and name. | Typing `@` filters room participants with instant mention pill. | Typing `@` suggests members. | **Missing** in chat input text field. | **Medium** |
| **Group Invite Links & QR** | Shareable `https://chat.whatsapp.com/...` with revoke link action. | Shareable invite links with usage limits and request-to-join approval. | Invite links. | **Missing** (Currently invites are direct user picker additions). | Medium |
| **Delete for Everyone** | Allowed within 48-hour window; replaces message with notice. | Allowed without time limit; removes message completely. | "Unsend" removes message for both parties. | **Implemented** (`deleteChatForBoth` & `deleteMessagesForEveryone` with safe 10-doc batch limits). | Done |

---

## 3. Slera's Unique Moat: Culinary & Household Intelligence

[Status: Production Advantage]

While general messengers must serve generic text and media, Slera's chat operates as an interactive kitchen coordination operating system.

```
┌─────────────────────────────────────────────────────────────────────────┐
│                      SLERA PROPRIETARY CHAT BUBBLES                     │
├─────────────────────────────────────────────────────────────────────────┤
│ 1. Guided Cooking Bubble: Live step-by-step progress sync between cooks │
│ 2. Smart Recipe Card: Ingredients checklist importable into pantry      │
│ 3. Pantry Item Bubble: Real-time freshness gauge and expiration alert   │
│ 4. Shared Shopping List: Real-time checklist with estimated cost calc   │
│ 5. Culinary Bite Bubble: Native video recipe clips with watch actions   │
│ 6. Shared Household Polls: Anonymous / multi-option dinner decisions   │
└─────────────────────────────────────────────────────────────────────────┘
```

**Recommendation:** Maintain clean visual parity with standard messaging ergonomics (speed, caching, gestures, modals) so users never feel friction, while using these proprietary culinary bubbles as the retention hook that WhatsApp and Telegram cannot replicate.

---

## 4. Prioritized Engineering Roadmap

### Phase 1: High-Impact Ergonomic Polish (Next Sprints)
1. **Chat Input Drafts**:
   - Cache uncommitted text controller content to `SharedPreferences` or Hive keyed by `draft_text_$roomId`.
   - Restore text when opening the room; display a subtle "Draft: ..." label in `ChatPage` room list items.
2. **Global Message Search**:
   - Add full-text message query across user's active rooms on the main `ChatPage` search bar.
3. **Voice Note Multiplier (1.5x / 2x)**:
   - Add a small pill toggle on `VoiceNoteBubble` cycling playback rate `1.0x -> 1.5x -> 2.0x` via `just_audio` / `audioplayers` speed API.

### Phase 2: Group Collaboration Enhancements
1. **`@mention` Suggestion Overlay**:
   - Listen to `_messageController` for `@` symbol; display an overlay list above the input bar with participant names and avatars.
2. **Shareable Room Invite Links**:
   - Generate secure hashed invite tokens in Firestore with expiration and max-use counters.

### Phase 3: AI Kitchen Assistant Integration
1. **Gemini In-Chat Assistant (`@slera`)**:
   - Allow tagging `@slera` in any group chat to answer questions like *"What can we cook tonight with the ingredients in our pantry?"* or *"Summarize the grocery list from this chat."*
