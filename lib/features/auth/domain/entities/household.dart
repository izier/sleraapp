import '../../../../../core/base/entity.dart';

class Household extends Entity {
  const Household({
    required this.id,
    required this.name,
    required this.memberIds,
    this.ownerId,
    required this.createdAt,
  });

  final String id;
  final String name;
  final List<String> memberIds;
  final String? ownerId;
  final DateTime createdAt;

  factory Household.fromMap(String id, Map<String, dynamic> data) {
    return Household(
      id: id,
      name: data['name']?.toString() ?? 'My Kitchen',
      memberIds: List<String>.from(data['memberIds'] ?? []),
      ownerId: data['ownerId']?.toString(),
      createdAt: (data['createdAt'] as dynamic)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'memberIds': memberIds,
      'ownerId': ownerId,
      'createdAt': createdAt,
    };
  }
}
