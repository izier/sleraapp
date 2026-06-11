import 'package:bumbu/app/router/route_names.dart';
import 'package:bumbu/features/activity/domain/entities/user_notification.dart';
import 'package:bumbu/features/activity/domain/services/notification_navigation_target.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('chat notifications include room and target message context', () {
    final target = notificationNavigationTarget(
      type: NotificationType.chat,
      metadata: const {
        'roomId': 'room-1',
        'senderName': 'Ayu',
        'senderId': 'user-2',
        'messageId': 'message-3',
      },
    );

    expect(target?.location, RouteNames.chatRoom);
    expect(target?.replace, isFalse);
    expect(target?.extra['roomId'], 'room-1');
    expect(target?.extra['otherParticipantName'], 'Ayu');
    expect(target?.extra['otherParticipantId'], 'user-2');
    expect(target?.extra['targetMessageId'], 'message-3');
  });

  test('pantry notifications carry pantry target context', () {
    final target = notificationNavigationTarget(
      type: NotificationType.pantry,
      metadata: const {'pantryLineId': 'line-1'},
    );

    expect(target?.location, RouteNames.pantry);
    expect(target?.replace, isTrue);
    expect(target?.extra['targetPantryLineId'], 'line-1');
  });

  test('shopping notifications carry shopping target context', () {
    final target = notificationNavigationTarget(
      type: NotificationType.system,
      metadata: const {'shoppingListId': 'list-1', 'shoppingItemId': 'item-2'},
    );

    expect(target?.location, RouteNames.shopping);
    expect(target?.replace, isTrue);
    expect(target?.extra['targetShoppingListId'], 'list-1');
    expect(target?.extra['targetShoppingItemId'], 'item-2');
  });

  test('history notifications open activity history with target context', () {
    final target = notificationNavigationTarget(
      type: NotificationType.system,
      metadata: const {'historyId': 'history-1'},
    );

    expect(target?.location, '${RouteNames.activity}?tab=history');
    expect(target?.replace, isTrue);
    expect(target?.extra['targetHistoryId'], 'history-1');
  });

  test('plan notifications open activity plan tab with target context', () {
    final target = notificationNavigationTarget(
      type: NotificationType.system,
      metadata: const {'planId': 'plan-1'},
    );

    expect(target?.location, '${RouteNames.activity}?tab=plan');
    expect(target?.replace, isTrue);
    expect(target?.extra['targetPlanId'], 'plan-1');
  });

  test('recipe notifications include comment and reply target context', () {
    final target = notificationNavigationTarget(
      type: NotificationType.alert,
      metadata: const {
        'recipeId': 'recipe-1',
        'commentId': 'comment-2',
        'replyId': 'reply-3',
      },
    );

    expect(target?.location, RouteNames.recipeDetailPath('recipe-1'));
    expect(target?.extra['targetCommentId'], 'comment-2');
    expect(target?.extra['targetReplyId'], 'reply-3');
  });

  test('cooking notifications carry recipe and timer context', () {
    final target = notificationNavigationTarget(
      type: NotificationType.cooking,
      metadata: const {'recipeId': 'recipe-1', 'timerId': 'timer-2'},
    );

    expect(target?.location, RouteNames.cooking);
    expect(target?.extra['recipeId'], 'recipe-1');
    expect(target?.extra['targetTimerId'], 'timer-2');
  });

  test('metadata type parser falls back to system for unknown types', () {
    expect(
      notificationTypeFromMetadata(const {'type': 'chat'}),
      NotificationType.chat,
    );
    expect(
      notificationTypeFromMetadata(const {'type': 'unknown'}),
      NotificationType.system,
    );
  });
}
