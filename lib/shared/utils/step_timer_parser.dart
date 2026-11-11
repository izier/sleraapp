/// Utility to automatically detect and extract cooking step timer durations
/// from recipe instructions in both English and Indonesian.
class StepTimerParser {
  StepTimerParser._();

  /// Regex pattern matching durations in Indonesian and English:
  /// Examples:
  /// - "15 menit", "20 mnt", "5-10 menit", "1 jam", "1.5 jam", "30 detik"
  /// - "10 minutes", "15 mins", "20 min", "1 hour", "2 hrs", "45 seconds", "10 to 15 mins"
  static final RegExp _timerPattern = RegExp(
    r'(?:(?:selama|kurang\s+lebih|kira-kira|sekitar|for|about|approx(?:\.|\s+to)?)\s+)?'
    r'(\d+(?:[.,]\d+)?(?:\s*(?:-|–|to|sampai|hingga)\s*\d+(?:[.,]\d+)?)?)\s*'
    r'(jam|j|hours?|hrs?|hr|menit|mnt|minutes?|mins?|min|detik|dtk|det|seconds?|secs?|sec)\b',
    caseSensitive: false,
  );

  static final RegExp _specialFractionsPattern = RegExp(
    r'\b(?:(setengah|seperempat|1\/2|1\/4)\s*(?:an\s+)?jam|(?:half\s+(?:an?\s+)?hour|quarter\s+(?:of\s+an?\s+)?hour))\b',
    caseSensitive: false,
  );

  /// Returns the first detected duration in seconds, or null if none detected.
  static int? parseFirstDurationSeconds(String text) {
    final timers = detectTimers(text);
    return timers.isNotEmpty ? timers.first : null;
  }

  /// Parses an instruction string and returns a list of detected timer durations in seconds.
  static List<int> detectTimers(String text) {
    if (text.trim().isEmpty) return const [];

    final timers = <int>[];

    // Check special phrases first (e.g. setengah jam, half an hour)
    for (final match in _specialFractionsPattern.allMatches(text)) {
      final phrase = match.group(0)?.toLowerCase() ?? '';
      if (phrase.contains('setengah') ||
          phrase.contains('1/2') ||
          phrase.contains('half')) {
        timers.add(1800); // 30 minutes
      } else if (phrase.contains('seperempat') ||
          phrase.contains('1/4') ||
          phrase.contains('quarter')) {
        timers.add(900); // 15 minutes
      }
    }

    // Check standard number + unit pattern
    for (final match in _timerPattern.allMatches(text)) {
      final rawNum = match.group(1);
      final rawUnit = match.group(2)?.toLowerCase();
      if (rawNum == null || rawUnit == null) continue;

      final parsedSeconds = _parseNumberAndUnitToSeconds(rawNum, rawUnit);
      if (parsedSeconds != null && parsedSeconds > 0) {
        // Avoid duplicate timers at the exact same duration if already added by special phrases
        if (!timers.contains(parsedSeconds)) {
          timers.add(parsedSeconds);
        }
      }
    }

    return timers;
  }

  static int? _parseNumberAndUnitToSeconds(String numberPart, String unitPart) {
    double value;
    // Check if it's a range like "15-20" or "10 to 15"
    if (numberPart.contains(RegExp(r'[-–]|to|sampai|hingga', caseSensitive: false))) {
      final parts = numberPart
          .split(RegExp(r'[-–]|to|sampai|hingga', caseSensitive: false))
          .map((s) => s.trim().replaceAll(',', '.'))
          .where((s) => s.isNotEmpty)
          .map(double.tryParse)
          .whereType<double>()
          .toList();
      if (parts.isEmpty) return null;
      // In cooking timers, use the upper bound of the range so food is properly cooked
      value = parts.reduce((a, b) => a > b ? a : b);
    } else {
      final normalized = numberPart.replaceAll(',', '.');
      final parsed = double.tryParse(normalized);
      if (parsed == null) return null;
      value = parsed;
    }

    if (value <= 0) return null;

    // Unit conversion
    if (_isHourUnit(unitPart)) {
      return (value * 3600).round();
    } else if (_isMinuteUnit(unitPart)) {
      return (value * 60).round();
    } else if (_isSecondUnit(unitPart)) {
      return value.round();
    }

    return null;
  }

  static bool _isHourUnit(String unit) {
    return unit == 'jam' ||
        unit == 'j' ||
        unit == 'hour' ||
        unit == 'hours' ||
        unit == 'hr' ||
        unit == 'hrs';
  }

  static bool _isMinuteUnit(String unit) {
    return unit == 'menit' ||
        unit == 'mnt' ||
        unit == 'minute' ||
        unit == 'minutes' ||
        unit == 'min' ||
        unit == 'mins';
  }

  static bool _isSecondUnit(String unit) {
    return unit == 'detik' ||
        unit == 'dtk' ||
        unit == 'det' ||
        unit == 'second' ||
        unit == 'seconds' ||
        unit == 'sec' ||
        unit == 'secs';
  }

  /// Formats seconds into compact display like "15m", "1h", "1h 30m", "45s".
  static String formatDuration(int totalSeconds) {
    if (totalSeconds <= 0) return '';
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    final parts = <String>[];
    if (hours > 0) parts.add('${hours}h');
    if (minutes > 0) parts.add('${minutes}m');
    if (seconds > 0 && hours == 0) parts.add('${seconds}s');

    return parts.isEmpty ? '${totalSeconds}s' : parts.join(' ');
  }
}

