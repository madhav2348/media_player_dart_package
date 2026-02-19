import 'dart:async';
import '../models/player_error.dart';

/// Configuration for error recovery behavior
class ErrorRecoveryConfiguration {
  /// Maximum number of retry attempts for recoverable errors
  final int maxRetryAttempts;

  /// Initial delay before first retry
  final Duration initialRetryDelay;

  /// Maximum delay between retries
  final Duration maxRetryDelay;

  /// Multiplier for exponential backoff
  final double backoffMultiplier;

  /// Whether to enable automatic recovery
  final bool enableAutoRecovery;

  const ErrorRecoveryConfiguration({
    this.maxRetryAttempts = 3,
    this.initialRetryDelay = const Duration(milliseconds: 500),
    this.maxRetryDelay = const Duration(seconds: 10),
    this.backoffMultiplier = 2.0,
    this.enableAutoRecovery = true,
  });
}

/// Manages error recovery and retry logic with exponential backoff
class ErrorRecoveryManager {
  final ErrorRecoveryConfiguration config;
  final Map<String, int> _retryAttempts = {};
  final Map<String, DateTime> _lastRetryTime = {};

  ErrorRecoveryManager({
    ErrorRecoveryConfiguration? config,
  }) : config = config ?? const ErrorRecoveryConfiguration();

  /// Determine if an error should be retried
  bool shouldRetry(PlayerError error, String operationId) {
    if (!config.enableAutoRecovery) {
      return false;
    }

    if (!error.isRecoverable) {
      return false;
    }

    final attempts = _retryAttempts[operationId] ?? 0;
    return attempts < config.maxRetryAttempts;
  }

  /// Calculate delay before next retry using exponential backoff
  Duration calculateRetryDelay(String operationId) {
    final attempts = _retryAttempts[operationId] ?? 0;
    final delay = config.initialRetryDelay * 
        (config.backoffMultiplier * attempts);
    
    return Duration(
      milliseconds: delay.inMilliseconds.clamp(
        config.initialRetryDelay.inMilliseconds,
        config.maxRetryDelay.inMilliseconds,
      ),
    );
  }

  /// Execute an operation with automatic retry on recoverable errors
  Future<T> executeWithRetry<T>({
    required String operationId,
    required Future<T> Function() operation,
    required void Function(PlayerError error, int attempt) onError,
    void Function(int attempt)? onRetry,
  }) async {
    _retryAttempts[operationId] = 0;

    while (true) {
      try {
        final result = await operation();
        // Success - reset retry count
        _retryAttempts.remove(operationId);
        _lastRetryTime.remove(operationId);
        return result;
      } catch (e) {
        final error = _convertToPlayerError(e);
        final attempts = _retryAttempts[operationId] ?? 0;
        
        onError(error, attempts + 1);

        if (!shouldRetry(error, operationId)) {
          // Cannot retry - throw the error
          _retryAttempts.remove(operationId);
          _lastRetryTime.remove(operationId);
          rethrow;
        }

        // Increment retry count
        _retryAttempts[operationId] = attempts + 1;
        _lastRetryTime[operationId] = DateTime.now();

        // Calculate and wait for backoff delay
        final delay = calculateRetryDelay(operationId);
        
        if (onRetry != null) {
          onRetry(_retryAttempts[operationId]!);
        }

        await Future.delayed(delay);
      }
    }
  }

  /// Convert any exception to a PlayerError
  PlayerError _convertToPlayerError(dynamic error) {
    if (error is PlayerError) {
      return error;
    }

    if (error is StateError) {
      return PlayerError(
        code: PlayerErrorCode.unknown,
        message: error.message,
        technicalDetails: error.toString(),
        timestamp: DateTime.now(),
        isRecoverable: false,
      );
    }

    if (error is ArgumentError) {
      return PlayerError(
        code: PlayerErrorCode.unknown,
        message: error.message?.toString() ?? 'Invalid argument',
        technicalDetails: error.toString(),
        timestamp: DateTime.now(),
        isRecoverable: false,
      );
    }

    if (error is TimeoutException) {
      return PlayerError(
        code: PlayerErrorCode.networkError,
        message: 'Operation timed out',
        technicalDetails: error.toString(),
        timestamp: DateTime.now(),
        isRecoverable: true,
      );
    }

    return PlayerError(
      code: PlayerErrorCode.unknown,
      message: 'An unexpected error occurred',
      technicalDetails: error.toString(),
      originalError: error,
      timestamp: DateTime.now(),
      isRecoverable: false,
    );
  }

  /// Get the number of retry attempts for an operation
  int getRetryAttempts(String operationId) {
    return _retryAttempts[operationId] ?? 0;
  }

  /// Get the last retry time for an operation
  DateTime? getLastRetryTime(String operationId) {
    return _lastRetryTime[operationId];
  }

  /// Reset retry state for an operation
  void resetRetryState(String operationId) {
    _retryAttempts.remove(operationId);
    _lastRetryTime.remove(operationId);
  }

  /// Reset all retry states
  void resetAllRetryStates() {
    _retryAttempts.clear();
    _lastRetryTime.clear();
  }

  /// Dispose of the manager
  void dispose() {
    _retryAttempts.clear();
    _lastRetryTime.clear();
  }
}
