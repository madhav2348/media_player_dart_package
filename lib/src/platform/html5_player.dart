import 'dart:async';
import 'dart:html' as html;
import '../models/media_source.dart';
import '../models/player_state.dart';
import '../models/player_error.dart';
import 'platform_player.dart';
import 'hls_support.dart';
import 'error_mapper.dart';

/// HTML5 video element implementation of PlatformPlayer for Web platform
class Html5Player implements PlatformPlayer {
  html.VideoElement? _videoElement;
  dynamic _hlsInstance; // HLS.js instance if using HLS
  
  final _stateController = StreamController<PlayerState>.broadcast();
  final _positionController = StreamController<Duration>.broadcast();
  final _durationController = StreamController<Duration>.broadcast();
  final _bufferController = StreamController<BufferState>.broadcast();
  final _errorController = StreamController<PlayerError>.broadcast();
  final _qualityChangeController = StreamController<int>.broadcast();

  PlayerState _currentState = PlayerState.idle;
  Timer? _positionTimer;
  Timer? _bufferTimer;
  bool _usingHls = false;

  /// Get the underlying video element (for rendering)
  html.VideoElement? get videoElement => _videoElement;
  
  /// Stream of quality level changes (HLS only)
  Stream<int> get qualityChangeStream => _qualityChangeController.stream;

  @override
  Future<void> initialize(MediaSource source) async {
    _currentState = PlayerState.loading;
    _stateController.add(_currentState);

    // Create video element if it doesn't exist
    _videoElement ??= html.VideoElement();
    
    // Set up event listeners
    _setupEventListeners();

    // Determine if we need HLS.js for this source
    final url = source.uri;
    _usingHls = false;

    if (HlsSupport.isHlsUrl(url)) {
      // Check if HLS is natively supported
      if (HlsSupport.isHlsNativelySupported(_videoElement!)) {
        // Use native HLS support (Safari)
        _videoElement!.src = url;
      } else if (HlsSupport.isHlsJsAvailable()) {
        // Use HLS.js for browsers without native HLS support
        try {
          _hlsInstance = HlsSupport.attachHls(
            _videoElement!, 
            url,
            onQualityChange: (level) {
              _qualityChangeController.add(level);
            },
          );
          _usingHls = true;
        } catch (e) {
          final error = ErrorMapper.mapException(
            e,
            defaultMessage: 'Failed to initialize HLS playback',
            defaultCode: PlayerErrorCode.unsupportedFormat,
            context: {
              'url': url,
              'operation': 'hls_initialization',
            },
          );
          _errorController.add(error);
          return;
        }
      } else {
        // HLS not supported
        final error = ErrorMapper.createUnsupportedFormatError(
          format: 'HLS',
          context: {
            'url': url,
            'reason': 'HLS.js library not found',
          },
        );
        _errorController.add(error);
        return;
      }
    } else if (HlsSupport.isDashUrl(url)) {
      // DASH support would require dash.js
      final error = ErrorMapper.createUnsupportedFormatError(
        format: 'DASH',
        context: {
          'url': url,
          'reason': 'DASH.js integration pending',
        },
      );
      _errorController.add(error);
      return;
    } else {
      // Standard formats (MP4, WebM, MP3, AAC, etc.)
      _videoElement!.src = url;
    }
    
    // Apply headers if needed (note: headers are limited in browser context)
    if (source.headers != null && source.headers!.isNotEmpty) {
      // Headers cannot be directly set on HTML5 video element
      // This would require using fetch API with custom headers
      print('Warning: Custom headers are not fully supported in HTML5 video');
    }

    // Set appropriate MIME type hints for better format detection
    _setMimeTypeHints(url);

    // Load the video (only if not using HLS.js, as it handles loading)
    if (!_usingHls) {
      _videoElement!.load();
    }

    // Start monitoring position and buffer
    _startPositionTimer();
    _startBufferTimer();
  }

  /// Set MIME type hints for better format detection
  void _setMimeTypeHints(String url) {
    if (_videoElement == null) return;

    final lowerUrl = url.toLowerCase();
    
    // Set preload attribute for better buffering
    _videoElement!.preload = 'auto';
    
    // Enable CORS for cross-origin content
    _videoElement!.crossOrigin = 'anonymous';
    
    // Set type attribute based on file extension
    if (lowerUrl.endsWith('.mp4')) {
      _videoElement!.setAttribute('type', 'video/mp4');
    } else if (lowerUrl.endsWith('.webm')) {
      _videoElement!.setAttribute('type', 'video/webm');
    } else if (lowerUrl.endsWith('.ogg') || lowerUrl.endsWith('.ogv')) {
      _videoElement!.setAttribute('type', 'video/ogg');
    } else if (lowerUrl.endsWith('.mp3')) {
      _videoElement!.setAttribute('type', 'audio/mpeg');
    } else if (lowerUrl.endsWith('.aac')) {
      _videoElement!.setAttribute('type', 'audio/aac');
    } else if (lowerUrl.endsWith('.wav')) {
      _videoElement!.setAttribute('type', 'audio/wav');
    } else if (lowerUrl.endsWith('.flac')) {
      _videoElement!.setAttribute('type', 'audio/flac');
    }
  }

  void _setupEventListeners() {
    if (_videoElement == null) return;

    // State change events
    _videoElement!.onLoadedMetadata.listen((_) {
      _updateState(PlayerState.ready);
      final duration = _videoElement!.duration;
      if (!duration.isNaN && !duration.isInfinite) {
        _durationController.add(Duration(milliseconds: (duration * 1000).round()));
      }
    });

    _videoElement!.onCanPlay.listen((_) {
      if (_currentState == PlayerState.loading) {
        _updateState(PlayerState.ready);
      }
    });

    _videoElement!.onPlaying.listen((_) {
      _updateState(PlayerState.playing);
    });

    _videoElement!.onPause.listen((_) {
      if (_currentState != PlayerState.completed) {
        _updateState(PlayerState.paused);
      }
    });

    _videoElement!.onEnded.listen((_) {
      _updateState(PlayerState.completed);
      _positionTimer?.cancel();
    });

    _videoElement!.onWaiting.listen((_) {
      _updateState(PlayerState.buffering);
    });

    _videoElement!.onCanPlayThrough.listen((_) {
      if (_currentState == PlayerState.buffering) {
        _updateState(PlayerState.ready);
      }
    });

    // Error handling
    _videoElement!.onError.listen((event) {
      _handleMediaError();
    });

    // Seeking events
    _videoElement!.onSeeking.listen((_) {
      // Could emit buffering state during seek
    });

    _videoElement!.onSeeked.listen((_) {
      // Seek completed
      _emitCurrentPosition();
    });
  }

  void _handleMediaError() {
    final error = _videoElement?.error;
    PlayerError playerError;

    if (error != null) {
      final errorMessage = _getMediaErrorMessage(error.code);
      playerError = ErrorMapper.mapWebMediaError(
        error.code,
        errorMessage,
        originalError: error,
        context: {
          'url': _videoElement?.src,
          'networkState': _videoElement?.networkState,
          'readyState': _videoElement?.readyState,
        },
      );
    } else {
      playerError = PlayerError(
        code: PlayerErrorCode.unknown,
        message: 'Unknown media error',
        timestamp: DateTime.now(),
        isRecoverable: false,
      );
    }

    _updateState(PlayerState.error);
    _errorController.add(playerError);
  }

  String _getMediaErrorMessage(int code) {
    switch (code) {
      case html.MediaError.MEDIA_ERR_ABORTED:
        return 'Media loading aborted';
      case html.MediaError.MEDIA_ERR_NETWORK:
        return 'Network error while loading media';
      case html.MediaError.MEDIA_ERR_DECODE:
        return 'Error decoding media';
      case html.MediaError.MEDIA_ERR_SRC_NOT_SUPPORTED:
        return 'Media format not supported';
      default:
        return 'Unknown media error';
    }
  }

  void _updateState(PlayerState newState) {
    if (_currentState != newState) {
      _currentState = newState;
      _stateController.add(_currentState);
    }
  }

  void _startPositionTimer() {
    _positionTimer?.cancel();
    _positionTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      _emitCurrentPosition();
    });
  }

  void _emitCurrentPosition() {
    if (_videoElement == null) return;
    
    final currentTime = _videoElement!.currentTime;
    if (!currentTime.isNaN) {
      _positionController.add(Duration(milliseconds: (currentTime * 1000).round()));
    }
  }

  void _startBufferTimer() {
    _bufferTimer?.cancel();
    _bufferTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      _emitBufferState();
    });
  }

  void _emitBufferState() {
    if (_videoElement == null) return;
    
    final buffered = _videoElement!.buffered;
    final duration = _videoElement!.duration;
    
    if (buffered != null && buffered.length > 0 && !duration.isNaN) {
      // Get the end of the last buffered range
      final bufferedEnd = buffered.end(buffered.length - 1);
      final bufferedDuration = Duration(milliseconds: (bufferedEnd * 1000).round());
      final bufferPercentage = duration > 0 ? bufferedEnd / duration : 0.0;
      
      _bufferController.add(BufferState(
        bufferedDuration: bufferedDuration,
        bufferPercentage: bufferPercentage.clamp(0.0, 1.0),
        isBuffering: _currentState == PlayerState.buffering,
      ));
    }
  }

  @override
  Future<void> play() async {
    if (_videoElement == null) {
      throw StateError('Player not initialized');
    }

    try {
      await _videoElement!.play();
    } catch (e) {
      final error = ErrorMapper.mapException(
        e,
        defaultMessage: 'Failed to start playback',
        defaultCode: PlayerErrorCode.unknown,
        context: {
          'operation': 'play',
          'url': _videoElement?.src,
        },
      );
      _errorController.add(error);
      rethrow;
    }
  }

  @override
  Future<void> pause() async {
    if (_videoElement == null) {
      throw StateError('Player not initialized');
    }

    _videoElement!.pause();
  }

  @override
  Future<void> stop() async {
    if (_videoElement == null) {
      throw StateError('Player not initialized');
    }

    _videoElement!.pause();
    _videoElement!.currentTime = 0;
    _updateState(PlayerState.ready);
  }

  @override
  Future<void> seekTo(Duration position) async {
    if (_videoElement == null) {
      throw StateError('Player not initialized');
    }

    final duration = _videoElement!.duration;
    if (duration.isNaN) {
      throw StateError('Media duration not available');
    }

    final positionSeconds = position.inMilliseconds / 1000.0;
    if (positionSeconds < 0 || positionSeconds > duration) {
      throw ArgumentError('Position out of range');
    }

    _videoElement!.currentTime = positionSeconds;
  }

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    if (_videoElement == null) {
      throw StateError('Player not initialized');
    }

    if (speed < 0.25 || speed > 2.0) {
      throw ArgumentError('Speed must be between 0.25 and 2.0');
    }

    _videoElement!.playbackRate = speed;
    
    // Note: HTML5 video element automatically applies pitch correction
    // The preservesPitch property (formerly mozPreservesPitch/webkitPreservesPitch)
    // is true by default in modern browsers
  }

  @override
  Future<void> setPitchCorrection(bool enabled) async {
    if (_videoElement == null) {
      throw StateError('Player not initialized');
    }

    // Set the preservesPitch property (supported in modern browsers)
    // This property maintains audio pitch when playback rate changes
    try {
      // Try the standard property first
      _videoElement!.setAttribute('preservesPitch', enabled.toString());
      
      // Also try vendor-prefixed versions for older browsers
      _videoElement!.setAttribute('mozPreservesPitch', enabled.toString());
      _videoElement!.setAttribute('webkitPreservesPitch', enabled.toString());
    } catch (e) {
      // Pitch correction might not be supported in this browser
      print('Warning: Pitch correction not supported in this browser');
    }
  }

  @override
  Future<void> dispose() async {
    _positionTimer?.cancel();
    _bufferTimer?.cancel();

    // Destroy HLS instance if using HLS.js
    if (_usingHls && _hlsInstance != null) {
      HlsSupport.destroyHls(_hlsInstance);
      _hlsInstance = null;
    }

    if (_videoElement != null) {
      _videoElement!.pause();
      _videoElement!.src = '';
      _videoElement!.load();
      _videoElement = null;
    }

    await _stateController.close();
    await _positionController.close();
    await _durationController.close();
    await _bufferController.close();
    await _errorController.close();
    await _qualityChangeController.close();
  }

  @override
  Stream<PlayerState> get stateStream => _stateController.stream;

  @override
  Stream<Duration> get positionStream => _positionController.stream;

  @override
  Stream<Duration> get durationStream => _durationController.stream;

  @override
  Stream<BufferState> get bufferStream => _bufferController.stream;

  @override
  Stream<PlayerError> get errorStream => _errorController.stream;

  @override
  Future<void> setQuality(String qualityId) async {
    // If using HLS.js, we can switch quality levels
    if (_usingHls && _hlsInstance != null) {
      try {
        // Store current position for preservation
        final currentTime = _videoElement?.currentTime ?? 0;
        final wasPlaying = _videoElement?.paused == false;
        
        final levelIndex = int.tryParse(qualityId);
        if (levelIndex != null) {
          if (levelIndex == -1 || qualityId == 'auto') {
            HlsSupport.enableHlsAutoQuality(_hlsInstance);
          } else {
            HlsSupport.setHlsQuality(_hlsInstance, levelIndex);
          }
          
          // Wait a bit for quality switch to take effect
          await Future.delayed(const Duration(milliseconds: 100));
          
          // Preserve position after quality switch
          if (_videoElement != null && currentTime > 0) {
            _videoElement!.currentTime = currentTime;
          }
          
          // Resume playback if it was playing
          if (wasPlaying && _videoElement != null) {
            await _videoElement!.play();
          }
        }
      } catch (e) {
        print('Error setting quality: $e');
        final error = ErrorMapper.mapException(
          e,
          defaultMessage: 'Failed to switch quality',
          defaultCode: PlayerErrorCode.unknown,
          context: {
            'operation': 'setQuality',
            'qualityId': qualityId,
          },
        );
        _errorController.add(error);
      }
    } else {
      // HTML5 video doesn't have built-in quality switching for non-HLS
      print('Quality switching only supported for HLS streams');
    }
  }

  @override
  Future<List<VideoQuality>> getAvailableQualities() async {
    // If using HLS.js, we can get quality levels
    if (_usingHls && _hlsInstance != null) {
      try {
        final qualitiesData = HlsSupport.getHlsQualities(_hlsInstance);
        final qualities = qualitiesData.map((q) => VideoQuality(
          id: q['id'] as String,
          width: q['width'] as int,
          height: q['height'] as int,
          bitrate: q['bitrate'] as int,
          label: q['label'] as String,
        )).toList();
        
        // Add auto quality option
        if (qualities.isNotEmpty) {
          qualities.insert(0, const VideoQuality(
            id: 'auto',
            width: 0,
            height: 0,
            bitrate: 0,
            label: 'Auto',
          ));
        }
        
        return qualities;
      } catch (e) {
        print('Error getting qualities: $e');
      }
    }
    
    // HTML5 video doesn't expose quality information directly
    // Return empty list for non-HLS streams
    return [];
  }

  @override
  Future<void> setSubtitle(String? subtitleUrl) async {
    if (_videoElement == null) {
      throw StateError('Player not initialized');
    }

    // Remove existing text tracks
    final tracks = _videoElement!.textTracks;
    if (tracks != null) {
      for (var i = 0; i < tracks.length; i++) {
        final track = tracks[i];
        if (track != null) {
          track.mode = 'disabled';
        }
      }
    }

    // Add new subtitle track if provided
    if (subtitleUrl != null) {
      final trackElement = html.TrackElement();
      trackElement.kind = 'subtitles';
      trackElement.src = subtitleUrl;
      trackElement.label = 'Subtitles';
      trackElement.setAttribute('default', '');
      
      _videoElement!.append(trackElement);
    }
  }

  @override
  Future<List<SubtitleTrack>> getAvailableSubtitles() async {
    if (_videoElement == null) {
      return [];
    }

    final tracks = _videoElement!.textTracks;
    if (tracks == null || tracks.length == 0) {
      return [];
    }

    final subtitleTracks = <SubtitleTrack>[];
    for (var i = 0; i < tracks.length; i++) {
      final track = tracks[i];
      if (track != null && track.kind == 'subtitles') {
        subtitleTracks.add(SubtitleTrack(
          id: i.toString(),
          language: track.language,
          label: track.label.isNotEmpty ? track.label : 'Track $i',
          url: null, // URL not accessible from TextTrack
        ));
      }
    }

    return subtitleTracks;
  }
}
