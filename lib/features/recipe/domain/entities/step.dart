class Step {
  const Step({
    required this.index,
    required this.instruction,
    this.timers = const [],
    this.imageUrls = const [],
    this.videoUrls = const [],
    this.videoTimestamp,
    this.videoEndTimestamp,
  });

  final int index;
  final String instruction;
  final List<int> timers;
  final List<String> imageUrls;
  final List<String> videoUrls;
  final int? videoTimestamp;
  final int? videoEndTimestamp;
}

List<Step> normalizedSteps(List<Step> steps) {
  return steps.asMap().entries.map((e) {
    final i = e.key;
    final s = e.value;
    return Step(
      index: i,
      instruction: s.instruction,
      timers: List.from(s.timers),
      imageUrls: List.from(s.imageUrls),
      videoUrls: List.from(s.videoUrls),
      videoTimestamp: s.videoTimestamp,
      videoEndTimestamp: s.videoEndTimestamp,
    );
  }).toList();
}
