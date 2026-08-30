import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../../services/firebase/storage_service.dart';
import '../../domain/entities/chat_message.dart';

const _chatBatchWriteLimit = 450;
const _chatReadPageLimit = 400;
const _chatSearchRoomLimit = 20;
const _chatSearchMessageLimit = 50;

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
              final deletedFor = List<String>.from(data['deletedForUsers'] ?? []);
              if (deletedFor.contains(user.id)) return null;

              return ChatRoom(
                id: doc.id,
                participantIds: List<String>.from(data['participantIds'] ?? []),
                participantNames: Map<String, String>.from(
                  data['participantNames'] ?? {},
                ),
                lastMessage: data['lastMessage'],
                lastMessageTime: (data['lastMessageTime'] as Timestamp?)?.toDate(),
                isHouseholdRoom: data['isHouseholdRoom'] == true,
                unreadCounts: (data['unreadCounts'] as Map? ?? {}).map(
                  (key, value) =>
                      MapEntry(key.toString(), value is num ? value.toInt() : 0),
                ),
                isGroup: data['isGroup'] == true,
                groupName: data['groupName'],
                groupAvatarUrl: data['groupAvatarUrl'],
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
                deletedForUsers: deletedFor,
              );
            })
            .whereType<ChatRoom>()
            .toList();

        // Sort in memory: Pinned rooms first, then by lastMessageTime descending
        rooms.sort((a, b) {
          final aPinned = a.pinnedByUsers.contains(user.id);
          final bPinned = b.pinnedByUsers.contains(user.id);
          if (aPinned && !bPinned) return -1;
          if (!aPinned && bPinned) return 1;

          if (a.lastMessageTime == null && b.lastMessageTime == null) return 0;
          if (a.lastMessageTime == null) return 1;
          if (b.lastMessageTime == null) return -1;
          return b.lastMessageTime!.compareTo(a.lastMessageTime!);
        });

        return rooms;
      });
});

final optimisticMessagesProvider =
    StateProvider.family<List<ChatMessage>, String>((ref, roomId) => []);

final chatMessagesProvider = StreamProvider.autoDispose
    .family<List<ChatMessage>, String>((ref, roomId) {
      final user = ref.watch(authStateProvider).value;
      if (user == null) return Stream.value([]);

      final optimisticList = ref.watch(optimisticMessagesProvider(roomId));

      final messagesStream = FirebaseFirestore.instance
          .collection('chat_rooms')
          .doc(roomId)
          .collection('messages')
          .orderBy('timestamp', descending: true)
          .limit(100)
          .snapshots()
          .map((snapshot) {
            final remoteMessages = snapshot.docs
                .map((doc) {
                  final data = doc.data();
                  final deletedFor = List<String>.from(data['deletedForUserIds'] ?? []);
                  if (deletedFor.contains(user.id)) return null;

                  final reactionsRaw = data['reactions'] as Map? ?? {};
                  final reactions = reactionsRaw.map(
                    (key, value) => MapEntry(
                      key.toString(),
                      List<String>.from(value is List ? value : []),
                    ),
                  );

                  final voiceAmps = (data['voiceAmplitudes'] as List<dynamic>?)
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
                    audioDurationSeconds: (data['audioDurationSeconds'] as num?)?.toInt(),
                    isViewOnce: data['isViewOnce'] == true,
                    ephemeralSeconds: (data['ephemeralSeconds'] as num?)?.toInt(),
                    isOpened: data['isOpened'] == true,
                    openedByUserIds: List<String>.from(data['openedByUserIds'] ?? []),
                    deletedForUserIds: deletedFor,
                    starredByUserIds: (data['starredByUserIds'] as List<dynamic>?)
                            ?.map((e) => e.toString())
                            .toList() ??
                        const [],
                    pollQuestion: data['pollQuestion'],
                    pollOptions: (data['pollOptions'] as List<dynamic>?)
                            ?.map((e) => PollOption.fromMap(
                                Map<String, dynamic>.from(e as Map)))
                            .toList() ??
                        const [],
                    isAnonymousPoll: data['isAnonymousPoll'] == true,
                    allowMultipleAnswers: data['allowMultipleAnswers'] == true,
                    pollClosed: data['pollClosed'] == true,
                    cookingSessionId: data['cookingSessionId'],
                    cookingRecipeTitle: data['cookingRecipeTitle'],
                    cookingRecipeImageUrl: data['cookingRecipeImageUrl'],
                    cookingStepCount:
                        (data['cookingStepCount'] as num?)?.toInt(),
                    locationLatitude:
                        (data['locationLatitude'] as num?)?.toDouble(),
                    locationLongitude:
                        (data['locationLongitude'] as num?)?.toDouble(),
                    locationName: data['locationName'],
                    locationAddress: data['locationAddress'],
                    pantryItemName: data['pantryItemName'],
                    pantryItemAmount:
                        (data['pantryItemAmount'] as num?)?.toDouble(),
                    pantryItemUnit: data['pantryItemUnit'],
                    pantryItemLocation: data['pantryItemLocation'],
                    pantryItemExpiryDays:
                        (data['pantryItemExpiryDays'] as num?)?.toInt(),
                    shoppingListTitle: data['shoppingListTitle'],
                    shoppingListItems: (data['shoppingListItems'] as List<dynamic>?)
                            ?.map((e) => e.toString())
                            .toList() ??
                        const [],
                    shoppingListEstimatedCost:
                        (data['shoppingListEstimatedCost'] as num?)?.toDouble(),
                    shoppingListCurrency: data['shoppingListCurrency'],
                    checklistTitle: data['checklistTitle'],
                    checklistItems: (data['checklistItems'] as List<dynamic>?)
                            ?.map((e) => ChecklistItem.fromMap(
                                Map<String, dynamic>.from(e as Map)))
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
                    historyTotalCost:
                        (data['historyTotalCost'] as num?)?.toDouble(),
                    historyItems: (data['historyItems'] as List<dynamic>?)
                            ?.map((e) => e.toString())
                            .toList() ??
                        const [],
                  );
                })
                .whereType<ChatMessage>()
                .toList();

            // Filter out optimistic messages that have completed arrival
            final activeOptimistic = optimisticList.where((opt) {
              return !remoteMessages.any((rem) =>
                  rem.senderId == opt.senderId &&
                  rem.text == opt.text &&
                  rem.type == opt.type &&
                  (rem.timestamp.difference(opt.timestamp).inSeconds.abs() < 15));
            }).toList();

            return [...activeOptimistic, ...remoteMessages];
          });

      return messagesStream.handleError((e) {
        if (e is FirebaseException && e.code == 'permission-denied') {
          return const Stream.empty();
        }
        throw e;
      });
    });

/// Active Call Stream Provider
final activeCallStreamProvider = StreamProvider.autoDispose<CallSession?>((ref) {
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
        createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        connectedAt: (data['connectedAt'] as Timestamp?)?.toDate(),
        endedAt: (data['endedAt'] as Timestamp?)?.toDate(),
        durationSeconds: (data['durationSeconds'] as num?)?.toInt() ?? 0,
      );
      controller.add(session);
    } else {
      controller.add(null);
    }
  }

  sub1 = callerStream.listen(handleSnapshot);
  sub2 = receiverStream.listen(handleSnapshot);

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
          createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          connectedAt: (data['connectedAt'] as Timestamp?)?.toDate(),
          endedAt: (data['endedAt'] as Timestamp?)?.toDate(),
          durationSeconds: (data['durationSeconds'] as num?)?.toInt() ?? 0,
        );
      });
});

final incomingCallStreamProvider = StreamProvider.autoDispose<CallSession?>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(null);

  return FirebaseFirestore.instance
      .collection('call_sessions')
      .where('receiverId', isEqualTo: user.id)
      .where('status', isEqualTo: 'calling')
      .limit(1)
      .snapshots()
      .map((snap) {
        if (snap.docs.isEmpty) return null;
        final doc = snap.docs.first;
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
        );
      });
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

        final messages = await roomDoc.reference
            .collection('messages')
            .orderBy('timestamp', descending: true)
            .limit(_chatSearchMessageLimit)
            .get();

        for (final messageDoc in messages.docs) {
          final data = messageDoc.data();
          final text = data['text']?.toString() ?? '';
          final recipeTitle = data['recipeTitle']?.toString() ?? '';
          final haystack = '$text $recipeTitle'.toLowerCase();
          if (!haystack.contains(normalizedQuery)) continue;

          results.add(
            ChatSearchResult(
              roomId: roomDoc.id,
              messageId: messageDoc.id,
              otherParticipantId: otherParticipantId,
              otherParticipantName: otherParticipantName,
              preview: text.isNotEmpty
                  ? text
                  : data['type'] == 'image'
                  ? 'Photo'
                  : recipeTitle,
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
final chatSelectedMessageIdsProvider = StateProvider.autoDispose<Set<String>>((ref) => {});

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
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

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
      mediaTypes: mediaTypes ??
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
      checklistItems: checklistItems
              ?.map((m) => ChecklistItem.fromMap(m))
              .toList() ??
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

    _ref
        .read(optimisticMessagesProvider(roomId).notifier)
        .update((list) => [optimisticMsg, ...list]);

    // Add to sending state
    _ref
        .read(sendingMessageIdsProvider.notifier)
        .update((state) => {...state, tempId});

    try {
      final roomRef = FirebaseFirestore.instance
          .collection('chat_rooms')
          .doc(roomId);
      final roomSnapshot = await roomRef.get();
      final participantIds = List<String>.from(
        roomSnapshot.data()?['participantIds'] ?? [],
      );
      if (!participantIds.contains(user.id)) {
        throw StateError('not-room-participant');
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
        'mediaTypes': mediaTypes ?? (type == 'image' ? ['image'] : (type == 'video' ? ['video'] : (type == 'voice' ? ['voice'] : <String>[]))),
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
                : (text.isEmpty && type == 'image'
                    ? 'Photo'
                    : (type == 'video'
                        ? 'Video'
                        : (type == 'voice'
                            ? 'Voice message'
                            : (type == 'poll'
                                ? '📊 Poll'
                                : (type == 'checklist'
                                    ? '📝 Checklist: $checklistTitle'
                                    : (type == 'pantry_item'
                                        ? '🥕 Pantry: $pantryItemName'
                                        : (type == 'shopping_list'
                                            ? '🛒 List: $shoppingListTitle'
                                            : (type == 'video_post'
                                                ? '🎬 Bite: $videoPostTitle'
                                                : (type == 'history_item'
                                                    ? '📜 $historyTitle'
                                                    : text)))))))))),
        'lastMessageTime': FieldValue.serverTimestamp(),
        ...unreadCountUpdates,
      });
      await batch.commit();
    } finally {
      // Clean up sending & optimistic state
      _ref
          .read(optimisticMessagesProvider(roomId).notifier)
          .update((list) => list.where((m) => m.id != tempId).toList());
      _ref
          .read(sendingMessageIdsProvider.notifier)
          .update((state) => {...state}..remove(tempId));
    }
  }

  /// Mark view-once or timed ephemeral media as opened by current user
  Future<void> markMediaAsOpened({
    required String roomId,
    required String messageId,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null || roomId.trim().isEmpty || messageId.trim().isEmpty) return;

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
        .map((e) => PollOption(
              id: 'opt_${e.key + 1}',
              text: e.value.trim(),
              voterIds: const [],
              voterNames: const {},
            ).toMap())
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
      final voters = List<String>.from((map['voterIds'] as List<dynamic>?) ?? []);
      final names = Map<String, String>.from((map['voterNames'] as Map<dynamic, dynamic>?) ?? {});

      if (id == optionId) {
        if (voters.contains(user.id)) {
          voters.remove(user.id);
          names.remove(user.id);
        } else {
          voters.add(user.id);
          names[user.id] = user.displayName.isNotEmpty ? user.displayName : user.username;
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
        .map((text) => {
              'id': 'chk_${DateTime.now().millisecondsSinceEpoch}_${text.hashCode}',
              'text': text.trim(),
              'isCompleted': false,
              'completedByUserId': null,
              'completedByUserName': null,
              'completedAt': null,
            })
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
          map['completedByUserName'] =
              user.displayName.isNotEmpty ? user.displayName : user.username;
          map['completedAt'] = DateTime.now().toIso8601String();
        } else {
          map['completedByUserId'] = null;
          map['completedByUserName'] = null;
          map['completedAt'] = null;
        }
      }
      return map;
    }).toList();

    final allCompleted = updatedItems.isNotEmpty &&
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
    String? avatarUrl,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) throw Exception('Not authenticated');

    final allParticipants = {...participantIds, user.id}.toList();
    final docRef = FirebaseFirestore.instance.collection('chat_rooms').doc();

    final participantNames = <String, String>{
      user.id: user.displayName.isNotEmpty ? user.displayName : user.username,
    };

    final unreadCounts = {for (final id in allParticipants) id: 0};

    await docRef.set({
      'isGroup': true,
      'groupName': name,
      'groupAvatarUrl': avatarUrl,
      'adminUserIds': [user.id],
      'participantIds': allParticipants,
      'participantNames': participantNames,
      'unreadCounts': unreadCounts,
      'lastMessage': '${user.displayName.isNotEmpty ? user.displayName : 'Admin'} created group "$name"',
      'lastMessageTime': FieldValue.serverTimestamp(),
    });

    // Add initial system message
    await docRef.collection('messages').add({
      'senderId': user.id,
      'text': '${user.displayName.isNotEmpty ? user.displayName : 'Admin'} created group "$name"',
      'type': 'system',
      'isSystemMessage': true,
      'timestamp': FieldValue.serverTimestamp(),
      'isRead': true,
    });

    return docRef.id;
  }

  /// Leave a group chat room
  Future<void> leaveGroup({required String roomId}) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final roomRef = FirebaseFirestore.instance.collection('chat_rooms').doc(roomId);
    final snapshot = await roomRef.get();
    if (!snapshot.exists) return;

    final data = snapshot.data()!;
    final participantIds = List<String>.from(data['participantIds'] ?? []);
    final participantNames = Map<String, String>.from(data['participantNames'] ?? {});
    final userName = user.displayName.isNotEmpty ? user.displayName : user.username;

    participantIds.remove(user.id);
    participantNames.remove(user.id);

    await roomRef.update({
      'participantIds': participantIds,
      'participantNames': participantNames,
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

    final roomRef = FirebaseFirestore.instance.collection('chat_rooms').doc(roomId);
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

  /// Mute or unmute notifications for a chat room
  Future<void> toggleMuteChat({
    required String roomId,
    required bool isMuted,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final roomRef = FirebaseFirestore.instance.collection('chat_rooms').doc(roomId);
    if (isMuted) {
      await roomRef.update({
        'mutedByUsers': FieldValue.arrayUnion([user.id]),
      });
    } else {
      await roomRef.update({
        'mutedByUsers': FieldValue.arrayRemove([user.id]),
      });
    }
  }

  /// Delete a chat room for the current user (hide from list)
  Future<void> deleteChatForUser({required String roomId}) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final roomRef = FirebaseFirestore.instance.collection('chat_rooms').doc(roomId);
    await roomRef.update({
      'deletedForUsers': FieldValue.arrayUnion([user.id]),
    });
  }

  /// Clear all messages in a chat room and purge their server media
  Future<void> clearChatHistory({required String roomId}) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final roomRef = FirebaseFirestore.instance.collection('chat_rooms').doc(roomId);
    final messages = await roomRef.collection('messages').get();

    // 1. Collect all storage URLs for server cleanup
    final storageUrls = <String>{};
    for (final doc in messages.docs) {
      final data = doc.data();
      final img = data['imageUrl'] as String?;
      final vid = data['videoUrl'] as String?;
      final thumb = data['videoThumbnailUrl'] as String?;
      final aud = data['audioUrl'] as String?;
      final mediaList = (data['mediaUrls'] as List<dynamic>?)?.map((e) => e.toString()) ?? [];

      if (img != null && img.isNotEmpty) storageUrls.add(img);
      if (vid != null && vid.isNotEmpty) storageUrls.add(vid);
      if (thumb != null && thumb.isNotEmpty) storageUrls.add(thumb);
      if (aud != null && aud.isNotEmpty) storageUrls.add(aud);
      for (final m in mediaList) {
        if (m.isNotEmpty) storageUrls.add(m);
      }
    }

    if (storageUrls.isNotEmpty) {
      unawaited(_ref.read(storageServiceProvider).deleteFiles(storageUrls.toList()));
    }

    final batch = FirebaseFirestore.instance.batch();
    for (final doc in messages.docs) {
      batch.delete(doc.reference);
    }
    batch.update(roomRef, {
      'lastMessage': null,
      'lastMessageTime': FieldValue.serverTimestamp(),
      'pinnedMessageId': null,
      'pinnedMessageText': null,
      'pinnedMessageSenderName': null,
    });
    await batch.commit();
  }

  /// Completely delete a chat room, messages, and storage folder
  Future<void> deleteRoomCompletely({required String roomId}) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final roomRef = FirebaseFirestore.instance.collection('chat_rooms').doc(roomId);
    final messages = await roomRef.collection('messages').get();

    // 1. Delete all storage files and entire room storage folder
    unawaited(_ref.read(storageServiceProvider).deleteFolder('chat_rooms/$roomId'));

    final batch = FirebaseFirestore.instance.batch();
    for (final doc in messages.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(roomRef);
    await batch.commit();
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
      (key, value) => MapEntry(key.toString(), List<String>.from(value is List ? value : [])),
    );

    final usersForEmoji = List<String>.from(reactions[emoji] ?? []);
    if (usersForEmoji.contains(user.id)) {
      usersForEmoji.remove(user.id);
      if (usersForEmoji.isEmpty) {
        reactions.remove(emoji);
      } else {
        reactions[emoji] = usersForEmoji;
      }
    } else {
      usersForEmoji.add(user.id);
      reactions[emoji] = usersForEmoji;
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
    final roomRef = FirebaseFirestore.instance.collection('chat_rooms').doc(roomId);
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
    final roomRef = FirebaseFirestore.instance.collection('chat_rooms').doc(roomId);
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
    final roomRef = FirebaseFirestore.instance.collection('chat_rooms').doc(roomId);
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

    final roomRef = FirebaseFirestore.instance.collection('chat_rooms').doc(roomId);
    final messageRef = roomRef.collection('messages').doc(messageId);

    final roomSnap = await roomRef.get();
    final messageSnap = await messageRef.get();
    if (!messageSnap.exists) return;

    final msgData = messageSnap.data() ?? {};
    final participantIds = List<String>.from(roomSnap.data()?['participantIds'] ?? []);
    final currentDeleted = List<String>.from(msgData['deletedForUserIds'] ?? []);
    final updatedDeleted = {...currentDeleted, user.id}.toList();

    // Check if ALL participants in the room have deleted this message
    final allParticipantsDeleted = participantIds.isNotEmpty &&
        participantIds.every((id) => updatedDeleted.contains(id));

    if (allParticipantsDeleted) {
      // 1. Collect all associated storage files
      final storageUrls = <String>{};
      final img = msgData['imageUrl'] as String?;
      final vid = msgData['videoUrl'] as String?;
      final thumb = msgData['videoThumbnailUrl'] as String?;
      final aud = msgData['audioUrl'] as String?;
      final mediaList = (msgData['mediaUrls'] as List<dynamic>?)?.map((e) => e.toString()) ?? [];

      if (img != null && img.isNotEmpty) storageUrls.add(img);
      if (vid != null && vid.isNotEmpty) storageUrls.add(vid);
      if (thumb != null && thumb.isNotEmpty) storageUrls.add(thumb);
      if (aud != null && aud.isNotEmpty) storageUrls.add(aud);
      for (final m in mediaList) {
        if (m.isNotEmpty) storageUrls.add(m);
      }

      if (storageUrls.isNotEmpty) {
        unawaited(_ref.read(storageServiceProvider).deleteFiles(storageUrls.toList()));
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
      final mediaList = (msgData['mediaUrls'] as List<dynamic>?)?.map((e) => e.toString()) ?? [];

      if (img != null && img.isNotEmpty) storageUrls.add(img);
      if (vid != null && vid.isNotEmpty) storageUrls.add(vid);
      if (thumb != null && thumb.isNotEmpty) storageUrls.add(thumb);
      if (aud != null && aud.isNotEmpty) storageUrls.add(aud);
      for (final m in mediaList) {
        if (m.isNotEmpty) storageUrls.add(m);
      }

      if (storageUrls.isNotEmpty) {
        unawaited(_ref.read(storageServiceProvider).deleteFiles(storageUrls.toList()));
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
    await roomRef.update({
      'lastMessage': (data['text'] as String?)?.isNotEmpty == true
          ? data['text']
          : data['type'] == 'image'
          ? 'Photo'
          : '',
      'lastMessageTime': data['timestamp'] ?? FieldValue.serverTimestamp(),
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
    await docRef.set({
      'roomId': roomId,
      'callerId': user.id,
      'callerName': user.displayName.isNotEmpty ? user.displayName : user.username,
      'callerAvatarUrl': user.avatarUrl,
      'receiverId': receiverId,
      'receiverName': receiverName,
      'receiverAvatarUrl': receiverAvatarUrl,
      'type': type == CallType.video ? 'video' : 'audio',
      'status': 'calling',
      'createdAt': FieldValue.serverTimestamp(),
      'durationSeconds': 0,
    });

    return docRef.id;
  }

  Future<void> answerCall(String callId) async {
    final callRef = FirebaseFirestore.instance.collection('call_sessions').doc(callId);
    await callRef.update({
      'status': 'connected',
      'connectedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> endCall(String callId, {int durationSeconds = 0}) async {
    final callRef = FirebaseFirestore.instance.collection('call_sessions').doc(callId);
    await callRef.update({
      'status': 'ended',
      'endedAt': FieldValue.serverTimestamp(),
      'durationSeconds': durationSeconds,
    });
  }

  Future<void> declineCall(String callId) async {
    final callRef = FirebaseFirestore.instance.collection('call_sessions').doc(callId);
    await callRef.update({
      'status': 'declined',
      'endedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Set typing status indicator
  Future<void> setTypingStatus({
    required String roomId,
    required bool isTyping,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null || roomId.trim().isEmpty) return;

    try {
      final roomRef = FirebaseFirestore.instance.collection('chat_rooms').doc(roomId);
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
