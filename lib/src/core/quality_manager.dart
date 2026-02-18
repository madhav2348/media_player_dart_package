import 'dart:async';
import '../platform/platform_player.dart';
import '../core/buffer_manager.dart';

/// Manages video quality selection and adaptive streaming
class QualityManager {
  List<VideoQuality> _availableQualities = [];
  VideoQuality? _currentQuality;
  bool _autoQualityEnabled = true;

  final _qualityChangeController = StreamController<VideoQuality>.broadcast();
  final Function(VideoQuality) _onQualityChange;

  QualityManager({required Function(VideoQuality) onQualityChange})
      : _onQualityChange = onQualityChange;

  /// Stream of quality changes
  Stream<VideoQuality> get qualityChangeStream =>
      _qualityChangeController.stream;

  /// Get available quality levels
  List<VideoQuality> get availableQualities => List.unmodifiable(_availableQualities);

  /// Get current quality level
  VideoQuality? get currentQuality => _currentQuality;

  /// Check if auto quality is enabled
  bool get autoQualityEnabled => _autoQualityEnabled;

  /// Update available qualities from platform
  void updateAvailableQualities(List<VideoQuality> qualities) {
    _availableQualities = qualities;
  }

  /// Switch to a specific quality level
  Future<void> switchQuality(VideoQuality quality) async {
    if (!_availableQualities.contains(quality)) {
      throw ArgumentError('Quality not available: ${quality.label}');
    }

    _currentQuality = quality;
    _autoQualityEnabled = (quality.id == 'auto');

    await _onQualityChange(quality);
    _qualityChangeController.add(quality);
  }

  /// Enable automatic quality selection
  void enableAutoQuality() {
    _autoQualityEnabled = true;
    final autoQuality = _availableQualities.firstWhere(
      (q) => q.id == 'auto',
      orElse: () => _availableQualities.first,
    );
    switchQuality(autoQuality);
  }

  /// Disable automatic quality selection
  void disableAutoQuality() {
    _autoQualityEnabled = false;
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
    // Use 80% of bandwidth to leave headroom
    final targetBitrate = bandwidth * 0.8;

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

    final optimalQuality = selectOptimalQuality(metrics);

    // Only switch if different from current quality
    if (_currentQuality != null && _currentQuality!.id != optimalQuality.id) {
      await switchQuality(optimalQuality);
    }
  }

  /// Dispose resources
  void dispose() {
    _qualityChangeController.close();
  }
}
