import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import '../models/media_source.dart';
import '../models/player_state.dart';
import '../models/player_error.dart';
import '../models/player_configuration.dart';
import '../platform/platform_player.dart';
import '../platform/error_mapper.dart';
import '../core/buffer_manager.dart';
import '../core/quality_manager.dart';
import '../core/subtitle_engine.dart';
import '../core/fullscreen_controller.dart';
import '../core/gesture_controller.dart';
import '../core/error_recovery_manager.dart';
import '../core/pip_controller.dart';
import '../core/visibility_manager.dart';
import '../core/lifecycle_manager.dart';
import '../core/cast_controller.dart';
import '../core/audio_focus_manager.dart';
import '../core/media_controls_manager.dart';

/// Main controller for the Advanced Media Player
class AdvancedMediaPlayerController {
  PlatformPlayer? _platformPlayer;
  PlayerConfiguration? _configuration;
  MediaSource? _currentSource;
  bool _isInitialized = false;
  double _playbackSpeed = 1.0;
  Duration _currentPosition = Duration.zero;
  PlayerState _currentState = PlayerState.idle;

  // Core managers
  BufferManager? _bufferManager;
  QualityManager? _qualityManager;
  SubtitleEngine? _subtitleEngine;
  FullscreenController? _fullscreenController;
  GestureController? _gestureController;
  ErrorRecoveryManager? _errorRecoveryManager;
  PipController? _pipController;
  VisibilityManager? _visibilityManager;
  LifecycleManager? _lifecycleManager;
  CastController? _castController;
  AudioFocusManager? _audioFocusManager;
  MediaControlsManager? _mediaControlsManager;

  VideoQuality? _currentQuality;
  List<VideoQuality> _availableQualities = [];

  final _bufferPercentageController = StreamController<double>.broadcast();
  final _subtitleCueController = StreamController<SubtitleCue?>.broadcast();
  final _enhancedErrorController = StreamController<PlayerError>.broadcast();
  StreamSubscription<PlayerError>? _platformErrorSubscription;

  /// Create a controller with an optional platform player
  /// If no platform player is provided, one must be set before initialization
  AdvancedMediaPlayerController({
    PlatformPlayer? platformPlayer,
    FullscreenConfiguration? fullscreenConfig,
    PipConfiguration? pipConfig,
    VisibilityConfiguration? visibilityConfig,
    BackgroundConfiguration? backgroundConfig,
    CastConfiguration? castConfig,
    AudioFocusConfiguration? audioFocusConfig,
    MediaControlsConfiguration? mediaControlsConfig,
  }) : _platformPlayer = platformPlayer {
    _fullscreenController = FullscreenController(config: fullscreenConfig);
    _pipController = PipController(config: pipConfig ?? const PipConfiguration());
    _visibilityManager = VisibilityManager(config: visibilityConfig);
    _lifecycleManager = LifecycleManager(config: backgroundConfig);
    _castController = CastController(config: castConfig ?? const CastConfiguration());
    _audioFocusManager = AudioFocusManager(config: audioFocusConfig);
    _mediaControlsManager = MediaControlsManager(config: mediaControlsConfig);
    
    // Setup visibility callbacks
    _visibilityManager?.setCallbacks(
      onReduceRendering: _reduceRendering,
      onRestoreRendering: _restoreRendering,
      onPause: _handleVisibilityPause,
    );
    
    // Setup lifecycle callbacks
    _lifecycleManager?.setCallbacks(
      onPause: _handleLifecyclePause,
      onResume: _handleLifecycleResume,
      onBackground: _handleBackground,
      onForeground: _handleForeground,
      onEnterPip: _handleAutoEnterPip,
    );
    
    // Setup audio focus callbacks
    _audioFocusManager?.setCallbacks(
      onPause: _handleAudioFocusPause,
      onResume: _handleAudioFocusResume,
      onVolumeChange: _handleAudioFocusVolumeChange,
    );
    
    // Setup media controls callbacks
    _mediaControlsManager?.setCallbacks(
      onPlay: _handleMediaControlPlay,
      onPause: _handleMediaControlPause,
      onStop: _handleMediaControlStop,
      onSeekForward: _handleMediaControlSeekForward,
      onSeekBackward: _handleMediaControlSeekBackward,
    );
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
        // Preserve current position before quality switch
        final currentPos = await positionStream.first.timeout(
          const Duration(milliseconds: 500),
          onTimeout: () => Duration.zero,
        );
        
        await _platformPlayer!.setQuality(quality.id);
        
        // Seek back to preserved position if needed (within 100ms tolerance)
        if (currentPos > Duration.zero) {
          final newPos = await positionStream.first.timeout(
            const Duration(milliseconds: 500),
            onTimeout: () => Duration.zero,
          );
          
          // Only seek if position changed significantly (more than 100ms)
          if ((currentPos - newPos).abs() > const Duration(milliseconds: 100)) {
            await _platformPlayer!.seekTo(currentPos);
          }
        }
      },
      onGetCurrentPosition: () {
        // Provide current position synchronously if available
        return _currentPosition;
      },
    );
    _subtitleEngine = SubtitleEngine();
    _gestureController = GestureController(config: _configuration!.gestureConfig);
    _errorRecoveryManager = ErrorRecoveryManager(
      config: _configuration!.errorRecoveryConfig,
    );

    // Setup error handling with automatic recovery
    _platformErrorSubscription = _platformPlayer!.errorStream.listen((error) {
      _handleError(error);
    });

    // Initialize the platform player with retry logic
    await _errorRecoveryManager!.executeWithRetry(
      operationId: 'initialize',
      operation: () => _platformPlayer!.initialize(source),
      onError: (error, attempt) {
        _enhancedErrorController.add(error.copyWith(
          context: {
            'operation': 'initialize',
            'attempt': attempt,
            'source': source.uri,
          },
        ));
      },
      onRetry: (attempt) {
        // Log retry attempt
        print('Retrying initialization (attempt $attempt)...');
      },
    );

    _isInitialized = true;

    // Setup buffer state monitoring
    _platformPlayer!.bufferStream.listen((bufferState) {
      _bufferManager?.updateBufferState(bufferState);
      _bufferPercentageController.add(bufferState.bufferPercentage);
    });

    // Setup state tracking
    _platformPlayer!.stateStream.listen((state) {
      _currentState = state;
    });

    // Setup position tracking for quality manager
    _platformPlayer!.positionStream.listen((position) {
      _currentPosition = position;
      
      // Update subtitle cue
      final cue = _subtitleEngine!.getCurrentCue(position);
      _subtitleCueController.add(cue);
    });

    // Load available qualities
    final qualities = await _platformPlayer!.getAvailableQualities();
    _availableQualities = qualities;
    _qualityManager?.updateAvailableQualities(qualities);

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
    
    // Request audio focus before playing
    if (_audioFocusManager != null) {
      final granted = await _audioFocusManager!.requestAudioFocus();
      if (!granted) {
        print('Audio focus not granted, playing anyway');
      }
    }
    
    await _errorRecoveryManager!.executeWithRetry(
      operationId: 'play',
      operation: () => _platformPlayer!.play(),
      onError: (error, attempt) {
        _enhancedErrorController.add(error.copyWith(
          context: {
            'operation': 'play',
            'attempt': attempt,
          },
        ));
      },
      onRetry: (attempt) {
        print('Retrying play operation (attempt $attempt)...');
      },
    );
    
    // Update media controls
    if (_mediaControlsManager != null && _mediaControlsManager!.isInitialized) {
      await _mediaControlsManager!.updatePlaybackState(
        isPlaying: true,
        position: _currentPosition,
        playbackSpeed: _playbackSpeed,
      );
    }
  }

  /// Pause playback
  Future<void> pause() async {
    _ensureInitialized();
    await _platformPlayer!.pause();
    
    // Update media controls
    if (_mediaControlsManager != null && _mediaControlsManager!.isInitialized) {
      await _mediaControlsManager!.updatePlaybackState(
        isPlaying: false,
        position: _currentPosition,
        playbackSpeed: _playbackSpeed,
      );
    }
  }

  /// Stop playback and reset position
  Future<void> stop() async {
    _ensureInitialized();
    await _platformPlayer!.stop();
    
    // Abandon audio focus
    if (_audioFocusManager != null) {
      await _audioFocusManager!.abandonAudioFocus();
    }
    
    // Hide media controls
    if (_mediaControlsManager != null && _mediaControlsManager!.isInitialized) {
      await _mediaControlsManager!.hide();
    }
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
  /// This ensures proper cleanup of all platform resources, streams, and listeners
  Future<void> dispose() async {
    // Mark as not initialized to prevent further operations
    _isInitialized = false;

    // Cancel all stream subscriptions
    await _platformErrorSubscription?.cancel();
    _platformErrorSubscription = null;

    // Dispose platform player (releases native resources)
    try {
      await _platformPlayer?.dispose();
    } catch (e) {
      print('Error disposing platform player: $e');
    }

    // Dispose all managers (cancels timers, closes streams)
    _bufferManager?.dispose();
    _qualityManager?.dispose();
    _errorRecoveryManager?.dispose();
    _gestureController = null; // No dispose needed, stateless
    _subtitleEngine = null; // No dispose needed, stateless

    // Dispose controllers with async cleanup
    try {
      await _fullscreenController?.dispose();
    } catch (e) {
      print('Error disposing fullscreen controller: $e');
    }

    _pipController?.dispose();

    // Dispose visibility manager
    _visibilityManager?.dispose();
    
    // Dispose lifecycle manager
    _lifecycleManager?.dispose();

    // Dispose cast controller
    _castController?.dispose();

    // Dispose audio focus manager
    _audioFocusManager?.dispose();
    
    // Dispose media controls manager
    await _mediaControlsManager?.dispose();

    // Close all stream controllers
    await _bufferPercentageController.close();
    await _subtitleCueController.close();
    await _enhancedErrorController.close();

    // Clear all references to allow garbage collection
    _platformPlayer = null;
    _configuration = null;
    _currentSource = null;
    _bufferManager = null;
    _qualityManager = null;
    _subtitleEngine = null;
    _fullscreenController = null;
    _errorRecoveryManager = null;
    _pipController = null;
    _gestureController = null;
    _visibilityManager = null;
    _lifecycleManager = null;
    _castController = null;
    _audioFocusManager = null;
    _mediaControlsManager = null;
    _currentQuality = null;
    _availableQualities = [];
  }

  /// Handle errors from the platform player
  void _handleError(PlayerError error) {
    // Add context to the error
    final enhancedError = error.copyWith(
      context: {
        ...?error.context,
        'playerState': _currentState.toString(),
        'currentSource': _currentSource?.uri,
        'position': _currentPosition.toString(),
      },
    );

    // Emit the enhanced error
    _enhancedErrorController.add(enhancedError);

    // Attempt automatic recovery for recoverable errors
    if (error.isRecoverable && _errorRecoveryManager != null) {
      _attemptErrorRecovery(error);
    }
  }

  /// Attempt to recover from an error
  Future<void> _attemptErrorRecovery(PlayerError error) async {
    final operationId = 'recovery_${error.code}';
    
    if (!_errorRecoveryManager!.shouldRetry(error, operationId)) {
      return;
    }

    try {
      // Determine recovery strategy based on error code
      switch (error.code) {
        case PlayerErrorCode.networkError:
          // For network errors, try to reinitialize
          if (_currentSource != null) {
            await _errorRecoveryManager!.executeWithRetry(
              operationId: operationId,
              operation: () async {
                await _platformPlayer!.initialize(_currentSource!);
                // Resume playback if it was playing
                if (_currentState == PlayerState.playing) {
                  await _platformPlayer!.play();
                }
              },
              onError: (err, attempt) {
                _enhancedErrorController.add(err.copyWith(
                  context: {
                    'operation': 'recovery',
                    'originalError': error.code.toString(),
                    'attempt': attempt,
                  },
                ));
              },
            );
          }
          break;

        case PlayerErrorCode.decodingError:
          // For decoding errors, try seeking to a different position
          if (_currentPosition > Duration.zero) {
            await _errorRecoveryManager!.executeWithRetry(
              operationId: operationId,
              operation: () async {
                // Seek forward by 1 second to skip corrupted data
                final newPosition = _currentPosition + const Duration(seconds: 1);
                await _platformPlayer!.seekTo(newPosition);
              },
              onError: (err, attempt) {
                _enhancedErrorController.add(err.copyWith(
                  context: {
                    'operation': 'recovery',
                    'originalError': error.code.toString(),
                    'attempt': attempt,
                  },
                ));
              },
            );
          }
          break;

        default:
          // No automatic recovery for other error types
          break;
      }
    } catch (e) {
      // Recovery failed, emit the error
      final recoveryError = ErrorMapper.mapException(
        e,
        defaultMessage: 'Error recovery failed',
        context: {
          'originalError': error.code.toString(),
        },
      );
      _enhancedErrorController.add(recoveryError);
    }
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
    return _enhancedErrorController.stream;
  }

  /// Stream of buffer percentage
  Stream<double> get bufferPercentageStream => _bufferPercentageController.stream;

  /// Stream of subtitle cues
  Stream<SubtitleCue?> get subtitleCueStream => _subtitleCueController.stream;

  /// Stream of quality state changes
  Stream<QualityState>? get qualityStateStream => _qualityManager?.qualityStateStream;

  /// Get available video qualities
  List<VideoQuality> get availableQualities => _availableQualities;

  /// Get current video quality
  VideoQuality? get currentQuality => _currentQuality;

  /// Set video quality
  Future<void> setQuality(VideoQuality quality) async {
    _ensureInitialized();
    await _qualityManager?.switchQuality(quality, currentPosition: _currentPosition);
    _currentQuality = quality;
  }

  /// Enable or disable auto quality adjustment
  Future<void> enableAutoQuality(bool enable) async {
    _ensureInitialized();
    if (enable) {
      await _qualityManager?.enableAutoQuality();
    } else {
      _qualityManager?.disableAutoQuality();
    }
  }

  /// Update network metrics for adaptive quality
  void updateNetworkMetrics(NetworkMetrics metrics) {
    _ensureInitialized();
    _bufferManager?.updateNetworkConditions(metrics);
    _qualityManager?.updateNetworkMetrics(metrics);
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
  Future<void> toggleFullscreen({
    FullscreenOrientation? orientation,
  }) async {
    // Preserve player state
    final isPlaying = await playerStateStream.first == PlayerState.playing;
    _fullscreenController?.setPlayerState(wasPlaying: isPlaying);
    
    await _fullscreenController?.toggleFullscreen(orientation: orientation);
  }

  /// Enter fullscreen mode
  Future<void> enterFullscreen({
    FullscreenOrientation? orientation,
  }) async {
    // Preserve player state
    final isPlaying = await playerStateStream.first == PlayerState.playing;
    _fullscreenController?.setPlayerState(wasPlaying: isPlaying);
    
    await _fullscreenController?.enterFullscreen(orientation: orientation);
  }

  /// Exit fullscreen mode
  Future<void> exitFullscreen() async {
    await _fullscreenController?.exitFullscreen();
  }

  /// Check if in fullscreen mode
  bool get isFullscreen => _fullscreenController?.isFullscreen ?? false;
  
  /// Get fullscreen state stream
  Stream<FullscreenState>? get fullscreenStateStream => _fullscreenController?.stateStream;
  
  /// Get fullscreen controller
  FullscreenController? get fullscreenController => _fullscreenController;
  
  /// Handle device orientation changes
  void handleOrientationChange(DeviceOrientation orientation) {
    _fullscreenController?.handleOrientationChange(orientation);
  }
  
  /// Check if Picture-in-Picture is supported
  Future<bool> isPipSupported() async {
    return await _pipController?.isSupported() ?? false;
  }
  
  /// Enter Picture-in-Picture mode
  Future<bool> enablePictureInPicture() async {
    _ensureInitialized();
    return await _pipController?.enterPip() ?? false;
  }
  
  /// Exit Picture-in-Picture mode
  Future<bool> disablePictureInPicture() async {
    return await _pipController?.exitPip() ?? false;
  }
  
  /// Configure Picture-in-Picture behavior
  Future<void> configurePip({
    bool? autoEnterOnBackground,
    bool? pauseOnExit,
  }) async {
    await _pipController?.configure(
      autoEnterOnBackground: autoEnterOnBackground,
      pauseOnExit: pauseOnExit,
    );
  }
  
  /// Get current PiP state
  PipState get pipState => _pipController?.currentState ?? PipState.notSupported;
  
  /// Stream of PiP state changes
  Stream<PipState>? get pipStateStream => _pipController?.stateStream;
  
  /// Check if currently in PiP mode
  bool get isInPipMode => _pipController?.isInPipMode ?? false;

  /// Update player visibility for optimization
  /// This should be called when the player widget visibility changes
  /// @param visibleFraction: Fraction of the player that is visible (0.0 to 1.0)
  void updateVisibility(double visibleFraction) {
    _visibilityManager?.updateVisibility(visibleFraction);
  }
  
  /// Get current visibility state
  VisibilityState? get visibilityState => _visibilityManager?.currentState;
  
  /// Stream of visibility state changes
  Stream<VisibilityState>? get visibilityStateStream => _visibilityManager?.stateStream;
  
  /// Check if player is visible
  bool get isVisible => _visibilityManager?.isVisible ?? true;
  
  /// Reduce rendering when player is not visible
  void _reduceRendering() {
    // Platform-specific optimization to reduce rendering overhead
    // When the player is not visible, we can reduce resource usage
    
    // For multiple players, this helps optimize memory usage
    // by reducing the rendering priority of hidden players
    
    // Note: The actual platform-level optimization would be implemented
    // in the platform player (e.g., reducing video decoder priority,
    // pausing video track while maintaining audio, etc.)
    
    // For now, we can at least stop position updates to reduce CPU usage
    // The platform player implementations can override this for deeper optimizations
    
    if (_platformPlayer != null && _isInitialized) {
      // Platform players can implement their own optimization
      // For example, ExoPlayer can reduce surface rendering
      // AVPlayer can reduce video output priority
      // HTML5 can reduce requestAnimationFrame calls
    }
  }
  
  /// Restore normal rendering when player becomes visible
  void _restoreRendering() {
    // Restore normal rendering operations
    // This ensures smooth playback when the player becomes visible again
    
    if (_platformPlayer != null && _isInitialized) {
      // Platform players can restore their normal rendering priority
    }
  }
  
  /// Handle pause when player becomes hidden (if configured)
  void _handleVisibilityPause() {
    if (_isInitialized && _currentState == PlayerState.playing) {
      pause();
    }
  }
  
  /// Handle lifecycle pause event
  void _handleLifecyclePause() {
    if (_isInitialized && _currentState == PlayerState.playing) {
      _lifecycleManager?.setWasPlaying(true);
      pause();
    } else {
      _lifecycleManager?.setWasPlaying(false);
    }
  }
  
  /// Handle lifecycle resume event
  void _handleLifecycleResume() {
    if (_isInitialized && _lifecycleManager?.wasPlayingBeforeBackground == true) {
      play();
    }
  }
  
  /// Handle app going to background
  void _handleBackground() {
    if (!_isInitialized) return;
    
    // Store current playing state
    final isPlaying = _currentState == PlayerState.playing;
    _lifecycleManager?.setWasPlaying(isPlaying);
    
    // Pause playback if background playback is disabled
    if (isPlaying) {
      pause();
    }
  }
  
  /// Handle app coming to foreground
  void _handleForeground() {
    if (!_isInitialized) return;
    
    // Resume playback if it was playing before background
    if (_lifecycleManager?.wasPlayingBeforeBackground == true) {
      play();
    }
  }
  
  /// Handle automatic PiP entry on background
  void _handleAutoEnterPip() {
    if (_isInitialized && _currentState == PlayerState.playing) {
      enablePictureInPicture();
    }
  }
  
  /// Get lifecycle state stream
  Stream<AppLifecycleState>? get lifecycleStateStream => _lifecycleManager?.stateStream;
  
  /// Check if app is in background
  bool get isInBackground => _lifecycleManager?.isInBackground ?? false;
  
  /// Check if app is in foreground
  bool get isInForeground => _lifecycleManager?.isInForeground ?? true;

  // Audio focus functionality
  
  /// Handle audio focus pause
  void _handleAudioFocusPause() {
    if (_isInitialized && _currentState == PlayerState.playing) {
      pause();
    }
  }
  
  /// Handle audio focus resume
  void _handleAudioFocusResume() {
    if (_isInitialized && _currentState == PlayerState.paused) {
      play();
    }
  }
  
  /// Handle audio focus volume change (ducking)
  void _handleAudioFocusVolumeChange(double volume) {
    // Platform players should implement volume control
    // For now, we just track the volume change
    print('Audio focus volume changed to: $volume');
  }
  
  /// Handle audio focus change from platform
  void handleAudioFocusChange(AudioFocusChange change) {
    final isPlaying = _currentState == PlayerState.playing;
    _audioFocusManager?.handleFocusChange(change, isPlaying: isPlaying);
  }
  
  /// Get audio focus state stream
  Stream<AudioFocusChange>? get audioFocusChangeStream => _audioFocusManager?.focusChangeStream;
  
  /// Check if has audio focus
  bool get hasAudioFocus => _audioFocusManager?.hasAudioFocus ?? false;
  
  // Media controls functionality
  
  /// Handle media control play action
  void _handleMediaControlPlay() {
    if (_isInitialized) {
      play();
    }
  }
  
  /// Handle media control pause action
  void _handleMediaControlPause() {
    if (_isInitialized) {
      pause();
    }
  }
  
  /// Handle media control stop action
  void _handleMediaControlStop() {
    if (_isInitialized) {
      stop();
    }
  }
  
  /// Handle media control seek forward action
  void _handleMediaControlSeekForward() {
    if (_isInitialized) {
      seekForward();
    }
  }
  
  /// Handle media control seek backward action
  void _handleMediaControlSeekBackward() {
    if (_isInitialized) {
      seekBackward();
    }
  }
  
  /// Update media metadata for platform controls
  Future<void> updateMediaMetadata(MediaMetadata metadata) async {
    if (_mediaControlsManager != null) {
      await _mediaControlsManager!.updateMetadata(metadata);
    }
  }
  
  /// Show platform media controls
  Future<void> showMediaControls() async {
    if (_mediaControlsManager != null) {
      await _mediaControlsManager!.show();
    }
  }
  
  /// Hide platform media controls
  Future<void> hideMediaControls() async {
    if (_mediaControlsManager != null) {
      await _mediaControlsManager!.hide();
    }
  }
  
  /// Get media control action stream
  Stream<MediaControlAction>? get mediaControlActionStream => _mediaControlsManager?.actionStream;
  
  /// Check if media controls are initialized
  bool get areMediaControlsInitialized => _mediaControlsManager?.isInitialized ?? false;

  // Casting functionality

  /// Register a cast provider for a specific device type
  void registerCastProvider(CastDeviceType type, CastProvider provider) {
    _castController?.registerProvider(type, provider);
  }

  /// Discover available cast devices
  Future<List<CastDevice>> discoverCastDevices() async {
    if (_castController == null) {
      return [];
    }
    return await _castController!.discoverDevices();
  }

  /// Start casting to a device
  Future<void> startCasting(CastDevice device) async {
    _ensureInitialized();

    if (_castController == null) {
      throw StateError('Cast controller not initialized');
    }

    // Store current player state and position
    final currentState = _currentState;
    final currentPosition = _currentPosition;
    _castController!.setLocalPlayerState(currentState, currentPosition);

    // Connect to the cast device
    await _castController!.connect(device);

    // Load media on the cast device
    if (_currentSource != null) {
      await _castController!.loadMedia(_currentSource!, startPosition: currentPosition);

      // Resume playback if it was playing
      if (currentState == PlayerState.playing) {
        await _castController!.play();
      }
    }

    // Pause local playback
    if (currentState == PlayerState.playing) {
      await pause();
    }
  }

  /// Stop casting and return to local playback
  Future<void> stopCasting() async {
    if (_castController == null || !_castController!.isConnected) {
      return;
    }

    // Get current position from cast device
    Duration castPosition = Duration.zero;
    try {
      castPosition = await _castController!.getPosition();
    } catch (_) {
      castPosition = _castController!.lastKnownPosition;
    }

    // Disconnect from cast device
    await _castController!.disconnect();

    // Resume local playback if configured
    if (_castController!.shouldResumeLocalOnDisconnect && _isInitialized) {
      // Seek to the position from cast device if available
      if (castPosition > Duration.zero) {
        await seekTo(castPosition);
      }

      // Resume playback
      await play();
    }
  }

  /// Check if currently casting
  bool get isCasting => _castController?.isConnected ?? false;

  /// Get currently connected cast device
  CastDevice? get connectedCastDevice => _castController?.connectedDevice;

  /// Get cast state
  CastState get castState => _castController?.currentState ?? CastState.notConnected;

  /// Stream of cast state changes
  Stream<CastState>? get castStateStream => _castController?.castStateStream;

  /// Stream of discovered cast devices
  Stream<List<CastDevice>>? get castDeviceListStream => _castController?.deviceListStream;

  /// Check if casting is available
  bool get isCastingAvailable => _castController?.isAvailable ?? false;

  /// Control playback on cast device
  Future<void> castPlay() async {
    if (!isCasting) {
      throw StateError('Not connected to a cast device');
    }
    await _castController!.play();
  }

  /// Pause playback on cast device
  Future<void> castPause() async {
    if (!isCasting) {
      throw StateError('Not connected to a cast device');
    }
    await _castController!.pause();
  }

  /// Seek on cast device
  Future<void> castSeekTo(Duration position) async {
    if (!isCasting) {
      throw StateError('Not connected to a cast device');
    }
    await _castController!.seekTo(position);
  }

  /// Set playback speed on cast device
  Future<void> castSetPlaybackSpeed(double speed) async {
    if (!isCasting) {
      throw StateError('Not connected to a cast device');
    }
    await _castController!.setPlaybackSpeed(speed);
  }

  /// Get position from cast device
  Future<Duration> getCastPosition() async {
    if (!isCasting) {
      throw StateError('Not connected to a cast device');
    }
    return await _castController!.getPosition();
  }

  /// Get duration from cast device
  Future<Duration> getCastDuration() async {
    if (!isCasting) {
      throw StateError('Not connected to a cast device');
    }
    return await _castController!.getDuration();
  }

  /// Check if the player is initialized
  bool get isInitialized => _isInitialized;

  /// Check if the player has been disposed
  bool get isDisposed => !_isInitialized && _platformPlayer == null;

  /// Get the current configuration
  PlayerConfiguration? get configuration => _configuration;

  /// Get the current media source
  MediaSource? get currentSource => _currentSource;

  /// Ensure the player is initialized before operations
  void _ensureInitialized() {
    if (isDisposed) {
      throw StateError('Player has been disposed. Create a new controller instance.');
    }
    if (!_isInitialized || _platformPlayer == null) {
      throw StateError('Player not initialized. Call initialize() first.');
    }
  }
}
