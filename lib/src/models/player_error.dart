/// Error codes for player errors
enum PlayerErrorCode {
  /// Media source not found
  sourceNotFound,

  /// Network error occurred
  networkError,

  /// Decoding error occurred
  decodingError,

  /// DRM error occurred
  drmError,

  /// Unsupported media format
  unsupportedFormat,

  /// Permission denied
  permissionDenied,

  /// Unknown error
  unknown,
}

/// Represents an error that occurred during playback
class PlayerError {
  /// Error code categorizing the error
  final PlayerErrorCode code;

  /// Human-readable error message
  final String message;

  /// Technical details for debugging (optional)
  final String? technicalDetails;

  /// Original platform-specific error (optional)
  final dynamic originalError;

  /// Timestamp when the error occurred
  final DateTime timestamp;

  /// Whether the error is recoverable
  final bool isRecoverable;

  const PlayerError({
    required this.code,
    required this.message,
    this.technicalDetails,
    this.originalError,
    required this.timestamp,
    this.isRecoverable = false,
  });

  @override
  String toString() {
    return 'PlayerError(code: $code, message: $message, timestamp: $timestamp, isRecoverable: $isRecoverable)';
  }
}
