import 'dart:async';
import '../platform/platform_player.dart';
import '../core/buffer_manager.dart';

/// Manages video quality selection and adaptive streaming
class QualityManager {
  List<VideoQuality> _availableQualities = [];
  VideoQuality? _currentQuality;
  bool _autoQualityEnabled = true;
  Duration? _lastSwitchPosition;
  Timer? _bandwidthMonitorTimer;
  NetworkMetrics? _lastNetworkMetrics;

  final _qualityChangeController = StreamController<VideoQuality>.broadcast();
  final _qualityStateController = StreamController<QualityState>.broadcast();
  final Function(VideoQuality) _onQualityChange;
  final Function()? _onGetCurrentPosition;

  QualityManager({
    required Function(VideoQuality) onQualityChange,
    Function()? onGetCurrentPosition,
  })  : _onQualityChange = onQualityChange,
        _onGetCurrentPosition = onGetCurrentPosition;

  /// Stream of quality changes
  Stream<VideoQuality> get qualityChangeStream =>
      _qualityChangeController.stream;

  /// Stream of quality state changes (includes auto-quality status)
  Stream<QualityState> get qualityStateStream =>
      _qualityStateController.stream;

  /// Get available quality levels
  List<VideoQuality> get availableQualities => List.unmodifiable(_availableQualities);

  /// Get current quality level
  VideoQuality? get currentQuality => _currentQuality;

  /// Check if auto quality is enabled
  bool get autoQualityEnabled => _autoQualityEnabled;

  /// Update available qualities from platform
  /// This detects quality from media sources
  void updateAvailableQualities(List<VideoQuality> qualities) {
    _availableQualities = qualities;
    
    // Sort qualities by bitrate for easier selection
    _availableQualities.sort((a, b) => a.bitrate.compareTo(b.bitrate));
    
    // If no current quality is set and qualities are available, set the first one
    if (_currentQuality == null && _availableQualities.isNotEmpty) {
      // Filter out 'auto' quality for initial selection
      final selectableQualities = _availableQualities.where((q) => q.id != 'auto').toList();
      if (selectableQualities.isNotEmpty) {
        _currentQuality = selectableQualities.first;
      }
    }
    
    _emitQualityState();
  }

  /// Switch to a specific quality level with position preservation
  Future<void> switchQuality(VideoQuality quality, {Duration? currentPosition}) async {
    if (!_availableQualities.contains(quality)) {
      throw ArgumentError('Quality not available: ${quality.label}');
    }

    // Store position before switching for preservation
    final positionToPreserve = currentPosition ?? _onGetCurrentPosition?.call();
    _lastSwitchPosition = positionToPreserve;

    final previousQuality = _currentQuality;
    _currentQuality = quality;
    _autoQualityEnabled = (quality.id == 'auto');

    try {
      // Perform the quality switch on the platform player
      await _onQualityChange(quality);
      
      // Emit quality change event
      _qualityChangeController.add(quality);
      _emitQualityState();
      
      // Position preservation is handled by the platform player
      // The controller should seek back to the preserved position if needed
    } catch (e) {
      // Revert on error
      _currentQuality = previousQuality;
      _autoQualityEnabled = previousQuality?.id == 'auto';
      rethrow;
    }
  }

  /// Enable automatic quality selection with bandwidth monitoring
  Future<void> enableAutoQuality() async {
    _autoQualityEnabled = true;
    
    // Start bandwidth monitoring if not already running
    _startBandwidthMonitoring();
    
    // Try to find an 'auto' quality option
    final autoQuality = _availableQualities.firstWhere(
      (q) => q.id == 'auto',
      orElse: () {
        // If no explicit 'auto' quality, select optimal based on current metrics
        if (_lastNetworkMetrics != null) {
          return selectOptimalQuality(_lastNetworkMetrics!);
        }
        // Default to medium quality if available
        final midIndex = _availableQualities.length ~/ 2;
        return _availableQualities.isNotEmpty 
            ? _availableQualities[midIndex] 
            : _availableQualities.first;
      },
    );
    
    await switchQuality(autoQuality);
  }

  /// Disable automatic quality selection
  void disableAutoQuality() {
    _autoQualityEnabled = false;
    _stopBandwidthMonitoring();
    _emitQualityState();
  }

  /// Select optimal quality based on network metrics
  VideoQuality selectOptimalQuality(NetworkMetrics metrics) {
    if (_availableQualities.isEmpty) {
      throw StateError('No qualities available');
    }

    // If auto quality is disabled, return current quality
    if (!_autoQualityEnabled && _currentQuality != null) {
      return _currentQuality!;
    }

    final bandwidth = metrics.bandwidthBytesPerSecond;

    // Filter out auto quality for selection
    final selectableQualities = _availableQualities
        .where((q) => q.id != 'auto')
        .toList()
      ..sort((a, b) => b.bitrate.compareTo(a.bitrate)); // Sort by bitrate descending

    if (selectableQualities.isEmpty) {
      return _availableQualities.first;
    }

    // Select quality based on available bandwidth
    // Use 80% of bandwidth to leave headroom for fluctuations
    final targetBitrate = bandwidth * 0.8;

    // Find the highest quality that fits within bandwidth
    for (final quality in selectableQualities) {
      if (quality.bitrate <= targetBitrate) {
        return quality;
      }
    }

    // If no quality fits, return lowest quality
    return selectableQualities.last;
  }

  /// Automatically adjust quality based on network conditions
  Future<void> autoAdjustQuality(NetworkMetrics metrics) async {
    if (!_autoQualityEnabled) return;

    _lastNetworkMetrics = metrics;
    final optimalQuality = selectOptimalQuality(metrics);

    // Only switch if different from current quality and not 'auto'
    if (_currentQuality != null && 
        _currentQuality!.id != optimalQuality.id &&
        _currentQuality!.id != 'auto') {
      await switchQuality(optimalQuality);
    }
  }

  /// Start monitoring bandwidth for auto-quality adjustments
  void _startBandwidthMonitoring() {
    _stopBandwidthMonitoring();
    
    // Monitor bandwidth every 5 seconds when auto-quality is enabled
    _bandwidthMonitorTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) {
        if (_lastNetworkMetrics != null && _autoQualityEnabled) {
          autoAdjustQuality(_lastNetworkMetrics!);
        }
      },
    );
  }

  /// Stop bandwidth monitoring
  void _stopBandwidthMonitoring() {
    _bandwidthMonitorTimer?.cancel();
    _bandwidthMonitorTimer = null;
  }

  /// Update network metrics for bandwidth monitoring
  void updateNetworkMetrics(NetworkMetrics metrics) {
    _lastNetworkMetrics = metrics;
    
    // Trigger auto-adjustment if enabled
    if (_autoQualityEnabled) {
      autoAdjustQuality(metrics);
    }
  }

  /// Get the position that was preserved during last quality switch
  Duration? get lastSwitchPosition => _lastSwitchPosition;

  /// Emit current quality state
  void _emitQualityState() {
    _qualityStateController.add(QualityState(
      currentQuality: _currentQuality,
      availableQualities: _availableQualities,
      autoQualityEnabled: _autoQualityEnabled,
    ));
  }

  /// Dispose resources
  void dispose() {
    _stopBandwidthMonitoring();
    _qualityChangeController.close();
    _qualityStateController.close();
  }
}

/// Represents the current state of quality management
class QualityState {
  final VideoQuality? currentQuality;
  final List<VideoQuality> availableQualities;
  final bool autoQualityEnabled;

  const QualityState({
    required this.currentQuality,
    required this.availableQualities,
    required this.autoQualityEnabled,
  });
}
