import 'package:flutter_test/flutter_test.dart';
import 'package:advanced_media_player/src/models/media_source.dart';
import 'package:advanced_media_player/src/models/player_state.dart';
import 'package:advanced_media_player/src/models/player_error.dart';
import 'package:advanced_media_player/src/platform/mock_platform_player.dart';

void main() {
  group('MockPlatformPlayer', () {
    late MockPlatformPlayer player;

    setUp(() {
      player = MockPlatformPlayer();
    });

    tearDown(() async {
      await player.dispose();
    });

    test('should initialize with media source', () async {
      const source = NetworkMediaSource('https://example.com/video.mp4');
      
      final states = <PlayerState>[];
      player.stateStream.listen(states.add);

      await player.initialize(source);

      await Future.delayed(const Duration(milliseconds: 150));
      expect(states, contains(PlayerState.loading));
      expect(states, contains(PlayerState.ready));
    });

    test('should emit duration after initialization', () async {
      const source = NetworkMediaSource('https://example.com/video.mp4');
      
      Duration? duration;
      player.durationStream.listen((d) => duration = d);

      await player.initialize(source);

      await Future.delayed(const Duration(milliseconds: 150));
      expect(duration, isNotNull);
      expect(duration!.inSeconds, greaterThan(0));
    });

    test('should play and emit playing state', () async {
      const source = NetworkMediaSource('https://example.com/video.mp4');
      await player.initialize(source);

      final states = <PlayerState>[];
      player.stateStream.listen(states.add);

      await player.play();

      await Future.delayed(const Duration(milliseconds: 50));
      expect(states, contains(PlayerState.playing));
    });

    test('should update position during playback', () async {
      const source = NetworkMediaSource('https://example.com/video.mp4');
      await player.initialize(source);

      final positions = <Duration>[];
      player.positionStream.listen(positions.add);

      await player.play();
      await Future.delayed(const Duration(milliseconds: 250));
      await player.pause();

      expect(positions.length, greaterThan(0));
      expect(positions.last.inMilliseconds, greaterThan(0));
    });

    test('should pause playback', () async {
      const source = NetworkMediaSource('https://example.com/video.mp4');
      await player.initialize(source);

      final states = <PlayerState>[];
      player.stateStream.listen(states.add);

      await player.play();
      await Future.delayed(const Duration(milliseconds: 100));
      await player.pause();

      await Future.delayed(const Duration(milliseconds: 50));
      expect(states, contains(PlayerState.paused));
    });

    test('should seek to position', () async {
      const source = NetworkMediaSource('https://example.com/video.mp4');
      await player.initialize(source);

      Duration? position;
      player.positionStream.listen((p) => position = p);

      await player.seekTo(const Duration(seconds: 30));

      await Future.delayed(const Duration(milliseconds: 50));
      expect(position, const Duration(seconds: 30));
    });

    test('should throw on seek out of range', () async {
      const source = NetworkMediaSource('https://example.com/video.mp4');
      await player.initialize(source);

      expect(
        () => player.seekTo(const Duration(hours: 10)),
        throwsArgumentError,
      );
    });

    test('should set playback speed', () async {
      const source = NetworkMediaSource('https://example.com/video.mp4');
      await player.initialize(source);

      await player.setPlaybackSpeed(1.5);
      // No exception means success
    });

    test('should throw on invalid playback speed', () async {
      const source = NetworkMediaSource('https://example.com/video.mp4');
      await player.initialize(source);

      expect(
        () => player.setPlaybackSpeed(3.0),
        throwsArgumentError,
      );
    });

    test('should throw on operations before initialization', () async {
      expect(() => player.play(), throwsStateError);
      expect(() => player.pause(), throwsStateError);
      expect(() => player.seekTo(Duration.zero), throwsStateError);
    });

    test('should get available qualities', () async {
      final qualities = await player.getAvailableQualities();

      expect(qualities, isNotEmpty);
      expect(qualities.length, 2);
      expect(qualities[0].label, '720p');
      expect(qualities[1].label, '1080p');
    });

    test('should get available subtitles', () async {
      final subtitles = await player.getAvailableSubtitles();

      expect(subtitles, isNotEmpty);
      expect(subtitles[0].language, 'en');
    });

    test('should simulate error', () async {
      const source = NetworkMediaSource('https://example.com/video.mp4');
      await player.initialize(source);

      PlayerError? error;
      player.errorStream.listen((e) => error = e);

      final testError = PlayerError(
        code: PlayerErrorCode.networkError,
        message: 'Test error',
        timestamp: DateTime.now(),
      );
      player.simulateError(testError);

      await Future.delayed(const Duration(milliseconds: 50));
      expect(error, isNotNull);
      expect(error!.code, PlayerErrorCode.networkError);
    });

    test('should simulate buffering', () async {
      const source = NetworkMediaSource('https://example.com/video.mp4');
      await player.initialize(source);

      final states = <PlayerState>[];
      player.stateStream.listen(states.add);

      player.simulateBuffering();

      await Future.delayed(const Duration(milliseconds: 50));
      expect(states, contains(PlayerState.buffering));
    });
  });
}
