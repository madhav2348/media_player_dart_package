/// Configuration for gesture controls
class GestureConfiguration {
  final bool doubleTapToSeek;
  final Duration seekIncrement;
  final bool swipeToAdjustBrightness;
  final bool swipeToAdjustVolume;
  final bool swipeToSeek;
  final bool tapToToggleControls;
  
  /// Minimum drag distance (in pixels) to trigger a swipe gesture
  final double swipeThreshold;
  
  /// Sensitivity for brightness/volume adjustment (0.0 to 1.0)
  /// Higher values mean more sensitive adjustments
  final double adjustmentSensitivity;

  const GestureConfiguration({
    this.doubleTapToSeek = true,
    this.seekIncrement = const Duration(seconds: 10),
    this.swipeToAdjustBrightness = true,
    this.swipeToAdjustVolume = true,
    this.swipeToSeek = true,
    this.tapToToggleControls = true,
    this.swipeThreshold = 20.0,
    this.adjustmentSensitivity = 1.0,
  });

  static const defaultConfig = GestureConfiguration();
}

/// Handles touch and mouse gestures for player control
class GestureController {
  final GestureConfiguration config;

  GestureController({this.config = GestureConfiguration.defaultConfig});

  /// Handle double tap on left side (seek backward)
  void handleDoubleTapLeft(Function() onSeekBackward) {
    if (config.doubleTapToSeek) {
      onSeekBackward();
    }
  }

  /// Handle double tap on right side (seek forward)
  void handleDoubleTapRight(Function() onSeekForward) {
    if (config.doubleTapToSeek) {
      onSeekForward();
    }
  }

  /// Handle vertical swipe on left side (brightness adjustment)
  void handleVerticalSwipeLeft(double delta, Function(double delta) onBrightnessChange) {
    if (config.swipeToAdjustBrightness && delta.abs() >= config.swipeThreshold) {
      onBrightnessChange(delta);
    }
  }

  /// Handle vertical swipe on right side (volume adjustment)
  void handleVerticalSwipeRight(double delta, Function(double delta) onVolumeChange) {
    if (config.swipeToAdjustVolume && delta.abs() >= config.swipeThreshold) {
      onVolumeChange(delta);
    }
  }

  /// Handle horizontal swipe (seeking)
  void handleHorizontalSwipe(double delta, Function(double delta) onSeek) {
    if (config.swipeToSeek && delta.abs() >= config.swipeThreshold) {
      onSeek(delta);
    }
  }

  /// Handle single tap (toggle controls visibility)
  void handleTap(Function() onToggleControls) {
    if (config.tapToToggleControls) {
      onToggleControls();
    }
  }

  /// Determine if a tap is on the left side of the screen
  bool isLeftSide(double dx, double screenWidth) {
    return dx < screenWidth / 2;
  }

  /// Determine if a tap is on the right side of the screen
  bool isRightSide(double dx, double screenWidth) {
    return dx >= screenWidth / 2;
  }

  /// Calculate seek delta from horizontal drag
  Duration calculateSeekDelta(double dragDelta, double screenWidth, Duration totalDuration) {
    // Map drag distance to seek duration
    // Full screen width = total duration
    final ratio = dragDelta / screenWidth;
    final seekMs = (totalDuration.inMilliseconds * ratio).round();
    return Duration(milliseconds: seekMs);
  }

  /// Calculate brightness/volume delta from vertical drag
  /// Returns a value between -1.0 and 1.0
  /// Negative values (upward swipe) = increase, positive values (downward swipe) = decrease
  double calculateAdjustmentDelta(double dragDelta, double screenHeight) {
    // Map drag distance to -1.0 to 1.0 range
    // Apply sensitivity multiplier
    final normalizedDelta = -dragDelta / screenHeight;
    return (normalizedDelta * config.adjustmentSensitivity).clamp(-1.0, 1.0);
  }
  
  /// Determine if a drag is primarily vertical
  bool isVerticalDrag(double dx, double dy) {
    return dy.abs() > dx.abs();
  }
  
  /// Determine if a drag is primarily horizontal
  bool isHorizontalDrag(double dx, double dy) {
    return dx.abs() > dy.abs();
  }
}
