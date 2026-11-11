class ChatGif {
  const ChatGif({
    required this.id,
    required this.title,
    required this.url,
    this.previewUrl,
    this.category = 'Trending',
    this.width = 300,
    this.height = 200,
    this.tags = const [],
  });

  factory ChatGif.fromMap(Map<dynamic, dynamic> map) => ChatGif(
    id: map['id']?.toString() ?? '',
    title: map['title']?.toString() ?? '',
    url: map['url']?.toString() ?? '',
    previewUrl: map['previewUrl']?.toString(),
    category: map['category']?.toString() ?? 'Trending',
    width: (map['width'] as num?)?.toInt() ?? 300,
    height: (map['height'] as num?)?.toInt() ?? 200,
    tags: List<String>.from(map['tags'] ?? []),
  );

  final String id;
  final String title;
  final String url;
  final String? previewUrl;
  final String category;
  final int width;
  final int height;
  final List<String> tags;

  String get effectivePreviewUrl => previewUrl ?? url;

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'url': url,
    'previewUrl': previewUrl,
    'category': category,
    'width': width,
    'height': height,
    'tags': tags,
  };
}
