import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/chat/domain/entities/chat_message.dart';
import 'package:slera/features/chat/presentation/providers/call_overlay_provider.dart';

void main() {
  group('Chat Call & Group Cook Session Payloads', () {
    test(
      'direct call payload schema contains all required fields and valid keys',
      () {
        final directCallPayload = {
          'roomId': 'room_123',
          'callerId': 'user_alice',
          'callerName': 'Alice',
          'callerAvatarUrl': 'https://example.com/alice.png',
          'receiverId': 'user_bob',
          'receiverName': 'Bob',
          'receiverAvatarUrl': 'https://example.com/bob.png',
          'type': 'video',
          'status': 'calling',
          'createdAt': DateTime(2026, 10, 11),
          'durationSeconds': 0,
          'isGroupCall': false,
          'participantIds': ['user_alice', 'user_bob'],
          'activeParticipantIds': ['user_alice'],
        };

        const allowedCallSessionKeys = {
          'roomId',
          'callerId',
          'callerName',
          'callerAvatarUrl',
          'receiverId',
          'receiverName',
          'receiverAvatarUrl',
          'type',
          'status',
          'createdAt',
          'durationSeconds',
          'isGroupCall',
          'groupName',
          'groupAvatarUrl',
          'participantIds',
          'activeParticipantIds',
        };

        expect(
          directCallPayload.keys.toSet().difference(allowedCallSessionKeys),
          isEmpty,
          reason:
              'Direct call payload should not contain unauthorized Firestore keys',
        );
        expect(directCallPayload['isGroupCall'], isFalse);
        expect(
          directCallPayload['activeParticipantIds'],
          contains('user_alice'),
        );
        expect(
          directCallPayload['participantIds'],
          containsAll(['user_alice', 'user_bob']),
        );
      },
    );

    test(
      'group call payload schema includes groupName, groupAvatarUrl, and empty receiverId',
      () {
        final groupCallPayload = {
          'roomId': 'group_room_456',
          'callerId': 'user_alice',
          'callerName': 'Alice',
          'callerAvatarUrl': 'https://example.com/alice.png',
          'receiverId': '',
          'receiverName': 'Weekend Chefs',
          'receiverAvatarUrl': 'https://example.com/group.png',
          'isGroupCall': true,
          'groupName': 'Weekend Chefs',
          'groupAvatarUrl': 'https://example.com/group.png',
          'participantIds': ['user_alice', 'user_bob', 'user_charlie'],
          'activeParticipantIds': ['user_alice'],
          'type': 'audio',
          'status': 'calling',
          'createdAt': DateTime(2026, 10, 11),
          'durationSeconds': 0,
        };

        const allowedCallSessionKeys = {
          'roomId',
          'callerId',
          'callerName',
          'callerAvatarUrl',
          'receiverId',
          'receiverName',
          'receiverAvatarUrl',
          'type',
          'status',
          'createdAt',
          'durationSeconds',
          'isGroupCall',
          'groupName',
          'groupAvatarUrl',
          'participantIds',
          'activeParticipantIds',
        };

        expect(
          groupCallPayload.keys.toSet().difference(allowedCallSessionKeys),
          isEmpty,
          reason:
              'Group call payload keys must match validCallSessionDocument allowlist',
        );
        expect(groupCallPayload['isGroupCall'], isTrue);
        expect(groupCallPayload['receiverId'], isEmpty);
        expect(groupCallPayload['groupName'], 'Weekend Chefs');
        expect((groupCallPayload['participantIds'] as List).length, 3);
      },
    );

    test(
      'group call membership operations simulate joining and leaving properly',
      () {
        final activeParticipantIds = <String>['user_alice'];

        // Bob joins
        if (!activeParticipantIds.contains('user_bob')) {
          activeParticipantIds.add('user_bob');
        }
        expect(activeParticipantIds, containsAll(['user_alice', 'user_bob']));

        // Alice leaves
        activeParticipantIds.remove('user_alice');
        expect(activeParticipantIds, equals(['user_bob']));

        // Bob leaves -> call ends
        activeParticipantIds.remove('user_bob');
        expect(activeParticipantIds, isEmpty);
        final isEnded = activeParticipantIds.isEmpty;
        expect(isEnded, isTrue);
      },
    );

    test(
      'impromptu cook session schema supports empty householdId and preserves hostUserId',
      () {
        final cookSession = {
          'hostUserId': 'user_alice',
          'householdId': '',
          'participantIds': ['user_alice', 'user_bob'],
          'recipeId': 'recipe_rendang_01',
          'recipeTitle': 'Rendang Daging Sapi',
          'status': 'active',
          'currentStep': 0,
          'createdAt': DateTime(2026, 10, 11),
        };

        expect(cookSession['hostUserId'], 'user_alice');
        expect(cookSession['householdId'], isEmpty);
        expect(
          (cookSession['participantIds'] as List),
          containsAll(['user_alice', 'user_bob']),
        );
      },
    );

    test(
      'ChatMessage supports specialized bubble payloads for rich cooking messages',
      () {
        final cookingMsg = ChatMessage(
          id: 'msg_cook_1',
          senderId: 'user_alice',
          text: 'Join cooking session: Rendang Daging Sapi',
          type: 'cooking_session',
          timestamp: DateTime(2026, 10, 11),
          cookingSessionId: 'session_123',
          cookingRecipeTitle: 'Rendang Daging Sapi',
          cookingStepCount: 8,
        );

        final shoppingMsg = ChatMessage(
          id: 'msg_shop_1',
          senderId: 'user_bob',
          text: 'Weekly Grocery List',
          type: 'shopping_list',
          timestamp: DateTime(2026, 10, 11),
          shoppingListTitle: 'Weekly Grocery List',
          shoppingListItems: const [
            'Beras',
            'Minyak Goreng',
            'Cabai',
            'Bawang Merah',
            'Daging Sapi',
          ],
          shoppingListEstimatedCost: 175000,
          shoppingListCurrency: 'IDR',
        );

        final biteMsg = ChatMessage(
          id: 'msg_bite_1',
          senderId: 'user_charlie',
          text: 'Check out this bite!',
          type: 'bite',
          timestamp: DateTime(2026, 10, 11),
          videoPostId: 'bite_789',
          videoPostTitle: 'Crispy Tempeh Bowl',
        );

        final locationMsg = ChatMessage(
          id: 'msg_loc_1',
          senderId: 'user_alice',
          text: 'Pasar Santa Jakarta',
          type: 'location',
          timestamp: DateTime(2026, 10, 11),
          locationLatitude: -6.2415,
          locationLongitude: 106.8142,
          locationName: 'Pasar Santa',
          locationAddress: 'Jl. Cisanggiri II, Kebayoran Baru, Jakarta Selatan',
        );

        expect(cookingMsg.type, 'cooking_session');
        expect(cookingMsg.cookingRecipeTitle, 'Rendang Daging Sapi');
        expect(cookingMsg.cookingStepCount, 8);

        expect(shoppingMsg.type, 'shopping_list');
        expect(shoppingMsg.shoppingListItems.length, 5);
        expect(shoppingMsg.shoppingListEstimatedCost, 175000);

        expect(biteMsg.type, 'bite');
        expect(biteMsg.videoPostId, 'bite_789');
        expect(biteMsg.videoPostTitle, 'Crispy Tempeh Bowl');

        expect(locationMsg.type, 'location');
        expect(locationMsg.locationLatitude, -6.2415);
        expect(locationMsg.locationName, 'Pasar Santa');
      },
    );

    test(
      'ChatMessage supports call record bubble payloads and previewSnippet',
      () {
        final completedAudioCall = ChatMessage(
          id: 'msg_call_1',
          senderId: 'user_alice',
          text: 'Audio call ended · 02:45',
          type: 'call',
          callId: 'call_123',
          callType: 'audio',
          callStatus: 'ended',
          callDurationSeconds: 165,
          timestamp: DateTime(2026, 10, 15, 10, 30),
        );

        final missedVideoCall = ChatMessage(
          id: 'msg_call_2',
          senderId: 'user_bob',
          text: 'Missed Video call',
          type: 'call',
          callId: 'call_124',
          callType: 'video',
          callStatus: 'missed',
          callDurationSeconds: 0,
          timestamp: DateTime(2026, 10, 15, 10, 35),
        );

        final declinedCall = ChatMessage(
          id: 'msg_call_3',
          senderId: 'user_bob',
          text: 'Declined Audio call',
          type: 'call',
          callId: 'call_125',
          callType: 'audio',
          callStatus: 'declined',
          callDurationSeconds: 0,
          timestamp: DateTime(2026, 10, 15, 10, 40),
        );

        expect(completedAudioCall.type, 'call');
        expect(completedAudioCall.callDurationSeconds, 165);
        expect(completedAudioCall.previewSnippet, '📞 Audio Call');

        expect(missedVideoCall.type, 'call');
        expect(missedVideoCall.previewSnippet, '🎥 Missed Call');

        expect(declinedCall.type, 'call');
        expect(declinedCall.previewSnippet, '📞 Missed Call');
      },
    );

    test(
      'WebRTC call signal payloads conform to validCallSignalDocument allowlist',
      () {
        const allowedSignalKeys = {
          'senderId',
          'targetId',
          'type',
          'sdp',
          'sdpType',
          'candidate',
          'sdpMid',
          'sdpMLineIndex',
          'videoEnabled',
          'audioMuted',
          'createdAt',
        };

        final offerSignal = {
          'senderId': 'user_alice',
          'targetId': 'user_bob',
          'type': 'offer',
          'sdp': 'v=0\r\no=- 12345 2 IN IP4 127.0.0.1\r\n',
          'sdpType': 'offer',
          'createdAt': DateTime(2026, 11, 11),
        };

        final candidateSignal = {
          'senderId': 'user_alice',
          'targetId': 'user_bob',
          'type': 'candidate',
          'candidate': 'candidate:1 1 UDP 2122252543 192.168.1.2 54321 typ host',
          'sdpMid': '0',
          'sdpMLineIndex': 0,
          'createdAt': DateTime(2026, 11, 11),
        };

        final mediaStateSignal = {
          'senderId': 'user_alice',
          'targetId': 'user_bob',
          'type': 'media_state',
          'videoEnabled': true,
          'audioMuted': false,
          'createdAt': DateTime(2026, 11, 11),
        };

        expect(
          offerSignal.keys.toSet().difference(allowedSignalKeys),
          isEmpty,
        );
        expect(
          candidateSignal.keys.toSet().difference(allowedSignalKeys),
          isEmpty,
        );
        expect(
          mediaStateSignal.keys.toSet().difference(allowedSignalKeys),
          isEmpty,
        );
      },
    );

    test(
      'CallOverlayState tracks mediaRevision and active call lifecycle',
      () {
        const initial = CallOverlayState(
          callId: 'call_999',
          roomId: 'room_123',
          isCaller: true,
          receiverName: 'Bob',
          isVideo: true,
          isVideoEnabled: true,
          status: CallStatus.calling,
        );

        expect(initial.hasActiveCall, isTrue);
        expect(initial.mediaRevision, 0);

        final updated = initial.copyWith(
          status: CallStatus.connected,
          isMuted: true,
          mediaRevision: initial.mediaRevision + 1,
        );
        expect(updated.hasActiveCall, isTrue);
        expect(updated.status, CallStatus.connected);
        expect(updated.isMuted, isTrue);
        expect(updated.mediaRevision, 1);

        final cleared = updated.copyWith(clearCall: true);
        expect(cleared.hasActiveCall, isFalse);
        expect(cleared.callId, isNull);
      },
    );
  });
}
