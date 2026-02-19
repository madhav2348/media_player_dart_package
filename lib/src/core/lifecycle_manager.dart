import 'dart:async';
import 'package:flutter/widgets.dart';

/// Configuration for background playback behavior
class BackgroundConfiguration {
  /// Whether to allow background playback
  final bool enableBackgroundPlayback;
  
  /// Whether to pause video when app is backgrounded
  /// If false and enableBackgroundPlayback is true, audio continues
  final bool pauseVideoOnBackground;
  
  /// Whether to automatically enter PiP mode when backgrounding
  final bool autoEnterPipOnBackground;
  
  /// Whether to pause playback when app is paused (not just backgrounded)
  final bool pauseOnAppPause;
  
  const BackgroundConfiguration({
    this.enableBackgroundPlayback = false,
    this.pauseVideoOnBackground = true,
    this.autoEnterPipOnBackground = false,
    this.pauseOnAppPause = false,
  });
}

/// Manages app lifecycle and background behavior
class LifecycleManager with WidgetsBindingObserver {
  final BackgroundConfiguration config;
  AppLifecycleState? _currentState;
  bool _wasPlayingBeforeBackground = false;
  
  final _stateController = StreamController<AppLifecycleState>.broadcast();
  
  // Callbacks for lifecycle events
  Function()? _onPause;
  Function()? _onResume;
  Function()? _onBackground;
  Function()? _onForeground;
  Function()? _onEnterPip;
  
  LifecycleManager({
    BackgroundConfiguration? config,
  }) : config = config ?? const BackgroundConfiguration() {
    // Register as lifecycle observer
    WidgetsBinding.instance.addObserver(this);
  }
  
  /// Stream of app lifecycle state changes
  Stream<AppLifecycleState> get stateStream => _stateController.stream;
  
  /// Get current lifecycle state
  AppLifecycleState? get currentState => _currentState;
  
  /// Check if app is in background
  bool get isInBackground => 
      _currentState == AppLifecycleState.paused ||
      _currentState == AppLifecycleState.inactive ||
      _currentState == AppLifecycleState.detached;
  
  /// Check if app is in foreground
  bool get isInForeground => _currentState == AppLifecycleState.resumed;
  
  /// Set callbacks for lifecycle events
  void setCallbacks({
    Function()? onPause,
    Function()? onResume,
    Function()? onBackground,
    Function()? onForeground,
    Function()? onEnterPip,
  }) {
    _onPause = onPause;
    _onResume = onResume;
    _onBackground = onBackground;
    _onForeground = onForeground;
    _onEnterPip = onEnterPip;
  }
  
  /// Set whether player was playing before background
  void setWasPlaying(bool wasPlaying) {
    _wasPlayingBeforeBackground = wasPlaying;
  }
  
  /// Get whether player was playing before background
  bool get wasPlayingBeforeBackground => _wasPlayingBeforeBackground;
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final previousState = _currentState;
    _currentState = state;
    _stateController.add(state);
    
    _handleLifecycleChange(previousState, state);
  }
  
  /// Handle lifecycle state changes
  void _handleLifecycleChange(
    AppLifecycleState? previousState,
    AppLifecycleState newState,
  ) {
    switch (newState) {
      case AppLifecycleState.paused:
        _handleAppPaused(previousState);
        break;
        
      case AppLifecycleState.resumed:
        _handleAppResumed(previousState);
        break;
        
      case AppLifecycleState.inactive:
        _handleAppInactive(previousState);
        break;
        
      case AppLifecycleState.detached:
        _handleAppDetached(previousState);
        break;
        
      case AppLifecycleState.hidden:
        _handleAppHidden(previousState);
        break;
    }
  }
  
  /// Handle app paused state
  void _handleAppPaused(AppLifecycleState? previousState) {
    // App is going to background
    if (config.pauseOnAppPause) {
      _onPause?.call();
    }
    
    if (!config.enableBackgroundPlayback) {
      // Pause playback when backgrounded if background playback is disabled
      _onBackground?.call();
    } else if (config.autoEnterPipOnBackground) {
      // Try to enter PiP mode if configured
      _onEnterPip?.call();
    }
  }
  
  /// Handle app resumed state
  void _handleAppResumed(AppLifecycleState? previousState) {
    // App is coming to foreground
    _onForeground?.call();
    
    // Resume playback if it was playing before background
    if (_wasPlayingBeforeBackground && config.enableBackgroundPlayback) {
      _onResume?.call();
    }
  }
  
  /// Handle app inactive state
  void _handleAppInactive(AppLifecycleState? previousState) {
    // App is transitioning (e.g., during phone call, notification)
    // Usually we don't need to do anything here
  }
  
  /// Handle app detached state
  void _handleAppDetached(AppLifecycleState? previousState) {
    // App is being terminated
    // Ensure resources are cleaned up
  }
  
  /// Handle app hidden state (Flutter 3.13+)
  void _handleAppHidden(AppLifecycleState? previousState) {
    // App is hidden but still running
    if (!config.enableBackgroundPlayback) {
      _onBackground?.call();
    }
  }
  
  /// Dispose of the manager
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stateController.close();
  }
}
