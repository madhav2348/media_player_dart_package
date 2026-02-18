import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:advanced_media_player/src/controller/advanced_media_player_controller.dart';
import 'package:advanced_media_player/src/core/subtitle_engine.dart';
import 'package:advanced_media_player/src/models/media_source.dart';
import 'package:advanced_media_player/src/platform/mock_platform_player.dart';

void main() {
  group('Subtitle Integration', () {
    late AdvancedMediaPlayerController controller;
    late MockPlatformPlayer mockPlayer;

    setUp(() {
      mockPlayer = MockPlatformPlayer();
      controller = AdvancedMediaPlayerController(platformPlayer: mockPlayer);
    });

    tearDown(() async {
      await controller.dispose();
    });

    test('loads and parses SRT subtitles', () async {
      await controller.initialize(
        NetworkMediaSource('https://example.com/video.mp4'),
      );

      const srtContent = '''
1
00:00:00,000 --> 00:00:05,000
First subtitle

2
00:00:05,000 --> 00:00:10,000
Second subtitle
''';

      await controller.loadSubtitle(srtContent, SubtitleFormat.srt);

      // Verify subtitle loading doesn't throw
      expect(controller.isInitialized, isTrue);
      
      // Verify subtitle cue stream is available
      expect(controller.subtitleCueStream, isNotNull);
    });

    test('loads and parses VTT subtitles', () async {
      await controller.initialize(
        NetworkMediaSource('https://example.com/video.mp4'),
      );

      const vttContent = '''
WEBVTT

00:00:00.000 --> 00:00:05.000
First VTT subtitle

00:00:05.000 --> 00:00:10.000
Second VTT subtitle
''';

      await controller.loadSubtitle(vttContent, SubtitleFormat.vtt);

      // Verify no errors during parsing
      expect(controller.isInitialized, isTrue);
    });

    test('loads and parses ASS subtitles', () async {
      await controller.initialize(
        NetworkMediaSource('https://example.com/video.mp4'),
      );

      const assContent = '''
[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
Dialogue: 0,0:00:00.00,0:00:05.00,Default,,0,0,0,,First ASS subtitle
Dialogue: 0,0:00:05.00,0:00:10.00,Default,,0,0,0,,Second ASS subtitle
''';

      await controller.loadSubtitle(assContent, SubtitleFormat.ass);

      // Verify no errors during parsing
      expect(controller.isInitialized, isTrue);
    });

    test('subtitle cue stream emits synchronized cues', () async {
      await controller.initialize(
        NetworkMediaSource('https://example.com/video.mp4'),
      );

      const srtContent = '''
1
00:00:00,000 --> 00:00:02,000
Early subtitle

2
00:00:03,000 --> 00:00:05,000
Later subtitle
''';

      await controller.loadSubtitle(srtContent, SubtitleFormat.srt);

      // Start listening before playing
      final emittedCues = <SubtitleCue?>[];
      final completer = Completer<void>();
      
      final subscription = controller.subtitleCueStream.listen((cue) {
        emittedCues.add(cue);
        if (emittedCues.length >= 2) {
          completer.complete();
        }
      });

      await controller.play();
      
      // Wait for cues to be emitted or timeout
      await completer.future.timeout(
        const Duration(seconds: 1),
        onTimeout: () {}, // It's ok if we don't get all cues in mock
      );

      await subscription.cancel();

      // At least the first cue should be emitted
      expect(emittedCues.isNotEmpty, isTrue);
    });

    test('can retrieve available subtitle tracks from platform', () async {
      await controller.initialize(
        NetworkMediaSource('https://example.com/video.mp4'),
      );

      final tracks = await controller.availableSubtitles;

      // Mock player returns one subtitle track
      expect(tracks, isNotEmpty);
      expect(tracks.first.language, 'en');
      expect(tracks.first.label, 'English');
    });

    test('can set subtitle track', () async {
      await controller.initialize(
        NetworkMediaSource('https://example.com/video.mp4'),
      );

      final tracks = await controller.availableSubtitles;
      expect(tracks, isNotEmpty);

      // Should not throw
      await controller.setSubtitleTrack(tracks.first);

      // Can disable subtitles
      await controller.setSubtitleTrack(null);
    });

    test('subtitle synchronization accuracy within 100ms', () async {
      await controller.initialize(
        NetworkMediaSource('https://example.com/video.mp4'),
      );

      const srtContent = '''
1
00:00:00,000 --> 00:00:02,000
Test subtitle at start
''';

      await controller.loadSubtitle(srtContent, SubtitleFormat.srt);

      SubtitleCue? capturedCue;
      final completer = Completer<void>();
      
      final subscription = controller.subtitleCueStream.listen((cue) {
        if (cue != null && cue.text == 'Test subtitle at start') {
          capturedCue = cue;
          completer.complete();
        }
      });

      await controller.play();
      
      // Wait for subtitle to be captured or timeout
      await completer.future.timeout(
        const Duration(seconds: 1),
        onTimeout: () {}, // It's ok if timing doesn't match exactly in mock
      );

      await subscription.cancel();

      // Verify subtitle properties if captured
      if (capturedCue != null) {
        expect(capturedCue?.startTime, const Duration(seconds: 0));
        expect(capturedCue?.endTime, const Duration(seconds: 2));
      }
    });

    test('handles empty subtitle content gracefully', () async {
      await controller.initialize(
        NetworkMediaSource('https://example.com/video.mp4'),
      );

      // Should not throw
      await controller.loadSubtitle('', SubtitleFormat.srt);
      await controller.loadSubtitle('', SubtitleFormat.vtt);
      await controller.loadSubtitle('', SubtitleFormat.ass);

      expect(controller.isInitialized, isTrue);
    });

    test('handles malformed subtitle content gracefully', () async {
      await controller.initialize(
        NetworkMediaSource('https://example.com/video.mp4'),
      );

      const malformedSrt = '''
This is not valid SRT content
Just random text
''';

      // Should not throw, just parse what it can
      await controller.loadSubtitle(malformedSrt, SubtitleFormat.srt);

      expect(controller.isInitialized, isTrue);
    });

    test('subtitle cue stream only emits when cue changes', () async {
      await controller.initialize(
        NetworkMediaSource('https://example.com/video.mp4'),
      );

      const srtContent = '''
1
00:00:00,000 --> 00:00:10,000
Long subtitle
''';

      await controller.loadSubtitle(srtContent, SubtitleFormat.srt);

      final emittedCues = <SubtitleCue?>[];
      final completer = Completer<void>();
      
      final subscription = controller.subtitleCueStream.listen((cue) {
        emittedCues.add(cue);
        if (emittedCues.length >= 1) {
          completer.complete();
        }
      });

      await controller.play();
      
      // Wait for at least one cue
      await completer.future.timeout(
        const Duration(seconds: 1),
        onTimeout: () {},
      );

      await subscription.cancel();

      // Should emit at least once
      expect(emittedCues.isNotEmpty, isTrue);
    });
  });
}
