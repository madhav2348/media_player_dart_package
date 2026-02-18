import 'dart:math';
import 'package:advanced_media_player/src/models/player_configuration.dart';
import 'duration_generator.dart';

/// Generator for creating random player configurations for property-based testing
class PlayerConfigurationGenerator {
  final Random _random;
  final DurationGenerator _durationGenerator;

  PlayerConfigurationGenerator([int? seed])
      : _random = Random(seed),
        _durationGenerator = DurationGenerator(seed);

  /// Generate a random player configuration
  PlayerConfiguration generate() {
    return PlayerConfiguration(
      autoPlay: _random.nextBool(),
      looping: _random.nextBool(),
      initialPlaybackSpeed: generatePlaybackSpeed(),
      startPosition: _random.nextBool()
          ? _durationGenerator.generate(max: const Duration(minutes: 10))
          : null,
      enableAutoQuality: _random.nextBool(),
      enablePictureInPicture: _random.nextBool(),
      enableAnalytics: _random.nextBool(),
    );
  }

  /// Generate a random valid playback speed (0.25x to 2.0x)
  double generatePlaybackSpeed() {
    final speeds = [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];
    return speeds[_random.nextInt(speeds.length)];
  }

  /// Generate a list of random configurations
  List<PlayerConfiguration> generateList(int count) {
    return List.generate(count, (_) => generate());
  }
}
