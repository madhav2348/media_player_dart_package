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
class PlayerError implements Exception {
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

  /// Stack trace when the error occurred (optional)
  final StackTrace? stackTrace;

  /// Additional context about the error (optional)
  final Map<String, dynamic>? context;

  const PlayerError({
    required this.code,
    required this.message,
    this.technicalDetails,
    this.originalError,
    required this.timestamp,
    this.isRecoverable = false,
    this.stackTrace,
    this.context,
  });

  /// Create a copy of this error with updated fields
  PlayerError copyWith({
    PlayerErrorCode? code,
    String? message,
    String? technicalDetails,
    dynamic originalError,
    DateTime? timestamp,
    bool? isRecoverable,
    StackTrace? stackTrace,
    Map<String, dynamic>? context,
  }) {
    return PlayerError(
      code: code ?? this.code,
      message: message ?? this.message,
      technicalDetails: technicalDetails ?? this.technicalDetails,
      originalError: originalError ?? this.originalError,
      timestamp: timestamp ?? this.timestamp,
      isRecoverable: isRecoverable ?? this.isRecoverable,
      stackTrace: stackTrace ?? this.stackTrace,
      context: context ?? this.context,
    );
  }

  /// Get a user-friendly error message
  String get userFriendlyMessage {
    switch (code) {
      case PlayerErrorCode.sourceNotFound:
        return 'The media file could not be found';
      case PlayerErrorCode.networkError:
        return 'A network error occurred. Please check your connection';
      case PlayerErrorCode.decodingError:
        return 'Unable to play this media file';
      case PlayerErrorCode.drmError:
        return 'Content protection error';
      case PlayerErrorCode.unsupportedFormat:
        return 'This media format is not supported';
      case PlayerErrorCode.permissionDenied:
        return 'Permission denied to access media';
      case PlayerErrorCode.unknown:
        return message;
    }
  }

  @override
  String toString() {
    final buffer = StringBuffer();
    buffer.write('PlayerError(code: $code, message: $message');
    
    if (technicalDetails != null) {
      buffer.write(', technicalDetails: $technicalDetails');
    }
    
    buffer.write(', timestamp: $timestamp, isRecoverable: $isRecoverable');
    
    if (context != null && context!.isNotEmpty) {
      buffer.write(', context: $context');
    }
    
    buffer.write(')');
    return buffer.toString();
  }

  /// Convert to a map for serialization
  Map<String, dynamic> toMap() {
    return {
      'code': code.toString(),
      'message': message,
      'technicalDetails': technicalDetails,
      'timestamp': timestamp.toIso8601String(),
      'isRecoverable': isRecoverable,
      'context': context,
    };
  }
}
