import '../models/media_source.dart';
import '../models/player_state.dart';
import '../models/player_error.dart';

/// Buffer state information
class BufferState {
  /// Duration of buffered content
  final Duration bufferedDuration;

  /// Buffer percentage (0.0 to 1.0)
  final double bufferPercentage;

  /// Whether the player is currently buffering
  final bool isBuffering;

  const BufferState({
    required this.bufferedDuration,
    required this.bufferPercentage,
    required this.isBuffering,
  });
}

/// Video quality information
class VideoQuality {
  /// Unique identifier for this quality
  final String id;

  /// Video width in pixels
  final int width;

  /// Video height in pixels
  final int height;

  /// Bitrate in bits per second
  final int bitrate;

  /// Human-readable label (e.g., "1080p", "720p")
  final String label;

  const VideoQuality({
    required this.id,
    required this.width,
    required this.height,
    required this.bitrate,
    required this.label,
  });
}

/// Subtitle track information
class SubtitleTrack {
  /// Unique identifier for this track
  final String id;

  /// Language code (e.g., "en", "es")
  final String? language;

  /// Human-readable label
  final String label;

  /// URL or path to subtitle file
  final String? url;

  const SubtitleTrack({
    required this.id,
    this.language,
    required this.label,
    this.url,
  });
}

/// Abstract interface that all platform-specific player implementations must implement
abstract class PlatformPlayer {
  /// Initialize the player with a media source
  Future<void> initialize(MediaSource source);

  /// Start or resume playback
  Future<void> play();

  /// Pause playback
  Future<void> pause();

  /// Stop playback and reset position
  Future<void> stop();

  /// Seek to a specific position
  Future<void> seekTo(Duration position);

  /// Set playback speed (0.25x to 2.0x)
  Future<void> setPlaybackSpeed(double speed);

  /// Enable or disable pitch correction
  /// When enabled, audio pitch remains constant regardless of playback speed
  Future<void> setPitchCorrection(bool enabled);

  /// Dispose of the player and release resources
  Future<void> dispose();

  /// Stream of player state changes
  Stream<PlayerState> get stateStream;

  /// Stream of current playback position
  Stream<Duration> get positionStream;

  /// Stream of total media duration
  Stream<Duration> get durationStream;

  /// Stream of buffer state changes
  Stream<BufferState> get bufferStream;

  /// Stream of player errors
  Stream<PlayerError> get errorStream;

  /// Set video quality
  Future<void> setQuality(String qualityId);

  /// Get available video qualities
  Future<List<VideoQuality>> getAvailableQualities();

  /// Set subtitle track (null to disable subtitles)
  Future<void> setSubtitle(String? subtitleUrl);

  /// Get available subtitle tracks
  Future<List<SubtitleTrack>> getAvailableSubtitles();
}
