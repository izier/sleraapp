import '../../../plates/domain/entities/plate_post.dart';
import '../../../recipe/domain/entities/recipe.dart';

/// Unified item rendered inside Home's mixed feed (Recipes + Posts).
sealed class HomeFeedItem {
  const HomeFeedItem();

  String get itemKey;
  DateTime get createdAt;
  String get authorId;
}

final class HomeFeedRecipe extends HomeFeedItem {
  const HomeFeedRecipe(this.recipe);

  final Recipe recipe;

  @override
  String get itemKey => 'recipe_${recipe.id}';

  @override
  DateTime get createdAt => recipe.createdAt;

  @override
  String get authorId => recipe.authorId;
}

final class HomeFeedPost extends HomeFeedItem {
  const HomeFeedPost(this.post);

  final PlatePost post;

  @override
  String get itemKey => 'post_${post.id}';

  @override
  DateTime get createdAt => post.createdAt;

  @override
  String get authorId => post.userId;
}
