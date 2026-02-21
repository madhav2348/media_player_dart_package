import 'dart:async';

/// Audio focus change types
enum AudioFocusChange {
  /// Gained audio focus
  gain,
  
  /// Lost audio focus permanently
  loss,
  
  /// Lost audio focus temporarily (e.g., phone call)
  lossTransient,
  
  /// Lost audio focus temporarily but can duck (lower volume)
  lossTransientCanDuck,
}

/// Audio focus behavior configuration
enum AudioFocusBehavior {
  /// Pause playback when focus is lost
  pause,
  
  /// Duck (lower) volume when focus is lost
  duck,
  
  /// Do nothing when focus is lost
  ignore,
}

/// Configuration for audio focus handling
class AudioFocusConfiguration {
  /// Behavior when audio focus is lost permanently
  final AudioFocusBehavior onFocusLoss;
  
  /// Behavior when audio focus is lost temporarily
  final AudioFocusBehavior onFocusLossTransient;
  
  /// Behavior when audio focus is lost but can duck
  final AudioFocusBehavior onFocusLossTransientCanDuck;
  
  /// Whether to automatically resume playback when focus is regained
  final bool autoResumeOnGain;
  
  /// Duck volume level (0.0 to 1.0)
  final double duckVolume;
  
  const AudioFocusConfiguration({
    this.onFocusLoss = AudioFocusBehavior.pause,
    this.onFocusLossTransient = AudioFocusBehavior.pause,
    this.onFocusLossTransientCanDuck = AudioFocusBehavior.duck,
    this.autoResumeOnGain = true,
    this.duckVolume = 0.3,
  });
}

/// Manages audio focus for the media player
class AudioFocusManager {
  final AudioFocusConfiguration config;
  
  bool _hasAudioFocus = false;
  bool _wasPlayingBeforeFocusLoss = false;
  bool _isDucked = false;
  double _originalVolume = 1.0;
  
  final _focusChangeController = StreamController<AudioFocusChange>.broadcast();
  
  // Callbacks for audio focus events
  Function()? _onPause;
  Function()? _onResume;
  Function(double volume)? _onVolumeChange;
  
  AudioFocusManager({
    AudioFocusConfiguration? config,
  }) : config = config ?? const AudioFocusConfiguration();
  
  /// Stream of audio focus changes
  Stream<AudioFocusChange> get focusChangeStream => _focusChangeController.stream;
  
  /// Check if currently has audio focus
  bool get hasAudioFocus => _hasAudioFocus;
  
  /// Check if audio is currently ducked
  bool get isDucked => _isDucked;
  
  /// Set callbacks for audio focus events
  void setCallbacks({
    Function()? onPause,
    Function()? onResume,
    Function(double volume)? onVolumeChange,
  }) {
    _onPause = onPause;
    _onResume = onResume;
    _onVolumeChange = onVolumeChange;
  }
  
  /// Request audio focus
  /// Should be called before starting playback
  Future<bool> requestAudioFocus() async {
    _hasAudioFocus = true;
    
    // Restore volume if ducked
    if (_isDucked) {
      _restoreVolume();
    }
    
    return true;
  }
  
  /// Abandon audio focus
  /// Should be called when stopping playback
  Future<void> abandonAudioFocus() async {
    _hasAudioFocus = false;
    _wasPlayingBeforeFocusLoss = false;
    
    // Restore volume if ducked
    if (_isDucked) {
      _restoreVolume();
    }
  }
  
  /// Handle audio focus change from platform
  void handleFocusChange(AudioFocusChange change, {bool isPlaying = false}) {
    _focusChangeController.add(change);
    
    switch (change) {
      case AudioFocusChange.gain:
        _handleFocusGain();
        break;
        
      case AudioFocusChange.loss:
        _handleFocusLoss(isPlaying);
        break;
        
      case AudioFocusChange.lossTransient:
        _handleFocusLossTransient(isPlaying);
        break;
        
      case AudioFocusChange.lossTransientCanDuck:
        _handleFocusLossTransientCanDuck(isPlaying);
        break;
    }
  }
  
  /// Handle audio focus gain
  void _handleFocusGain() {
    _hasAudioFocus = true;
    
    // Restore volume if ducked
    if (_isDucked) {
      _restoreVolume();
    }
    
    // Resume playback if configured and was playing before
    if (config.autoResumeOnGain && _wasPlayingBeforeFocusLoss) {
      _onResume?.call();
      _wasPlayingBeforeFocusLoss = false;
    }
  }
  
  /// Handle permanent audio focus loss
  void _handleFocusLoss(bool isPlaying) {
    _hasAudioFocus = false;
    _wasPlayingBeforeFocusLoss = isPlaying;
    
    switch (config.onFocusLoss) {
      case AudioFocusBehavior.pause:
        if (isPlaying) {
          _onPause?.call();
        }
        break;
        
      case AudioFocusBehavior.duck:
        if (isPlaying) {
          _duckVolume();
        }
        break;
        
      case AudioFocusBehavior.ignore:
        // Do nothing
        break;
    }
  }
  
  /// Handle temporary audio focus loss
  void _handleFocusLossTransient(bool isPlaying) {
    _wasPlayingBeforeFocusLoss = isPlaying;
    
    switch (config.onFocusLossTransient) {
      case AudioFocusBehavior.pause:
        if (isPlaying) {
          _onPause?.call();
        }
        break;
        
      case AudioFocusBehavior.duck:
        if (isPlaying) {
          _duckVolume();
        }
        break;
        
      case AudioFocusBehavior.ignore:
        // Do nothing
        break;
    }
  }
  
  /// Handle temporary audio focus loss with duck option
  void _handleFocusLossTransientCanDuck(bool isPlaying) {
    _wasPlayingBeforeFocusLoss = isPlaying;
    
    switch (config.onFocusLossTransientCanDuck) {
      case AudioFocusBehavior.pause:
        if (isPlaying) {
          _onPause?.call();
        }
        break;
        
      case AudioFocusBehavior.duck:
        if (isPlaying) {
          _duckVolume();
        }
        break;
        
      case AudioFocusBehavior.ignore:
        // Do nothing
        break;
    }
  }
  
  /// Duck (lower) the volume
  void _duckVolume() {
    if (!_isDucked) {
      _isDucked = true;
      _onVolumeChange?.call(config.duckVolume);
    }
  }
  
  /// Restore original volume
  void _restoreVolume() {
    if (_isDucked) {
      _isDucked = false;
      _onVolumeChange?.call(_originalVolume);
    }
  }
  
  /// Set original volume for ducking
  void setOriginalVolume(double volume) {
    _originalVolume = volume;
  }
  
  /// Dispose of the manager
  void dispose() {
    _focusChangeController.close();
  }
}
