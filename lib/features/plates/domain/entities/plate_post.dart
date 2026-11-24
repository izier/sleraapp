import 'package:cloud_firestore/cloud_firestore.dart';

/// Social post on Slera: can be a standalone text/photo food post or question,
/// or paired with an attached recipe, optional star rating, and tweak note.
class PlatePost {
  const PlatePost({
    required this.id,
    required this.userId,
    this.recipeId,
    this.recipeTitle,
    required this.caption,
    this.tweakNote,
    this.rating,
    this.photoUrl,
    this.photoUrls = const [],
    this.visibility = 'public',
    this.likeCount = 0,
    this.commentsCount = 0,
    this.repostsCount = 0,
    required this.createdAt,
    this.updatedAt,
    required this.authorName,
    this.authorAvatarUrl,
  });

  factory PlatePost.fromMap(String id, Map<String, dynamic>? map) {
    final data = map ?? const <String, dynamic>{};
    final legacyPhoto = _sanitizeHttpsUrl(data['photoUrl']);
    final rawUrls = data['photoUrls'];
    final parsedUrls = <String>[
      if (rawUrls is Iterable)
        for (final item in rawUrls)
          if (_sanitizeHttpsUrl(item) case final String valid) valid,
    ];
    if (legacyPhoto != null && !parsedUrls.contains(legacyPhoto)) {
      parsedUrls.insert(0, legacyPhoto);
    }
    final rawRating = (data['rating'] as num?)?.toDouble();

    return PlatePost(
      id: id,
      userId: data['userId']?.toString() ?? '',
      recipeId: _nonEmptyOrNull(data['recipeId']),
      recipeTitle: _nonEmptyOrNull(data['recipeTitle']),
      caption: data['caption']?.toString() ?? '',
      tweakNote: _nonEmptyOrNull(data['tweakNote']),
      rating: rawRating?.clamp(1.0, 5.0),
      photoUrl: legacyPhoto ?? (parsedUrls.isNotEmpty ? parsedUrls.first : null),
      photoUrls: parsedUrls.take(4).toList(growable: false),
      visibility: data['visibility']?.toString() == 'private'
          ? 'private'
          : 'public',
      likeCount: (data['likeCount'] as num?)?.toInt() ?? 0,
      commentsCount: (data['commentsCount'] as num?)?.toInt() ?? 0,
      repostsCount: (data['repostsCount'] as num?)?.toInt() ?? 0,
      createdAt: _parseDate(data['createdAt']),
      updatedAt: data['updatedAt'] != null ? _parseDate(data['updatedAt']) : null,
      authorName: data['authorName']?.toString().trim().isNotEmpty == true
          ? data['authorName'].toString().trim()
          : 'Chef',
      authorAvatarUrl: _sanitizeHttpsUrl(data['authorAvatarUrl']),
    );
  }

  final String id;
  final String userId;
  final String? recipeId;
  final String? recipeTitle;
  final String caption;
  final String? tweakNote;
  final double? rating;
  final String? photoUrl;
  final List<String> photoUrls;
  final String visibility;
  final int likeCount;
  final int commentsCount;
  final int repostsCount;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String authorName;
  final String? authorAvatarUrl;

  bool get isPublic => visibility == 'public';
  bool get hasAttachedRecipe => recipeId != null && recipeId!.trim().isNotEmpty;
  bool get hasRating => rating != null && rating! >= 1.0;

  List<String> get effectivePhotoUrls {
    if (photoUrls.isNotEmpty) return photoUrls;
    if (photoUrl != null && photoUrl!.isNotEmpty) return [photoUrl!];
    return const <String>[];
  }

  /// Serializes into a Firestore payload strictly conforming to `validPost()`
  /// in `firestore.rules`.
  Map<String, dynamic> toCreateMap({FieldValue? createdAtValue}) {
    final rawRecipeId = _nonEmptyOrNull(recipeId);
    final safeRecipeId = rawRecipeId == null ? null : _truncate(rawRecipeId, 128);
    final rawRecipeTitle = _nonEmptyOrNull(recipeTitle);
    final safeRecipeTitle = safeRecipeId == null
        ? null
        : _truncate(rawRecipeTitle ?? 'Recipe', 300);
    final safeCaption = _truncate(caption.trim(), 1000);
    final safeTweak = _nonEmptyOrNull(tweakNote);
    final safeRating = rating?.clamp(1.0, 5.0);
    final safeAuthorName = _truncate(
      authorName.trim().isNotEmpty ? authorName.trim() : 'Chef',
      120,
    );
    final cleanPhotos = {
      for (final raw in [?photoUrl, ...photoUrls])
        if (_sanitizeHttpsUrl(raw) case final String valid) valid,
    }.take(4).toList(growable: false);

    return {
      'userId': userId.trim(),
      'recipeId': safeRecipeId,
      'recipeTitle': safeRecipeTitle,
      'caption': safeCaption,
      'tweakNote': safeTweak == null ? null : _truncate(safeTweak, 500),
      'rating': safeRating,
      'photoUrl': cleanPhotos.isNotEmpty ? cleanPhotos.first : null,
      'photoUrls': cleanPhotos,
      'visibility': visibility == 'private' ? 'private' : 'public',
      'likeCount': 0,
      'commentsCount': 0,
      'repostsCount': 0,
      'createdAt': createdAtValue ?? FieldValue.serverTimestamp(),
      'authorName': safeAuthorName,
      'authorAvatarUrl': _sanitizeHttpsUrl(authorAvatarUrl),
    };
  }

  static String? _nonEmptyOrNull(Object? value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }

  static String? _sanitizeHttpsUrl(Object? value) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty || text.length > 1000 || !text.startsWith('https://')) {
      return null;
    }
    return text;
  }

  static String _truncate(String value, int maxLength) {
    if (value.length <= maxLength) return value;
    return value.substring(0, maxLength);
  }

  static DateTime _parseDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }
}
