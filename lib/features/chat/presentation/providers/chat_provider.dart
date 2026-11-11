import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../../services/firebase/storage_service.dart';
import '../../../../core/firestore/users_public_sync.dart';
import '../../../../core/firestore/firestore_permission_logger.dart';
import '../../domain/entities/chat_message.dart';
import '../../../../services/audio/sound_service.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';

const _chatBatchWriteLimit = 450;
const _safeRulesBatchLimit = 10;
const _chatReadPageLimit = 400;
const _chatSearchRoomLimit = 20;
const _chatSearchMessageLimit = 50;

/// Tracks the active open chat room ID (if any) to suppress redundant global notification sounds.
final activeChatRoomIdProvider = StateProvider<String?>((ref) => null);

final chatRoomsProvider = StreamProvider.autoDispose<List<ChatRoom>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);

  final query = FirebaseFirestore.instance
      .collection('chat_rooms')
      .where('participantIds', arrayContains: user.id);

  return query
      .snapshots()
      .handleError((e) {
        if (e is FirebaseException && e.code == 'permission-denied') {
          return const Stream.empty();
        }
        if (kDebugMode) {
          print('FIRESTORE ERROR (chat_rooms): $e');
        }
      })
      .map((snapshot) {
        final rooms = snapshot.docs
            .map((doc) {
              final data = doc.data();
              final deletedFor = List<String>.from(
                data['deletedForUsers'] ?? [],
              );

              final clearedAtRaw = data['clearedAt'] as Map? ?? {};
              final clearedAt = clearedAtRaw.map(
                (key, value) => MapEntry(
                  key.toString(),
                  (value as Timestamp?)?.toDate() ??
                      DateTime.fromMillisecondsSinceEpoch(0),
                ),
              );

              final mutedUntilRaw = data['mutedUntil'] as Map? ?? {};
              final mutedUntil = mutedUntilRaw.map(
                (key, value) => MapEntry(
                  key.toString(),
                  (value as Timestamp?)?.toDate() ??
                      DateTime.fromMillisecondsSinceEpoch(0),
                ),
              );

              return ChatRoom(
                id: doc.id,
                participantIds: List<String>.from(data['participantIds'] ?? []),
                participantNames: Map<String, String>.from(
                  data['participantNames'] ?? {},
                ),
                lastMessage: data['lastMessage'],
                lastMessageTime: (data['lastMessageTime'] as Timestamp?)
                    ?.toDate(),
                lastMessageSenderId: data['lastMessageSenderId'],
                lastMessageSenderName: data['lastMessageSenderName'],
                lastMessageStatus: data['lastMessageStatus'],
                isHouseholdRoom: data['isHouseholdRoom'] == true,
                unreadCounts: (data['unreadCounts'] as Map? ?? {}).map(
                  (key, value) => MapEntry(
                    key.toString(),
                    value is num ? value.toInt() : 0,
                  ),
                ),
                isGroup: data['isGroup'] == true,
                groupName: data['groupName'],
                groupAvatarUrl: data['groupAvatarUrl'],
                groupDescription: data['groupDescription'],
                createdBy: data['createdBy'],
                activeCallId: data['activeCallId'],
                adminUserIds: List<String>.from(data['adminUserIds'] ?? []),
                pinnedMessageId: data['pinnedMessageId'],
                pinnedMessageIds: List<String>.from(
                  data['pinnedMessageIds'] ??
                      (data['pinnedMessageId'] != null
                          ? [data['pinnedMessageId']]
                          : []),
                ),
                pinnedMessageText: data['pinnedMessageText'],
                pinnedMessageSenderName: data['pinnedMessageSenderName'],
                typingUserIds: List<String>.from(data['typingUserIds'] ?? []),
                pinnedByUsers: List<String>.from(data['pinnedByUsers'] ?? []),
                mutedByUsers: List<String>.from(data['mutedByUsers'] ?? []),
                mutedUntil: mutedUntil,
                deletedForUsers: deletedFor,
                clearedAt: clearedAt,
                isSharingRestricted: data['isSharingRestricted'] == true,
              );
            })
            .whereType<ChatRoom>()
            .where((room) => !room.deletedForUsers.contains(user.id))
            .toList();

        // Sort in memory: Pinned rooms first, then by lastMessageTime descending
        rooms.sort((a, b) {
          final aPinned = a.pinnedByUsers.contains(user.id);
          final bPinned = b.pinnedByUsers.contains(user.id);
          if (aPinned && !bPinned) return -1;
          if (!aPinned && bPinned) return 1;

          final aTime = a.lastMessageTimeFor(user.id);
          final bTime = b.lastMessageTimeFor(user.id);

          if (aTime == null && bTime == null) return 0;
          if (aTime == null) return 1;
          if (bTime == null) return -1;
          return bTime.compareTo(aTime);
        });

        return rooms;
      });
});

final singleChatRoomStreamProvider = StreamProvider.autoDispose
    .family<ChatRoom?, String>((ref, roomId) {
      final user = ref.watch(authStateProvider).value;
      if (user == null) return Stream.value(null);

      return FirebaseFirestore.instance
          .collection('chat_rooms')
          .doc(roomId)
          .snapshots()
          .map((doc) {
            if (!doc.exists) return null;
            final data = doc.data();
            if (data == null) return null;

            final clearedAtRaw = data['clearedAt'] as Map? ?? {};
            final clearedAt = clearedAtRaw.map(
              (key, value) => MapEntry(
                key.toString(),
                (value as Timestamp?)?.toDate() ??
                    DateTime.fromMillisecondsSinceEpoch(0),
              ),
            );

            final mutedUntilRaw = data['mutedUntil'] as Map? ?? {};
            final mutedUntil = mutedUntilRaw.map(
              (key, value) => MapEntry(
                key.toString(),
                (value as Timestamp?)?.toDate() ??
                    DateTime.fromMillisecondsSinceEpoch(0),
              ),
            );

            return ChatRoom(
              id: doc.id,
              participantIds: List<String>.from(data['participantIds'] ?? []),
              participantNames: Map<String, String>.from(
                data['participantNames'] ?? {},
              ),
              lastMessage: data['lastMessage'],
              lastMessageTime: (data['lastMessageTime'] as Timestamp?)
                  ?.toDate(),
              lastMessageSenderId: data['lastMessageSenderId'],
              lastMessageSenderName: data['lastMessageSenderName'],
              lastMessageStatus: data['lastMessageStatus'],
              isHouseholdRoom: data['isHouseholdRoom'] == true,
              unreadCounts: (data['unreadCounts'] as Map? ?? {}).map(
                (key, value) =>
                    MapEntry(key.toString(), value is num ? value.toInt() : 0),
              ),
              isGroup: data['isGroup'] == true,
              groupName: data['groupName'],
              groupAvatarUrl: data['groupAvatarUrl'],
              groupDescription: data['groupDescription'],
              createdBy: data['createdBy'],
              activeCallId: data['activeCallId'],
              adminUserIds: List<String>.from(data['adminUserIds'] ?? []),
              pinnedMessageId: data['pinnedMessageId'],
              pinnedMessageIds: List<String>.from(
                data['pinnedMessageIds'] ??
                    (data['pinnedMessageId'] != null
                        ? [data['pinnedMessageId']]
                        : []),
              ),
              pinnedMessageText: data['pinnedMessageText'],
              pinnedMessageSenderName: data['pinnedMessageSenderName'],
              typingUserIds: List<String>.from(data['typingUserIds'] ?? []),
              pinnedByUsers: List<String>.from(data['pinnedByUsers'] ?? []),
              mutedByUsers: List<String>.from(data['mutedByUsers'] ?? []),
              mutedUntil: mutedUntil,
              deletedForUsers: List<String>.from(data['deletedForUsers'] ?? []),
              clearedAt: clearedAt,
              isSharingRestricted: data['isSharingRestricted'] == true,
            );
          });
    });

final optimisticMessagesProvider =
    StateProvider.family<List<ChatMessage>, String>((ref, roomId) => []);

final rawChatMessagesStreamProvider = StreamProvider.autoDispose
    .family<List<ChatMessage>, String>((ref, roomId) {
      final link = ref.keepAlive();
      Timer? timer;
      ref.onDispose(() {
        timer?.cancel();
      });
      ref.onCancel(() {
        timer = Timer(const Duration(seconds: 30), () {
          link.close();
        });
      });
      ref.onResume(() {
        timer?.cancel();
      });

      final messagesStream = FirebaseFirestore.instance
          .collection('chat_rooms')
          .doc(roomId)
          .collection('messages')
          .orderBy('timestamp', descending: true)
          .limit(100)
          .snapshots()
          .map((snapshot) {
            return snapshot.docs
                .map((doc) {
                  final data = doc.data();
                  final deletedFor = List<String>.from(
                    data['deletedForUserIds'] ?? [],
                  );

                  final reactionsRaw = data['reactions'] as Map? ?? {};
                  final reactions = reactionsRaw.map(
                    (key, value) => MapEntry(
                      key.toString(),
                      List<String>.from(value is List ? value : []),
                    ),
                  );

                  final voiceAmps =
                      (data['voiceAmplitudes'] as List<dynamic>?)
                          ?.map((e) => (e as num).toDouble())
                          .toList() ??
                      const <double>[];

                  return ChatMessage(
                    id: doc.id,
                    senderId: data['senderId'] ?? '',
                    text: data['text'] ?? '',
                    timestamp:
                        (data['timestamp'] as Timestamp?)?.toDate() ??
                        DateTime.now(),
                    isRead: data['isRead'] ?? false,
                    type: data['type'] ?? 'text',
                    imageUrl: data['imageUrl'],
                    mediaUrls: List<String>.from(
                      data['mediaUrls'] ??
                          (data['imageUrl'] != null ? [data['imageUrl']] : []),
                    ),
                    mediaTypes: List<String>.from(data['mediaTypes'] ?? []),
                    videoUrl: data['videoUrl'],
                    videoThumbnailUrl: data['videoThumbnailUrl'],
                    voiceAmplitudes: voiceAmps,
                    recipeId: data['recipeId'],
                    recipeTitle: data['recipeTitle'],
                    replyToId: data['replyToId'],
                    replyToText: data['replyToText'],
                    replyToSenderName: data['replyToSenderName'],
                    reactions: reactions,
                    isEdited: data['isEdited'] == true,
                    editedAt: (data['editedAt'] as Timestamp?)?.toDate(),
                    isPinned: data['isPinned'] == true,
                    isSystemMessage: data['isSystemMessage'] == true,
                    audioUrl: data['audioUrl'],
                    audioDurationSeconds: (data['audioDurationSeconds'] as num?)
                        ?.toInt(),
                    isViewOnce: data['isViewOnce'] == true,
                    ephemeralSeconds: (data['ephemeralSeconds'] as num?)
                        ?.toInt(),
                    isOpened: data['isOpened'] == true,
                    openedByUserIds: List<String>.from(
                      data['openedByUserIds'] ?? [],
                    ),
                    deletedForUserIds: deletedFor,
                    starredByUserIds:
                        (data['starredByUserIds'] as List<dynamic>?)
                            ?.map((e) => e.toString())
                            .toList() ??
                        const [],
                    pollQuestion: data['pollQuestion'],
                    pollOptions:
                        (data['pollOptions'] as List<dynamic>?)
                            ?.map(
                              (e) => PollOption.fromMap(
                                Map<String, dynamic>.from(e as Map),
                              ),
                            )
                            .toList() ??
                        const [],
                    isAnonymousPoll: data['isAnonymousPoll'] == true,
                    allowMultipleAnswers: data['allowMultipleAnswers'] == true,
                    pollClosed: data['pollClosed'] == true,
                    cookingSessionId: data['cookingSessionId'],
                    cookingRecipeTitle: data['cookingRecipeTitle'],
                    cookingRecipeImageUrl: data['cookingRecipeImageUrl'],
                    cookingStepCount: (data['cookingStepCount'] as num?)
                        ?.toInt(),
                    locationLatitude: (data['locationLatitude'] as num?)
                        ?.toDouble(),
                    locationLongitude: (data['locationLongitude'] as num?)
                        ?.toDouble(),
                    locationName: data['locationName'],
                    locationAddress: data['locationAddress'],
                    pantryItemName: data['pantryItemName'],
                    pantryItemAmount: (data['pantryItemAmount'] as num?)
                        ?.toDouble(),
                    pantryItemUnit: data['pantryItemUnit'],
                    pantryItemLocation: data['pantryItemLocation'],
                    pantryItemExpiryDays: (data['pantryItemExpiryDays'] as num?)
                        ?.toInt(),
                    shoppingListTitle: data['shoppingListTitle'],
                    shoppingListItems:
                        (data['shoppingListItems'] as List<dynamic>?)
                            ?.map((e) => e.toString())
                            .toList() ??
                        const [],
                    shoppingListEstimatedCost:
                        (data['shoppingListEstimatedCost'] as num?)?.toDouble(),
                    shoppingListCurrency: data['shoppingListCurrency'],
                    checklistTitle: data['checklistTitle'],
                    checklistItems:
                        (data['checklistItems'] as List<dynamic>?)
                            ?.map(
                              (e) => ChecklistItem.fromMap(
                                Map<String, dynamic>.from(e as Map),
                              ),
                            )
                            .toList() ??
                        const [],
                    isChecklistCompleted: data['isChecklistCompleted'] == true,
                    videoPostId: data['videoPostId'],
                    videoPostTitle: data['videoPostTitle'],
                    videoPostThumbnailUrl: data['videoPostThumbnailUrl'],
                    videoPostAuthorName: data['videoPostAuthorName'],
                    videoPostAuthorAvatarUrl: data['videoPostAuthorAvatarUrl'],
                    videoPostDurationSeconds:
                        (data['videoPostDurationSeconds'] as num?)?.toInt(),
                    historyId: data['historyId'],
                    historyType: data['historyType'],
                    historyTitle: data['historyTitle'],
                    historySubtitle: data['historySubtitle'],
                    historyTotalCost: (data['historyTotalCost'] as num?)
                        ?.toDouble(),
                    historyItems:
                        (data['historyItems'] as List<dynamic>?)
                            ?.map((e) => e.toString())
                            .toList() ??
                        const [],
                    callId: data['callId'],
                    callType: data['callType'],
                    callStatus: data['callStatus'],
                    callDurationSeconds: (data['callDurationSeconds'] as num?)
                        ?.toInt(),
                  );
                })
                .whereType<ChatMessage>()
                .toList();
          });

      return messagesStream.handleError((e) {
        if (e is FirebaseException && e.code == 'permission-denied') {
          return const Stream.empty();
        }
        throw e;
      });
    });

final chatMessagesProvider = Provider.autoDispose
    .family<AsyncValue<List<ChatMessage>>, String>((ref, roomId) {
      final user = ref.watch(authStateProvider).value;
      if (user == null) return const AsyncValue.data([]);

      final rawAsync = ref.watch(rawChatMessagesStreamProvider(roomId));
      final optimisticList = ref.watch(optimisticMessagesProvider(roomId));
      final roomAsync = ref.watch(singleChatRoomStreamProvider(roomId));
      final userClearedAt = roomAsync.value?.clearedAt[user.id];
      final blockedUsers = ref.watch(blockedUsersProvider).value ?? const {};

      return rawAsync.whenData((allRemoteMessages) {
        final remoteMessages = allRemoteMessages.where((msg) {
          if (blockedUsers.contains(msg.senderId)) return false;
          if (msg.deletedForUserIds.contains(user.id)) return false;
          if (userClearedAt != null && !msg.timestamp.isAfter(userClearedAt)) {
            return false;
          }
          return true;
        }).toList();

        // Filter out optimistic messages that have completed arrival or were cleared
        final activeOptimistic = optimisticList.where((opt) {
          if (userClearedAt != null && !opt.timestamp.isAfter(userClearedAt)) {
            return false;
          }
          return !remoteMessages.any(
            (rem) =>
                rem.senderId == opt.senderId &&
                rem.text == opt.text &&
                rem.type == opt.type &&
                (rem.timestamp.difference(opt.timestamp).inSeconds.abs() < 15),
          );
        }).toList();

        return [...activeOptimistic, ...remoteMessages];
      });
    });

/// Active Call Stream Provider
final activeCallStreamProvider = StreamProvider.autoDispose<CallSession?>((
  ref,
) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(null);

  // Listen to active calling sessions for current user (either caller or receiver)
  final callerStream = FirebaseFirestore.instance
      .collection('call_sessions')
      .where('callerId', isEqualTo: user.id)
      .where('status', whereIn: ['calling', 'ringing', 'connected'])
      .snapshots();

  final receiverStream = FirebaseFirestore.instance
      .collection('call_sessions')
      .where('receiverId', isEqualTo: user.id)
      .where('status', whereIn: ['calling', 'ringing', 'connected'])
      .snapshots();

  // Combine into single stream
  final controller = StreamController<CallSession?>();
  StreamSubscription? sub1;
  StreamSubscription? sub2;

  void handleSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
    if (snapshot.docs.isNotEmpty) {
      final doc = snapshot.docs.first;
      final data = doc.data();
      final session = CallSession(
        id: doc.id,
        roomId: data['roomId'] ?? '',
        callerId: data['callerId'] ?? '',
        callerName: data['callerName'] ?? 'Unknown',
        callerAvatarUrl: data['callerAvatarUrl'],
        receiverId: data['receiverId'] ?? '',
        receiverName: data['receiverName'] ?? 'Unknown',
        receiverAvatarUrl: data['receiverAvatarUrl'],
        type: data['type'] == 'video' ? CallType.video : CallType.audio,
        status: _parseCallStatus(data['status']),
        createdAt:
            (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        connectedAt: (data['connectedAt'] as Timestamp?)?.toDate(),
        endedAt: (data['endedAt'] as Timestamp?)?.toDate(),
        durationSeconds: (data['durationSeconds'] as num?)?.toInt() ?? 0,
      );
      controller.add(session);
    } else {
      controller.add(null);
    }
  }

  sub1 = callerStream.listen(
    handleSnapshot,
    onError: (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'ChatCalls',
        operation: 'callerStream',
        path: 'call_sessions',
        error: e,
        stackTrace: st,
      );
    },
  );
  sub2 = receiverStream.listen(
    handleSnapshot,
    onError: (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'ChatCalls',
        operation: 'receiverStream',
        path: 'call_sessions',
        error: e,
        stackTrace: st,
      );
    },
  );

  ref.onDispose(() {
    sub1?.cancel();
    sub2?.cancel();
    controller.close();
  });

  return controller.stream;
});

CallStatus _parseCallStatus(dynamic status) {
  switch (status) {
    case 'ringing':
      return CallStatus.ringing;
    case 'connected':
      return CallStatus.connected;
    case 'ended':
      return CallStatus.ended;
    case 'declined':
      return CallStatus.declined;
    case 'missed':
      return CallStatus.missed;
    case 'calling':
    default:
      return CallStatus.calling;
  }
}

final callSessionDocStreamProvider = StreamProvider.autoDispose
    .family<CallSession?, String>((ref, callId) {
      if (callId.isEmpty) return Stream.value(null);
      return FirebaseFirestore.instance
          .collection('call_sessions')
          .doc(callId)
          .snapshots()
          .map((doc) {
            if (!doc.exists) return null;
            final data = doc.data();
            if (data == null) return null;
            return CallSession(
              id: doc.id,
              roomId: data['roomId'] ?? '',
              callerId: data['callerId'] ?? '',
              callerName: data['callerName'] ?? 'Unknown',
              callerAvatarUrl: data['callerAvatarUrl'],
              receiverId: data['receiverId'] ?? '',
              receiverName: data['receiverName'] ?? 'Unknown',
              receiverAvatarUrl: data['receiverAvatarUrl'],
              type: data['type'] == 'video' ? CallType.video : CallType.audio,
              status: _parseCallStatus(data['status']),
              createdAt:
                  (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
              connectedAt: (data['connectedAt'] as Timestamp?)?.toDate(),
              endedAt: (data['endedAt'] as Timestamp?)?.toDate(),
              durationSeconds: (data['durationSeconds'] as num?)?.toInt() ?? 0,
              isGroupCall: data['isGroupCall'] == true,
              participantIds: List<String>.from(data['participantIds'] ?? []),
              activeParticipantIds: List<String>.from(
                data['activeParticipantIds'] ?? [],
              ),
              groupName: data['groupName'],
              groupAvatarUrl: data['groupAvatarUrl'],
            );
          });
    });

final incomingCallStreamProvider = StreamProvider.autoDispose<CallSession?>((
  ref,
) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(null);

  final controller = StreamController<QuerySnapshot<Map<String, dynamic>>>();

  final directSub = FirebaseFirestore.instance
      .collection('call_sessions')
      .where('receiverId', isEqualTo: user.id)
      .where('status', isEqualTo: 'calling')
      .limit(1)
      .snapshots()
      .listen(
        controller.add,
        onError: (e, st) {
          FirestorePermissionLogger.logIfPermissionDenied(
            feature: 'ChatCalls',
            operation: 'incomingDirect',
            path: 'call_sessions',
            error: e,
            stackTrace: st,
          );
        },
      );

  final groupSub = FirebaseFirestore.instance
      .collection('call_sessions')
      .where('participantIds', arrayContains: user.id)
      .where('status', isEqualTo: 'calling')
      .snapshots()
      .listen(
        controller.add,
        onError: (e, st) {
          FirestorePermissionLogger.logIfPermissionDenied(
            feature: 'ChatCalls',
            operation: 'incomingGroup',
            path: 'call_sessions',
            error: e,
            stackTrace: st,
          );
        },
      );

  ref.onDispose(() {
    directSub.cancel();
    groupSub.cancel();
    controller.close();
  });

  return controller.stream.map((snap) {
    if (snap.docs.isEmpty) return null;
    final candidateDocs = snap.docs
        .where((d) => d.data()['callerId'] != user.id)
        .toList();
    if (candidateDocs.isEmpty) return null;

    final doc = candidateDocs.first;
    final data = doc.data();
    return CallSession(
      id: doc.id,
      roomId: data['roomId'] ?? '',
      callerId: data['callerId'] ?? '',
      callerName: data['callerName'] ?? 'Unknown',
      callerAvatarUrl: data['callerAvatarUrl'],
      receiverId: data['receiverId'] ?? '',
      receiverName: data['receiverName'] ?? 'Unknown',
      receiverAvatarUrl: data['receiverAvatarUrl'],
      type: data['type'] == 'video' ? CallType.video : CallType.audio,
      status: _parseCallStatus(data['status']),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      connectedAt: (data['connectedAt'] as Timestamp?)?.toDate(),
      endedAt: (data['endedAt'] as Timestamp?)?.toDate(),
      durationSeconds: (data['durationSeconds'] as num?)?.toInt() ?? 0,
      isGroupCall: data['isGroupCall'] == true,
      participantIds: List<String>.from(data['participantIds'] ?? []),
      activeParticipantIds: List<String>.from(
        data['activeParticipantIds'] ?? [],
      ),
      groupName: data['groupName'],
      groupAvatarUrl: data['groupAvatarUrl'],
    );
  }).distinct(
    (prev, next) => prev?.id == next?.id && prev?.status == next?.status,
  );
});

final chatSearchResultsProvider = FutureProvider.autoDispose
    .family<List<ChatSearchResult>, String>((ref, query) async {
      final user = ref.watch(authStateProvider).value;
      final normalizedQuery = query.trim().toLowerCase();
      if (user == null || normalizedQuery.isEmpty) return [];

      final rooms = await FirebaseFirestore.instance
          .collection('chat_rooms')
          .where('participantIds', arrayContains: user.id)
          .orderBy('lastMessageTime', descending: true)
          .limit(_chatSearchRoomLimit)
          .get();

      final results = <ChatSearchResult>[];
      for (final roomDoc in rooms.docs) {
        final roomData = roomDoc.data();
        final participantIds = List<String>.from(
          roomData['participantIds'] ?? [],
        );
        final participantNames = Map<String, String>.from(
          roomData['participantNames'] ?? {},
        );
        final otherParticipantId = participantIds.firstWhere(
          (id) => id != user.id,
          orElse: () => '',
        );
        final otherParticipantName =
            participantNames[otherParticipantId] ?? 'Unknown';

        final clearedAtRaw = roomData['clearedAt'] as Map? ?? {};
        final userClearedAt = (clearedAtRaw[user.id] as Timestamp?)?.toDate();

        final messages = await roomDoc.reference
            .collection('messages')
            .orderBy('timestamp', descending: true)
            .limit(_chatSearchMessageLimit)
            .get();

        for (final messageDoc in messages.docs) {
          final data = messageDoc.data();
          final deletedFor = List<String>.from(data['deletedForUserIds'] ?? []);
          if (deletedFor.contains(user.id)) continue;

          final msgTime = (data['timestamp'] as Timestamp?)?.toDate();
          if (userClearedAt != null &&
              msgTime != null &&
              !msgTime.isAfter(userClearedAt)) {
            continue;
          }

          final type = data['type']?.toString() ?? 'text';
          final isSystemMessage =
              data['isSystemMessage'] == true || type == 'system';
          if (isSystemMessage) continue;
          if (type.isNotEmpty && type != 'text') continue;

          final text = data['text']?.toString() ?? '';
          if (!text.toLowerCase().contains(normalizedQuery)) continue;

          results.add(
            ChatSearchResult(
              roomId: roomDoc.id,
              messageId: messageDoc.id,
              otherParticipantId: otherParticipantId,
              otherParticipantName: otherParticipantName,
              preview: text,
              timestamp:
                  (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
            ),
          );
        }
      }

      results.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return results;
    });

/// Tracks local message IDs that are currently being sent to Firestore.
final sendingMessageIdsProvider = StateProvider<Set<String>>((ref) => {});

/// State provider for in-chat selection
final chatSelectedMessageIdsProvider = StateProvider.autoDispose<Set<String>>(
  (ref) => {},
);

/// In-app clipboard image file path (used when user copies an image to paste into chat)
final copiedChatImageProvider = StateProvider<String?>((ref) => null);

/// In-app replying message trigger (e.g. from gallery viewer targeting a specific photo)
final chatReplyingMessageProvider = StateProvider<ChatMessage?>((ref) => null);

class ChatController {
  const ChatController(this._ref);
  final Ref _ref;

  Future<void> sendMessage({
    required String roomId,
    required String text,
    String type = 'text',
    String? imageUrl,
    List<String>? mediaUrls,
    List<String>? mediaTypes,
    String? recipeId,
    String? recipeTitle,
    String? replyToId,
    String? replyToText,
    String? replyToSenderName,
    String? audioUrl,
    int? audioDurationSeconds,
    List<double>? voiceAmplitudes,
    String? videoUrl,
    String? videoThumbnailUrl,
    String? localMediaFilePath,
    double? uploadProgress,
    bool isViewOnce = false,
    int? ephemeralSeconds,
    String? pollQuestion,
    List<Map<String, dynamic>>? pollOptions,
    bool isAnonymousPoll = false,
    bool allowMultipleAnswers = false,
    String? cookingSessionId,
    String? cookingRecipeTitle,
    String? cookingRecipeImageUrl,
    int? cookingStepCount,
    double? locationLatitude,
    double? locationLongitude,
    String? locationName,
    String? locationAddress,
    String? pantryItemName,
    double? pantryItemAmount,
    String? pantryItemUnit,
    String? pantryItemLocation,
    int? pantryItemExpiryDays,
    String? shoppingListTitle,
    List<String>? shoppingListItems,
    double? shoppingListEstimatedCost,
    String? shoppingListCurrency,
    String? checklistTitle,
    List<Map<String, dynamic>>? checklistItems,
    bool isChecklistCompleted = false,
    String? videoPostId,
    String? videoPostTitle,
    String? videoPostThumbnailUrl,
    String? videoPostAuthorName,
    String? videoPostAuthorAvatarUrl,
    int? videoPostDurationSeconds,
    String? historyId,
    String? historyType,
    String? historyTitle,
    String? historySubtitle,
    double? historyTotalCost,
    List<String>? historyItems,
    String? existingOptimisticId,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final blockedUsers = _ref.read(blockedUsersProvider).value ?? const {};
    final roomSnap = await FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId)
        .get();
    if (roomSnap.exists) {
      final pIds = List<String>.from(roomSnap.data()?['participantIds'] ?? []);
      final isGroup = roomSnap.data()?['isGroup'] == true;
      if (!isGroup && pIds.any((id) => id != user.id && blockedUsers.contains(id))) {
        throw Exception('You cannot send messages to a blocked user');
      }
    }

    final messageRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc();

    final tempId = messageRef.id;

    // Instant optimistic message insertion
    final optimisticMsg = ChatMessage(
      id: tempId,
      senderId: user.id,
      text: text,
      timestamp: DateTime.now(),
      isSending: true,
      type: type,
      imageUrl: imageUrl,
      mediaUrls: mediaUrls ?? (imageUrl != null ? [imageUrl] : <String>[]),
      mediaTypes:
          mediaTypes ??
          (type == 'image'
              ? ['image']
              : (type == 'video'
                    ? ['video']
                    : (type == 'voice' ? ['voice'] : <String>[]))),
      videoUrl: videoUrl,
      videoThumbnailUrl: videoThumbnailUrl,
      voiceAmplitudes: voiceAmplitudes ?? const [],
      localMediaFilePath: localMediaFilePath,
      uploadProgress: uploadProgress,
      recipeId: recipeId,
      recipeTitle: recipeTitle,
      replyToId: replyToId,
      replyToText: replyToText,
      replyToSenderName: replyToSenderName,
      audioUrl: audioUrl,
      audioDurationSeconds: audioDurationSeconds,
      isViewOnce: isViewOnce,
      ephemeralSeconds: ephemeralSeconds,
      pollQuestion: pollQuestion,
      isAnonymousPoll: isAnonymousPoll,
      allowMultipleAnswers: allowMultipleAnswers,
      cookingSessionId: cookingSessionId,
      cookingRecipeTitle: cookingRecipeTitle,
      cookingRecipeImageUrl: cookingRecipeImageUrl,
      cookingStepCount: cookingStepCount,
      locationLatitude: locationLatitude,
      locationLongitude: locationLongitude,
      locationName: locationName,
      locationAddress: locationAddress,
      pantryItemName: pantryItemName,
      pantryItemAmount: pantryItemAmount,
      pantryItemUnit: pantryItemUnit,
      pantryItemLocation: pantryItemLocation,
      pantryItemExpiryDays: pantryItemExpiryDays,
      shoppingListTitle: shoppingListTitle,
      shoppingListItems: shoppingListItems ?? const [],
      shoppingListEstimatedCost: shoppingListEstimatedCost,
      shoppingListCurrency: shoppingListCurrency,
      checklistTitle: checklistTitle,
      checklistItems:
          checklistItems?.map((m) => ChecklistItem.fromMap(m)).toList() ??
          const [],
      isChecklistCompleted: isChecklistCompleted,
      videoPostId: videoPostId,
      videoPostTitle: videoPostTitle,
      videoPostThumbnailUrl: videoPostThumbnailUrl,
      videoPostAuthorName: videoPostAuthorName,
      videoPostAuthorAvatarUrl: videoPostAuthorAvatarUrl,
      videoPostDurationSeconds: videoPostDurationSeconds,
      historyId: historyId,
      historyType: historyType,
      historyTitle: historyTitle,
      historySubtitle: historySubtitle,
      historyTotalCost: historyTotalCost,
      historyItems: historyItems ?? const [],
    );

    if (existingOptimisticId == null) {
      _ref
          .read(optimisticMessagesProvider(roomId).notifier)
          .update((list) => [optimisticMsg, ...list]);
    }

    unawaited(
      _ref
          .read(soundServiceProvider)
          .play(SleraSound.messageSent, haptic: SleraHaptic.light),
    );

    // Add to sending state
    _ref.read(sendingMessageIdsProvider.notifier).update((state) {
      final updated = {...state, tempId};
      if (existingOptimisticId != null) updated.add(existingOptimisticId);
      return updated;
    });

    try {
      final roomRef = FirebaseFirestore.instance
          .collection('chat_rooms')
          .doc(roomId);
      final roomSnapshot = await roomRef.get();
      final roomData = roomSnapshot.data();
      final participantIds = List<String>.from(
        roomData?['participantIds'] ?? [],
      );
      if (!participantIds.contains(user.id)) {
        throw StateError('not-room-participant');
      }

      if (roomData?['isGroup'] != true && participantIds.length == 2) {
        final otherId = participantIds.firstWhere(
          (id) => id != user.id,
          orElse: () => '',
        );
        if (otherId.isNotEmpty) {
          try {
            final blockedDoc = await FirebaseFirestore.instance
                .collection('users')
                .doc(otherId)
                .collection('blocked_users')
                .doc(user.id)
                .get();
            if (blockedDoc.exists) {
              throw StateError('You cannot message this user.');
            }
          } catch (e) {
            if (e is StateError) rethrow;
            // Ignore permission error if subcollection is protected
          }

          try {
            final otherUserPublicDoc = await FirebaseFirestore.instance
                .collection(UsersPublicSync.collection)
                .doc(otherId)
                .get();
            if (otherUserPublicDoc.exists) {
              final allowChatFrom = otherUserPublicDoc.data()?['allowChatFrom'];
              if (allowChatFrom == 'followed') {
                final followDoc = await FirebaseFirestore.instance
                    .collection('follows')
                    .doc('${otherId}_${user.id}')
                    .get();
                if (!followDoc.exists) {
                  throw StateError(
                    'This user only accepts messages from accounts they follow.',
                  );
                }
              }
            }
          } catch (e) {
            if (e is StateError) rethrow;
          }
        }
      }
      final unreadCountUpdates = <String, Object>{'unreadCounts.${user.id}': 0};
      for (final participantId in participantIds) {
        if (participantId == user.id) continue;
        unreadCountUpdates['unreadCounts.$participantId'] =
            FieldValue.increment(1);
      }

      final payload = {
        'senderId': user.id,
        'text': text,
        'type': type,
        'imageUrl': imageUrl,
        'mediaUrls': mediaUrls ?? (imageUrl != null ? [imageUrl] : <String>[]),
        'mediaTypes':
            mediaTypes ??
            (type == 'image'
                ? ['image']
                : (type == 'video'
                      ? ['video']
                      : (type == 'voice' ? ['voice'] : <String>[]))),
        'audioUrl': audioUrl,
        'audioDurationSeconds': audioDurationSeconds,
        'voiceAmplitudes': voiceAmplitudes,
        'videoUrl': videoUrl,
        'videoThumbnailUrl': videoThumbnailUrl,
        'isViewOnce': isViewOnce ? true : null,
        'ephemeralSeconds': ephemeralSeconds,
        'isOpened': false,
        'openedByUserIds': <String>[],
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
        'recipeId': recipeId,
        'recipeTitle': recipeTitle,
        'replyToId': replyToId,
        'replyToText': replyToText,
        'replyToSenderName': replyToSenderName,
        'pollQuestion': pollQuestion,
        'pollOptions': pollOptions,
        'isAnonymousPoll': isAnonymousPoll ? true : null,
        'allowMultipleAnswers': allowMultipleAnswers ? true : null,
        'cookingSessionId': cookingSessionId,
        'cookingRecipeTitle': cookingRecipeTitle,
        'cookingRecipeImageUrl': cookingRecipeImageUrl,
        'cookingStepCount': cookingStepCount,
        'locationLatitude': locationLatitude,
        'locationLongitude': locationLongitude,
        'locationName': locationName,
        'locationAddress': locationAddress,
        'pantryItemName': pantryItemName,
        'pantryItemAmount': pantryItemAmount,
        'pantryItemUnit': pantryItemUnit,
        'pantryItemLocation': pantryItemLocation,
        'pantryItemExpiryDays': pantryItemExpiryDays,
        'shoppingListTitle': shoppingListTitle,
        'shoppingListItems': shoppingListItems,
        'shoppingListEstimatedCost': shoppingListEstimatedCost,
        'shoppingListCurrency': shoppingListCurrency,
        'checklistTitle': checklistTitle,
        'checklistItems': checklistItems,
        'isChecklistCompleted': isChecklistCompleted,
        'videoPostId': videoPostId,
        'videoPostTitle': videoPostTitle,
        'videoPostThumbnailUrl': videoPostThumbnailUrl,
        'videoPostAuthorName': videoPostAuthorName,
        'videoPostAuthorAvatarUrl': videoPostAuthorAvatarUrl,
        'videoPostDurationSeconds': videoPostDurationSeconds,
        'historyId': historyId,
        'historyType': historyType,
        'historyTitle': historyTitle,
        'historySubtitle': historySubtitle,
        'historyTotalCost': historyTotalCost,
        'historyItems': historyItems,
      };

      final batch = FirebaseFirestore.instance.batch();
      batch.set(messageRef, payload);
      batch.update(roomRef, {
        'lastMessage': isViewOnce
            ? '🔒 View Once'
            : (ephemeralSeconds != null
                  ? '⏱️ Timed message'
                  : (type == 'image'
                        ? (text.trim().isNotEmpty
                              ? '📷 ${text.trim()}'
                              : '📷 Photo')
                        : (type == 'media_group'
                              ? (text.trim().isNotEmpty
                                    ? '🖼️ ${text.trim()}'
                                    : '🖼️ Medias')
                              : (type == 'video'
                                    ? (text.trim().isNotEmpty
                                          ? '🎥 ${text.trim()}'
                                          : '🎥 Video')
                                    : (type == 'voice'
                                          ? '🎤 Voice note'
                                          : (type == 'recipe'
                                                ? '🍳 Recipe: ${recipeTitle?.isNotEmpty == true ? recipeTitle : (text.trim().isNotEmpty ? text.trim() : 'Recipe')}'
                                                : (type == 'location'
                                                      ? '📍 Location: ${locationName?.isNotEmpty == true ? locationName : 'Shared Location'}'
                                                      : (type == 'poll'
                                                            ? '📊 Poll: ${pollQuestion?.isNotEmpty == true ? pollQuestion : 'Poll'}'
                                                            : (type ==
                                                                      'checklist'
                                                                  ? '📝 Checklist: ${checklistTitle?.isNotEmpty == true ? checklistTitle : 'Checklist'}'
                                                                  : (type ==
                                                                            'pantry_item'
                                                                        ? '🥕 Pantry: $pantryItemName'
                                                                        : (type == 'shopping_list'
                                                                              ? '🛒 List: $shoppingListTitle'
                                                                              : (type == 'video_post'
                                                                                    ? '🎬 Bite: $videoPostTitle'
                                                                                    : (type == 'history_item' ? '📜 $historyTitle' : text))))))))))))),
        'lastMessageTime': FieldValue.serverTimestamp(),
        'lastMessageSenderId': user.id,
        'lastMessageSenderName': user.displayName.isNotEmpty
            ? user.displayName
            : user.username,
        'lastMessageStatus': 'sent',
        'deletedForUsers': [],
        ...unreadCountUpdates,
      });
      await batch.commit();
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'chat_messages',
        error: e,
        operation: 'sendMessage',
        path: 'chat_rooms/$roomId/messages',
        stackTrace: st,
      );
      rethrow;
    } finally {
      // Clean up sending & optimistic state
      _ref.read(optimisticMessagesProvider(roomId).notifier).update(
        (list) => list
            .where((m) =>
                m.id != tempId &&
                (existingOptimisticId == null || m.id != existingOptimisticId))
            .toList(),
      );
      _ref.read(sendingMessageIdsProvider.notifier).update((state) {
        final updated = {...state}..remove(tempId);
        if (existingOptimisticId != null) updated.remove(existingOptimisticId);
        return updated;
      });
    }
  }

  /// Mark view-once or timed ephemeral media as opened by current user
  Future<void> markMediaAsOpened({
    required String roomId,
    required String messageId,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null || roomId.trim().isEmpty || messageId.trim().isEmpty) {
      return;
    }

    try {
      final msgRef = FirebaseFirestore.instance
          .collection('chat_rooms')
          .doc(roomId)
          .collection('messages')
          .doc(messageId);

      await msgRef.update({
        'isOpened': true,
        'openedByUserIds': FieldValue.arrayUnion([user.id]),
        'openedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ChatController] markMediaAsOpened error: $e');
      }
    }
  }

  /// Create a new interactive poll in the chatroom
  Future<void> createPoll({
    required String roomId,
    required String question,
    required List<String> options,
    bool isAnonymous = false,
    bool allowMultiple = false,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final pollOptionObjects = options
        .asMap()
        .entries
        .map(
          (e) => PollOption(
            id: 'opt_${e.key + 1}',
            text: e.value.trim(),
            voterIds: const [],
            voterNames: const {},
          ).toMap(),
        )
        .toList();

    await sendMessage(
      roomId: roomId,
      text: '📊 Poll: $question',
      type: 'poll',
      pollQuestion: question,
      pollOptions: pollOptionObjects,
      isAnonymousPoll: isAnonymous,
      allowMultipleAnswers: allowMultiple,
    );
  }

  /// Vote in a poll
  Future<void> votePoll({
    required String roomId,
    required String messageId,
    required String optionId,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final msgRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId);

    final snap = await msgRef.get();
    if (!snap.exists) return;
    final data = snap.data();
    if (data == null || data['pollClosed'] == true) return;

    final allowMultiple = data['allowMultipleAnswers'] == true;
    final optionsRaw = (data['pollOptions'] as List<dynamic>?) ?? [];

    final updatedOptions = optionsRaw.map((opt) {
      final map = Map<String, dynamic>.from(opt as Map);
      final id = map['id'] as String;
      final voters = List<String>.from(
        (map['voterIds'] as List<dynamic>?) ?? [],
      );
      final names = Map<String, String>.from(
        (map['voterNames'] as Map<dynamic, dynamic>?) ?? {},
      );

      if (id == optionId) {
        if (voters.contains(user.id)) {
          voters.remove(user.id);
          names.remove(user.id);
        } else {
          voters.add(user.id);
          names[user.id] = user.displayName.isNotEmpty
              ? user.displayName
              : user.username;
        }
      } else if (!allowMultiple) {
        voters.remove(user.id);
        names.remove(user.id);
      }

      map['voterIds'] = voters;
      map['voterNames'] = names;
      return map;
    }).toList();

    await msgRef.update({'pollOptions': updatedOptions});
  }

  /// Close poll
  Future<void> closePoll({
    required String roomId,
    required String messageId,
  }) async {
    final msgRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId);

    await msgRef.update({'pollClosed': true});
  }

  /// Toggle star/favorite status of a message
  Future<void> toggleStarMessage({
    required String roomId,
    required String messageId,
    required bool isStarred,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final msgRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId);

    if (isStarred) {
      await msgRef.update({
        'starredByUserIds': FieldValue.arrayUnion([user.id]),
      });
    } else {
      await msgRef.update({
        'starredByUserIds': FieldValue.arrayRemove([user.id]),
      });
    }
  }

  /// Share live cooking session invitation
  Future<void> shareCookingSession({
    required String roomId,
    required String sessionId,
    required String recipeTitle,
    String? imageUrl,
    int? stepCount,
  }) async {
    await sendMessage(
      roomId: roomId,
      text: '🍳 Join my cooking session for "$recipeTitle"',
      type: 'cooking_session',
      cookingSessionId: sessionId,
      cookingRecipeTitle: recipeTitle,
      cookingRecipeImageUrl: imageUrl,
      cookingStepCount: stepCount,
    );
  }

  /// Share location
  Future<void> shareLocation({
    required String roomId,
    required double latitude,
    required double longitude,
    required String name,
    String? address,
  }) async {
    await sendMessage(
      roomId: roomId,
      text: '📍 Location: $name',
      type: 'location',
      locationLatitude: latitude,
      locationLongitude: longitude,
      locationName: name,
      locationAddress: address,
    );
  }

  /// Share pantry item to chat
  Future<void> sharePantryItem({
    required String roomId,
    required String name,
    required double amount,
    required String unit,
    String? location,
    int? expiryDays,
    String? note,
  }) async {
    await sendMessage(
      roomId: roomId,
      text: note?.isNotEmpty == true
          ? '$note\n🥕 $name ($amount $unit)'
          : '🥕 Shared pantry item: $name ($amount $unit)',
      type: 'pantry_item',
      pantryItemName: name,
      pantryItemAmount: amount,
      pantryItemUnit: unit,
      pantryItemLocation: location,
      pantryItemExpiryDays: expiryDays,
    );
  }

  /// Share shopping list to chat
  Future<void> shareShoppingList({
    required String roomId,
    required String title,
    required List<String> items,
    double? estimatedCost,
    String? currency,
    String? note,
  }) async {
    await sendMessage(
      roomId: roomId,
      text: note?.isNotEmpty == true
          ? '$note\n🛒 $title (${items.length} items)'
          : '🛒 Shared shopping list: $title',
      type: 'shopping_list',
      shoppingListTitle: title,
      shoppingListItems: items,
      shoppingListEstimatedCost: estimatedCost,
      shoppingListCurrency: currency,
    );
  }

  /// Share checklist to chat
  Future<void> shareChecklist({
    required String roomId,
    required String title,
    required List<String> items,
    String? note,
  }) async {
    final checklistItems = items
        .where((t) => t.trim().isNotEmpty)
        .map(
          (text) => {
            'id':
                'chk_${DateTime.now().millisecondsSinceEpoch}_${text.hashCode}',
            'text': text.trim(),
            'isCompleted': false,
            'completedByUserId': null,
            'completedByUserName': null,
            'completedAt': null,
          },
        )
        .toList();

    await sendMessage(
      roomId: roomId,
      text: note?.isNotEmpty == true
          ? '$note\n📝 $title (${checklistItems.length} tasks)'
          : '📝 Shared checklist: $title',
      type: 'checklist',
      checklistTitle: title,
      checklistItems: checklistItems,
      isChecklistCompleted: false,
    );
  }

  /// Toggle item in a checklist message
  Future<void> toggleChecklistItem({
    required String roomId,
    required String messageId,
    required String itemId,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final msgRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId);

    final snap = await msgRef.get();
    if (!snap.exists) return;
    final data = snap.data();
    if (data == null) return;

    final itemsRaw = (data['checklistItems'] as List<dynamic>?) ?? [];
    final updatedItems = itemsRaw.map((item) {
      final map = Map<String, dynamic>.from(item as Map);
      final id = map['id']?.toString() ?? '';
      if (id == itemId) {
        final currentlyCompleted = map['isCompleted'] == true;
        map['isCompleted'] = !currentlyCompleted;
        if (!currentlyCompleted) {
          map['completedByUserId'] = user.id;
          map['completedByUserName'] = user.displayName.isNotEmpty
              ? user.displayName
              : user.username;
          map['completedAt'] = DateTime.now().toIso8601String();
        } else {
          map['completedByUserId'] = null;
          map['completedByUserName'] = null;
          map['completedAt'] = null;
        }
      }
      return map;
    }).toList();

    final allCompleted =
        updatedItems.isNotEmpty &&
        updatedItems.every((it) => it['isCompleted'] == true);

    await msgRef.update({
      'checklistItems': updatedItems,
      'isChecklistCompleted': allCompleted,
    });
  }

  /// Append a new item to an existing checklist message
  Future<void> addChecklistItem({
    required String roomId,
    required String messageId,
    required String itemText,
  }) async {
    if (itemText.trim().isEmpty) return;

    final msgRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId);

    final snap = await msgRef.get();
    if (!snap.exists) return;
    final data = snap.data();
    if (data == null) return;

    final itemsRaw = (data['checklistItems'] as List<dynamic>?) ?? [];
    final newItem = {
      'id': 'chk_${DateTime.now().millisecondsSinceEpoch}_${itemText.hashCode}',
      'text': itemText.trim(),
      'isCompleted': false,
      'completedByUserId': null,
      'completedByUserName': null,
      'completedAt': null,
    };

    final updatedItems = [...itemsRaw, newItem];
    await msgRef.update({
      'checklistItems': updatedItems,
      'isChecklistCompleted': false,
    });
  }

  /// Share bite / video post to chat
  Future<void> shareBite({
    required String roomId,
    required String videoPostId,
    required String title,
    String? thumbnailUrl,
    String? authorName,
    String? authorAvatarUrl,
    int? durationSeconds,
    String? note,
  }) async {
    await sendMessage(
      roomId: roomId,
      text: note?.isNotEmpty == true
          ? '$note\n🎬 $title'
          : '🎬 Shared Bite: $title',
      type: 'video_post',
      videoPostId: videoPostId,
      videoPostTitle: title,
      videoPostThumbnailUrl: thumbnailUrl,
      videoPostAuthorName: authorName,
      videoPostAuthorAvatarUrl: authorAvatarUrl,
      videoPostDurationSeconds: durationSeconds,
    );
  }

  /// Share cooking or shopping history item to chat
  Future<void> shareHistoryItem({
    required String roomId,
    required String historyId,
    required String type,
    required String title,
    String? subtitle,
    double? totalCost,
    List<String>? items,
    String? note,
  }) async {
    await sendMessage(
      roomId: roomId,
      text: note?.isNotEmpty == true
          ? '$note\n📜 $title'
          : '📜 Shared activity: $title',
      type: 'history_item',
      historyId: historyId,
      historyType: type,
      historyTitle: title,
      historySubtitle: subtitle,
      historyTotalCost: totalCost,
      historyItems: items,
    );
  }

  /// Create a new group chat room
  Future<String> createGroup({
    required String name,
    required List<String> participantIds,
    Map<String, String>? participantNames,
    String? description,
    String? avatarFilePath,
    String? avatarUrl,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) throw Exception('Not authenticated');

    final allParticipants = {...participantIds, user.id}.toList();
    final docRef = FirebaseFirestore.instance.collection('chat_rooms').doc();

    String? finalAvatarUrl = avatarUrl;
    if (avatarFilePath != null && avatarFilePath.isNotEmpty) {
      try {
        finalAvatarUrl = await _ref
            .read(storageServiceProvider)
            .uploadGroupAvatar(roomId: docRef.id, filePath: avatarFilePath);
      } catch (e) {
        if (kDebugMode) {
          print('Failed to upload group avatar: $e');
        }
      }
    }

    final names = <String, String>{
      user.id: user.displayName.isNotEmpty ? user.displayName : user.username,
      ...?participantNames,
    };

    final unreadCounts = {for (final id in allParticipants) id: 0};
    final creatorName = user.displayName.isNotEmpty
        ? user.displayName
        : 'Admin';

    try {
      await docRef.set({
        'isGroup': true,
        'groupName': name,
        'groupAvatarUrl': finalAvatarUrl,
        'groupDescription': description,
        'createdBy': user.id,
        'adminUserIds': [user.id],
        'participantIds': allParticipants,
        'participantNames': names,
        'unreadCounts': unreadCounts,
        'lastMessage': '$creatorName created group "$name"',
        'lastMessageTime': FieldValue.serverTimestamp(),
        'lastMessageSenderId': user.id,
        'lastMessageSenderName': creatorName,
        'activeCallId': null,
      });

      // Add initial system message
      await docRef.collection('messages').add({
        'senderId': user.id,
        'text': '$creatorName created group "$name"',
        'type': 'system',
        'isSystemMessage': true,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': true,
      });

      return docRef.id;
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'chat_rooms',
        error: e,
        operation: 'createGroup',
        path: 'chat_rooms/${docRef.id}',
        stackTrace: st,
      );
      rethrow;
    }
  }

  /// Update group name, description, or avatar
  Future<void> updateGroupInfo({
    required String roomId,
    String? name,
    String? description,
    String? avatarFilePath,
    bool removeAvatar = false,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final roomRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId);
    final roomSnap = await roomRef.get();
    if (!roomSnap.exists) return;

    final data = roomSnap.data()!;
    final updates = <String, dynamic>{};
    final userName = user.displayName.isNotEmpty
        ? user.displayName
        : user.username;

    if (removeAvatar) {
      updates['groupAvatarUrl'] = null;
      final text = '$userName removed the group photo';
      await roomRef.collection('messages').add({
        'senderId': user.id,
        'text': text,
        'type': 'system',
        'isSystemMessage': true,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': true,
      });
      updates['lastMessage'] = text;
      updates['lastMessageTime'] = FieldValue.serverTimestamp();
      updates['lastMessageSenderId'] = user.id;
      updates['lastMessageSenderName'] = userName;
    } else if (avatarFilePath != null && avatarFilePath.isNotEmpty) {
      final newUrl = await _ref
          .read(storageServiceProvider)
          .uploadGroupAvatar(roomId: roomId, filePath: avatarFilePath);
      updates['groupAvatarUrl'] = newUrl;
      final text = '$userName updated the group photo';
      await roomRef.collection('messages').add({
        'senderId': user.id,
        'text': text,
        'type': 'system',
        'isSystemMessage': true,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': true,
      });
      updates['lastMessage'] = text;
      updates['lastMessageTime'] = FieldValue.serverTimestamp();
      updates['lastMessageSenderId'] = user.id;
      updates['lastMessageSenderName'] = userName;
    }

    if (name != null &&
        name.trim().isNotEmpty &&
        name.trim() != data['groupName']) {
      final newName = name.trim();
      updates['groupName'] = newName;
      await roomRef.collection('messages').add({
        'senderId': user.id,
        'text': '$userName changed the group name to "$newName"',
        'type': 'system',
        'isSystemMessage': true,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': true,
      });
      updates['lastMessage'] = '$userName changed the group name to "$newName"';
      updates['lastMessageTime'] = FieldValue.serverTimestamp();
      updates['lastMessageSenderId'] = user.id;
      updates['lastMessageSenderName'] = userName;
    }

    if (description != null &&
        description.trim() != (data['groupDescription'] ?? '')) {
      final newDesc = description.trim();
      updates['groupDescription'] = newDesc.isEmpty ? null : newDesc;
      final text = newDesc.isEmpty
          ? '$userName removed the group description'
          : '$userName updated the group description';
      await roomRef.collection('messages').add({
        'senderId': user.id,
        'text': text,
        'type': 'system',
        'isSystemMessage': true,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': true,
      });
      updates['lastMessage'] = text;
      updates['lastMessageTime'] = FieldValue.serverTimestamp();
      updates['lastMessageSenderId'] = user.id;
      updates['lastMessageSenderName'] = userName;
    }

    if (updates.isNotEmpty) {
      await roomRef.update(updates);
    }
  }

  /// Add participants to an existing group chat room
  Future<void> addGroupParticipants({
    required String roomId,
    required List<String> newParticipantIds,
    required Map<String, String> newParticipantNames,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null || newParticipantIds.isEmpty) return;

    final roomRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId);
    final roomSnap = await roomRef.get();
    if (!roomSnap.exists) return;

    final data = roomSnap.data()!;
    final currentParticipants = List<String>.from(data['participantIds'] ?? []);
    final currentNames = Map<String, String>.from(
      data['participantNames'] ?? {},
    );

    final addedIds = <String>[];
    for (final id in newParticipantIds) {
      if (!currentParticipants.contains(id)) {
        addedIds.add(id);
        currentParticipants.add(id);
        if (newParticipantNames.containsKey(id)) {
          currentNames[id] = newParticipantNames[id]!;
        }
      }
    }

    if (addedIds.isEmpty) return;

    final unreadUpdates = <String, dynamic>{};
    for (final id in addedIds) {
      unreadUpdates['unreadCounts.$id'] = 0;
    }

    await roomRef.update({
      'participantIds': currentParticipants,
      'participantNames': currentNames,
      ...unreadUpdates,
    });

    final adminName = user.displayName.isNotEmpty
        ? user.displayName
        : user.username;
    final addedNames = addedIds
        .map((id) => currentNames[id] ?? 'someone')
        .join(', ');
    final systemText = '$adminName added $addedNames to the group';

    await roomRef.collection('messages').add({
      'senderId': user.id,
      'text': systemText,
      'type': 'system',
      'isSystemMessage': true,
      'timestamp': FieldValue.serverTimestamp(),
      'isRead': true,
    });

    await roomRef.update({
      'lastMessage': systemText,
      'lastMessageTime': FieldValue.serverTimestamp(),
      'lastMessageSenderId': user.id,
      'lastMessageSenderName': adminName,
    });
  }

  /// Remove a participant from a group chat room
  Future<void> removeGroupParticipant({
    required String roomId,
    required String userId,
    required String userName,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final roomRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId);
    final roomSnap = await roomRef.get();
    if (!roomSnap.exists) return;

    final data = roomSnap.data()!;
    final participantIds = List<String>.from(data['participantIds'] ?? []);
    final participantNames = Map<String, String>.from(
      data['participantNames'] ?? {},
    );
    final adminUserIds = List<String>.from(data['adminUserIds'] ?? []);

    participantIds.remove(userId);
    participantNames.remove(userId);
    adminUserIds.remove(userId);

    await roomRef.update({
      'participantIds': participantIds,
      'participantNames': participantNames,
      'adminUserIds': adminUserIds,
      'unreadCounts.$userId': FieldValue.delete(),
    });

    final adminName = user.displayName.isNotEmpty
        ? user.displayName
        : user.username;
    final systemText = '$adminName removed $userName from the group';

    await roomRef.collection('messages').add({
      'senderId': user.id,
      'text': systemText,
      'type': 'system',
      'isSystemMessage': true,
      'timestamp': FieldValue.serverTimestamp(),
      'isRead': true,
    });

    await roomRef.update({
      'lastMessage': systemText,
      'lastMessageTime': FieldValue.serverTimestamp(),
      'lastMessageSenderId': user.id,
      'lastMessageSenderName': adminName,
    });
  }

  /// Promote or dismiss an admin in a group chat room
  Future<void> toggleGroupAdmin({
    required String roomId,
    required String userId,
    required String userName,
    required bool makeAdmin,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final roomRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId);
    if (makeAdmin) {
      await roomRef.update({
        'adminUserIds': FieldValue.arrayUnion([userId]),
      });
    } else {
      await roomRef.update({
        'adminUserIds': FieldValue.arrayRemove([userId]),
      });
    }

    final adminName = user.displayName.isNotEmpty
        ? user.displayName
        : user.username;
    final systemText = makeAdmin
        ? '$adminName made $userName a group admin'
        : '$adminName dismissed $userName as group admin';

    await roomRef.collection('messages').add({
      'senderId': user.id,
      'text': systemText,
      'type': 'system',
      'isSystemMessage': true,
      'timestamp': FieldValue.serverTimestamp(),
      'isRead': true,
    });

    await roomRef.update({
      'lastMessage': systemText,
      'lastMessageTime': FieldValue.serverTimestamp(),
      'lastMessageSenderId': user.id,
      'lastMessageSenderName': adminName,
    });
  }

  /// Disband and permanently delete a group chat room (admin only)
  Future<void> deleteGroup({required String roomId}) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final roomRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId);
    final roomSnap = await roomRef.get();
    if (!roomSnap.exists) return;

    final data = roomSnap.data()!;
    final adminUserIds = List<String>.from(data['adminUserIds'] ?? []);
    if (!adminUserIds.contains(user.id)) {
      throw Exception('Only group admins can delete the group');
    }

    await deleteRoomCompletely(roomId: roomId);
  }

  /// Leave a group chat room
  Future<void> leaveGroup({required String roomId}) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final roomRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId);
    final snapshot = await roomRef.get();
    if (!snapshot.exists) return;

    final data = snapshot.data()!;
    final participantIds = List<String>.from(data['participantIds'] ?? []);
    final participantNames = Map<String, String>.from(
      data['participantNames'] ?? {},
    );
    final adminUserIds = List<String>.from(data['adminUserIds'] ?? []);
    final userName = user.displayName.isNotEmpty
        ? user.displayName
        : user.username;

    participantIds.remove(user.id);
    participantNames.remove(user.id);
    adminUserIds.remove(user.id);

    // If the departing user was the last admin and there are still members, auto-promote first remaining member
    if (adminUserIds.isEmpty && participantIds.isNotEmpty) {
      adminUserIds.add(participantIds.first);
    }

    await roomRef.update({
      'participantIds': participantIds,
      'participantNames': participantNames,
      'adminUserIds': adminUserIds,
      'unreadCounts.${user.id}': FieldValue.delete(),
    });

    await roomRef.collection('messages').add({
      'senderId': user.id,
      'text': '$userName left the group',
      'type': 'system',
      'isSystemMessage': true,
      'timestamp': FieldValue.serverTimestamp(),
      'isRead': true,
    });
  }

  /// Pin or unpin a chat room in the user's chat list
  Future<void> togglePinChat({
    required String roomId,
    required bool isPinned,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final roomRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId);
    if (isPinned) {
      await roomRef.update({
        'pinnedByUsers': FieldValue.arrayUnion([user.id]),
      });
    } else {
      await roomRef.update({
        'pinnedByUsers': FieldValue.arrayRemove([user.id]),
      });
    }
  }

  /// Mute or unmute notifications for a chat room with optional duration
  Future<void> toggleMuteChat({
    required String roomId,
    required bool isMuted,
    Duration? duration,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final roomRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId);
    if (isMuted) {
      final updates = <String, dynamic>{
        'mutedByUsers': FieldValue.arrayUnion([user.id]),
      };
      if (duration != null) {
        final until = DateTime.now().add(duration);
        updates['mutedUntil.${user.id}'] = Timestamp.fromDate(until);
      } else {
        updates['mutedUntil.${user.id}'] = null;
      }
      await roomRef.update(updates);
    } else {
      await roomRef.update({
        'mutedByUsers': FieldValue.arrayRemove([user.id]),
        'mutedUntil.${user.id}': FieldValue.delete(),
      });
    }
  }

  /// Delete a chat for the current user only (hidden from the deleter's chat list).
  /// If a new message is sent or received later, the room will reappear.
  Future<void> deleteChatForMe({required String roomId}) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final roomRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId);

    // 1. Record cleared timestamp, reset unread count, and hide from deleter's chat list
    await roomRef.update({
      'clearedAt.${user.id}': FieldValue.serverTimestamp(),
      'unreadCounts.${user.id}': 0,
      'deletedForUsers': FieldValue.arrayUnion([user.id]),
    });

    // 2. Mark deletedForUserIds on existing messages
    try {
      final messages = await roomRef.collection('messages').get();
      for (var i = 0; i < messages.docs.length; i += _chatBatchWriteLimit) {
        final batch = FirebaseFirestore.instance.batch();
        for (final doc in messages.docs.skip(i).take(_chatBatchWriteLimit)) {
          batch.update(doc.reference, {
            'deletedForUserIds': FieldValue.arrayUnion([user.id]),
          });
        }
        await batch.commit();
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error marking deletedForUserIds on messages: $e');
      }
    }
  }

  /// Backward-compatible alias for deleteChatForMe
  Future<void> deleteChatForUser({required String roomId}) =>
      deleteChatForMe(roomId: roomId);

  /// Delete a chat for both sides (all messages and media cleared, and room deleted from both users' chat lists).
  Future<void> deleteChatForBoth({required String roomId}) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    // First clear messages and media
    await clearChatHistory(roomId: roomId);

    // Then mark room deleted for all participants so it disappears from their chat lists
    try {
      final roomRef = FirebaseFirestore.instance
          .collection('chat_rooms')
          .doc(roomId);
      final roomSnap = await roomRef.get();
      final participantIds = List<String>.from(
        roomSnap.data()?['participantIds'] ?? [user.id],
      );
      await roomRef.update({
        'deletedForUsers': FieldValue.arrayUnion(participantIds),
      });
    } catch (e) {
      if (kDebugMode) {
        print('Error updating deletedForUsers in deleteChatForBoth: $e');
      }
    }
  }

  /// Clear all messages in a chat room for both sides and purge server media.
  /// All message documents are permanently deleted from Firestore in batches.
  /// The chat room document is preserved and remains visible on the chat list.
  Future<void> clearChatHistory({required String roomId}) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final roomRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId);

    // 1. Purge current user's media files in the room's storage folder safely
    try {
      unawaited(
        _ref
            .read(storageServiceProvider)
            .deleteFolder('chat_rooms/$roomId/${user.id}'),
      );
    } catch (_) {}

    // 2. Query and permanently delete all message documents from Firestore
    // Using a rule-safe batch limit of 10 to prevent Firestore security rule evaluation overflows
    try {
      while (true) {
        final snapshot = await roomRef
            .collection('messages')
            .limit(_safeRulesBatchLimit)
            .get();

        if (snapshot.docs.isEmpty) break;

        final batch = FirebaseFirestore.instance.batch();
        for (final doc in snapshot.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();

        if (snapshot.docs.length < _safeRulesBatchLimit) break;
      }
    } catch (e) {
      if (kDebugMode) {
        print(
          'Batch delete in clearChatHistory fallback to single deletes: $e',
        );
      }
      try {
        final remaining = await roomRef.collection('messages').limit(50).get();
        for (final doc in remaining.docs) {
          try {
            await doc.reference.delete();
          } catch (_) {}
        }
      } catch (_) {}
    }

    // 3. Reset room metadata in Firestore while preserving room document in chat list
    // Stamp clearedAt for all participants so UI and queries immediately show clean state
    try {
      final roomSnap = await roomRef.get();
      final participantIds = List<String>.from(
        roomSnap.data()?['participantIds'] ?? [user.id],
      );
      final clearedUpdates = <String, dynamic>{};
      final nowTimestamp = FieldValue.serverTimestamp();
      for (final pid in participantIds) {
        clearedUpdates['clearedAt.$pid'] = nowTimestamp;
      }

      await roomRef.update({
        'lastMessage': null,
        'lastMessageTime': null,
        'pinnedMessageId': null,
        'pinnedMessageIds': [],
        'pinnedMessageText': null,
        'pinnedMessageSenderName': null,
        'unreadCounts': {},
        'deletedForUsers': [],
        ...clearedUpdates,
      });
    } catch (e) {
      if (kDebugMode) {
        print('Error resetting room metadata in clearChatHistory: $e');
      }
    }
  }

  /// Completely delete a chat room, messages, and storage folder
  Future<void> deleteRoomCompletely({required String roomId}) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final roomRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId);
    final messages = await roomRef.collection('messages').get();

    // 1. Delete all storage files and entire room storage folder
    unawaited(
      _ref.read(storageServiceProvider).deleteFolder('chat_rooms/$roomId'),
    );

    final batch = FirebaseFirestore.instance.batch();
    for (final doc in messages.docs) {
      batch.delete(doc.reference);
    }
    if (messages.docs.isNotEmpty) {
      await batch.commit();
    }
    await roomRef.delete();
  }

  /// Toggle an emoji reaction on a message
  Future<void> toggleReaction({
    required String roomId,
    required String messageId,
    required String emoji,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final messageRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId);

    final snapshot = await messageRef.get();
    if (!snapshot.exists) return;

    final reactionsRaw = snapshot.data()?['reactions'] as Map? ?? {};
    final reactions = reactionsRaw.map(
      (key, value) => MapEntry(
        key.toString(),
        List<String>.from(value is List ? value : []),
      ),
    );

    final normalizedEmoji = emoji == '❤' ? '\u{2764}\u{FE0F}' : emoji;
    final usersForEmoji = List<String>.from(reactions[normalizedEmoji] ?? []);
    if (usersForEmoji.contains(user.id)) {
      usersForEmoji.remove(user.id);
      if (usersForEmoji.isEmpty) {
        reactions.remove(normalizedEmoji);
      } else {
        reactions[normalizedEmoji] = usersForEmoji;
      }
    } else {
      // Single reaction per user: remove user from all existing reactions
      for (final otherEmoji in reactions.keys.toList()) {
        final list = List<String>.from(reactions[otherEmoji] ?? []);
        if (list.remove(user.id)) {
          if (list.isEmpty) {
            reactions.remove(otherEmoji);
          } else {
            reactions[otherEmoji] = list;
          }
        }
      }
      usersForEmoji.add(user.id);
      reactions[normalizedEmoji] = usersForEmoji;
    }

    await messageRef.update({'reactions': reactions});
  }

  /// Edit a sent text message
  Future<void> editMessage({
    required String roomId,
    required String messageId,
    required String newText,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null || newText.trim().isEmpty) return;

    final messageRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId);

    await messageRef.update({
      'text': newText.trim(),
      'isEdited': true,
      'editedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Pin a message in the chat room (supports multiple pins)
  Future<void> pinMessage({
    required String roomId,
    required String messageId,
    required String text,
    String? senderName,
  }) async {
    final roomRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId);
    await roomRef.update({
      'pinnedMessageId': messageId,
      'pinnedMessageIds': FieldValue.arrayUnion([messageId]),
      'pinnedMessageText': text,
      'pinnedMessageSenderName': senderName,
    });

    final messageRef = roomRef.collection('messages').doc(messageId);
    await messageRef.update({'isPinned': true});
  }

  /// Unpin a specific message by ID
  Future<void> unpinMessageById({
    required String roomId,
    required String messageId,
  }) async {
    final roomRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId);
    final snapshot = await roomRef.get();
    final data = snapshot.data() ?? {};
    final currentList = List<String>.from(data['pinnedMessageIds'] ?? []);
    currentList.remove(messageId);

    final nextPinnedId = currentList.isNotEmpty ? currentList.last : null;

    await roomRef.update({
      'pinnedMessageIds': FieldValue.arrayRemove([messageId]),
      'pinnedMessageId': nextPinnedId,
    });

    final messageRef = roomRef.collection('messages').doc(messageId);
    await messageRef.update({'isPinned': false});
  }

  /// Unpin all pinned messages in the room
  Future<void> unpinMessage({required String roomId}) async {
    final roomRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId);
    final snapshot = await roomRef.get();
    final data = snapshot.data() ?? {};
    final pinnedIds = List<String>.from(data['pinnedMessageIds'] ?? []);
    final oldPinnedId = data['pinnedMessageId'] as String?;

    await roomRef.update({
      'pinnedMessageId': null,
      'pinnedMessageIds': <String>[],
      'pinnedMessageText': null,
      'pinnedMessageSenderName': null,
    });

    final allIds = {...pinnedIds, ?oldPinnedId};
    for (final id in allIds) {
      await roomRef.collection('messages').doc(id).update({'isPinned': false});
    }
  }

  /// Soft-delete message for current user (hide for me).
  /// If all participants in the room have deleted this message, permanently purge it from Firestore and Firebase Storage.
  Future<void> hideMessageForUser({
    required String roomId,
    required String messageId,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final roomRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId);
    final messageRef = roomRef.collection('messages').doc(messageId);

    final roomSnap = await roomRef.get();
    final messageSnap = await messageRef.get();
    if (!messageSnap.exists) return;

    final msgData = messageSnap.data() ?? {};
    final participantIds = List<String>.from(
      roomSnap.data()?['participantIds'] ?? [],
    );
    final currentDeleted = List<String>.from(
      msgData['deletedForUserIds'] ?? [],
    );
    final updatedDeleted = {...currentDeleted, user.id}.toList();

    // Check if ALL participants in the room have deleted this message
    final allParticipantsDeleted =
        participantIds.isNotEmpty &&
        participantIds.every((id) => updatedDeleted.contains(id));

    if (allParticipantsDeleted) {
      // 1. Collect all associated storage files
      final storageUrls = <String>{};
      final img = msgData['imageUrl'] as String?;
      final vid = msgData['videoUrl'] as String?;
      final thumb = msgData['videoThumbnailUrl'] as String?;
      final aud = msgData['audioUrl'] as String?;
      final mediaList =
          (msgData['mediaUrls'] as List<dynamic>?)?.map((e) => e.toString()) ??
          [];

      if (img != null && img.isNotEmpty) storageUrls.add(img);
      if (vid != null && vid.isNotEmpty) storageUrls.add(vid);
      if (thumb != null && thumb.isNotEmpty) storageUrls.add(thumb);
      if (aud != null && aud.isNotEmpty) storageUrls.add(aud);
      for (final m in mediaList) {
        if (m.isNotEmpty) storageUrls.add(m);
      }

      if (storageUrls.isNotEmpty) {
        unawaited(
          _ref.read(storageServiceProvider).deleteFiles(storageUrls.toList()),
        );
      }

      // 2. Permanently delete from Firestore
      await messageRef.delete();
      return;
    }

    await messageRef.update({
      'deletedForUserIds': FieldValue.arrayUnion([user.id]),
    });
  }

  /// Unsend message (delete for everyone and purge server media)
  Future<void> unsendMessage({
    required String roomId,
    required String messageId,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final roomRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId);
    final messageRef = roomRef.collection('messages').doc(messageId);

    final msgSnap = await messageRef.get();
    if (msgSnap.exists) {
      final msgData = msgSnap.data() ?? {};
      final storageUrls = <String>{};
      final img = msgData['imageUrl'] as String?;
      final vid = msgData['videoUrl'] as String?;
      final thumb = msgData['videoThumbnailUrl'] as String?;
      final aud = msgData['audioUrl'] as String?;
      final mediaList =
          (msgData['mediaUrls'] as List<dynamic>?)?.map((e) => e.toString()) ??
          [];

      if (img != null && img.isNotEmpty) storageUrls.add(img);
      if (vid != null && vid.isNotEmpty) storageUrls.add(vid);
      if (thumb != null && thumb.isNotEmpty) storageUrls.add(thumb);
      if (aud != null && aud.isNotEmpty) storageUrls.add(aud);
      for (final m in mediaList) {
        if (m.isNotEmpty) storageUrls.add(m);
      }

      if (storageUrls.isNotEmpty) {
        unawaited(
          _ref.read(storageServiceProvider).deleteFiles(storageUrls.toList()),
        );
      }
    }

    await messageRef.delete();

    // Check if pinned message was deleted
    final roomSnap = await roomRef.get();
    if (roomSnap.data()?['pinnedMessageId'] == messageId) {
      await roomRef.update({
        'pinnedMessageId': null,
        'pinnedMessageText': null,
        'pinnedMessageSenderName': null,
      });
    }

    final latest = await roomRef
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .limit(1)
        .get();

    if (latest.docs.isEmpty) {
      await roomRef.update({
        'lastMessage': null,
        'lastMessageTime': FieldValue.serverTimestamp(),
      });
      return;
    }

    final data = latest.docs.first.data();
    final dType = data['type'] as String?;
    final dText = (data['text'] as String?)?.trim();
    String formattedLast = '';
    if (dText != null && dText.isNotEmpty) {
      if (dType == 'image') {
        formattedLast = '📷 $dText';
      } else if (dType == 'video') {
        formattedLast = '🎥 $dText';
      } else if (dType == 'media_group') {
        formattedLast = '🖼️ $dText';
      } else {
        formattedLast = dText;
      }
    } else {
      switch (dType) {
        case 'image':
          formattedLast = '📷 Photo';
          break;
        case 'sticker':
          formattedLast = '🏷️ Sticker';
          break;
        case 'gif':
          formattedLast = '👾 GIF';
          break;
        case 'media_group':
          formattedLast = '🖼️ Medias';
          break;
        case 'video':
          formattedLast = '🎥 Video';
          break;
        case 'voice':
          formattedLast = '🎤 Voice note';
          break;
        case 'recipe':
          formattedLast = '🍳 Recipe: ${data['recipeTitle'] ?? 'Recipe'}';
          break;
        case 'location':
          formattedLast =
              '📍 Location: ${data['locationName'] ?? 'Shared Location'}';
          break;
        case 'poll':
          formattedLast = '📊 Poll: ${data['pollQuestion'] ?? 'Poll'}';
          break;
        case 'checklist':
          formattedLast =
              '📝 Checklist: ${data['checklistTitle'] ?? 'Checklist'}';
          break;
        case 'shopping_list':
          formattedLast =
              '🛒 List: ${data['shoppingListTitle'] ?? 'Shopping List'}';
          break;
        case 'pantry_item':
          formattedLast =
              '🥕 Pantry: ${data['pantryItemName'] ?? 'Pantry Item'}';
          break;
        case 'video_post':
          formattedLast = '🎬 Bite: ${data['videoPostTitle'] ?? 'Bite'}';
          break;
        case 'history_item':
          formattedLast = '📜 ${data['historyTitle'] ?? 'History'}';
          break;
        default:
          formattedLast = dText ?? '';
      }
    }
    await roomRef.update({
      'lastMessage': formattedLast,
      'lastMessageTime': data['timestamp'] ?? FieldValue.serverTimestamp(),
      'lastMessageSenderId': data['senderId'],
      'lastMessageSenderName': data['replyToSenderName'],
    });
  }

  /// Calling Methods
  Future<String> initiateCall({
    required String roomId,
    required String receiverId,
    required String receiverName,
    String? receiverAvatarUrl,
    required CallType type,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) throw Exception('Not authenticated');

    final docRef = FirebaseFirestore.instance.collection('call_sessions').doc();
    try {
      await docRef.set({
        'roomId': roomId,
        'callerId': user.id,
        'callerName': user.displayName.isNotEmpty
            ? user.displayName
            : user.username,
        'callerAvatarUrl': user.avatarUrl,
        'receiverId': receiverId,
        'receiverName': receiverName,
        'receiverAvatarUrl': receiverAvatarUrl,
        'type': type == CallType.video ? 'video' : 'audio',
        'status': 'calling',
        'createdAt': FieldValue.serverTimestamp(),
        'durationSeconds': 0,
        'isGroupCall': false,
        'participantIds': [user.id, receiverId],
        'activeParticipantIds': [user.id],
      });

      return docRef.id;
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'call_sessions',
        error: e,
        operation: 'startCall',
        path: 'call_sessions/${docRef.id}',
        stackTrace: st,
      );
      rethrow;
    }
  }

  /// Initiate a group audio or video call
  Future<String> initiateGroupCall({
    required String roomId,
    required CallType type,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) throw Exception('Not authenticated');

    final roomRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId);
    final roomSnap = await roomRef.get();
    if (!roomSnap.exists) throw Exception('Chat room not found');

    final roomData = roomSnap.data()!;
    final participantIds = List<String>.from(
      roomData['participantIds'] ?? [user.id],
    );
    final groupName = roomData['groupName'] as String? ?? 'Group Call';
    final groupAvatarUrl = roomData['groupAvatarUrl'] as String?;

    final callDoc = FirebaseFirestore.instance
        .collection('call_sessions')
        .doc();
    final callerName = user.displayName.isNotEmpty
        ? user.displayName
        : user.username;

    try {
      await callDoc.set({
        'roomId': roomId,
        'callerId': user.id,
        'callerName': callerName,
        'callerAvatarUrl': user.avatarUrl,
        'receiverId': '',
        'receiverName': groupName,
        'receiverAvatarUrl': groupAvatarUrl,
        'isGroupCall': true,
        'groupName': groupName,
        'groupAvatarUrl': groupAvatarUrl,
        'participantIds': participantIds,
        'activeParticipantIds': [user.id],
        'type': type == CallType.video ? 'video' : 'audio',
        'status': 'calling',
        'createdAt': FieldValue.serverTimestamp(),
        'durationSeconds': 0,
      });

      await roomRef.update({'activeCallId': callDoc.id});

      final callTypeStr = type == CallType.video ? 'video' : 'audio';
      final systemText = '$callerName started a group $callTypeStr call';
      await roomRef.collection('messages').add({
        'senderId': user.id,
        'text': systemText,
        'type': 'system',
        'isSystemMessage': true,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': true,
      });

      await roomRef.update({
        'lastMessage': systemText,
        'lastMessageTime': FieldValue.serverTimestamp(),
      });

      return callDoc.id;
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'call_sessions',
        error: e,
        operation: 'initiateGroupCall',
        path: 'call_sessions/${callDoc.id}',
        stackTrace: st,
      );
      rethrow;
    }
  }

  /// Join an existing active group call
  Future<void> joinGroupCall({
    required String callId,
    required String roomId,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final callRef = FirebaseFirestore.instance
        .collection('call_sessions')
        .doc(callId);
    try {
      await callRef.update({
        'activeParticipantIds': FieldValue.arrayUnion([user.id]),
        'status': 'connected',
        'connectedAt': FieldValue.serverTimestamp(),
      });
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'call_sessions',
        error: e,
        operation: 'joinGroupCall',
        path: 'call_sessions/$callId',
        stackTrace: st,
      );
      rethrow;
    }
  }

  /// Leave an active group call. If no active participants remain, end call and clear activeCallId.
  Future<void> leaveGroupCall({
    required String callId,
    required String roomId,
    int durationSeconds = 0,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final callRef = FirebaseFirestore.instance
        .collection('call_sessions')
        .doc(callId);
    try {
      final callSnap = await callRef.get();
      if (!callSnap.exists) return;

      final data = callSnap.data()!;
      final activeParticipants = List<String>.from(
        data['activeParticipantIds'] ?? [],
      );
      activeParticipants.remove(user.id);

      final roomRef = FirebaseFirestore.instance
          .collection('chat_rooms')
          .doc(roomId);

      if (activeParticipants.isEmpty) {
        await callRef.update({
          'activeParticipantIds': [],
          'status': 'ended',
          'endedAt': FieldValue.serverTimestamp(),
          'durationSeconds': durationSeconds,
        });

        await roomRef.update({'activeCallId': null});

        final minutes = (durationSeconds ~/ 60).toString().padLeft(2, '0');
        final seconds = (durationSeconds % 60).toString().padLeft(2, '0');
        final formattedDuration = '$minutes:$seconds';

        await roomRef.collection('messages').add({
          'senderId': user.id,
          'text': 'Group call ended · Duration: $formattedDuration',
          'type': 'system',
          'isSystemMessage': true,
          'timestamp': FieldValue.serverTimestamp(),
          'isRead': true,
        });

        await roomRef.update({
          'lastMessage': 'Group call ended · Duration: $formattedDuration',
          'lastMessageTime': FieldValue.serverTimestamp(),
        });
      } else {
        await callRef.update({
          'activeParticipantIds': FieldValue.arrayRemove([user.id]),
        });
      }
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'call_sessions',
        error: e,
        operation: 'leaveGroupCall',
        path: 'call_sessions/$callId',
        stackTrace: st,
      );
      rethrow;
    }
  }

  Future<void> answerCall(String callId) async {
    final user = _ref.read(authStateProvider).value;
    final callRef = FirebaseFirestore.instance
        .collection('call_sessions')
        .doc(callId);
    await callRef.update({
      'status': 'connected',
      'connectedAt': FieldValue.serverTimestamp(),
      if (user != null)
        'activeParticipantIds': FieldValue.arrayUnion([user.id]),
    });
  }

  Future<void> endCall(
    String callId, {
    int durationSeconds = 0,
    String? roomId,
  }) async {
    final user = _ref.read(authStateProvider).value;
    final callRef = FirebaseFirestore.instance
        .collection('call_sessions')
        .doc(callId);

    DocumentSnapshot<Map<String, dynamic>>? callSnap;
    try {
      callSnap = await callRef.get();
    } catch (_) {}

    await callRef.update({
      'status': 'ended',
      'endedAt': FieldValue.serverTimestamp(),
      'durationSeconds': durationSeconds,
    });

    final targetRoomId = roomId ?? callSnap?.data()?['roomId']?.toString();
    if (targetRoomId != null && targetRoomId.isNotEmpty && user != null) {
      final callData = callSnap?.data();
      final callType = callData?['type']?.toString() ?? 'audio';
      final isMissed = durationSeconds == 0;
      final callStatus = isMissed ? 'missed' : 'ended';

      final roomRef = FirebaseFirestore.instance
          .collection('chat_rooms')
          .doc(targetRoomId);

      final minutes = (durationSeconds ~/ 60).toString().padLeft(2, '0');
      final seconds = (durationSeconds % 60).toString().padLeft(2, '0');
      final durationStr = '$minutes:$seconds';
      final callLabel = callType == 'video' ? 'Video call' : 'Audio call';
      final summaryText = isMissed
          ? 'Missed $callLabel'
          : '$callLabel ended · $durationStr';

      try {
        await roomRef.collection('messages').add({
          'senderId': user.id,
          'text': summaryText,
          'type': 'call',
          'callId': callId,
          'callType': callType,
          'callStatus': callStatus,
          'callDurationSeconds': durationSeconds,
          'timestamp': FieldValue.serverTimestamp(),
          'isRead': false,
        });

        await roomRef.update({
          'lastMessage': summaryText,
          'lastMessageTime': FieldValue.serverTimestamp(),
          'lastMessageSenderId': user.id,
          'activeCallId': null,
        });
      } catch (e) {
        debugPrint('[ChatController] endCall record message error: $e');
      }
    }
  }

  Future<void> declineCall(String callId, {String? roomId}) async {
    final user = _ref.read(authStateProvider).value;
    final callRef = FirebaseFirestore.instance
        .collection('call_sessions')
        .doc(callId);

    DocumentSnapshot<Map<String, dynamic>>? callSnap;
    try {
      callSnap = await callRef.get();
    } catch (_) {}

    await callRef.update({
      'status': 'declined',
      'endedAt': FieldValue.serverTimestamp(),
    });

    final targetRoomId = roomId ?? callSnap?.data()?['roomId']?.toString();
    if (targetRoomId != null && targetRoomId.isNotEmpty && user != null) {
      final callData = callSnap?.data();
      final callType = callData?['type']?.toString() ?? 'audio';
      final roomRef = FirebaseFirestore.instance
          .collection('chat_rooms')
          .doc(targetRoomId);

      final callLabel = callType == 'video' ? 'Video call' : 'Audio call';
      final summaryText = 'Declined $callLabel';

      try {
        await roomRef.collection('messages').add({
          'senderId': user.id,
          'text': summaryText,
          'type': 'call',
          'callId': callId,
          'callType': callType,
          'callStatus': 'declined',
          'callDurationSeconds': 0,
          'timestamp': FieldValue.serverTimestamp(),
          'isRead': false,
        });

        await roomRef.update({
          'lastMessage': summaryText,
          'lastMessageTime': FieldValue.serverTimestamp(),
          'lastMessageSenderId': user.id,
          'activeCallId': null,
        });
      } catch (e) {
        debugPrint('[ChatController] declineCall record message error: $e');
      }
    }
  }

  /// Set typing status indicator
  Future<void> setTypingStatus({
    required String roomId,
    required bool isTyping,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null || roomId.trim().isEmpty) return;

    try {
      final roomRef = FirebaseFirestore.instance
          .collection('chat_rooms')
          .doc(roomId);
      if (isTyping) {
        await roomRef.update({
          'typingUserIds': FieldValue.arrayUnion([user.id]),
        });
      } else {
        await roomRef.update({
          'typingUserIds': FieldValue.arrayRemove([user.id]),
        });
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ChatController] setTypingStatus suppressed error: $e');
      }
    }
  }

  Future<String> getOrCreateRoom(
    String otherUserId,
    String otherUserName,
  ) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) throw Exception('Not authenticated');

    final query = await FirebaseFirestore.instance
        .collection('chat_rooms')
        .where('participantIds', arrayContains: user.id)
        .get();

    for (final doc in query.docs) {
      final ids = List<String>.from(doc.data()['participantIds'] ?? []);
      if (ids.contains(otherUserId) && ids.length == 2) {
        return doc.id;
      }
    }

    // Create new room
    final docRef = FirebaseFirestore.instance.collection('chat_rooms').doc();
    await docRef.set({
      'participantIds': [user.id, otherUserId],
      'participantNames': {
        user.id: user.displayName.isNotEmpty ? user.displayName : user.username,
        otherUserId: otherUserName,
      },
      'unreadCounts': {user.id: 0, otherUserId: 0},
      'lastMessageTime': FieldValue.serverTimestamp(),
    });

    return docRef.id;
  }

  Future<void> markAsRead(String roomId) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null || roomId.trim().isEmpty) return;

    try {
      final unreadMessages = FirebaseFirestore.instance
          .collection('chat_rooms')
          .doc(roomId)
          .collection('messages')
          .where('senderId', isNotEqualTo: user.id)
          .where('isRead', isEqualTo: false);
      await _markQueryAsRead(unreadMessages);

      // Also mark notifications for this room as read
      final unreadNotifications = FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: user.id)
          .where('type', isEqualTo: 'chat')
          .where('metadata.roomId', isEqualTo: roomId)
          .where('isRead', isEqualTo: false);
      await _markQueryAsRead(unreadNotifications);

      await _commitReadUpdates([
        FirebaseFirestore.instance.collection('chat_rooms').doc(roomId),
      ], user.id);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ChatController] markAsRead error: $e');
      }
    }
  }

  /// Mark a chat room as unread for the current user
  Future<void> markAsUnread(String roomId) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null || roomId.trim().isEmpty) return;

    try {
      final roomRef = FirebaseFirestore.instance
          .collection('chat_rooms')
          .doc(roomId);
      await roomRef.update({'unreadCounts.${user.id}': 1});
    } catch (e) {
      if (kDebugMode) {
        print('Error in markAsUnread: $e');
      }
    }
  }

  Future<void> deleteMessage({
    required String roomId,
    required ChatMessage message,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    if (message.senderId == user.id) {
      await unsendMessage(roomId: roomId, messageId: message.id);
    } else {
      await hideMessageForUser(roomId: roomId, messageId: message.id);
    }
  }

  /// Delete a single message for everyone (permanently deleted from Firestore for both sides)
  Future<void> deleteMessageForEveryone({
    required String roomId,
    required String messageId,
  }) async {
    await unsendMessage(roomId: roomId, messageId: messageId);
  }

  /// Delete multiple messages for everyone (permanently deleted from Firestore in batches)
  Future<void> deleteMessagesForEveryone({
    required String roomId,
    required List<String> messageIds,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null || messageIds.isEmpty) return;

    final roomRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId);

    for (var i = 0; i < messageIds.length; i += _safeRulesBatchLimit) {
      final batch = FirebaseFirestore.instance.batch();
      final chunk = messageIds.skip(i).take(_safeRulesBatchLimit);

      for (final id in chunk) {
        final docRef = roomRef.collection('messages').doc(id);
        batch.delete(docRef);
      }
      try {
        await batch.commit();
      } catch (e) {
        if (kDebugMode) {
          print(
            'Error committing batch delete in deleteMessagesForEveryone: $e',
          );
        }
        for (final id in chunk) {
          try {
            await roomRef.collection('messages').doc(id).delete();
          } catch (_) {}
        }
      }
    }

    // Refresh lastMessage if needed
    final latest = await roomRef
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .limit(1)
        .get();

    if (latest.docs.isEmpty) {
      await roomRef.update({'lastMessage': null, 'lastMessageTime': null});
    } else {
      final data = latest.docs.first.data();
      final dType = data['type'] as String?;
      final dText = (data['text'] as String?)?.trim();
      String formattedLast = '';
      if (dText != null && dText.isNotEmpty) {
        if (dType == 'image') {
          formattedLast = '📷 $dText';
        } else if (dType == 'video') {
          formattedLast = '🎥 $dText';
        } else if (dType == 'media_group') {
          formattedLast = '🖼️ $dText';
        } else {
          formattedLast = dText;
        }
      } else {
        switch (dType) {
          case 'image':
            formattedLast = '📷 Photo';
            break;
          case 'media_group':
            formattedLast = '🖼️ Medias';
            break;
          case 'video':
            formattedLast = '🎥 Video';
            break;
          case 'voice':
            formattedLast = '🎤 Voice note';
            break;
          case 'recipe':
            formattedLast = '🍳 Recipe';
            break;
          case 'location':
            formattedLast = '📍 Location';
            break;
          case 'poll':
            formattedLast = '📊 Poll';
            break;
          case 'checklist':
            formattedLast = '📝 Checklist';
            break;
          case 'shopping_list':
            formattedLast = '🛒 Shopping List';
            break;
          case 'pantry_item':
            formattedLast = '🥕 Pantry Item';
            break;
          case 'video_post':
            formattedLast = '🎬 Bite';
            break;
          default:
            formattedLast = 'Message';
        }
      }

      await roomRef.update({
        'lastMessage': formattedLast,
        'lastMessageTime': data['timestamp'],
        'lastMessageSenderId': data['senderId'],
        'lastMessageSenderName': data['replyToSenderName'],
      });
    }
  }

  /// Delete multiple messages for current user only
  Future<void> deleteMessagesForMe({
    required String roomId,
    required List<String> messageIds,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null || messageIds.isEmpty) return;

    final roomRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId);

    for (var i = 0; i < messageIds.length; i += _chatBatchWriteLimit) {
      final batch = FirebaseFirestore.instance.batch();
      final chunk = messageIds.skip(i).take(_chatBatchWriteLimit);

      for (final id in chunk) {
        final docRef = roomRef.collection('messages').doc(id);
        batch.update(docRef, {
          'deletedForUserIds': FieldValue.arrayUnion([user.id]),
        });
      }
      await batch.commit();
    }
  }

  Future<void> sendRecipe({
    required String roomId,
    required Recipe recipe,
  }) async {
    await sendMessage(
      roomId: roomId,
      text: 'Shared a recipe: ${recipe.title}',
      type: 'recipe',
      recipeId: recipe.id,
      recipeTitle: recipe.title,
      imageUrl:
          recipe.mainImageUrl ??
          (recipe.imageUrls.isNotEmpty ? recipe.imageUrls.first : null),
    );
  }

  Future<void> toggleSharingRestriction({
    required String roomId,
    required bool isSharingRestricted,
  }) async {
    await FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId)
        .update({'isSharingRestricted': isSharingRestricted});
  }
}

final chatControllerProvider = Provider((ref) => ChatController(ref));

Future<void> _markQueryAsRead(Query<Map<String, dynamic>> query) async {
  var snapshot = await query.limit(_chatReadPageLimit).get();
  while (snapshot.docs.isNotEmpty) {
    await _commitReadUpdates(
      snapshot.docs.map((doc) => doc.reference).toList(),
      '',
    );
    if (snapshot.docs.length < _chatReadPageLimit) return;
    snapshot = await query.limit(_chatReadPageLimit).get();
  }
}

Future<void> _commitReadUpdates(
  List<DocumentReference<Map<String, dynamic>>> refs,
  String userId,
) async {
  for (var i = 0; i < refs.length; i += _chatBatchWriteLimit) {
    final batch = FirebaseFirestore.instance.batch();
    for (final ref in refs.skip(i).take(_chatBatchWriteLimit)) {
      if (ref.parent.id == 'chat_rooms') {
        batch.update(ref, {'unreadCounts.$userId': 0});
      } else {
        batch.update(ref, {'isRead': true});
      }
    }
    await batch.commit();
  }
}

class ChatSearchResult {
  const ChatSearchResult({
    required this.roomId,
    required this.messageId,
    required this.otherParticipantId,
    required this.otherParticipantName,
    required this.preview,
    required this.timestamp,
  });

  final String roomId;
  final String messageId;
  final String otherParticipantId;
  final String otherParticipantName;
  final String preview;
  final DateTime timestamp;
}
