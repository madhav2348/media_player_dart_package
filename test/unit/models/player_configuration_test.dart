import 'package:flutter_test/flutter_test.dart';
import 'package:advanced_media_player/src/models/player_configuration.dart';

void main() {
  group('PlayerConfiguration', () {
    test('should create with default values', () {
      const config = PlayerConfiguration();

      expect(config.autoPlay, isFalse);
      expect(config.looping, isFalse);
      expect(config.initialPlaybackSpeed, 1.0);
      expect(config.startPosition, isNull);
      expect(config.enableAutoQuality, isTrue);
      expect(config.enablePictureInPicture, isTrue);
      expect(config.enableAnalytics, isFalse);
    });

    test('should create with custom values', () {
      const config = PlayerConfiguration(
        autoPlay: true,
        looping: true,
        initialPlaybackSpeed: 1.5,
        startPosition: Duration(seconds: 30),
        enableAutoQuality: false,
        enablePictureInPicture: false,
        enableAnalytics: true,
      );

      expect(config.autoPlay, isTrue);
      expect(config.looping, isTrue);
      expect(config.initialPlaybackSpeed, 1.5);
      expect(config.startPosition, const Duration(seconds: 30));
      expect(config.enableAutoQuality, isFalse);
      expect(config.enablePictureInPicture, isFalse);
      expect(config.enableAnalytics, isTrue);
    });

    test('should copy with modified fields', () {
      const original = PlayerConfiguration(
        autoPlay: false,
        looping: false,
      );

      final modified = original.copyWith(
        autoPlay: true,
        initialPlaybackSpeed: 2.0,
      );

      expect(modified.autoPlay, isTrue);
      expect(modified.looping, isFalse);
      expect(modified.initialPlaybackSpeed, 2.0);
    });

    test('should preserve unmodified fields in copyWith', () {
      const original = PlayerConfiguration(
        autoPlay: true,
        looping: true,
        enableAnalytics: true,
      );

      final modified = original.copyWith(autoPlay: false);

      expect(modified.autoPlay, isFalse);
      expect(modified.looping, isTrue);
      expect(modified.enableAnalytics, isTrue);
    });
  });
}
