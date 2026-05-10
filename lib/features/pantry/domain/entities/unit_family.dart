enum UnitFamily {
  mass,
  volume,
  count,
  unknown;

  String get wireName => name;

  static UnitFamily fromWire(String? raw) {
    if (raw == null) return UnitFamily.unknown;
    for (final v in UnitFamily.values) {
      if (v.name == raw) return v;
    }
    return UnitFamily.unknown;
  }
}
