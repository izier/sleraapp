class Step {
  const Step({required this.index, required this.instruction, this.duration});
  final int index;
  final String instruction;
  final int? duration;
}

List<Step> normalizedSteps(List<Step> steps) {
  return steps.asMap().entries.map((e) {
    final i = e.key;
    final s = e.value;
    return Step(index: i, instruction: s.instruction, duration: s.duration);
  }).toList();
}
