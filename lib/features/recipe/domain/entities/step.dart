class Step {
  const Step({
    required this.index,
    required this.instruction,
    this.duration,
    this.videoTimestamp,
    this.imageUrl,
    this.videoUrl,
  });
  final int index;
  final String instruction;
  final int? duration;
  final int? videoTimestamp;
  final String? imageUrl;
  final String? videoUrl;
}

List<Step> normalizedSteps(List<Step> steps) {
  return steps.asMap().entries.map((e) {
    final i = e.key;
    final s = e.value;
    return Step(
      index: i,
      instruction: s.instruction,
      duration: s.duration,
      videoTimestamp: s.videoTimestamp,
      imageUrl: s.imageUrl,
      videoUrl: s.videoUrl,
    );
  }).toList();
}
