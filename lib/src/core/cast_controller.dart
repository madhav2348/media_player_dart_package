import 'dart:async';
import '../models/media_source.dart';
import '../models/player_state.dart';

/// Represents a cast device (Chromecast, AirPlay, etc.)
class CastDevice {
  final String id;
  final String name;
  final CastDeviceType type;
  final Map<String, dynamic>? metadata;

  const CastDevice({
    required this.id,
    required this.name,
    required this.type,
    this.metadata,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CastDevice &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          type == other.type;

  @override
  int get hashCode => id.hashCode ^ type.hashCode;

  @override
  String toString() => 'CastDevice(id: $id, name: $name, type: $type)';
}

/// Type of cast device
enum CastDeviceType {
  chromecast,
  airplay,
  other,
}

/// State of the casting session
enum CastState {
  notConnected,
  discovering,
  connecting,
  connected,
  playing,
  paused,
  buffering,
  disconnecting,
  error,
}

/// Configuration for casting behavior
class CastConfiguration {
  final bool autoDiscovery;
  final Duration discoveryTimeout;
  final bool resumeLocalOnDisconnect;
  final bool preservePositionOnCast;

  const CastConfiguration({
    this.autoDiscovery = true,
    this.discoveryTimeout = const Duration(seconds: 10),
    this.resumeLocalOnDisconnect = true,
    this.preservePositionOnCast = true,
  });
}

/// Abstract interface for cast providers
abstract class CastProvider {
  /// Discover available cast devices
  Future<List<CastDevice>> discoverDevices();

  /// Connect to a cast device
  Future<void> connect(CastDevice device);

  /// Disconnect from the current device
  Future<void> disconnect();

  /// Load media on the cast device
  Future<void> loadMedia(MediaSource source, {Duration? startPosition});

  /// Play media on the cast device
  Future<void> play();

  /// Pause media on the cast device
  Future<void> pause();

  /// Stop media on the cast device
  Future<void> stop();

  /// Seek to a position on the cast device
  Future<void> seekTo(Duration position);

  /// Set playback speed on the cast device
  Future<void> setPlaybackSpeed(double speed);

  /// Get current playback position
  Future<Duration> getPosition();

  /// Get media duration
  Future<Duration> getDuration();

  /// Stream of cast state changes
  Stream<CastState> get castStateStream;

  /// Stream of position updates
  Stream<Duration> get positionStream;

  /// Get current cast state
  CastState get currentState;

  /// Check if connected to a device
  bool get isConnected;

  /// Get currently connected device
  CastDevice? get connectedDevice;

  /// Dispose resources
  void dispose();
}

/// Controller for managing casting functionality
class CastController {
  final CastConfiguration config;
  final Map<CastDeviceType, CastProvider> _providers = {};

  CastProvider? _activeProvider;
  CastDevice? _connectedDevice;
  CastState _currentState = CastState.notConnected;
  Duration _lastKnownPosition = Duration.zero;
  PlayerState _localPlayerState = PlayerState.idle;

  final _stateController = StreamController<CastState>.broadcast();
  final _deviceListController = StreamController<List<CastDevice>>.broadcast();
  final _positionController = StreamController<Duration>.broadcast();

  StreamSubscription<CastState>? _providerStateSubscription;
  StreamSubscription<Duration>? _providerPositionSubscription;

  CastController({
    this.config = const CastConfiguration(),
  });

  /// Register a cast provider for a specific device type
  void registerProvider(CastDeviceType type, CastProvider provider) {
    _providers[type] = provider;
  }

  /// Discover available cast devices across all registered providers
  Future<List<CastDevice>> discoverDevices() async {
    if (_providers.isEmpty) {
      return [];
    }

    _updateState(CastState.discovering);

    try {
      final allDevices = <CastDevice>[];

      // Discover devices from all providers in parallel
      final discoveries = _providers.values.map((provider) => provider.discoverDevices());
      final results = await Future.wait(
        discoveries,
        eagerError: false,
      ).timeout(
        config.discoveryTimeout,
        onTimeout: () => List.filled(_providers.length, <CastDevice>[]),
      );

      for (final devices in results) {
        allDevices.addAll(devices);
      }

      _deviceListController.add(allDevices);
      _updateState(CastState.notConnected);

      return allDevices;
    } catch (e) {
      _updateState(CastState.error);
      rethrow;
    }
  }

  /// Connect to a cast device
  Future<void> connect(CastDevice device) async {
    if (_connectedDevice != null) {
      throw StateError('Already connected to a device. Disconnect first.');
    }

    final provider = _providers[device.type];
    if (provider == null) {
      throw StateError('No provider registered for device type: ${device.type}');
    }

    _updateState(CastState.connecting);

    try {
      await provider.connect(device);

      _activeProvider = provider;
      _connectedDevice = device;

      // Subscribe to provider streams
      _providerStateSubscription = provider.castStateStream.listen((state) {
        _updateState(state);
      });

      _providerPositionSubscription = provider.positionStream.listen((position) {
        _lastKnownPosition = position;
        _positionController.add(position);
      });

      _updateState(CastState.connected);
    } catch (e) {
      _updateState(CastState.error);
      _activeProvider = null;
      _connectedDevice = null;
      rethrow;
    }
  }

  /// Disconnect from the current cast device
  Future<void> disconnect() async {
    if (_activeProvider == null || _connectedDevice == null) {
      return;
    }

    _updateState(CastState.disconnecting);

    try {
      // Cancel subscriptions
      await _providerStateSubscription?.cancel();
      await _providerPositionSubscription?.cancel();
      _providerStateSubscription = null;
      _providerPositionSubscription = null;

      // Disconnect from provider
      await _activeProvider!.disconnect();

      _activeProvider = null;
      _connectedDevice = null;

      _updateState(CastState.notConnected);
    } catch (e) {
      _updateState(CastState.error);
      rethrow;
    }
  }

  /// Load media on the cast device
  Future<void> loadMedia(
    MediaSource source, {
    Duration? startPosition,
  }) async {
    _ensureConnected();

    final position = config.preservePositionOnCast ? (startPosition ?? _lastKnownPosition) : null;

    await _activeProvider!.loadMedia(source, startPosition: position);
  }

  /// Play media on the cast device
  Future<void> play() async {
    _ensureConnected();
    await _activeProvider!.play();
  }

  /// Pause media on the cast device
  Future<void> pause() async {
    _ensureConnected();
    await _activeProvider!.pause();
  }

  /// Stop media on the cast device
  Future<void> stop() async {
    _ensureConnected();
    await _activeProvider!.stop();
  }

  /// Seek to a position on the cast device
  Future<void> seekTo(Duration position) async {
    _ensureConnected();
    await _activeProvider!.seekTo(position);
  }

  /// Set playback speed on the cast device
  Future<void> setPlaybackSpeed(double speed) async {
    _ensureConnected();
    await _activeProvider!.setPlaybackSpeed(speed);
  }

  /// Get current playback position
  Future<Duration> getPosition() async {
    _ensureConnected();
    return await _activeProvider!.getPosition();
  }

  /// Get media duration
  Future<Duration> getDuration() async {
    _ensureConnected();
    return await _activeProvider!.getDuration();
  }

  /// Store local player state before casting
  void setLocalPlayerState(PlayerState state, Duration position) {
    _localPlayerState = state;
    _lastKnownPosition = position;
  }

  /// Get the local player state before casting
  PlayerState get localPlayerState => _localPlayerState;

  /// Get the last known position
  Duration get lastKnownPosition => _lastKnownPosition;

  /// Check if should resume local playback on disconnect
  bool get shouldResumeLocalOnDisconnect =>
      config.resumeLocalOnDisconnect && _localPlayerState == PlayerState.playing;

  /// Stream of cast state changes
  Stream<CastState> get castStateStream => _stateController.stream;

  /// Stream of discovered devices
  Stream<List<CastDevice>> get deviceListStream => _deviceListController.stream;

  /// Stream of position updates
  Stream<Duration> get positionStream => _positionController.stream;

  /// Get current cast state
  CastState get currentState => _currentState;

  /// Check if connected to a device
  bool get isConnected => _connectedDevice != null && _activeProvider != null;

  /// Get currently connected device
  CastDevice? get connectedDevice => _connectedDevice;

  /// Get active provider
  CastProvider? get activeProvider => _activeProvider;

  /// Check if casting is available (at least one provider registered)
  bool get isAvailable => _providers.isNotEmpty;

  /// Update cast state and emit event
  void _updateState(CastState state) {
    if (_currentState != state) {
      _currentState = state;
      _stateController.add(state);
    }
  }

  /// Ensure connected to a device
  void _ensureConnected() {
    if (!isConnected) {
      throw StateError('Not connected to a cast device');
    }
  }

  /// Dispose resources
  void dispose() {
    _providerStateSubscription?.cancel();
    _providerPositionSubscription?.cancel();
    _stateController.close();
    _deviceListController.close();
    _positionController.close();

    // Dispose all providers
    for (final provider in _providers.values) {
      provider.dispose();
    }
    _providers.clear();

    _activeProvider = null;
    _connectedDevice = null;
  }
}
