import 'dart:async';
import '../models/media_source.dart';
import '../models/player_state.dart';
import '../models/player_error.dart';
import '../models/player_configuration.dart';
import '../platform/platform_player.dart';
import '../core/buffer_manager.dart';
import '../core/quality_manager.dart';
import '../core/subtitle_engine.dart';
import '../core/fullscreen_controller.dart';
import '../core/gesture_controller.dart';

/// Main controller for the Advanced Media Player
class AdvancedMediaPlayerController {
  PlatformPlayer? _platformPlayer;
  PlayerConfiguration? _configuration;
  MediaSource? _currentSource;
  bool _isInitialized = false;
  double _playbackSpeed = 1.0;

  // Core managers
  BufferManager? _bufferManager;
  QualityManager? _qualityManager;
  SubtitleEngine? _subtitleEngine;
  FullscreenController? _fullscreenController;
  GestureController? _gestureController;

  VideoQuality? _currentQuality;
  List<VideoQuality> _availableQualities = [];

  final _bufferPercentageController = StreamController<double>.broadcast();
  final _subtitleCueController = StreamController<SubtitleCue?>.broadcast();

  /// Create a controller with an optional platform player
  /// If no platform player is provided, one must be set before initialization
  AdvancedMediaPlayerController({PlatformPlayer? platformPlayer})
      : _platformPlayer = platformPlayer {
    _fullscreenController = FullscreenController();
  }

  /// Set the platform player implementation
  /// This must be called before initialize if not provided in constructor
  void setPlatformPlayer(PlatformPlayer player) {
    if (_isInitialized) {
      throw StateError('Cannot set platform player after initialization');
    }
    _platformPlayer = player;
  }

  /// Initialize the player with a media source and optional configuration
  Future<void> initialize(
    MediaSource source, {
    PlayerConfiguration? config,
  }) async {
    if (_platformPlayer == null) {
      throw StateError('Platform player not set. Call setPlatformPlayer() first.');
    }

    _configuration = config ?? const PlayerConfiguration();
    _currentSource = source;

    // Initialize core managers
    _bufferManager = BufferManager(config: _configuration!.bufferConfig);
    _qualityManager = QualityManager(
      onQualityChange: (quality) async {
        await _platformPlayer!.setQuality(quality.id);
      },
    );
    _subtitleEngine = SubtitleEngine();
    _gestureController = GestureController(config: _configuration!.gestureConfig);

    // Initialize the platform player with the source
    await _platformPlayer!.initialize(source);
    _isInitialized = true;

    // Setup buffer state monitoring
    _platformPlayer!.bufferStream.listen((bufferState) {
      _bufferManager?.updateBufferState(bufferState);
      _bufferPercentageController.add(bufferState.bufferPercentage);
    });

    // Load available qualities
    final qualities = await _platformPlayer!.getAvailableQualities();
    _availableQualities = qualities;
    _qualityManager?.updateAvailableQualities(qualities);

    // Setup subtitle stream
    _platformPlayer!.positionStream.listen((position) {
      final cue = _subtitleEngine!.getCurrentCue(position);
      _subtitleCueController.add(cue);
    });

    // Apply initial configuration
    if (_configuration!.startPosition != null) {
      await seekTo(_configuration!.startPosition!);
    }

    if (_configuration!.initialPlaybackSpeed != 1.0) {
      await setPlaybackSpeed(_configuration!.initialPlaybackSpeed);
    }

    // Apply pitch correction setting
    await setPitchCorrection(_configuration!.enablePitchCorrection);

    // Auto-play if configured
    if (_configuration!.autoPlay) {
      await play();
    }
  }

  /// Start or resume playback
  Future<void> play() async {
    _ensureInitialized();
    await _platformPlayer!.play();
  }

  /// Pause playback
  Future<void> pause() async {
    _ensureInitialized();
    await _platformPlayer!.pause();
  }

  /// Stop playback and reset position
  Future<void> stop() async {
    _ensureInitialized();
    await _platformPlayer!.stop();
  }

  /// Seek to a specific position
  Future<void> seekTo(Duration position) async {
    _ensureInitialized();
    await _platformPlayer!.seekTo(position);
  }

  /// Set playback speed (0.25x to 2.0x)
  Future<void> setPlaybackSpeed(double speed) async {
    _ensureInitialized();
    if (speed < 0.25 || speed > 2.0) {
      throw ArgumentError('Playback speed must be between 0.25 and 2.0');
    }
    _playbackSpeed = speed;
    await _platformPlayer!.setPlaybackSpeed(speed);
  }

  /// Get current playback speed
  double get playbackSpeed => _playbackSpeed;

  /// Get the gesture controller
  GestureController? get gestureController => _gestureController;

  /// Seek backward by the configured increment (default 10 seconds)
  Future<void> seekBackward() async {
    _ensureInitialized();
    final currentPos = await positionStream.first;
    final seekIncrement = _gestureController?.config.seekIncrement ?? const Duration(seconds: 10);
    final newPos = currentPos - seekIncrement;
    await seekTo(newPos < Duration.zero ? Duration.zero : newPos);
  }

  /// Seek forward by the configured increment (default 10 seconds)
  Future<void> seekForward() async {
    _ensureInitialized();
    final currentPos = await positionStream.first;
    final duration = await durationStream.first;
    final seekIncrement = _gestureController?.config.seekIncrement ?? const Duration(seconds: 10);
    final newPos = currentPos + seekIncrement;
    await seekTo(newPos > duration ? duration : newPos);
  }

  /// Enable or disable pitch correction
  /// When enabled, audio pitch remains constant regardless of playback speed
  Future<void> setPitchCorrection(bool enabled) async {
    _ensureInitialized();
    await _platformPlayer!.setPitchCorrection(enabled);
  }

  /// Dispose of the player and release all resources
  Future<void> dispose() async {
    await _platformPlayer?.dispose();
    _bufferManager?.dispose();
    _qualityManager?.dispose();
    await _fullscreenController?.dispose();
    await _bufferPercentageController.close();
    await _subtitleCueController.close();

    _platformPlayer = null;
    _configuration = null;
    _currentSource = null;
    _bufferManager = null;
    _qualityManager = null;
    _subtitleEngine = null;
    _fullscreenController = null;
    _isInitialized = false;
  }

  /// Stream of player state changes
  Stream<PlayerState> get playerStateStream {
    _ensureInitialized();
    return _platformPlayer!.stateStream;
  }

  /// Stream of current playback position
  Stream<Duration> get positionStream {
    _ensureInitialized();
    return _platformPlayer!.positionStream;
  }

  /// Stream of total media duration
  Stream<Duration> get durationStream {
    _ensureInitialized();
    return _platformPlayer!.durationStream;
  }

  /// Stream of buffer state changes
  Stream<BufferState> get bufferStateStream {
    _ensureInitialized();
    return _platformPlayer!.bufferStream;
  }

  /// Stream of player errors
  Stream<PlayerError> get errorStream {
    _ensureInitialized();
    return _platformPlayer!.errorStream;
  }

  /// Stream of buffer percentage
  Stream<double> get bufferPercentageStream => _bufferPercentageController.stream;

  /// Stream of subtitle cues
  Stream<SubtitleCue?> get subtitleCueStream => _subtitleCueController.stream;

  /// Get available video qualities
  List<VideoQuality> get availableQualities => _availableQualities;

  /// Get current video quality
  VideoQuality? get currentQuality => _currentQuality;

  /// Set video quality
  Future<void> setQuality(VideoQuality quality) async {
    _ensureInitialized();
    await _qualityManager?.switchQuality(quality);
    _currentQuality = quality;
  }

  /// Enable or disable auto quality adjustment
  Future<void> enableAutoQuality(bool enable) async {
    _ensureInitialized();
    if (enable) {
      _qualityManager?.enableAutoQuality();
    } else {
      _qualityManager?.disableAutoQuality();
    }
  }

  /// Get available subtitle tracks
  Future<List<SubtitleTrack>> get availableSubtitles async {
    _ensureInitialized();
    return await _platformPlayer!.getAvailableSubtitles();
  }

  /// Set subtitle track (null to disable)
  Future<void> setSubtitleTrack(SubtitleTrack? track) async {
    _ensureInitialized();
    await _platformPlayer!.setSubtitle(track?.url);
  }

  /// Load subtitle from content
  Future<void> loadSubtitle(String content, SubtitleFormat format) async {
    _ensureInitialized();
    final cues = await _subtitleEngine!.parseSubtitle(content, format);
    _subtitleEngine!.loadCues(cues);
  }

  /// Toggle fullscreen mode
  Future<void> toggleFullscreen() async {
    await _fullscreenController?.toggleFullscreen();
  }

  /// Enter fullscreen mode
  Future<void> enterFullscreen() async {
    await _fullscreenController?.enterFullscreen();
  }

  /// Exit fullscreen mode
  Future<void> exitFullscreen() async {
    await _fullscreenController?.exitFullscreen();
  }

  /// Check if in fullscreen mode
  bool get isFullscreen => _fullscreenController?.isFullscreen ?? false;

  /// Check if the player is initialized
  bool get isInitialized => _isInitialized;

  /// Get the current configuration
  PlayerConfiguration? get configuration => _configuration;

  /// Get the current media source
  MediaSource? get currentSource => _currentSource;

  /// Ensure the player is initialized before operations
  void _ensureInitialized() {
    if (!_isInitialized || _platformPlayer == null) {
      throw StateError('Player not initialized. Call initialize() first.');
    }
  }
}
