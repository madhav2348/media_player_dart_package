import 'dart:async';
import 'package:flutter/services.dart';

/// Fullscreen state
enum FullscreenState {
  normal,
  fullscreen,
}

/// Fullscreen orientation mode
enum FullscreenOrientation {
  /// Landscape orientation (default)
  landscape,
  
  /// Portrait orientation
  portrait,
  
  /// Allow both portrait and landscape
  both,
  
  /// Keep current orientation
  current,
}

/// Configuration for fullscreen behavior
class FullscreenConfiguration {
  /// Orientation mode for fullscreen
  final FullscreenOrientation orientation;
  
  /// Whether to hide system UI in fullscreen
  final bool hideSystemUI;
  
  /// Whether to restore orientation when exiting fullscreen
  final bool restoreOrientation;
  
  /// Whether to show system UI when exiting fullscreen
  final bool showSystemUI;
  
  const FullscreenConfiguration({
    this.orientation = FullscreenOrientation.landscape,
    this.hideSystemUI = true,
    this.restoreOrientation = true,
    this.showSystemUI = true,
  });
}

/// Manages fullscreen mode and orientation
class FullscreenController {
  FullscreenState _state = FullscreenState.normal;
  FullscreenConfiguration _config;
  
  // Store original orientation for restoration
  List<DeviceOrientation>? _originalOrientations;
  DeviceOrientation? _currentOrientation;
  
  // Store player state during transitions
  bool _wasPlaying = false;

  final _stateController = StreamController<FullscreenState>.broadcast();
  final _orientationController = StreamController<DeviceOrientation>.broadcast();

  FullscreenController({
    FullscreenConfiguration? config,
  }) : _config = config ?? const FullscreenConfiguration();

  /// Stream of fullscreen state changes
  Stream<FullscreenState> get stateStream => _stateController.stream;
  
  /// Stream of orientation changes
  Stream<DeviceOrientation> get orientationStream => _orientationController.stream;

  /// Get current fullscreen state
  FullscreenState get state => _state;

  /// Check if currently in fullscreen
  bool get isFullscreen => _state == FullscreenState.fullscreen;
  
  /// Get current orientation
  DeviceOrientation? get currentOrientation => _currentOrientation;
  
  /// Get current configuration
  FullscreenConfiguration get config => _config;
  
  /// Update configuration
  void updateConfig(FullscreenConfiguration config) {
    _config = config;
  }

  /// Enter fullscreen mode
  Future<void> enterFullscreen({
    FullscreenOrientation? orientation,
    bool? hideSystemUI,
  }) async {
    if (_state == FullscreenState.fullscreen) return;

    // Store original orientations for restoration
    _originalOrientations = [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ];

    _state = FullscreenState.fullscreen;

    // Hide system UI
    final shouldHideUI = hideSystemUI ?? _config.hideSystemUI;
    if (shouldHideUI) {
      await SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.immersiveSticky,
      );
    }

    // Set orientation based on configuration
    final orientationMode = orientation ?? _config.orientation;
    await _setOrientation(orientationMode);

    _stateController.add(_state);
  }

  /// Exit fullscreen mode
  Future<void> exitFullscreen({
    bool? restoreOrientation,
    bool? showSystemUI,
  }) async {
    if (_state == FullscreenState.normal) return;

    _state = FullscreenState.normal;

    // Show system UI
    final shouldShowUI = showSystemUI ?? _config.showSystemUI;
    if (shouldShowUI) {
      await SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: SystemUiOverlay.values,
      );
    }

    // Restore orientation
    final shouldRestoreOrientation = restoreOrientation ?? _config.restoreOrientation;
    if (shouldRestoreOrientation) {
      await SystemChrome.setPreferredOrientations(
        _originalOrientations ?? [
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ],
      );
    }

    _stateController.add(_state);
  }

  /// Toggle fullscreen mode
  Future<void> toggleFullscreen({
    FullscreenOrientation? orientation,
    bool? hideSystemUI,
  }) async {
    if (isFullscreen) {
      await exitFullscreen();
    } else {
      await enterFullscreen(
        orientation: orientation,
        hideSystemUI: hideSystemUI,
      );
    }
  }

  /// Handle orientation changes
  /// This should be called when device orientation changes to adapt the layout
  void handleOrientationChange(DeviceOrientation orientation) {
    _currentOrientation = orientation;
    _orientationController.add(orientation);
    
    // If in fullscreen mode, adapt to the new orientation
    if (isFullscreen && _config.orientation == FullscreenOrientation.both) {
      // Allow the orientation change in fullscreen
      _setOrientation(FullscreenOrientation.both);
    }
  }
  
  /// Set player state for preservation during transitions
  void setPlayerState({required bool wasPlaying}) {
    _wasPlaying = wasPlaying;
  }
  
  /// Get preserved player state
  bool get wasPlaying => _wasPlaying;

  /// Set orientation based on mode
  Future<void> _setOrientation(FullscreenOrientation mode) async {
    switch (mode) {
      case FullscreenOrientation.landscape:
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
        break;
      case FullscreenOrientation.portrait:
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
        ]);
        break;
      case FullscreenOrientation.both:
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
        break;
      case FullscreenOrientation.current:
        // Keep current orientation, don't change
        break;
    }
  }

  /// Dispose resources
  Future<void> dispose() async {
    // Ensure we exit fullscreen and restore system UI
    if (isFullscreen) {
      await exitFullscreen();
    }
    await _stateController.close();
    await _orientationController.close();
  }
}
