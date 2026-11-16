import '../../../../shared/utils/number_utils.dart';
import '../../domain/entities/step.dart';

class StepModel extends Step {
  const StepModel({
    required super.index,
    required super.instruction,
    super.timers = const [],
    super.imageUrls = const [],
    super.videoUrls = const [],
    super.videoTimestamp,
    super.videoEndTimestamp,
  });

  factory StepModel.fromMap(Map<String, dynamic> map) {
    final index = NumberUtils.safeParseInt(map['index']);

    // Support migration from single duration to timers list
    final List<int> timers = (map['timers'] as List<dynamic>? ?? [])
        .map((e) => NumberUtils.safeParseInt(e))
        .toList();

    if (timers.isEmpty && map['duration'] != null) {
      final legacyDur = NumberUtils.safeParseInt(map['duration']);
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

    // Support migration from single videoUrl to videoUrls list
    final List<String> videoUrls = (map['videoUrls'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();

    if (videoUrls.isEmpty && map['videoUrl'] != null) {
      final legacyUrl = map['videoUrl'].toString();
      if (legacyUrl.isNotEmpty) videoUrls.add(legacyUrl);
    }

    final rawStart = map['videoTimestamp'] != null
        ? NumberUtils.safeParseInt(map['videoTimestamp'])
        : null;
    final videoTimestamp = rawStart != null && rawStart >= 0 ? rawStart : null;
    final rawEnd = map['videoEndTimestamp'] != null
        ? NumberUtils.safeParseInt(map['videoEndTimestamp'])
        : null;
    final videoEndTimestamp =
        rawEnd != null && rawEnd > (videoTimestamp ?? 0) ? rawEnd : null;

    return StepModel(
      index: index,
      instruction: map['instruction'] ?? '',
      timers: timers,
      imageUrls: imageUrls,
      videoUrls: videoUrls,
      videoTimestamp: videoTimestamp,
      videoEndTimestamp: videoEndTimestamp,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'index': index,
      'instruction': instruction,
      'timers': timers,
      'imageUrls': imageUrls,
      'videoUrls': videoUrls,
      'videoTimestamp': videoTimestamp,
      'videoEndTimestamp': videoEndTimestamp,
    };
  }
}
