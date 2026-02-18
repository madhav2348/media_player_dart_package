import 'dart:async';
import 'package:flutter/services.dart';

/// Fullscreen state
enum FullscreenState {
  normal,
  fullscreen,
}

/// Manages fullscreen mode and orientation
class FullscreenController {
  FullscreenState _state = FullscreenState.normal;

  final _stateController = StreamController<FullscreenState>.broadcast();

  /// Stream of fullscreen state changes
  Stream<FullscreenState> get stateStream => _stateController.stream;

  /// Get current fullscreen state
  FullscreenState get state => _state;

  /// Check if currently in fullscreen
  bool get isFullscreen => _state == FullscreenState.fullscreen;

  /// Enter fullscreen mode
  Future<void> enterFullscreen({
    bool landscape = true,
    bool hideSystemUI = true,
  }) async {
    if (_state == FullscreenState.fullscreen) return;

    _state = FullscreenState.fullscreen;

    // Hide system UI
    if (hideSystemUI) {
      await SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.immersiveSticky,
      );
    }

    // Set orientation to landscape if requested
    if (landscape) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }

    _stateController.add(_state);
  }

  /// Exit fullscreen mode
  Future<void> exitFullscreen({
    bool restoreOrientation = true,
    bool showSystemUI = true,
  }) async {
    if (_state == FullscreenState.normal) return;

    _state = FullscreenState.normal;

    // Show system UI
    if (showSystemUI) {
      await SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: SystemUiOverlay.values,
      );
    }

    // Restore orientation
    if (restoreOrientation) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }

    _stateController.add(_state);
  }

  /// Toggle fullscreen mode
  Future<void> toggleFullscreen({
    bool landscape = true,
    bool hideSystemUI = true,
  }) async {
    if (isFullscreen) {
      await exitFullscreen();
    } else {
      await enterFullscreen(
        landscape: landscape,
        hideSystemUI: hideSystemUI,
      );
    }
  }

  /// Handle orientation changes
  void handleOrientationChange(DeviceOrientation orientation) {
    // Store previous orientation for restoration
    // This can be used for future enhancements
  }

  /// Dispose resources
  Future<void> dispose() async {
    // Ensure we exit fullscreen and restore system UI
    if (isFullscreen) {
      await exitFullscreen();
    }
    await _stateController.close();
  }
}
