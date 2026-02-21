import 'dart:async';
import 'package:flutter/services.dart';

/// Media control action types
enum MediaControlAction {
  /// Play action
  play,
  
  /// Pause action
  pause,
  
  /// Stop action
  stop,
  
  /// Next track action
  next,
  
  /// Previous track action
  previous,
  
  /// Seek forward action
  seekForward,
  
  /// Seek backward action
  seekBackward,
}

/// Media metadata for platform controls
class MediaMetadata {
  /// Title of the media
  final String title;
  
  /// Artist or author name
  final String? artist;
  
  /// Album name
  final String? album;
  
  /// Artwork/thumbnail URL or path
  final String? artworkUrl;
  
  /// Duration of the media
  final Duration? duration;
  
  const MediaMetadata({
    required this.title,
    this.artist,
    this.album,
    this.artworkUrl,
    this.duration,
  });
  
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'artist': artist,
      'album': album,
      'artworkUrl': artworkUrl,
      'durationMs': duration?.inMilliseconds,
    };
  }
}

/// Configuration for media controls
class MediaControlsConfiguration {
  /// Whether to show play/pause button
  final bool showPlayPause;
  
  /// Whether to show next button
  final bool showNext;
  
  /// Whether to show previous button
  final bool showPrevious;
  
  /// Whether to show seek forward button
  final bool showSeekForward;
  
  /// Whether to show seek backward button
  final bool showSeekBackward;
  
  /// Whether to show stop button
  final bool showStop;
  
  /// Seek forward/backward increment
  final Duration seekIncrement;
  
  const MediaControlsConfiguration({
    this.showPlayPause = true,
    this.showNext = false,
    this.showPrevious = false,
    this.showSeekForward = true,
    this.showSeekBackward = true,
    this.showStop = false,
    this.seekIncrement = const Duration(seconds: 10),
  });
  
  Map<String, dynamic> toMap() {
    return {
      'showPlayPause': showPlayPause,
      'showNext': showNext,
      'showPrevious': showPrevious,
      'showSeekForward': showSeekForward,
      'showSeekBackward': showSeekBackward,
      'showStop': showStop,
      'seekIncrementMs': seekIncrement.inMilliseconds,
    };
  }
}

/// Manages platform media controls (lock screen, notification, etc.)
class MediaControlsManager {
  static const MethodChannel _channel = MethodChannel('advanced_media_player/media_controls');
  static const EventChannel _actionChannel = EventChannel('advanced_media_player/media_controls/actions');
  
  final MediaControlsConfiguration config;
  
  final _actionController = StreamController<MediaControlAction>.broadcast();
  StreamSubscription? _actionSubscription;
  
  bool _isInitialized = false;
  MediaMetadata? _currentMetadata;
  
  // Callbacks for media control actions
  Function()? _onPlay;
  Function()? _onPause;
  Function()? _onStop;
  Function()? _onNext;
  Function()? _onPrevious;
  Function()? _onSeekForward;
  Function()? _onSeekBackward;
  
  MediaControlsManager({
    MediaControlsConfiguration? config,
  }) : config = config ?? const MediaControlsConfiguration();
  
  /// Stream of media control actions
  Stream<MediaControlAction> get actionStream => _actionController.stream;
  
  /// Check if media controls are initialized
  bool get isInitialized => _isInitialized;
  
  /// Get current metadata
  MediaMetadata? get currentMetadata => _currentMetadata;
  
  /// Set callbacks for media control actions
  void setCallbacks({
    Function()? onPlay,
    Function()? onPause,
    Function()? onStop,
    Function()? onNext,
    Function()? onPrevious,
    Function()? onSeekForward,
    Function()? onSeekBackward,
  }) {
    _onPlay = onPlay;
    _onPause = onPause;
    _onStop = onStop;
    _onNext = onNext;
    _onPrevious = onPrevious;
    _onSeekForward = onSeekForward;
    _onSeekBackward = onSeekBackward;
  }
  
  /// Initialize media controls
  Future<void> initialize() async {
    if (_isInitialized) {
      return;
    }
    
    try {
      // Setup action event channel
      _actionSubscription = _actionChannel.receiveBroadcastStream().listen((event) {
        final action = _parseAction(event as String);
        if (action != null) {
          _handleAction(action);
        }
      });
      
      // Initialize platform media controls
      await _channel.invokeMethod('initialize', config.toMap());
      
      _isInitialized = true;
    } catch (e) {
      print('Failed to initialize media controls: $e');
    }
  }
  
  /// Update media metadata
  Future<void> updateMetadata(MediaMetadata metadata) async {
    if (!_isInitialized) {
      await initialize();
    }
    
    try {
      _currentMetadata = metadata;
      await _channel.invokeMethod('updateMetadata', metadata.toMap());
    } catch (e) {
      print('Failed to update media metadata: $e');
    }
  }
  
  /// Update playback state
  Future<void> updatePlaybackState({
    required bool isPlaying,
    Duration? position,
    double? playbackSpeed,
  }) async {
    if (!_isInitialized) {
      return;
    }
    
    try {
      await _channel.invokeMethod('updatePlaybackState', {
        'isPlaying': isPlaying,
        'positionMs': position?.inMilliseconds,
        'playbackSpeed': playbackSpeed,
      });
    } catch (e) {
      print('Failed to update playback state: $e');
    }
  }
  
  /// Show media controls
  Future<void> show() async {
    if (!_isInitialized) {
      await initialize();
    }
    
    try {
      await _channel.invokeMethod('show');
    } catch (e) {
      print('Failed to show media controls: $e');
    }
  }
  
  /// Hide media controls
  Future<void> hide() async {
    if (!_isInitialized) {
      return;
    }
    
    try {
      await _channel.invokeMethod('hide');
    } catch (e) {
      print('Failed to hide media controls: $e');
    }
  }
  
  /// Parse action string to enum
  MediaControlAction? _parseAction(String action) {
    switch (action) {
      case 'play':
        return MediaControlAction.play;
      case 'pause':
        return MediaControlAction.pause;
      case 'stop':
        return MediaControlAction.stop;
      case 'next':
        return MediaControlAction.next;
      case 'previous':
        return MediaControlAction.previous;
      case 'seekForward':
        return MediaControlAction.seekForward;
      case 'seekBackward':
        return MediaControlAction.seekBackward;
      default:
        return null;
    }
  }
  
  /// Handle media control action
  void _handleAction(MediaControlAction action) {
    _actionController.add(action);
    
    switch (action) {
      case MediaControlAction.play:
        _onPlay?.call();
        break;
        
      case MediaControlAction.pause:
        _onPause?.call();
        break;
        
      case MediaControlAction.stop:
        _onStop?.call();
        break;
        
      case MediaControlAction.next:
        _onNext?.call();
        break;
        
      case MediaControlAction.previous:
        _onPrevious?.call();
        break;
        
      case MediaControlAction.seekForward:
        _onSeekForward?.call();
        break;
        
      case MediaControlAction.seekBackward:
        _onSeekBackward?.call();
        break;
    }
  }
  
  /// Dispose of the manager
  Future<void> dispose() async {
    await _actionSubscription?.cancel();
    _actionSubscription = null;
    
    await _actionController.close();
    
    if (_isInitialized) {
      try {
        await _channel.invokeMethod('dispose');
      } catch (e) {
        print('Failed to dispose media controls: $e');
      }
      _isInitialized = false;
    }
  }
}
