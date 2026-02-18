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
    });

    test('should allow custom buffer configuration', () {
      const config = BufferConfiguration(
        minBufferDuration: Duration(seconds: 3),
        maxBufferDuration: Duration(seconds: 60),
        initialBufferDuration: Duration(seconds: 15),
        adaptiveBuffering: false,
      );
      
      expect(config.minBufferDuration, const Duration(seconds: 3));
      expect(config.maxBufferDuration, const Duration(seconds: 60));
      expect(config.initialBufferDuration, const Duration(seconds: 15));
      expect(config.adaptiveBuffering, false);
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
      
      // High bandwidth - aggressive strategy
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 10 * 1024 * 1024, // 10 MB/s
        latency: const Duration(milliseconds: 20),
        networkType: NetworkType.wifi,
        timestamp: DateTime.now(),
      ));
      
      expect(manager.calculateBufferStrategy(), BufferStrategy.aggressive);
      
      // Low bandwidth - conservative strategy
      manager.updateNetworkConditions(NetworkMetrics(
        bandwidthBytesPerSecond: 500 * 1024, // 500 KB/s
        latency: const Duration(milliseconds: 100),
        networkType: NetworkType.cellular,
        timestamp: DateTime.now(),
      ));
      
      expect(manager.calculateBufferStrategy(), BufferStrategy.conservative);
      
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
  });
}
