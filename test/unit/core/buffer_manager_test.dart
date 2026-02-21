import 'package:flutter_test/flutter_test.dart';
import 'package:advanced_media_player/src/core/buffer_manager.dart';
import 'package:advanced_media_player/src/platform/platform_player.dart';

void main() {
  group('BufferManager', () {
    test('should use default buffer configuration', () {
      const config = BufferConfiguration();
      
      expect(config.minBufferDuration, const Duration(seconds: 5));
      expect(config.maxBufferDuration, const Duration(seconds: 30));
      expect(config.initialBufferDuration, const Duration(seconds: 10));
      expect(config.adaptiveBuffering, true);
      expect(config.enableNetworkMonitoring, true);
      expect(config.networkMonitoringInterval, const Duration(seconds: 2));
      expect(config.networkHistorySize, 10);
    });

    test('should allow custom buffer configuration', () {
      const config = BufferConfiguration(
        minBufferDuration: Duration(seconds: 3),
        maxBufferDuration: Duration(seconds: 60),
        initialBufferDuration: Duration(seconds: 15),
        adaptiveBuffering: false,
        enableNetworkMonitoring: false,
        networkMonitoringInterval: Duration(seconds: 5),
        networkHistorySize: 20,
      );
      
      expect(config.minBufferDuration, const Duration(seconds: 3));
      expect(config.maxBufferDuration, const Duration(seconds: 60));
      expect(config.initialBufferDuration, const Duration(seconds: 15));
      expect(config.adaptiveBuffering, false);
      expect(config.enableNetworkMonitoring, false);
      expect(config.networkMonitoringInterval, const Duration(seconds: 5));
      expect(config.networkHistorySize, 20);
    });

    test('should update buffer state', () async {
      const config = BufferConfiguration();
      final manager = BufferManager(config: config);
      
      final bufferStates = <BufferState>[];
      manager.bufferStateStream.listen(bufferStates.add);
      
      const testState = BufferState(
        bufferedDuration: Duration(seconds: 8),
        bufferPercentage: 0.5,
        isBuffering: false,
      );
      
      manager.updateBufferState(testState);
      
      await Future.delayed(const Duration(milliseconds: 100));
      
      expect(bufferStates.length, 1);
      expect(bufferStates[0].bufferedDuration, const Duration(seconds: 8));
      expect(bufferStates[0].bufferPercentage, 0.5);
      expect(bufferStates[0].isBuffering, false);
      
      manager.dispose();
    });

    test('should calculate buffer strategy based on network metrics', () {
      const config = BufferConfiguration();
      final manager = BufferManager(config: config);
      
      // Excellent bandwidth - aggressive strategy
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 15 * 1024 * 1024, // 15 MB/s
        latency: const Duration(milliseconds: 20),
        networkType: NetworkType.wifi,
        timestamp: DateTime.now(),
      ));
      
      expect(manager.calculateBufferStrategy(), BufferStrategy.aggressive);
      
      // Very low bandwidth - minimal strategy
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 300 * 1024, // 300 KB/s
        latency: const Duration(milliseconds: 150),
        networkType: NetworkType.cellular,
        timestamp: DateTime.now(),
      ));
      
      expect(manager.calculateBufferStrategy(), BufferStrategy.minimal);
      
      // Medium bandwidth - balanced strategy
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 2 * 1024 * 1024, // 2 MB/s
        latency: const Duration(milliseconds: 50),
        networkType: NetworkType.wifi,
        timestamp: DateTime.now(),
      ));
      
      expect(manager.calculateBufferStrategy(), BufferStrategy.balanced);
      
      manager.dispose();
    });

    test('should emit buffer state when buffer is low', () async {
      const config = BufferConfiguration();
      final manager = BufferManager(config: config);
      
      final bufferStates = <BufferState>[];
      manager.bufferStateStream.listen(bufferStates.add);
      
      // Simulate low buffer
      const lowBufferState = BufferState(
        bufferedDuration: Duration(seconds: 3),
        bufferPercentage: 0.2,
        isBuffering: true,
      );
      
      manager.updateBufferState(lowBufferState);
      
      await Future.delayed(const Duration(milliseconds: 100));
      
      expect(bufferStates.length, 1);
      expect(bufferStates[0].isBuffering, true);
      expect(bufferStates[0].bufferedDuration.inSeconds, lessThan(5));
      
      manager.dispose();
    });

    test('should assess network quality correctly', () {
      const config = BufferConfiguration();
      final manager = BufferManager(config: config);
      
      // Excellent quality
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 12 * 1024 * 1024,
        latency: const Duration(milliseconds: 10),
        networkType: NetworkType.wifi,
        timestamp: DateTime.now(),
      ));
      expect(manager.getNetworkQuality(), NetworkQuality.excellent);
      
      // Good quality
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 7 * 1024 * 1024,
        latency: const Duration(milliseconds: 30),
        networkType: NetworkType.wifi,
        timestamp: DateTime.now(),
      ));
      expect(manager.getNetworkQuality(), NetworkQuality.good);
      
      // Fair quality
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 3 * 1024 * 1024,
        latency: const Duration(milliseconds: 50),
        networkType: NetworkType.wifi,
        timestamp: DateTime.now(),
      ));
      expect(manager.getNetworkQuality(), NetworkQuality.fair);
      
      // Poor quality
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 700 * 1024,
        latency: const Duration(milliseconds: 100),
        networkType: NetworkType.cellular,
        timestamp: DateTime.now(),
      ));
      expect(manager.getNetworkQuality(), NetworkQuality.poor);
      
      // Very poor quality
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 200 * 1024,
        latency: const Duration(milliseconds: 200),
        networkType: NetworkType.cellular,
        timestamp: DateTime.now(),
      ));
      expect(manager.getNetworkQuality(), NetworkQuality.veryPoor);
      
      manager.dispose();
    });

    test('should detect network trends', () {
      const config = BufferConfiguration();
      final manager = BufferManager(config: config);
      
      // Improving trend
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 1 * 1024 * 1024,
        latency: const Duration(milliseconds: 100),
        networkType: NetworkType.wifi,
        timestamp: DateTime.now(),
      ));
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 2 * 1024 * 1024,
        latency: const Duration(milliseconds: 80),
        networkType: NetworkType.wifi,
        timestamp: DateTime.now(),
      ));
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 3 * 1024 * 1024,
        latency: const Duration(milliseconds: 60),
        networkType: NetworkType.wifi,
        timestamp: DateTime.now(),
      ));
      
      expect(manager.getNetworkTrend(), NetworkTrend.improving);
      
      manager.dispose();
    });

    test('should detect degrading network trend', () {
      const config = BufferConfiguration();
      final manager = BufferManager(config: config);
      
      // Degrading trend
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 5 * 1024 * 1024,
        latency: const Duration(milliseconds: 50),
        networkType: NetworkType.wifi,
        timestamp: DateTime.now(),
      ));
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 3 * 1024 * 1024,
        latency: const Duration(milliseconds: 70),
        networkType: NetworkType.wifi,
        timestamp: DateTime.now(),
      ));
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 2 * 1024 * 1024,
        latency: const Duration(milliseconds: 100),
        networkType: NetworkType.wifi,
        timestamp: DateTime.now(),
      ));
      
      expect(manager.getNetworkTrend(), NetworkTrend.degrading);
      
      manager.dispose();
    });

    test('should predict optimal buffer based on network conditions', () {
      const config = BufferConfiguration();
      final manager = BufferManager(config: config);
      
      // Excellent quality with stable trend
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 12 * 1024 * 1024,
        latency: const Duration(milliseconds: 20),
        networkType: NetworkType.wifi,
        timestamp: DateTime.now(),
      ));
      
      final predictedBuffer = manager.predictOptimalBuffer();
      expect(predictedBuffer.inSeconds, greaterThanOrEqualTo(10));
      expect(predictedBuffer.inSeconds, lessThanOrEqualTo(20));
      
      manager.dispose();
    });

    test('should emit network analysis when monitoring is enabled', () async {
      const config = BufferConfiguration(
        enableNetworkMonitoring: true,
        networkMonitoringInterval: Duration(milliseconds: 100),
      );
      final manager = BufferManager(config: config);
      
      final analyses = <NetworkAnalysis>[];
      manager.networkAnalysisStream.listen(analyses.add);
      
      // Add some network metrics
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 5 * 1024 * 1024,
        latency: const Duration(milliseconds: 50),
        networkType: NetworkType.wifi,
        timestamp: DateTime.now(),
      ));
      
      manager.startNetworkMonitoring();
      
      await Future.delayed(const Duration(milliseconds: 250));
      
      manager.stopNetworkMonitoring();
      
      expect(analyses.length, greaterThanOrEqualTo(1));
      if (analyses.isNotEmpty) {
        expect(analyses[0].quality, isNotNull);
        expect(analyses[0].trend, isNotNull);
        expect(analyses[0].averageBandwidth, greaterThan(0));
      }
      
      manager.dispose();
    });

    test('should maintain network history with size limit', () {
      const config = BufferConfiguration(networkHistorySize: 3);
      final manager = BufferManager(config: config);
      
      // Add more metrics than history size
      for (int i = 0; i < 5; i++) {
        manager.updateNetworkConditions(NetworkMetrics(
          bandwidthBytesPerSecond: (i + 1) * 1024 * 1024,
          latency: Duration(milliseconds: 50 + i * 10),
          networkType: NetworkType.wifi,
          timestamp: DateTime.now(),
        ));
      }
      
      // Network quality should reflect the most recent metrics
      final quality = manager.getNetworkQuality();
      expect(quality, isNotNull);
      
      manager.dispose();
    });

    test('should adjust strategy when network conditions change significantly', () {
      const config = BufferConfiguration();
      final manager = BufferManager(config: config);
      
      // Start with good network
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 8 * 1024 * 1024,
        latency: const Duration(milliseconds: 30),
        networkType: NetworkType.wifi,
        timestamp: DateTime.now(),
      ));
      
      final initialStrategy = manager.currentStrategy;
      
      // Network degrades significantly
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 500 * 1024,
        latency: const Duration(milliseconds: 150),
        networkType: NetworkType.cellular,
        timestamp: DateTime.now(),
      ));
      
      final newStrategy = manager.currentStrategy;
      
      // Strategy should have changed to be more conservative
      expect(newStrategy, isNot(equals(initialStrategy)));
      
      manager.dispose();
    });

    test('should handle network monitoring lifecycle correctly', () {
      const config = BufferConfiguration(
        enableNetworkMonitoring: true,
        networkMonitoringInterval: Duration(milliseconds: 50),
      );
      final manager = BufferManager(config: config);
      
      // Start monitoring
      manager.startNetworkMonitoring();
      
      // Stop monitoring
      manager.stopNetworkMonitoring();
      
      // Should be able to start again
      manager.startNetworkMonitoring();
      manager.stopNetworkMonitoring();
      
      manager.dispose();
    });

    test('should predict larger buffer when network is degrading', () {
      const config = BufferConfiguration();
      final manager = BufferManager(config: config);
      
      // Create degrading network trend
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 5 * 1024 * 1024,
        latency: const Duration(milliseconds: 40),
        networkType: NetworkType.wifi,
        timestamp: DateTime.now(),
      ));
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 3 * 1024 * 1024,
        latency: const Duration(milliseconds: 60),
        networkType: NetworkType.wifi,
        timestamp: DateTime.now(),
      ));
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 2 * 1024 * 1024,
        latency: const Duration(milliseconds: 80),
        networkType: NetworkType.wifi,
        timestamp: DateTime.now(),
      ));
      
      final predictedBuffer = manager.predictOptimalBuffer();
      
      // Should predict a larger buffer due to degrading trend
      expect(predictedBuffer.inSeconds, greaterThan(10));
      
      manager.dispose();
    });
  });
}