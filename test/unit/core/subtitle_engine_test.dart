import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:advanced_media_player/src/core/subtitle_engine.dart';

void main() {
  group('SubtitleEngine', () {
    late SubtitleEngine engine;

    setUp(() {
      engine = SubtitleEngine();
    });

    group('SRT Parser', () {
      test('parses valid SRT content', () async {
        const srtContent = '''
1
00:00:00,000 --> 00:00:05,000
First subtitle line

2
00:00:05,500 --> 00:00:10,000
Second subtitle line
with multiple lines

3
00:00:15,000 --> 00:00:20,000
Third subtitle
''';

        final cues = await engine.parseSubtitle(srtContent, SubtitleFormat.srt);

        expect(cues.length, 3);
        expect(cues[0].startTime, const Duration(seconds: 0));
        expect(cues[0].endTime, const Duration(seconds: 5));
        expect(cues[0].text, 'First subtitle line');

        expect(cues[1].startTime, const Duration(milliseconds: 5500));
        expect(cues[1].endTime, const Duration(seconds: 10));
        expect(cues[1].text, 'Second subtitle line\nwith multiple lines');

        expect(cues[2].startTime, const Duration(seconds: 15));
        expect(cues[2].endTime, const Duration(seconds: 20));
        expect(cues[2].text, 'Third subtitle');
      });

      test('handles SRT with hours', () async {
        const srtContent = '''
1
01:30:45,500 --> 01:30:50,000
Subtitle with hours
''';

        final cues = await engine.parseSubtitle(srtContent, SubtitleFormat.srt);

        expect(cues.length, 1);
        expect(cues[0].startTime, const Duration(hours: 1, minutes: 30, seconds: 45, milliseconds: 500));
        expect(cues[0].endTime, const Duration(hours: 1, minutes: 30, seconds: 50));
      });

      test('handles empty SRT content', () async {
        final cues = await engine.parseSubtitle('', SubtitleFormat.srt);
        expect(cues, isEmpty);
      });

      test('handles malformed SRT blocks', () async {
        const srtContent = '''
1
00:00:00,000 --> 00:00:05,000
Valid subtitle

2
Invalid timestamp
This should be skipped

3
00:00:10,000 --> 00:00:15,000
Another valid subtitle
''';

        final cues = await engine.parseSubtitle(srtContent, SubtitleFormat.srt);

        expect(cues.length, 2);
        expect(cues[0].text, 'Valid subtitle');
        expect(cues[1].text, 'Another valid subtitle');
      });
    });

    group('VTT Parser', () {
      test('parses valid VTT content', () async {
        const vttContent = '''
WEBVTT

00:00:00.000 --> 00:00:05.000
First subtitle

00:00:05.500 --> 00:00:10.000
Second subtitle
with multiple lines

00:00:15.000 --> 00:00:20.000
Third subtitle
''';

        final cues = await engine.parseSubtitle(vttContent, SubtitleFormat.vtt);

        expect(cues.length, 3);
        expect(cues[0].startTime, const Duration(seconds: 0));
        expect(cues[0].endTime, const Duration(seconds: 5));
        expect(cues[0].text, 'First subtitle');

        expect(cues[1].startTime, const Duration(milliseconds: 5500));
        expect(cues[1].endTime, const Duration(seconds: 10));
        expect(cues[1].text, 'Second subtitle\nwith multiple lines');
      });

      test('handles VTT with hours', () async {
        const vttContent = '''
WEBVTT

01:30:45.500 --> 01:30:50.000
Subtitle with hours
''';

        final cues = await engine.parseSubtitle(vttContent, SubtitleFormat.vtt);

        expect(cues.length, 1);
        expect(cues[0].startTime, const Duration(hours: 1, minutes: 30, seconds: 45, milliseconds: 500));
      });

      test('handles VTT without hours', () async {
        const vttContent = '''
WEBVTT

00:30.000 --> 00:35.000
Short format timestamp
''';

        final cues = await engine.parseSubtitle(vttContent, SubtitleFormat.vtt);

        expect(cues.length, 1);
        expect(cues[0].startTime, const Duration(seconds: 30));
        expect(cues[0].endTime, const Duration(seconds: 35));
      });

      test('handles VTT with cue identifiers', () async {
        const vttContent = '''
WEBVTT

cue1
00:00:00.000 --> 00:00:05.000
First subtitle

cue2
00:00:05.000 --> 00:00:10.000
Second subtitle
''';

        final cues = await engine.parseSubtitle(vttContent, SubtitleFormat.vtt);

        expect(cues.length, 2);
        expect(cues[0].text, 'First subtitle');
        expect(cues[1].text, 'Second subtitle');
      });
    });

    group('ASS Parser', () {
      test('parses valid ASS content', () async {
        const assContent = '''
[Script Info]
Title: Test

[V4+ Styles]
Format: Name, Fontname, Fontsize

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
Dialogue: 0,0:00:00.00,0:00:05.00,Default,,0,0,0,,First subtitle
Dialogue: 0,0:00:05.50,0:00:10.00,Default,,0,0,0,,Second subtitle
Dialogue: 0,0:00:15.00,0:00:20.00,Default,,0,0,0,,Third subtitle
''';

        final cues = await engine.parseSubtitle(assContent, SubtitleFormat.ass);

        expect(cues.length, 3);
        expect(cues[0].startTime, const Duration(seconds: 0));
        expect(cues[0].endTime, const Duration(seconds: 5));
        expect(cues[0].text, 'First subtitle');

        expect(cues[1].startTime, const Duration(milliseconds: 5500));
        expect(cues[1].endTime, const Duration(seconds: 10));
        expect(cues[1].text, 'Second subtitle');
      });

      test('handles ASS with line breaks', () async {
        const assContent = '''
[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
Dialogue: 0,0:00:00.00,0:00:05.00,Default,,0,0,0,,First line\\NSecond line
''';

        final cues = await engine.parseSubtitle(assContent, SubtitleFormat.ass);

        expect(cues.length, 1);
        expect(cues[0].text, 'First line\nSecond line');
      });

      test('handles ASS with commas in text', () async {
        const assContent = '''
[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
Dialogue: 0,0:00:00.00,0:00:05.00,Default,,0,0,0,,Text with, commas, in it
''';

        final cues = await engine.parseSubtitle(assContent, SubtitleFormat.ass);

        expect(cues.length, 1);
        expect(cues[0].text, 'Text with, commas, in it');
      });

      test('handles empty ASS content', () async {
        const assContent = '''
[Script Info]
Title: Empty
''';

        final cues = await engine.parseSubtitle(assContent, SubtitleFormat.ass);
        expect(cues, isEmpty);
      });
    });

    group('Subtitle Synchronization', () {
      test('getCurrentCue returns correct cue at position', () async {
        const srtContent = '''
1
00:00:00,000 --> 00:00:05,000
First subtitle

2
00:00:05,000 --> 00:00:10,000
Second subtitle

3
00:00:15,000 --> 00:00:20,000
Third subtitle
''';

        final cues = await engine.parseSubtitle(srtContent, SubtitleFormat.srt);
        engine.loadCues(cues);

        expect(engine.getCurrentCue(const Duration(seconds: 2))?.text, 'First subtitle');
        expect(engine.getCurrentCue(const Duration(seconds: 7))?.text, 'Second subtitle');
        expect(engine.getCurrentCue(const Duration(seconds: 17))?.text, 'Third subtitle');
        expect(engine.getCurrentCue(const Duration(seconds: 12)), isNull);
      });

      test('getCurrentCue handles boundary conditions', () async {
        const srtContent = '''
1
00:00:05,000 --> 00:00:10,000
Test subtitle
''';

        final cues = await engine.parseSubtitle(srtContent, SubtitleFormat.srt);
        engine.loadCues(cues);

        expect(engine.getCurrentCue(const Duration(seconds: 5))?.text, 'Test subtitle');
        expect(engine.getCurrentCue(const Duration(seconds: 10))?.text, 'Test subtitle');
        expect(engine.getCurrentCue(const Duration(seconds: 4, milliseconds: 999)), isNull);
        expect(engine.getCurrentCue(const Duration(seconds: 10, milliseconds: 1)), isNull);
      });

      test('getCueStream emits cues synchronized with position', () async {
        const srtContent = '''
1
00:00:00,000 --> 00:00:05,000
First subtitle

2
00:00:05,000 --> 00:00:10,000
Second subtitle
''';

        final cues = await engine.parseSubtitle(srtContent, SubtitleFormat.srt);
        engine.loadCues(cues);

        final positionController = StreamController<Duration>();
        final cueStream = engine.getCueStream(positionController.stream);

        final emittedCues = <SubtitleCue?>[];
        cueStream.listen((cue) => emittedCues.add(cue));

        positionController.add(const Duration(seconds: 2));
        await Future.delayed(const Duration(milliseconds: 10));
        
        positionController.add(const Duration(seconds: 7));
        await Future.delayed(const Duration(milliseconds: 10));
        
        positionController.add(const Duration(seconds: 12));
        await Future.delayed(const Duration(milliseconds: 10));

        await positionController.close();

        expect(emittedCues.length, 3);
        expect(emittedCues[0]?.text, 'First subtitle');
        expect(emittedCues[1]?.text, 'Second subtitle');
        expect(emittedCues[2], isNull);
      });

      test('getCueStream only emits when cue changes', () async {
        const srtContent = '''
1
00:00:00,000 --> 00:00:10,000
Long subtitle
''';

        final cues = await engine.parseSubtitle(srtContent, SubtitleFormat.srt);
        engine.loadCues(cues);

        final positionController = StreamController<Duration>();
        final cueStream = engine.getCueStream(positionController.stream);

        final emittedCues = <SubtitleCue?>[];
        cueStream.listen((cue) => emittedCues.add(cue));

        positionController.add(const Duration(seconds: 2));
        await Future.delayed(const Duration(milliseconds: 10));
        
        positionController.add(const Duration(seconds: 3));
        await Future.delayed(const Duration(milliseconds: 10));
        
        positionController.add(const Duration(seconds: 4));
        await Future.delayed(const Duration(milliseconds: 10));

        await positionController.close();

        // Should only emit once since the cue doesn't change
        expect(emittedCues.length, 1);
        expect(emittedCues[0]?.text, 'Long subtitle');
      });
    });

    group('SubtitleCue', () {
      test('isActiveAt returns true when position is within range', () {
        const cue = SubtitleCue(
          startTime: Duration(seconds: 5),
          endTime: Duration(seconds: 10),
          text: 'Test',
        );

        expect(cue.isActiveAt(const Duration(seconds: 5)), isTrue);
        expect(cue.isActiveAt(const Duration(seconds: 7)), isTrue);
        expect(cue.isActiveAt(const Duration(seconds: 10)), isTrue);
      });

      test('isActiveAt returns false when position is outside range', () {
        const cue = SubtitleCue(
          startTime: Duration(seconds: 5),
          endTime: Duration(seconds: 10),
          text: 'Test',
        );

        expect(cue.isActiveAt(const Duration(seconds: 4)), isFalse);
        expect(cue.isActiveAt(const Duration(seconds: 11)), isFalse);
      });
    });

    group('SubtitleStyle', () {
      test('defaultStyle has expected values', () {
        final style = SubtitleStyle.defaultStyle;

        expect(style.textColor, isNotNull);
        expect(style.backgroundColor, isNotNull);
        expect(style.fontSize, 16.0);
        expect(style.alignment, TextAlign.center);
      });
    });
  });
}
