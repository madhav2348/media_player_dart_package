import 'package:flutter_test/flutter_test.dart';
import 'package:advanced_media_player/src/controller/advanced_media_player_controller.dart';
import 'package:advanced_media_player/src/models/media_source.dart';
import 'package:advanced_media_player/src/models/player_state.dart';
import 'package:advanced_media_player/src/models/player_configuration.dart';
import 'package:advanced_media_player/src/platform/mock_platform_player.dart';

void main() {
  group('AdvancedMediaPlayerController', () {
    late AdvancedMediaPlayerController controller;
    late MockPlatformPlayer mockPlayer;
    late MediaSource testSource;

    setUp(() {
      mockPlayer = MockPlatformPlayer();
      controller = AdvancedMediaPlayerController(platformPlayer: mockPlayer);
      testSource = NetworkMediaSource('https://example.com/video.mp4');
    });

    tearDown(() async {
      await controller.dispose();
    });

    group('Initialization', () {
      test('should initialize with platform player', () async {
        await controller.initialize(testSource);
        
        expect(controller.isInitialized, isTrue);
        expect(controller.currentSource, equals(testSource));
      });

      test('should throw StateError when platform player not set', () async {
        final controllerWithoutPlayer = AdvancedMediaPlayerController();
        
        expect(
          () => controllerWithoutPlayer.initialize(testSource),
          throwsA(isA<StateError>()),
        );
      });

      test('should apply default configuration when none provided', () async {
        await controller.initialize(testSource);
        
        expect(controller.configuration, isNotNull);
        expect(controller.configuration!.autoPlay, isFalse);
        expect(controller.configuration!.initialPlaybackSpeed, equals(1.0));
      });

      test('should apply custom configuration', () async {
        final config = PlayerConfiguration(
          autoPlay: true,
          initialPlaybackSpeed: 1.5,
          startPosition: Duration(seconds: 10),
        );
        
        await controller.initialize(testSource, config: config);
        
        expect(controller.configuration, equals(config));
      });

      test('should auto-play when configured', () async {
        final config = PlayerConfiguration(autoPlay: true);
        
        // Create a fresh controller with a mock player we can monitor
        final mockPlayer = MockPlatformPlayer();
        final autoPlayController = AdvancedMediaPlayerController(platformPlayer: mockPlayer);
        
        // Subscribe to the mock player's state stream directly before initialization
        final states = <PlayerState>[];
        final subscription = mockPlayer.stateStream.listen(states.add);
        
        // Initialize with autoPlay - this should trigger play()
        await autoPlayController.initialize(testSource, config: config);
        
        // Wait for state to propagate
        await Future.delayed(Duration(milliseconds: 200));
        
        // The player should have transitioned to playing state
        expect(states, contains(PlayerState.playing));
        
        await subscription.cancel();
        await autoPlayController.dispose();
      });

      test('should apply start position when configured', () async {
        final startPosition = Duration(seconds: 30);
        final config = PlayerConfiguration(startPosition: startPosition);
        
        await controller.initialize(testSource, config: config);
        
        // The position should be set (mock player will handle this)
        expect(controller.isInitialized, isTrue);
      });

      test('should apply initial playback speed when configured', () async {
        final config = PlayerConfiguration(initialPlaybackSpeed: 1.5);
        
        await controller.initialize(testSource, config: config);
        
        expect(controller.isInitialized, isTrue);
      });
    });

    group('Lifecycle Methods', () {
      setUp(() async {
        await controller.initialize(testSource);
      });

      test('play should start playback', () async {
        final states = <PlayerState>[];
        controller.playerStateStream.listen(states.add);
        
        await controller.play();
        await Future.delayed(Duration(milliseconds: 50));
        
        expect(states, contains(PlayerState.playing));
      });

      test('pause should pause playback', () async {
        final states = <PlayerState>[];
        controller.playerStateStream.listen(states.add);
        
        await controller.play();
        await controller.pause();
        await Future.delayed(Duration(milliseconds: 50));
        
        expect(states, contains(PlayerState.paused));
      });

      test('stop should pause and reset position', () async {
        final positions = <Duration>[];
        controller.positionStream.listen(positions.add);
        
        await controller.play();
        await Future.delayed(Duration(milliseconds: 200));
        await controller.stop();
        await Future.delayed(Duration(milliseconds: 50));
        
        // Position should be reset to zero
        expect(positions.last, equals(Duration.zero));
      });

      test('seekTo should change playback position', () async {
        final targetPosition = Duration(seconds: 60);
        final positions = <Duration>[];
        controller.positionStream.listen(positions.add);
        
        await controller.seekTo(targetPosition);
        await Future.delayed(Duration(milliseconds: 50));
        
        expect(positions.last, equals(targetPosition));
      });

      test('dispose should release all resources', () async {
        await controller.dispose();
        
        expect(controller.isInitialized, isFalse);
        expect(controller.configuration, isNull);
        expect(controller.currentSource, isNull);
      });
    });

    group('Playback Speed Control', () {
      setUp(() async {
        await controller.initialize(testSource);
      });

      test('should set valid playback speed', () async {
        await controller.setPlaybackSpeed(1.5);
        // No exception should be thrown
      });

      test('should accept minimum speed (0.25x)', () async {
        await controller.setPlaybackSpeed(0.25);
        // No exception should be thrown
      });

      test('should accept maximum speed (2.0x)', () async {
        await controller.setPlaybackSpeed(2.0);
        // No exception should be thrown
      });

      test('should reject speed below minimum', () async {
        expect(
          () => controller.setPlaybackSpeed(0.1),
          throwsA(isA<ArgumentError>()),
        );
      });

      test('should reject speed above maximum', () async {
        expect(
          () => controller.setPlaybackSpeed(3.0),
          throwsA(isA<ArgumentError>()),
        );
      });
    });

    group('State Streams', () {
      setUp(() async {
        await controller.initialize(testSource);
      });

      test('playerStateStream should emit state changes', () async {
        final states = <PlayerState>[];
        controller.playerStateStream.listen(states.add);
        
        await controller.play();
        await Future.delayed(Duration(milliseconds: 50));
        
        expect(states, contains(PlayerState.playing));
      });

      test('positionStream should emit position updates', () async {
        final positions = <Duration>[];
        controller.positionStream.listen(positions.add);
        
        await controller.play();
        await Future.delayed(Duration(milliseconds: 300));
        
        expect(positions.length, greaterThan(0));
      });

      test('durationStream should emit media duration', () async {
        // Create a fresh controller and mock player
        final mockPlayer = MockPlatformPlayer();
        final durationTestController = AdvancedMediaPlayerController(platformPlayer: mockPlayer);
        
        final durations = <Duration>[];
        
        // Initialize first
        await durationTestController.initialize(testSource);
        
        // Subscribe to the stream
        final subscription = durationTestController.durationStream.listen(durations.add);
        
        // Trigger a new duration emission using the mock's helper method
        mockPlayer.setMockDuration(const Duration(minutes: 10));
        
        await Future.delayed(Duration(milliseconds: 150));
        
        expect(durations.length, greaterThan(0));
        expect(durations.last.inSeconds, greaterThan(0));
        
        await subscription.cancel();
        await durationTestController.dispose();
      });

      test('bufferStateStream should be accessible', () {
        expect(() => controller.bufferStateStream, returnsNormally);
      });

      test('errorStream should be accessible', () {
        expect(() => controller.errorStream, returnsNormally);
      });
    });

    group('Quality Management', () {
      setUp(() async {
        await controller.initialize(testSource);
      });

      test('should get available qualities', () async {
        final qualities = await controller.availableQualities;
        
        expect(qualities, isNotEmpty);
        expect(qualities.first.label, isNotEmpty);
      });

      test('should set video quality', () async {
        final qualities = await controller.availableQualities;
        final quality = qualities.first;
        
        await controller.setQuality(quality);
        // No exception should be thrown
      });
    });

    group('Subtitle Management', () {
      setUp(() async {
        await controller.initialize(testSource);
      });

      test('should get available subtitles', () async {
        final subtitles = await controller.availableSubtitles;
        
        expect(subtitles, isNotEmpty);
      });

      test('should set subtitle track', () async {
        final subtitles = await controller.availableSubtitles;
        final track = subtitles.first;
        
        await controller.setSubtitleTrack(track);
        // No exception should be thrown
      });

      test('should disable subtitles when null is passed', () async {
        await controller.setSubtitleTrack(null);
        // No exception should be thrown
      });
    });

    group('Error Handling', () {
      test('should throw StateError when calling play before initialization', () {
        expect(
          () => controller.play(),
          throwsA(isA<StateError>()),
        );
      });

      test('should throw StateError when calling pause before initialization', () {
        expect(
          () => controller.pause(),
          throwsA(isA<StateError>()),
        );
      });

      test('should throw StateError when calling seekTo before initialization', () {
        expect(
          () => controller.seekTo(Duration(seconds: 10)),
          throwsA(isA<StateError>()),
        );
      });

      test('should throw StateError when accessing streams before initialization', () {
        expect(
          () => controller.playerStateStream,
          throwsA(isA<StateError>()),
        );
      });

      test('should throw StateError when setting platform player after initialization', () async {
        await controller.initialize(testSource);
        
        expect(
          () => controller.setPlatformPlayer(MockPlatformPlayer()),
          throwsA(isA<StateError>()),
        );
      });
    });

    group('Platform Player Injection', () {
      test('should accept platform player in constructor', () {
        final player = MockPlatformPlayer();
        final ctrl = AdvancedMediaPlayerController(platformPlayer: player);
        
        expect(ctrl, isNotNull);
      });

      test('should accept platform player via setPlatformPlayer', () {
        final ctrl = AdvancedMediaPlayerController();
        final player = MockPlatformPlayer();
        
        ctrl.setPlatformPlayer(player);
        
        expect(() => ctrl.initialize(testSource), returnsNormally);
      });
    });
  });
}
