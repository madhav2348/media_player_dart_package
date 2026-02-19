import '../core/buffer_manager.dart';
import '../core/gesture_controller.dart';
import '../core/error_recovery_manager.dart';

/// Configuration for the media player
class PlayerConfiguration {
  /// Whether to start playing automatically after initialization
  final bool autoPlay;

  /// Whether to loop playback
  final bool looping;

  /// Initial playback speed (1.0 = normal speed)
  final double initialPlaybackSpeed;

  /// Starting position for playback (optional)
  final Duration? startPosition;

  /// Buffer configuration
  final BufferConfiguration bufferConfig;

  /// Whether to enable auto quality adjustment
  final bool enableAutoQuality;

  /// Whether to enable Picture-in-Picture mode
  final bool enablePictureInPicture;

  /// Whether to enable analytics tracking
  final bool enableAnalytics;

  /// Whether to enable pitch correction when changing playback speed
  /// When enabled, audio pitch remains constant regardless of speed
  final bool enablePitchCorrection;

  /// Gesture control configuration
  final GestureConfiguration gestureConfig;

  /// Error recovery configuration
  final ErrorRecoveryConfiguration errorRecoveryConfig;

  const PlayerConfiguration({
    this.autoPlay = false,
    this.looping = false,
    this.initialPlaybackSpeed = 1.0,
    this.startPosition,
    this.bufferConfig = const BufferConfiguration(),
    this.enableAutoQuality = true,
    this.enablePictureInPicture = true,
    this.enableAnalytics = false,
    this.enablePitchCorrection = true,
    this.gestureConfig = GestureConfiguration.defaultConfig,
    this.errorRecoveryConfig = const ErrorRecoveryConfiguration(),
  });

  /// Creates a copy with modified fields
  PlayerConfiguration copyWith({
    bool? autoPlay,
    bool? looping,
    double? initialPlaybackSpeed,
    Duration? startPosition,
    BufferConfiguration? bufferConfig,
    bool? enableAutoQuality,
    bool? enablePictureInPicture,
    bool? enableAnalytics,
    bool? enablePitchCorrection,
    GestureConfiguration? gestureConfig,
    ErrorRecoveryConfiguration? errorRecoveryConfig,
  }) {
    return PlayerConfiguration(
      autoPlay: autoPlay ?? this.autoPlay,
      looping: looping ?? this.looping,
      initialPlaybackSpeed: initialPlaybackSpeed ?? this.initialPlaybackSpeed,
      startPosition: startPosition ?? this.startPosition,
      bufferConfig: bufferConfig ?? this.bufferConfig,
      enableAutoQuality: enableAutoQuality ?? this.enableAutoQuality,
      enablePictureInPicture: enablePictureInPicture ?? this.enablePictureInPicture,
      enableAnalytics: enableAnalytics ?? this.enableAnalytics,
      enablePitchCorrection: enablePitchCorrection ?? this.enablePitchCorrection,
      gestureConfig: gestureConfig ?? this.gestureConfig,
      errorRecoveryConfig: errorRecoveryConfig ?? this.errorRecoveryConfig,
    );
  }
}
