/// Configuration for gesture controls
class GestureConfiguration {
  final bool doubleTapToSeek;
  final Duration seekIncrement;
  final bool swipeToAdjustBrightness;
  final bool swipeToAdjustVolume;
  final bool swipeToSeek;
  final bool tapToToggleControls;

  const GestureConfiguration({
    this.doubleTapToSeek = true,
    this.seekIncrement = const Duration(seconds: 10),
    this.swipeToAdjustBrightness = true,
    this.swipeToAdjustVolume = true,
    this.swipeToSeek = true,
    this.tapToToggleControls = true,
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
  void handleVerticalSwipeLeft(Function(double delta) onBrightnessChange) {
    if (config.swipeToAdjustBrightness) {
      onBrightnessChange;
    }
  }

  /// Handle vertical swipe on right side (volume adjustment)
  void handleVerticalSwipeRight(Function(double delta) onVolumeChange) {
    if (config.swipeToAdjustVolume) {
      onVolumeChange;
    }
  }

  /// Handle horizontal swipe (seeking)
  void handleHorizontalSwipe(Function(double delta) onSeek) {
    if (config.swipeToSeek) {
      onSeek;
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
  double calculateAdjustmentDelta(double dragDelta, double screenHeight) {
    // Map drag distance to 0.0 - 1.0 range
    // Negative drag (up) = increase, positive drag (down) = decrease
    return -dragDelta / screenHeight;
  }
}
