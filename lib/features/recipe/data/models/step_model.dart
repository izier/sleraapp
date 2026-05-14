import '../../domain/entities/step.dart';

class StepModel extends Step {
  const StepModel({
    required super.index,
    required super.instruction,
    super.duration,
    super.videoTimestamp,
    super.imageUrl,
    super.videoUrl,
  });

  factory StepModel.fromMap(Map<String, dynamic> map) {
    final index = map['index'];
    final duration = map['duration'];
    final videoTimestamp = map['videoTimestamp'];

    return StepModel(
      index: index is num ? index.toInt() : 0,
      instruction: map['instruction'] ?? '',
      duration: duration is num
          ? duration.toInt()
          : int.tryParse(duration?.toString() ?? ''),
      videoTimestamp: videoTimestamp is num
          ? videoTimestamp.toInt()
          : int.tryParse(videoTimestamp?.toString() ?? ''),
      imageUrl: map['imageUrl']?.toString(),
      videoUrl: map['videoUrl']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'index': index,
      'instruction': instruction,
      'duration': duration,
      'videoTimestamp': videoTimestamp,
      'imageUrl': imageUrl,
      'videoUrl': videoUrl,
    };
  }
}
