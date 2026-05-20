class RecipeRating {
  factory RecipeRating.fromMap(String id, Map<String, dynamic> map) {
    return RecipeRating(
      id: id,
      recipeId: map['recipeId'] ?? '',
      userId: map['userId'] ?? '',
      username: map['username'] ?? '',
      avatarUrl: map['avatarUrl'],
      rating: (map['rating'] as num?)?.toDouble() ?? 0.0,
      comment: map['comment'] ?? '',
      notes: map['notes'],
      imageUrls: (map['imageUrls'] as List?)?.cast<String>() ?? [],
      createdAt: (map['createdAt'] is DateTime)
          ? map['createdAt'] as DateTime
          : (map['createdAt'] != null)
              ? (map['createdAt'] as dynamic).toDate()
              : DateTime.now(),
      cookCountAtTime: map['cookCountAtTime'] ?? 0,
    );
  }
  const RecipeRating({
    required this.id,
    required this.recipeId,
    required this.userId,
    required this.username,
    this.avatarUrl,
    required this.rating,
    required this.comment,
    this.notes,
    this.imageUrls = const [],
    required this.createdAt,
    this.cookCountAtTime = 0,
  });

  final String id;
  final String recipeId;
  final String userId;
  final String username;
  final String? avatarUrl;
  final double rating;
  final String comment;
  final String? notes;
  final List<String> imageUrls;
  final DateTime createdAt;
  final int cookCountAtTime;

  Map<String, dynamic> toMap() {
    return {
      'recipeId': recipeId,
      'userId': userId,
      'username': username,
      'avatarUrl': avatarUrl,
      'rating': rating,
      'comment': comment,
      'notes': notes,
      'imageUrls': imageUrls,
      'createdAt': createdAt,
      'cookCountAtTime': cookCountAtTime,
    };
  }
}
