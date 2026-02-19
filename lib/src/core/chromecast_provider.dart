import 'dart:async';
import 'package:flutter/services.dart';
import 'cast_controller.dart';
import '../models/media_source.dart';

/// Chromecast implementation of CastProvider
class ChromecastProvider implements CastProvider {
  static const MethodChannel _channel = MethodChannel('advanced_media_player/chromecast');

  CastState _currentState = CastState.notConnected;
  CastDevice? _connectedDevice;

  final _stateController = StreamController<CastState>.broadcast();
  final _positionController = StreamController<Duration>.broadcast();

  Timer? _positionTimer;
  bool _isDisposed = false;

  ChromecastProvider() {
    _setupMethodCallHandler();
  }

  void _setupMethodCallHandler() {
    _channel.setMethodCallHandler((call) async {
      if (_isDisposed) return;

      switch (call.method) {
        case 'onCastStateChanged':
          final stateString = call.arguments as String;
          final state = _parseCastState(stateString);
          _updateState(state);
          break;

        case 'onDeviceConnected':
          final deviceData = call.arguments as Map<dynamic, dynamic>;
          _connectedDevice = CastDevice(
            id: deviceData['id'] as String,
            name: deviceData['name'] as String,
            type: CastDeviceType.chromecast,
            metadata: Map<String, dynamic>.from(deviceData['metadata'] ?? {}),
          );
          break;

        case 'onDeviceDisconnected':
          _connectedDevice = null;
          _updateState(CastState.notConnected);
          break;

        case 'onPositionChanged':
          final positionMs = call.arguments as int;
          _positionController.add(Duration(milliseconds: positionMs));
          break;
      }
    });
  }

  @override
  Future<List<CastDevice>> discoverDevices() async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>('discoverDevices');
      if (result == null) return [];

      return result.map((deviceData) {
        final data = Map<String, dynamic>.from(deviceData as Map);
        return CastDevice(
          id: data['id'] as String,
          name: data['name'] as String,
          type: CastDeviceType.chromecast,
          metadata: data['metadata'] != null
              ? Map<String, dynamic>.from(data['metadata'] as Map)
              : null,
        );
      }).toList();
    } on PlatformException catch (e) {
      throw CastException('Failed to discover Chromecast devices: ${e.message}');
    }
  }

  @override
  Future<void> connect(CastDevice device) async {
    if (device.type != CastDeviceType.chromecast) {
      throw ArgumentError('Device must be a Chromecast device');
    }

    try {
      await _channel.invokeMethod('connect', {'deviceId': device.id});
      _connectedDevice = device;
      _updateState(CastState.connected);
    } on PlatformException catch (e) {
      _updateState(CastState.error);
      throw CastException('Failed to connect to Chromecast: ${e.message}');
    }
  }

  @override
  Future<void> disconnect() async {
    try {
      await _channel.invokeMethod('disconnect');
      _stopPositionTimer();
      _connectedDevice = null;
      _updateState(CastState.notConnected);
    } on PlatformException catch (e) {
      throw CastException('Failed to disconnect from Chromecast: ${e.message}');
    }
  }

  @override
  Future<void> loadMedia(MediaSource source, {Duration? startPosition}) async {
    _ensureConnected();

    try {
      await _channel.invokeMethod('loadMedia', {
        'url': source.uri,
        'title': source.title ?? 'Media',
        'contentType': _getContentType(source),
        'startPosition': startPosition?.inMilliseconds ?? 0,
        'headers': source.headers,
      });

      _startPositionTimer();
    } on PlatformException catch (e) {
      throw CastException('Failed to load media on Chromecast: ${e.message}');
    }
  }

  @override
  Future<void> play() async {
    _ensureConnected();

    try {
      await _channel.invokeMethod('play');
      _updateState(CastState.playing);
    } on PlatformException catch (e) {
      throw CastException('Failed to play on Chromecast: ${e.message}');
    }
  }

  @override
  Future<void> pause() async {
    _ensureConnected();

    try {
      await _channel.invokeMethod('pause');
      _updateState(CastState.paused);
    } on PlatformException catch (e) {
      throw CastException('Failed to pause on Chromecast: ${e.message}');
    }
  }

  @override
  Future<void> stop() async {
    _ensureConnected();

    try {
      await _channel.invokeMethod('stop');
      _stopPositionTimer();
      _updateState(CastState.connected);
    } on PlatformException catch (e) {
      throw CastException('Failed to stop on Chromecast: ${e.message}');
    }
  }

  @override
  Future<void> seekTo(Duration position) async {
    _ensureConnected();

    try {
      await _channel.invokeMethod('seekTo', {
        'position': position.inMilliseconds,
      });
    } on PlatformException catch (e) {
      throw CastException('Failed to seek on Chromecast: ${e.message}');
    }
  }

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    _ensureConnected();

    try {
      await _channel.invokeMethod('setPlaybackSpeed', {
        'speed': speed,
      });
    } on PlatformException catch (e) {
      throw CastException('Failed to set playback speed on Chromecast: ${e.message}');
    }
  }

  @override
  Future<Duration> getPosition() async {
    _ensureConnected();

    try {
      final positionMs = await _channel.invokeMethod<int>('getPosition');
      return Duration(milliseconds: positionMs ?? 0);
    } on PlatformException catch (e) {
      throw CastException('Failed to get position from Chromecast: ${e.message}');
    }
  }

  @override
  Future<Duration> getDuration() async {
    _ensureConnected();

    try {
      final durationMs = await _channel.invokeMethod<int>('getDuration');
      return Duration(milliseconds: durationMs ?? 0);
    } on PlatformException catch (e) {
      throw CastException('Failed to get duration from Chromecast: ${e.message}');
    }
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
    if (_currentState != state) {
      _currentState = state;
      _stateController.add(state);
    }
  }

  void _startPositionTimer() {
    _stopPositionTimer();
    _positionTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (_currentState == CastState.playing) {
        try {
          final position = await getPosition();
          _positionController.add(position);
        } catch (_) {
          // Ignore errors during position polling
        }
      }
    });
  }

  void _stopPositionTimer() {
    _positionTimer?.cancel();
    _positionTimer = null;
  }

  String _getContentType(MediaSource source) {
    final uri = source.uri.toLowerCase();
    if (uri.endsWith('.mp4')) return 'video/mp4';
    if (uri.endsWith('.m3u8')) return 'application/x-mpegURL';
    if (uri.endsWith('.mpd')) return 'application/dash+xml';
    if (uri.endsWith('.mp3')) return 'audio/mpeg';
    if (uri.endsWith('.aac')) return 'audio/aac';
    return 'video/mp4'; // Default
  }

  CastState _parseCastState(String stateString) {
    switch (stateString) {
      case 'notConnected':
        return CastState.notConnected;
      case 'connecting':
        return CastState.connecting;
      case 'connected':
        return CastState.connected;
      case 'playing':
        return CastState.playing;
      case 'paused':
        return CastState.paused;
      case 'buffering':
        return CastState.buffering;
      case 'disconnecting':
        return CastState.disconnecting;
      case 'error':
        return CastState.error;
      default:
        return CastState.notConnected;
    }
  }

  void _ensureConnected() {
    if (!isConnected) {
      throw StateError('Not connected to a Chromecast device');
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _stopPositionTimer();
    _stateController.close();
    _positionController.close();
    _connectedDevice = null;
  }
}

/// Exception thrown by cast operations
class CastException implements Exception {
  final String message;

  CastException(this.message);

  @override
  String toString() => 'CastException: $message';
}
