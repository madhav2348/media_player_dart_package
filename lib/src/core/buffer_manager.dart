import 'dart:async';
import 'dart:math' as math;
import '../platform/platform_player.dart';

/// Configuration for buffer management
class BufferConfiguration {
  final Duration minBufferDuration;
  final Duration maxBufferDuration;
  final Duration initialBufferDuration;
  final bool adaptiveBuffering;
  final bool enableNetworkMonitoring;
  final Duration networkMonitoringInterval;
  final int networkHistorySize;

  const BufferConfiguration({
    this.minBufferDuration = const Duration(seconds: 5),
    this.maxBufferDuration = const Duration(seconds: 30),
    this.initialBufferDuration = const Duration(seconds: 10),
    this.adaptiveBuffering = true,
    this.enableNetworkMonitoring = true,
    this.networkMonitoringInterval = const Duration(seconds: 2),
    this.networkHistorySize = 10,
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
  minimal,    // Minimal buffer for very poor connections
}

/// Network quality assessment
enum NetworkQuality {
  excellent, // > 10 MB/s
  good,      // 5-10 MB/s
  fair,      // 1-5 MB/s
  poor,      // 0.5-1 MB/s
  veryPoor,  // < 0.5 MB/s
}

/// Network trend direction
enum NetworkTrend {
  improving,
  stable,
  degrading,
}

/// Detailed network analysis
class NetworkAnalysis {
  final NetworkQuality quality;
  final NetworkTrend trend;
  final double averageBandwidth;
  final double bandwidthVariance;
  final Duration averageLatency;
  final DateTime timestamp;

  const NetworkAnalysis({
    required this.quality,
    required this.trend,
    required this.averageBandwidth,
    required this.bandwidthVariance,
    required this.averageLatency,
    required this.timestamp,
  });
}

/// Manages media buffering and preloading strategies
class BufferManager {
  final BufferConfiguration config;
  final _bufferStateController = StreamController<BufferState>.broadcast();
  final _networkAnalysisController = StreamController<NetworkAnalysis>.broadcast();

  BufferState? _currentState;
  NetworkMetrics? _networkMetrics;
  final List<NetworkMetrics> _networkHistory = [];
  Timer? _networkMonitoringTimer;
  BufferStrategy _currentStrategy = BufferStrategy.balanced;
  PlatformPlayer? _platformPlayer;

  BufferManager({required this.config});

  /// Stream of buffer state changes
  Stream<BufferState> get bufferStateStream => _bufferStateController.stream;

  /// Stream of network analysis updates
  Stream<NetworkAnalysis> get networkAnalysisStream => _networkAnalysisController.stream;

  /// Get current buffer state
  BufferState? get currentState => _currentState;

  /// Get current buffer strategy
  BufferStrategy get currentStrategy => _currentStrategy;

  /// Attach platform player for buffer control
  void attachPlatformPlayer(PlatformPlayer player) {
    _platformPlayer = player;
  }

  /// Start network monitoring
  void startNetworkMonitoring() {
    if (!config.enableNetworkMonitoring) return;

    _networkMonitoringTimer?.cancel();
    _networkMonitoringTimer = Timer.periodic(
      config.networkMonitoringInterval,
      (_) => _performNetworkAnalysis(),
    );
  }

  /// Stop network monitoring
  void stopNetworkMonitoring() {
    _networkMonitoringTimer?.cancel();
    _networkMonitoringTimer = null;
  }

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
    
    // Add to history
    _networkHistory.add(metrics);
    if (_networkHistory.length > config.networkHistorySize) {
      _networkHistory.removeAt(0);
    }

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
    final quality = _assessNetworkQuality(bandwidth);

    // Consider network stability
    final variance = _calculateBandwidthVariance();
    final isStable = variance < 0.3; // Less than 30% variance

    switch (quality) {
      case NetworkQuality.excellent:
        return BufferStrategy.aggressive;
      case NetworkQuality.good:
        return isStable ? BufferStrategy.aggressive : BufferStrategy.balanced;
      case NetworkQuality.fair:
        return BufferStrategy.balanced;
      case NetworkQuality.poor:
        return isStable ? BufferStrategy.balanced : BufferStrategy.conservative;
      case NetworkQuality.veryPoor:
        return BufferStrategy.minimal;
    }
  }

  /// Adjust buffer size based on strategy
  void adjustBufferSize(Duration minBuffer, Duration maxBuffer) {
    // This would communicate with platform players to adjust buffer sizes
    // Platform-specific implementation would handle actual buffer adjustment
    // For now, we store the values for future platform integration
  }

  /// Get network quality assessment
  NetworkQuality getNetworkQuality() {
    if (_networkMetrics == null) {
      return NetworkQuality.fair;
    }
    return _assessNetworkQuality(_networkMetrics!.bandwidthBytesPerSecond);
  }

  /// Get network trend
  NetworkTrend getNetworkTrend() {
    if (_networkHistory.length < 3) {
      return NetworkTrend.stable;
    }

    final recentBandwidth = _networkHistory
        .skip(_networkHistory.length - 3)
        .map((m) => m.bandwidthBytesPerSecond)
        .toList();

    final firstAvg = recentBandwidth[0];
    final lastAvg = recentBandwidth[2];
    final change = (lastAvg - firstAvg) / firstAvg;

    if (change > 0.2) {
      return NetworkTrend.improving;
    } else if (change < -0.2) {
      return NetworkTrend.degrading;
    } else {
      return NetworkTrend.stable;
    }
  }

  /// Predict buffer needs based on network trends
  Duration predictOptimalBuffer() {
    final quality = getNetworkQuality();
    final trend = getNetworkTrend();

    // Base buffer on quality
    Duration baseBuffer;
    switch (quality) {
      case NetworkQuality.excellent:
        baseBuffer = const Duration(seconds: 15);
        break;
      case NetworkQuality.good:
        baseBuffer = const Duration(seconds: 12);
        break;
      case NetworkQuality.fair:
        baseBuffer = const Duration(seconds: 10);
        break;
      case NetworkQuality.poor:
        baseBuffer = const Duration(seconds: 7);
        break;
      case NetworkQuality.veryPoor:
        baseBuffer = const Duration(seconds: 5);
        break;
    }

    // Adjust based on trend
    switch (trend) {
      case NetworkTrend.improving:
        return baseBuffer * 0.8; // Can reduce buffer slightly
      case NetworkTrend.stable:
        return baseBuffer;
      case NetworkTrend.degrading:
        return baseBuffer * 1.3; // Increase buffer proactively
    }
  }

  void _handleLowBuffer() {
    // Increase buffer priority when buffer is low
    if (config.adaptiveBuffering) {
      final strategy = calculateBufferStrategy();
      _applyBufferStrategy(strategy);
    }
  }

  void _adjustBufferStrategy() {
    final newStrategy = calculateBufferStrategy();
    if (newStrategy != _currentStrategy) {
      _currentStrategy = newStrategy;
      _applyBufferStrategy(newStrategy);
    }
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
      case BufferStrategy.minimal:
        adjustBufferSize(
          const Duration(seconds: 2),
          const Duration(seconds: 8),
        );
        break;
    }
  }

  void _performNetworkAnalysis() {
    if (_networkHistory.isEmpty) return;

    final quality = getNetworkQuality();
    final trend = getNetworkTrend();
    final avgBandwidth = _calculateAverageBandwidth();
    final variance = _calculateBandwidthVariance();
    final avgLatency = _calculateAverageLatency();

    final analysis = NetworkAnalysis(
      quality: quality,
      trend: trend,
      averageBandwidth: avgBandwidth,
      bandwidthVariance: variance,
      averageLatency: avgLatency,
      timestamp: DateTime.now(),
    );

    _networkAnalysisController.add(analysis);
  }

  NetworkQuality _assessNetworkQuality(double bandwidthBytesPerSecond) {
    final bandwidthMBps = bandwidthBytesPerSecond / (1024 * 1024);

    if (bandwidthMBps > 10) {
      return NetworkQuality.excellent;
    } else if (bandwidthMBps > 5) {
      return NetworkQuality.good;
    } else if (bandwidthMBps > 1) {
      return NetworkQuality.fair;
    } else if (bandwidthMBps > 0.5) {
      return NetworkQuality.poor;
    } else {
      return NetworkQuality.veryPoor;
    }
  }

  double _calculateAverageBandwidth() {
    if (_networkHistory.isEmpty) return 0;

    final sum = _networkHistory
        .map((m) => m.bandwidthBytesPerSecond)
        .reduce((a, b) => a + b);
    return sum / _networkHistory.length;
  }

  double _calculateBandwidthVariance() {
    if (_networkHistory.length < 2) return 0;

    final avg = _calculateAverageBandwidth();
    final squaredDiffs = _networkHistory
        .map((m) => math.pow(m.bandwidthBytesPerSecond - avg, 2))
        .reduce((a, b) => a + b);
    final variance = squaredDiffs / _networkHistory.length;
    final stdDev = math.sqrt(variance);

    // Return coefficient of variation (normalized variance)
    return avg > 0 ? stdDev / avg : 0;
  }

  Duration _calculateAverageLatency() {
    if (_networkHistory.isEmpty) {
      return Duration.zero;
    }

    final totalMs = _networkHistory
        .map((m) => m.latency.inMilliseconds)
        .reduce((a, b) => a + b);
    return Duration(milliseconds: totalMs ~/ _networkHistory.length);
  }

  /// Dispose resources
  void dispose() {
    stopNetworkMonitoring();
    _bufferStateController.close();
    _networkAnalysisController.close();
    _networkHistory.clear();
  }
}
