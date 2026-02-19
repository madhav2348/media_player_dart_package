import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:advanced_media_player/advanced_media_player.dart';

/// Mock cast provider for testing
class MockCastProvider implements CastProvider {
  CastState _currentState = CastState.notConnected;
  CastDevice? _connectedDevice;
  final _stateController = StreamController<CastState>.broadcast();
  final _positionController = StreamController<Duration>.broadcast();
  
  final List<CastDevice> mockDevices;
  Duration _currentPosition = Duration.zero;
  Duration _duration = const Duration(minutes: 5);
  
  MockCastProvider({this.mockDevices = const []});

  @override
  Future<List<CastDevice>> discoverDevices() async {
    await Future.delayed(const Duration(milliseconds: 100));
    return mockDevices;
  }

  @override
  Future<void> connect(CastDevice device) async {
    await Future.delayed(const Duration(milliseconds: 50));
    _connectedDevice = device;
    _updateState(CastState.connected);
  }

  @override
  Future<void> disconnect() async {
    await Future.delayed(const Duration(milliseconds: 50));
    _connectedDevice = null;
    _updateState(CastState.notConnected);
  }

  @override
  Future<void> loadMedia(MediaSource source, {Duration? startPosition}) async {
    await Future.delayed(const Duration(milliseconds: 50));
    _currentPosition = startPosition ?? Duration.zero;
  }

  @override
  Future<void> play() async {
    _updateState(CastState.playing);
  }

  @override
  Future<void> pause() async {
    _updateState(CastState.paused);
  }

  @override
  Future<void> stop() async {
    _updateState(CastState.connected);
    _currentPosition = Duration.zero;
  }

  @override
  Future<void> seekTo(Duration position) async {
    _currentPosition = position;
  }

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    // Mock implementation
  }

  @override
  Future<Duration> getPosition() async {
    return _currentPosition;
  }

  @override
  Future<Duration> getDuration() async {
    return _duration;
  }

  @override
  Stream<CastState> get castStateStream => _stateController.stream;

  @override
  Stream<Duration> get positionStream => _positionController.stream;

  @override
  CastState get currentState => _currentState;

  @override
  bool get isConnected => _connectedDevice != null;

  @override
  CastDevice? get connectedDevice => _connectedDevice;

  void _updateState(CastState state) {
    _currentState = state;
    _stateController.add(state);
  }

  @override
  void dispose() {
    _stateController.close();
    _positionController.close();
  }
}

void main() {
  group('CastController', () {
    late CastController controller;
    late MockCastProvider mockProvider;
    late List<CastDevice> mockDevices;

    setUp(() {
      mockDevices = [
        const CastDevice(
          id: 'device1',
          name: 'Living Room TV',
          type: CastDeviceType.chromecast,
        ),
        const CastDevice(
          id: 'device2',
          name: 'Bedroom Speaker',
          type: CastDeviceType.airplay,
        ),
      ];

      mockProvider = MockCastProvider(mockDevices: mockDevices);
      controller = CastController();
      controller.registerProvider(CastDeviceType.chromecast, mockProvider);
    });

    tearDown(() {
      controller.dispose();
    });

    test('initial state is not connected', () {
      expect(controller.currentState, CastState.notConnected);
      expect(controller.isConnected, false);
      expect(controller.connectedDevice, isNull);
    });

    test('discover devices returns available devices', () async {
      final devices = await controller.discoverDevices();
      expect(devices, hasLength(2));
      expect(devices[0].name, 'Living Room TV');
      expect(devices[1].name, 'Bedroom Speaker');
    });

    test('connect to device updates state', () async {
      final device = mockDevices[0];
      await controller.connect(device);

      expect(controller.isConnected, true);
      expect(controller.connectedDevice, device);
      expect(controller.currentState, CastState.connected);
    });

    test('disconnect from devi