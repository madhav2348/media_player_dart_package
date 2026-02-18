import 'dart:math';

/// Generator for creating random durations for property-based testing
class DurationGenerator {
  final Random _random;

  DurationGenerator([int? seed]) : _random = Random(seed);

  /// Generate a random duration within a range
  Duration generate({
    Duration min = Duration.zero,
    Duration? max,
  }) {
    final maxMs = (max ?? const Duration(hours: 2)).inMilliseconds;
    final minMs = min.inMilliseconds;
    final rangeMs = maxMs - minMs;

    if (rangeMs <= 0) {
      return min;
    }

    final randomMs = minMs + _random.nextInt(rangeMs);
    return Duration(milliseconds: randomMs);
  }

  /// Generate a random duration for video content (1 second to 2 hours)
  Duration generateVideoDuration() {
    return generate(
      min: const Duration(seconds: 1),
      max: const Duration(hours: 2),
    );
  }

  /// Generate a random seek position within a given duration
  Duration generateSeekPosition(Duration totalDuration) {
    return generate(max: totalDuration);
  }

  /// Generate a list of random durations
  List<Duration> generateList(int count, {Duration? max}) {
    return List.generate(count, (_) => generate(max: max));
  }
}
