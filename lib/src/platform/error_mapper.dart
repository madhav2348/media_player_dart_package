import '../models/player_error.dart';

/// Utility class for mapping platform-specific errors to PlayerError
class ErrorMapper {
  /// Map a generic exception to a PlayerError
  static PlayerError mapException(
    dynamic exception, {
    String? defaultMessage,
    PlayerErrorCode? defaultCode,
    Map<String, dynamic>? context,
  }) {
    if (exception is PlayerError) {
      return exception;
    }

    if (exception is StateError) {
      return PlayerError(
        code: defaultCode ?? PlayerErrorCode.unknown,
        message: exception.message,
        technicalDetails: exception.toString(),
        originalError: exception,
        timestamp: DateTime.now(),
        isRecoverable: false,
        context: context,
      );
    }

    if (exception is ArgumentError) {
      return PlayerError(
        code: defaultCode ?? PlayerErrorCode.unknown,
        message: exception.message?.toString() ?? 'Invalid argument',
        technicalDetails: exception.toString(),
        originalError: exception,
        timestamp: DateTime.now(),
        isRecoverable: false,
        context: context,
      );
    }

    if (exception is FormatException) {
      return PlayerError(
        code: PlayerErrorCode.unsupportedFormat,
        message: 'Invalid media format',
        technicalDetails: exception.toString(),
        originalError: exception,
        timestamp: DateTime.now(),
        isRecoverable: false,
        context: context,
      );
    }

    // Network-related exceptions
    if (exception.toString().contains('SocketException') ||
        exception.toString().contains('HttpException') ||
        exception.toString().contains('TimeoutException')) {
      return PlayerError(
        code: PlayerErrorCode.networkError,
        message: 'Network connection error',
        technicalDetails: exception.toString(),
        originalError: exception,
        timestamp: DateTime.now(),
        isRecoverable: true,
        context: context,
      );
    }

    // File not found
    if (exception.toString().contains('FileSystemException') ||
        exception.toString().contains('PathNotFoundException')) {
      return PlayerError(
        code: PlayerErrorCode.sourceNotFound,
        message: 'Media file not found',
        technicalDetails: exception.toString(),
        originalError: exception,
        timestamp: DateTime.now(),
        isRecoverable: false,
        context: context,
      );
    }

    // Permission errors
    if (exception.toString().contains('PermissionDeniedException') ||
        exception.toString().contains('AccessDeniedException')) {
      return PlayerError(
        code: PlayerErrorCode.permissionDenied,
        message: 'Permission denied to access media',
        technicalDetails: exception.toString(),
        originalError: exception,
        timestamp: DateTime.now(),
        isRecoverable: false,
        context: context,
      );
    }

    // Default unknown error
    return PlayerError(
      code: defaultCode ?? PlayerErrorCode.unknown,
      message: defaultMessage ?? 'An unexpected error occurred',
      technicalDetails: exception.toString(),
      originalError: exception,
      timestamp: DateTime.now(),
      isRecoverable: false,
      context: context,
    );
  }

  /// Map Android ExoPlayer errors to PlayerError
  static PlayerError mapAndroidError(
    String errorType,
    String errorMessage, {
    dynamic originalError,
    Map<String, dynamic>? context,
  }) {
    PlayerErrorCode code;
    bool isRecoverable = false;

    if (errorType.contains('SOURCE')) {
      code = PlayerErrorCode.sourceNotFound;
      isRecoverable = false;
    } else if (errorType.contains('RENDERER') || errorType.contains('DECODER')) {
      code = PlayerErrorCode.decodingError;
      isRecoverable = false;
    } else if (errorType.contains('IO') || errorType.contains('NETWORK')) {
      code = PlayerErrorCode.networkError;
      isRecoverable = true;
    } else if (errorType.contains('DRM')) {
      code = PlayerErrorCode.drmError;
      isRecoverable = false;
    } else if (errorType.contains('UNSUPPORTED')) {
      code = PlayerErrorCode.unsupportedFormat;
      isRecoverable = false;
    } else {
      code = PlayerErrorCode.unknown;
      isRecoverable = false;
    }

    return PlayerError(
      code: code,
      message: errorMessage,
      technicalDetails: 'Android ExoPlayer error: $errorType',
      originalError: originalError,
      timestamp: DateTime.now(),
      isRecoverable: isRecoverable,
      context: context,
    );
  }

  /// Map iOS AVPlayer errors to PlayerError
  static PlayerError mapIOSError(
    String errorDomain,
    int errorCode,
    String errorMessage, {
    dynamic originalError,
    Map<String, dynamic>? context,
  }) {
    PlayerErrorCode code;
    bool isRecoverable = false;

    // AVFoundation error domains
    if (errorDomain.contains('AVFoundationErrorDomain')) {
      if (errorCode == -11800) {
        // AVErrorUnknown
        code = PlayerErrorCode.unknown;
      } else if (errorCode == -11828) {
        // AVErrorNoDataCaptured
        code = PlayerErrorCode.sourceNotFound;
      } else if (errorCode == -11850) {
        // AVErrorMediaServicesWereReset
        code = PlayerErrorCode.unknown;
        isRecoverable = true;
      } else if (errorCode == -11838) {
        // AVErrorContentIsProtected
        code = PlayerErrorCode.drmError;
      } else if (errorCode == -11839) {
        // AVErrorNoImageAtTime
        code = PlayerErrorCode.decodingError;
      } else if (errorCode == -11847) {
        // AVErrorOperationNotSupportedForAsset
        code = PlayerErrorCode.unsupportedFormat;
      } else {
        code = PlayerErrorCode.unknown;
      }
    } else if (errorDomain.contains('NSURLErrorDomain')) {
      // Network errors
      code = PlayerErrorCode.networkError;
      isRecoverable = true;
    } else if (errorDomain.contains('NSCocoaErrorDomain')) {
      // File system errors
      if (errorCode == 260) {
        // File not found
        code = PlayerErrorCode.sourceNotFound;
      } else if (errorCode == 257) {
        // Permission denied
        code = PlayerErrorCode.permissionDenied;
      } else {
        code = PlayerErrorCode.unknown;
      }
    } else {
      code = PlayerErrorCode.unknown;
    }

    return PlayerError(
      code: code,
      message: errorMessage,
      technicalDetails: 'iOS AVPlayer error: $errorDomain ($errorCode)',
      originalError: originalError,
      timestamp: DateTime.now(),
      isRecoverable: isRecoverable,
      context: context,
    );
  }

  /// Map Web HTML5 MediaError to PlayerError
  static PlayerError mapWebMediaError(
    int mediaErrorCode,
    String errorMessage, {
    dynamic originalError,
    Map<String, dynamic>? context,
  }) {
    PlayerErrorCode code;
    bool isRecoverable = false;

    switch (mediaErrorCode) {
      case 1: // MEDIA_ERR_ABORTED
        code = PlayerErrorCode.unknown;
        isRecoverable = true;
        break;
      case 2: // MEDIA_ERR_NETWORK
        code = PlayerErrorCode.networkError;
        isRecoverable = true;
        break;
      case 3: // MEDIA_ERR_DECODE
        code = PlayerErrorCode.decodingError;
        isRecoverable = false;
        break;
      case 4: // MEDIA_ERR_SRC_NOT_SUPPORTED
        code = PlayerErrorCode.unsupportedFormat;
        isRecoverable = false;
        break;
      default:
        code = PlayerErrorCode.unknown;
        isRecoverable = false;
    }

    return PlayerError(
      code: code,
      message: errorMessage,
      technicalDetails: 'HTML5 MediaError code: $mediaErrorCode',
      originalError: originalError,
      timestamp: DateTime.now(),
      isRecoverable: isRecoverable,
      context: context,
    );
  }

  /// Map Desktop platform errors to PlayerError
  static PlayerError mapDesktopError(
    String platform,
    String errorType,
    String errorMessage, {
    dynamic originalError,
    Map<String, dynamic>? context,
  }) {
    PlayerErrorCode code;
    bool isRecoverable = false;

    if (errorType.contains('FILE') || errorType.contains('NOT_FOUND')) {
      code = PlayerErrorCode.sourceNotFound;
    } else if (errorType.contains('NETWORK') || errorType.contains('CONNECTION')) {
      code = PlayerErrorCode.networkError;
      isRecoverable = true;
    } else if (errorType.contains('DECODE') || errorType.contains('CODEC')) {
      code = PlayerErrorCode.decodingError;
    } else if (errorType.contains('FORMAT') || errorType.contains('UNSUPPORTED')) {
      code = PlayerErrorCode.unsupportedFormat;
    } else if (errorType.contains('PERMISSION') || errorType.contains('ACCESS')) {
      code = PlayerErrorCode.permissionDenied;
    } else {
      code = PlayerErrorCode.unknown;
    }

    return PlayerError(
      code: code,
      message: errorMessage,
      technicalDetails: '$platform error: $errorType',
      originalError: originalError,
      timestamp: DateTime.now(),
      isRecoverable: isRecoverable,
      context: context,
    );
  }

  /// Create a network timeout error
  static PlayerError createNetworkTimeoutError({
    String? operation,
    Map<String, dynamic>? context,
  }) {
    return PlayerError(
      code: PlayerErrorCode.networkError,
      message: 'Network request timed out',
      technicalDetails: operation != null ? 'Operation: $operation' : null,
      timestamp: DateTime.now(),
      isRecoverable: true,
      context: context,
    );
  }

  /// Create a source not found error
  static PlayerError createSourceNotFoundError({
    String? sourceUri,
    Map<String, dynamic>? context,
  }) {
    return PlayerError(
      code: PlayerErrorCode.sourceNotFound,
      message: 'Media source not found',
      technicalDetails: sourceUri != null ? 'Source: $sourceUri' : null,
      timestamp: DateTime.now(),
      isRecoverable: false,
      context: context,
    );
  }

  /// Create an unsupported format error
  static PlayerError createUnsupportedFormatError({
    String? format,
    Map<String, dynamic>? context,
  }) {
    return PlayerError(
      code: PlayerErrorCode.unsupportedFormat,
      message: 'Media format not supported',
      technicalDetails: format != null ? 'Format: $format' : null,
      timestamp: DateTime.now(),
      isRecoverable: false,
      context: context,
    );
  }
}
