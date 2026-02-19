import 'dart:async';

/// Visibility state of the player
enum VisibilityState {
  /// Player is fully visible
  visible,
  
  /// Player is partially visible
  partiallyVisible,
  
  /// Player is not visible
  hidden,
}

/// Configuration for visibility-based optimizations
class VisibilityConfiguration {
  /// Whether to reduce rendering when not visible
  final bool reduceRenderingWhenHidden;
  
  /// Whether to pause playback when not visible
  final bool pauseWhenHidden;
  
  /// Threshold for considering player as visible (0.0 to 1.0)
  /// 0.5 means at least 50% of the player must be visible
  final double visibilityThreshold;
  
  /// Delay before applying optimizations when hidden
  final Duration optimizationDelay;
  
  const VisibilityConfiguration({
    this.reduceRenderingWhenHidden = true,
    this.pauseWhenHidden = false,
    this.visibilityThreshold = 0.5,
    this.optimizationDelay = const Duration(milliseconds: 500),
  });
}

/// Manages visibility-based optimizations for the player
class VisibilityManager {
  final VisibilityConfiguration config;
  VisibilityState _currentState = VisibilityState.visible;
  double _visibilityFraction = 1.0;
  Timer? _optimizationTimer;
  
  final _stateController = StreamController<VisibilityState>.broadcast();
  final _fractionController = StreamController<double>.broadcast();
  
  // Callbacks for optimization actions
  Function()? _onReduceRendering;
  Function()? _onRestoreRendering;
  Function()? _onPause;
  
  VisibilityManager({
    VisibilityConfiguration? config,
  }) : config = config ?? const VisibilityConfiguration();
  
  /// Stream of visibility state changes
  Stream<VisibilityState> get stateStream => _stateController.stream;
  
  /// Stream of visibility fraction changes
  Stream<double> get fractionStream => _fractionController.stream;
  
  /// Get current visibility state
  VisibilityState get currentState => _currentState;
  
  /// Get current visibility fraction (0.0 to 1.0)
  double get visibilityFraction => _visibilityFraction;
  
  /// Check if player is visible
  bool get isVisible => _currentState == VisibilityState.visible;
  
  /// Check if player is hidden
  bool get isHidden => _currentState == VisibilityState.hidden;
  
  /// Set callbacks for optimization actions
  void setCallbacks({
    Function()? onReduceRendering,
    Function()? onRestoreRendering,
    Function()? onPause,
  }) {
    _onReduceRendering = onReduceRendering;
    _onRestoreRendering = onRestoreRendering;
    _onPause = onPause;
  }
  
  /// Update visibility based on fraction visible
  void updateVisibility(double visibleFraction) {
    _visibilityFraction = visibleFraction.clamp(0.0, 1.0);
    _fractionController.add(_visibilityFraction);
    
    final newState = _calculateVisibilityState(_visibilityFraction);
    
    if (newState != _currentState) {
      _handleStateChange(newState);
    }
  }
  
  /// Calculate visibility state from fraction
  VisibilityState _calculateVisibilityState(double fraction) {
    if (fraction >= config.visibilityThreshold) {
      return VisibilityState.visible;
    } else if (fraction > 0.0) {
      return VisibilityState.partiallyVisible;
    } else {
      return VisibilityState.hidden;
    }
  }
  
  /// Handle visibility state change
  void _handleStateChange(VisibilityState newState) {
    final previousState = _currentState;
    _currentState = newState;
    _stateController.add(_currentState);
    
    // Cancel any pending optimization timer
    _optimizationTimer?.cancel();
    _optimizationTimer = null;
    
    // Apply optimizations based on state transition
    if (newState == VisibilityState.hidden && previousState != VisibilityState.hidden) {
      // Player became hidden - apply optimizations after delay
      _optimizationTimer = Timer(config.optimizationDelay, () {
        _applyHiddenOptimizations();
      });
    } else if (newState != VisibilityState.hidden && previousState == VisibilityState.hidden) {
      // Player became visible - restore normal operation
      _restoreVisibleOptimizations();
    }
  }
  
  /// Apply optimizations when player is hidden
  void _applyHiddenOptimizations() {
    if (config.reduceRenderingWhenHidden) {
      _onReduceRendering?.call();
    }
    
    if (config.pauseWhenHidden) {
      _onPause?.call();
    }
  }
  
  /// Restore normal operation when player is visible
  void _restoreVisibleOptimizations() {
    if (config.reduceRenderingWhenHidden) {
      _onRestoreRendering?.call();
    }
  }
  
  /// Force visibility state (useful for testing or manual control)
  void forceState(VisibilityState state) {
    if (state != _currentState) {
      _handleStateChange(state);
    }
  }
  
  /// Dispose of the manager
  void dispose() {
    _optimizationTimer?.cancel();
    _optimizationTimer = null;
    _stateController.close();
    _fractionController.close();
  }
}
