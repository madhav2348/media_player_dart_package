import 'dart:async';
import 'package:flutter/material.dart';

/// Subtitle format types
enum SubtitleFormat {
  srt,
  vtt,
  ass,
}

/// Represents a single subtitle cue
class SubtitleCue {
  final Duration startTime;
  final Duration endTime;
  final String text;
  final SubtitleStyle? style;

  const SubtitleCue({
    required this.startTime,
    required this.endTime,
    required this.text,
    this.style,
  });

  bool isActiveAt(Duration position) {
    return position >= startTime && position <= endTime;
  }

  @override
  String toString() => 'SubtitleCue($startTime - $endTime: $text)';
}

/// Styling for subtitles
class SubtitleStyle {
  final Color? textColor;
  final Color? backgroundColor;
  final double? fontSize;
  final TextAlign? alignment;
  final FontWeight? fontWeight;
  final String? fontFamily;

  const SubtitleStyle({
    this.textColor,
    this.backgroundColor,
    this.fontSize,
    this.alignment,
    this.fontWeight,
    this.fontFamily,
  });

  static SubtitleStyle get defaultStyle => const SubtitleStyle(
    textColor: Colors.white,
    backgroundColor: Colors.black54,
    fontSize: 16.0,
    alignment: TextAlign.center,
    fontWeight: FontWeight.normal,
  );
}

/// Parses and renders subtitles
class SubtitleEngine {
  List<SubtitleCue> _cues = [];
  SubtitleCue? _currentCue;

  /// Parse subtitle content based on format
  Future<List<SubtitleCue>> parseSubtitle(
    String content,
    SubtitleFormat format,
  ) async {
    switch (format) {
      case SubtitleFormat.srt:
        return _parseSRT(content);
      case SubtitleFormat.vtt:
        return _parseVTT(content);
      case SubtitleFormat.ass:
        return _parseASS(content);
    }
  }

  /// Get the current cue at a specific position
  SubtitleCue? getCurrentCue(Duration position) {
    for (final cue in _cues) {
      if (cue.isActiveAt(position)) {
        return cue;
      }
    }
    return null;
  }

  /// Get a stream of subtitle cues synchronized with position
  Stream<SubtitleCue?> getCueStream(Stream<Duration> positionStream) {
    return positionStream.map((position) {
      final cue = getCurrentCue(position);
      if (cue != _currentCue) {
        _currentCue = cue;
        return cue;
      }
      return _currentCue;
    }).distinct();
  }

  /// Load subtitle cues
  void loadCues(List<SubtitleCue> cues) {
    _cues = cues;
    _currentCue = null;
  }

  /// Parse SRT format
  List<SubtitleCue> _parseSRT(String content) {
    final cues = <SubtitleCue>[];
    final blocks = content.split('\n\n');

    for (final block in blocks) {
      final lines = block.trim().split('\n');
      if (lines.length < 3) continue;

      // Parse timestamp line (format: 00:00:00,000 --> 00:00:05,000)
      final timestampLine = lines[1];
      final timestamps = timestampLine.split(' --> ');
      if (timestamps.length != 2) continue;

      final startTime = _parseSRTTimestamp(timestamps[0]);
      final endTime = _parseSRTTimestamp(timestamps[1]);

      // Parse text (remaining lines)
      final text = lines.sublist(2).join('\n');

      cues.add(SubtitleCue(
        startTime: startTime,
        endTime: endTime,
        text: text,
      ));
    }

    return cues;
  }

  /// Parse VTT format
  List<SubtitleCue> _parseVTT(String content) {
    final cues = <SubtitleCue>[];
    final lines = content.split('\n');

    int i = 0;
    // Skip WEBVTT header
    while (i < lines.length && !lines[i].contains('-->')) {
      i++;
    }

    while (i < lines.length) {
      final line = lines[i].trim();

      if (line.contains('-->')) {
        final timestamps = line.split(' --> ');
        if (timestamps.length != 2) {
          i++;
          continue;
        }

        final startTime = _parseVTTTimestamp(timestamps[0]);
        final endTime = _parseVTTTimestamp(timestamps[1].split(' ')[0]);

        // Collect text lines
        final textLines = <String>[];
        i++;
        while (i < lines.length && lines[i].trim().isNotEmpty) {
          textLines.add(lines[i].trim());
          i++;
        }

        if (textLines.isNotEmpty) {
          cues.add(SubtitleCue(
            startTime: startTime,
            endTime: endTime,
            text: textLines.join('\n'),
          ));
        }
      }
      i++;
    }

    return cues;
  }

  /// Parse ASS/SSA format (basic implementation)
  List<SubtitleCue> _parseASS(String content) {
    final cues = <SubtitleCue>[];
    final lines = content.split('\n');

    bool inEvents = false;
    int startIndex = -1;
    int endIndex = -1;
    int textIndex = -1;

    for (final line in lines) {
      final trimmed = line.trim();

      if (trimmed == '[Events]') {
        inEvents = true;
        continue;
      }

      if (inEvents && trimmed.startsWith('Format:')) {
        // Parse format line to find column indices
        final format = trimmed.substring(7).trim();
        final columns = format.split(',').map((e) => e.trim()).toList();
        startIndex = columns.indexOf('Start');
        endIndex = columns.indexOf('End');
        textIndex = columns.indexOf('Text');
        continue;
      }

      if (inEvents && trimmed.startsWith('Dialogue:')) {
        if (startIndex == -1 || endIndex == -1 || textIndex == -1) continue;

        final dialogue = trimmed.substring(9).trim();
        final parts = dialogue.split(',');
        if (parts.length <= textIndex) continue;

        final startTime = _parseASSTimestamp(parts[startIndex]);
        final endTime = _parseASSTimestamp(parts[endIndex]);
        final text = parts.sublist(textIndex).join(',').replaceAll(r'\N', '\n');

        cues.add(SubtitleCue(
          startTime: startTime,
          endTime: endTime,
          text: text,
        ));
      }

      if (trimmed.startsWith('[') && trimmed != '[Events]') {
        inEvents = false;
      }
    }

    return cues;
  }

  /// Parse SRT timestamp (format: 00:00:00,000)
  Duration _parseSRTTimestamp(String timestamp) {
    final parts = timestamp.trim().split(':');
    if (parts.length != 3) return Duration.zero;

    final hours = int.tryParse(parts[0]) ?? 0;
    final minutes = int.tryParse(parts[1]) ?? 0;
    final secondsParts = parts[2].split(',');
    final seconds = int.tryParse(secondsParts[0]) ?? 0;
    final milliseconds = int.tryParse(secondsParts[1]) ?? 0;

    return Duration(
      hours: hours,
      minutes: minutes,
      seconds: seconds,
      milliseconds: milliseconds,
    );
  }

  /// Parse VTT timestamp (format: 00:00:00.000)
  Duration _parseVTTTimestamp(String timestamp) {
    final parts = timestamp.trim().split(':');
    if (parts.length < 2) return Duration.zero;

    int hours = 0;
    int minutes = 0;
    int seconds = 0;
    int milliseconds = 0;

    if (parts.length == 3) {
      hours = int.tryParse(parts[0]) ?? 0;
      minutes = int.tryParse(parts[1]) ?? 0;
      final secondsParts = parts[2].split('.');
      seconds = int.tryParse(secondsParts[0]) ?? 0;
      if (secondsParts.length > 1) {
        milliseconds = int.tryParse(secondsParts[1]) ?? 0;
      }
    } else {
      minutes = int.tryParse(parts[0]) ?? 0;
      final secondsParts = parts[1].split('.');
      seconds = int.tryParse(secondsParts[0]) ?? 0;
      if (secondsParts.length > 1) {
        milliseconds = int.tryParse(secondsParts[1]) ?? 0;
      }
    }

    return Duration(
      hours: hours,
      minutes: minutes,
      seconds: seconds,
      milliseconds: milliseconds,
    );
  }

  /// Parse ASS timestamp (format: 0:00:00.00)
  Duration _parseASSTimestamp(String timestamp) {
    final parts = timestamp.trim().split(':');
    if (parts.length != 3) return Duration.zero;

    final hours = int.tryParse(parts[0]) ?? 0;
    final minutes = int.tryParse(parts[1]) ?? 0;
    final secondsParts = parts[2].split('.');
    final seconds = int.tryParse(secondsParts[0]) ?? 0;
    final centiseconds = int.tryParse(secondsParts[1]) ?? 0;

    return Duration(
      hours: hours,
      minutes: minutes,
      seconds: seconds,
      milliseconds: centiseconds * 10,
    );
  }
}
