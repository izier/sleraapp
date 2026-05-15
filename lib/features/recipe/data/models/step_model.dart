import '../../domain/entities/step.dart';

class StepModel extends Step {
  const StepModel({
    required super.index,
    required super.instruction,
    super.timers = const [],
    super.imageUrls = const [],
    super.videoUrl,
    super.videoTimestamp,
  });

  factory StepModel.fromMap(Map<String, dynamic> map) {
    final index = map['index'] is num ? (map['index'] as num).toInt() : 0;
    
    // Support migration from single duration to timers list
    final List<int> timers = (map['timers'] as List<dynamic>? ?? [])
        .map((e) => (e as num).toInt())
        .toList();
    
    if (timers.isEmpty && map['duration'] != null) {
      final legacyDur = (map['duration'] as num).toInt();
      if (legacyDur > 0) timers.add(legacyDur);
    }

    // Support migration from single imageUrl to images list
    final List<String> imageUrls = (map['imageUrls'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();
        
    if (imageUrls.isEmpty && map['imageUrl'] != null) {
      final legacyUrl = map['imageUrl'].toString();
      if (legacyUrl.isNotEmpty) imageUrls.add(legacyUrl);
    }

    return StepModel(
      index: index,
      instruction: map['instruction'] ?? '',
      timers: timers,
      imageUrls: imageUrls,
      videoUrl: map['videoUrl']?.toString(),
      videoTimestamp: map['videoTimestamp'] is num ? (map['videoTimestamp'] as num).toInt() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'index': index,
      'instruction': instruction,
      'timers': timers,
      'imageUrls': imageUrls,
      'videoUrl': videoUrl,
      'videoTimestamp': videoTimestamp,
    };
  }
}
