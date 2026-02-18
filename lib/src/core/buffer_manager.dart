import 'dart:async';
import '../platform/platform_player.dart';

/// Configuration for buffer management
class BufferConfiguration {
  final Duration minBufferDuration;
  final Duration maxBufferDuration;
  final Duration initialBufferDuration;
  final bool adaptiveBuffering;

  const BufferConfiguration({
    this.minBufferDuration = const Duration(seconds: 5),
    this.maxBufferDuration = const Duration(seconds: 30),
    this.initialBufferDuration = const Duration(seconds: 10),
    this.adaptiveBuffering = true,
  });
}

/// Network metrics for adaptive buffering
class NetworkMetrics {
  final double bandwidthBytesPerSecond;
  final Duration latency;
  final NetworkType networkType;
  final DateTime timestamp;

  const NetworkMetrics({
    required this.bandwidthBytesPerSecond,
    required this.latency,
    required this.networkType,
    required this.timestamp,
  });
}

enum NetworkType {
  wifi,
  cellular,
  ethernet,
  unknown,
}

/// Strategy for buffer management
enum BufferStrategy {
  aggressive, // Large buffer for stable connections
  balanced,   // Default strategy
  conservative, // Small buffer for limited bandwidth
}

/// Manages media buffering and preloading strategies
class BufferManager {
  final BufferConfiguration config;
  final _bufferStateController = StreamController<BufferState>.broadcast();

  BufferState? _currentState;
  NetworkMetrics? _networkMetrics;

  BufferManager({required this.config});

  /// Stream of buffer state changes
  Stream<BufferState> get bufferStateStream => _bufferStateController.stream;

  /// Get current buffer state
  BufferState? get currentState => _currentState;

  /// Update buffer state
  void updateBufferState(BufferState state) {
    _currentState = state;
    _bufferStateController.add(state);

    // Check if buffer is critically low
    if (state.isBuffering || state.bufferedDuration < config.minBufferDuration) {
      _handleLowBuffer();
    }
  }

  /// Update network conditions for adaptive buffering
  void updateNetworkConditions(NetworkMetrics metrics) {
    _networkMetrics = metrics;
    if (config.adaptiveBuffering) {
      _adjustBufferStrategy();
    }
  }

  /// Calculate optimal buffer strategy based on network conditions
  BufferStrategy calculateBufferStrategy() {
    if (_networkMetrics == null) {
      return BufferStrategy.balanced;
    }

    final bandwidth = _networkMetrics!.bandwidthBytesPerSecond;

    // High bandwidth (> 5 MB/s) - aggressive buffering
    if (bandwidth > 5 * 1024 * 1024) {
      return BufferStrategy.aggressive;
    }
    // Low bandwidth (< 1 MB/s) - conservative buffering
    else if (bandwidth < 1 * 1024 * 1024) {
      return BufferStrategy.conservative;
    }
    // Medium bandwidth - balanced approach
    else {
      return BufferStrategy.balanced;
    }
  }

  /// Adjust buffer size based on strategy
  void adjustBufferSize(Duration minBuffer, Duration maxBuffer) {
    // This would communicate with platform players to adjust buffer sizes
    // Platform-specific implementation would handle actual buffer adjustment
  }

  void _handleLowBuffer() {
    // Increase buffer priority when buffer is low
    // This is a signal that can be used by platform players
    if (config.adaptiveBuffering) {
      final strategy = calculateBufferStrategy();
      _applyBufferStrategy(strategy);
    }
  }

  void _adjustBufferStrategy() {
    final strategy = calculateBufferStrategy();
    _applyBufferStrategy(strategy);
  }

  void _applyBufferStrategy(BufferStrategy strategy) {
    switch (strategy) {
      case BufferStrategy.aggressive:
        adjustBufferSize(
          const Duration(seconds: 10),
          const Duration(seconds: 60),
        );
        break;
      case BufferStrategy.balanced:
        adjustBufferSize(
          config.minBufferDuration,
          config.maxBufferDuration,
        );
        break;
      case BufferStrategy.conservative:
        adjustBufferSize(
          const Duration(seconds: 3),
          const Duration(seconds: 15),
        );
        break;
    }
  }

  /// Dispose resources
  void dispose() {
    _bufferStateController.close();
  }
}
