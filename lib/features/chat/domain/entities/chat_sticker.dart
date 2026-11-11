class ChatSticker {
  const ChatSticker({
    required this.id,
    required this.name,
    required this.packName,
    required this.imageUrl,
    this.localPath,
    this.tags = const [],
    this.isCustom = false,
    this.createdAt,
  });

  factory ChatSticker.fromMap(Map<dynamic, dynamic> map) => ChatSticker(
    id: map['id']?.toString() ?? '',
    name: map['name']?.toString() ?? '',
    packName: map['packName']?.toString() ?? 'Stickers',
    imageUrl: map['imageUrl']?.toString() ?? '',
    localPath: map['localPath']?.toString(),
    tags: List<String>.from(map['tags'] ?? []),
    isCustom: map['isCustom'] == true,
    createdAt: map['createdAt'] != null
        ? DateTime.tryParse(map['createdAt'].toString())
        : null,
  );

  final String id;
  final String name;
  final String packName;
  final String imageUrl;
  final String? localPath;
  final List<String> tags;
  final bool isCustom;
  final DateTime? createdAt;

  String get assetPath => localPath ?? imageUrl;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'packName': packName,
    'imageUrl': imageUrl,
    'localPath': localPath,
    'tags': tags,
    'isCustom': isCustom,
    'createdAt': createdAt?.toIso8601String(),
  };

  ChatSticker copyWith({
    String? id,
    String? name,
    String? packName,
    String? imageUrl,
    String? localPath,
    List<String>? tags,
    bool? isCustom,
    DateTime? createdAt,
  }) {
    return ChatSticker(
      id: id ?? this.id,
      name: name ?? this.name,
      packName: packName ?? this.packName,
      imageUrl: imageUrl ?? this.imageUrl,
      localPath: localPath ?? this.localPath,
      tags: tags ?? this.tags,
      isCustom: isCustom ?? this.isCustom,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
