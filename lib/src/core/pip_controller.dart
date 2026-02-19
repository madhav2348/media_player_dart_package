import 'dart:async';
import 'package:flutter/services.dart';

/// Picture-in-Picture state
enum PipState {
  /// PiP is not active
  inactive,
  
  /// PiP is active
  active,
  
  /// PiP is not supported on this platform
  notSupported,
}

/// Configuration for Picture-in-Picture behavior
class PipConfiguration {
  /// Whether to automatically enter PiP when app goes to background
  final bool autoEnterOnBackground;
  
  /// Whether to pause playback when exiting PiP
  /// If false, playback continues in normal mode
  final bool pauseOnExit;
  
  const PipConfiguration({
    this.autoEnterOnBackground = false,
    this.pauseOnExit = false,
  });
}

/// Controller for Picture-in-Picture mode
class PipController {
  static const MethodChannel _channel = MethodChannel('advanced_media_player/pip');
  
  final PipConfiguration config;
  PipState _currentState = PipState.inactive;
  
  final _stateController = StreamController<PipState>.broadcast();
  
  PipController({
    this.config = const PipConfiguration(),
  }) {
    _setupEventChannel();
  }
  
  /// Setup event channel to listen for PiP state changes from native side
  void _setupEventChannel() {
    const EventChannel('advanced_media_player/pip_state')
        .receiveBroadcastStream()
        .listen((event) {
      if (event is String) {
        final newState = _parsePipState(event);
        if (newState != _currentState) {
          _currentState = newState;
          _stateController.add(_currentState);
        }
      }
    });
  }
  
  /// Parse PiP state from string
  PipState _parsePipState(String state) {
    switch (state) {
      case 'active':
        return PipState.active;
      case 'inactive':
        return PipState.inactive;
      case 'notSupported':
        return PipState.notSupported;
      default:
        return PipState.inactive;
    }
  }
  
  /// Check if PiP is supported on the current platform
  Future<bool> isSupported() async {
    try {
      final result = await _channel.invokeMethod<bool>('isSupported');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }
  
  /// Enter Picture-in-Picture mode
  Future<bool> enterPip() async {
    try {
      final result = await _channel.invokeMethod<bool>('enterPip');
      if (result == true) {
        _currentState = PipState.active;
        _stateController.add(_currentState);
      }
      return result ?? false;
    } catch (e) {
      print('Failed to enter PiP: $e');
      return false;
    }
  }
  
  /// Exit Picture-in-Picture mode
  Future<bool> exitPip() async {
    try {
      final result = await _channel.invokeMethod<bool>('exitPip');
      if (result == true) {
        _currentState = PipState.inactive;
        _stateController.add(_currentState);
      }
      return result ?? false;
    } catch (e) {
      print('Failed to exit PiP: $e');
      return false;
    }
  }
  
  /// Configure PiP behavior
  Future<void> configure({
    bool? autoEnterOnBackground,
    bool? pauseOnExit,
  }) async {
    try {
      await _channel.invokeMethod('configure', {
        'autoEnterOnBackground': autoEnterOnBackground ?? config.autoEnterOnBackground,
        'pauseOnExit': pauseOnExit ?? config.pauseOnExit,
      });
    } catch (e) {
      print('Failed to configure PiP: $e');
    }
  }
  
  /// Get current PiP state
  PipState get currentState => _currentState;
  
  /// Stream of PiP state changes
  Stream<PipState> get stateStream => _stateController.stream;
  
  /// Check if currently in PiP mode
  bool get isInPipMode => _currentState == PipState.active;
  
  /// Dispose of the controller
  void dispose() {
    _stateController.close();
  }
}
