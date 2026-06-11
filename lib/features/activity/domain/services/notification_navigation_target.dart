import '../../../../app/router/route_names.dart';
import '../entities/user_notification.dart';

class NotificationNavigationTarget {
  const NotificationNavigationTarget({
    required this.location,
    this.extra = const <String, dynamic>{},
    this.replace = false,
  });

  final String location;
  final Map<String, dynamic> extra;
  final bool replace;
}

NotificationNavigationTarget? notificationNavigationTarget({
  required NotificationType type,
  required Map<String, dynamic> metadata,
}) {
  final roomId =
      _stringValue(metadata, 'roomId') ??
      (type == NotificationType.chat ? _stringValue(metadata, 'id') : null);
  if (type == NotificationType.chat && roomId != null && roomId.isNotEmpty) {
    return NotificationNavigationTarget(
      location: RouteNames.chatRoom,
      extra: {
        'roomId': roomId,
        'otherParticipantName':
            _stringValue(metadata, 'otherParticipantName') ??
            _stringValue(metadata, 'senderName') ??
            _stringValue(metadata, 'name') ??
            '',
        'otherParticipantId':
            _stringValue(metadata, 'otherParticipantId') ??
            _stringValue(metadata, 'senderId'),
        'targetMessageId':
            _stringValue(metadata, 'targetMessageId') ??
            _stringValue(metadata, 'messageId'),
      },
    );
  }

  if (type == NotificationType.pantry) {
    final pantryLineId =
        _stringValue(metadata, 'pantryLineId') ??
        _stringValue(metadata, 'pantryItemId') ??
        _stringValue(metadata, 'itemId');
    return NotificationNavigationTarget(
      location: RouteNames.pantry,
      replace: true,
      extra: {'targetPantryLineId': ?pantryLineId},
    );
  }

  if (type == NotificationType.cooking) {
    final recipeId = _stringValue(metadata, 'recipeId');
    final timerId = _stringValue(metadata, 'timerId');
    return NotificationNavigationTarget(
      location: RouteNames.cooking,
      extra: {'recipeId': ?recipeId, 'targetTimerId': ?timerId},
    );
  }

  final shoppingItemId =
      _stringValue(metadata, 'shoppingItemId') ??
      _stringValue(metadata, 'shoppingListItemId');
  final shoppingListId = _stringValue(metadata, 'shoppingListId');
  if (shoppingItemId != null || shoppingListId != null) {
    return NotificationNavigationTarget(
      location: RouteNames.shopping,
      replace: true,
      extra: {
        'targetShoppingItemId': ?shoppingItemId,
        'targetShoppingListId': ?shoppingListId,
      },
    );
  }

  final historyId =
      _stringValue(metadata, 'historyId') ??
      _stringValue(metadata, 'cookingHistoryId') ??
      _stringValue(metadata, 'shoppingHistoryId') ??
      _stringValue(metadata, 'activityHistoryId');
  if (historyId != null) {
    return NotificationNavigationTarget(
      location: '${RouteNames.activity}?tab=history',
      replace: true,
      extra: {'targetHistoryId': historyId},
    );
  }

  final planId =
      _stringValue(metadata, 'planId') ?? _stringValue(metadata, 'mealPlanId');
  if (planId != null) {
    return NotificationNavigationTarget(
      location: '${RouteNames.activity}?tab=plan',
      replace: true,
      extra: {'targetPlanId': planId},
    );
  }

  final recipeId =
      _stringValue(metadata, 'recipeId') ??
      _stringValue(metadata, 'targetRecipeId') ??
      (type == NotificationType.system ? null : _stringValue(metadata, 'id'));
  if (recipeId != null && recipeId.isNotEmpty) {
    return NotificationNavigationTarget(
      location: RouteNames.recipeDetailPath(recipeId),
      extra: {
        'targetCommentId': ?_stringValue(metadata, 'commentId'),
        'targetReplyId': ?_stringValue(metadata, 'replyId'),
      },
    );
  }

  final userId =
      _stringValue(metadata, 'userId') ??
      _stringValue(metadata, 'targetUserId') ??
      _stringValue(metadata, 'senderId');
  if (userId != null && userId.isNotEmpty) {
    return NotificationNavigationTarget(
      location: RouteNames.userProfilePath(userId),
    );
  }

  return null;
}

NotificationType notificationTypeFromMetadata(Map<String, dynamic> metadata) {
  final rawType = _stringValue(metadata, 'type');
  return NotificationType.values.firstWhere(
    (type) => type.name == rawType,
    orElse: () => NotificationType.system,
  );
}

String? _stringValue(Map<String, dynamic> data, String key) {
  final value = data[key];
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}
