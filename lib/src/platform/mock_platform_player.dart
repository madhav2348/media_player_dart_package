import 'dart:async';
import '../models/media_source.dart';
import '../models/player_state.dart';
import '../models/player_error.dart';
import 'platform_player.dart';

/// Mock implementation of PlatformPlayer for testing
class MockPlatformPlayer implements PlatformPlayer {
  final _stateController = StreamController<PlayerState>.broadcast();
  final _positionController = StreamController<Duration>.broadcast();
  final _durationController = StreamController<Duration>.broadcast();
  final _bufferController = StreamController<BufferState>.broadcast();
  final _errorController = StreamController<PlayerError>.broadcast();

  PlayerState _currentState = PlayerState.idle;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = const Duration(minutes: 5);
  double _playbackSpeed = 1.0;
  MediaSource? _currentSource;
  Timer? _positionTimer;
  Timer? _bufferTimer;
  Duration _bufferedDuration = Duration.zero;
  bool _pitchCorrectionEnabled = true;

  @override
  Future<void> initialize(MediaSource source) async {
    _currentSource = source;
    _currentState = PlayerState.loading;
    _stateController.add(_currentState);

    // Simulate loading delay
    await Future.delayed(const Duration(milliseconds: 100));

    _currentState = PlayerState.ready;
    _stateController.add(_currentState);
    _durationController.add(_totalDuration);
    
    // Start buffer monitoring
    _startBufferTimer();
  }

  @override
  Future<void> play() async {
    if (_currentState == PlayerState.idle) {
      throw StateError('Cannot play before initialization');
    }

    _currentState = PlayerState.playing;
    _stateController.add(_currentState);

    // Simulate position updates
    _positionTimer?.cancel();
    _positionTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (_currentState == PlayerState.playing) {
        _currentPosition += Duration(milliseconds: (100 * _playbackSpeed).round());
        if (_currentPosition >= _totalDuration) {
          _currentPosition = _totalDuration;
          _currentState = PlayerState.completed;
          _stateController.add(_currentState);
          timer.cancel();
        }
        _positionController.add(_currentPosition);
        
        // Simulate buffer advancing ahead of playback position
        _bufferedDuration = _currentPosition + const Duration(seconds: 10);
        if (_bufferedDuration > _totalDuration) {
          _bufferedDuration = _totalDuration;
        }
      }
    });
  }

  @override
  Future<void> pause() async {
    if (_currentState == PlayerState.idle) {
      throw StateError('Cannot pause before initialization');
    }

    _positionTimer?.cancel();
    _currentState = PlayerState.paused;
    _stateController.add(_currentState);
  }

  @override
  Future<void> stop() async {
    if (_currentState == PlayerState.idle) {
      throw StateError('Cannot stop before initialization');
    }

    _positionTimer?.cancel();
    _currentPosition = Duration.zero;
    _currentState = PlayerState.ready;
    _stateController.add(_currentState);
    _positionController.add(_currentPosition);
  }

  @override
  Future<void> seekTo(Duration position) async {
    if (_currentState == PlayerState.idle) {
      throw StateError('Cannot seek before initialization');
    }

    if (position < Duration.zero || position > _totalDuration) {
      throw ArgumentError('Position out of range');
    }

    _currentPosition = position;
    _positionController.add(_currentPosition);
  }

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    if (speed < 0.25 || speed > 2.0) {
      throw ArgumentError('Speed must be between 0.25 and 2.0');
    }
    _playbackSpeed = speed;
  }

  @override
  Future<void> setPitchCorrection(bool enabled) async {
    _pitchCorrectionEnabled = enabled;
  }

  @override
  Future<void> dispose() async {
    _positionTimer?.cancel();
    _bufferTimer?.cancel();
    await _stateController.close();
    await _positionController.close();
    await _durationController.close();
    await _bufferController.close();
    await _errorController.close();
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
    // Mock implementation - simulate quality switch with position preservation
    final currentPos = _currentPosition;
    
    // Simulate a brief pause during quality switch
    await Future.delayed(const Duration(milliseconds: 50));
    
    // Preserve position
    _currentPosition = currentPos;
    _positionController.add(_currentPosition);
  }

  @override
  Future<List<VideoQuality>> getAvailableQualities() async {
    return [
      const VideoQuality(
        id: 'auto',
        width: 0,
        height: 0,
        bitrate: 0,
        label: 'Auto',
      ),
      const VideoQuality(
        id: '480p',
        width: 854,
        height: 480,
        bitrate: 1000000,
        label: '480p',
      ),
      const VideoQuality(
        id: '720p',
        width: 1280,
        height: 720,
        bitrate: 2500000,
        label: '720p',
      ),
      const VideoQuality(
        id: '1080p',
        width: 1920,
        height: 1080,
        bitrate: 5000000,
        label: '1080p',
      ),
    ];
  }

  @override
  Future<void> setSubtitle(String? subtitleUrl) async {
    // Mock implementation - no-op
  }

  @override
  Future<List<SubtitleTrack>> getAvailableSubtitles() async {
    return [
      const SubtitleTrack(
        id: 'en',
        language: 'en',
        label: 'English',
        url: 'https://example.com/subtitles/en.srt',
      ),
    ];
  }

  // Helper methods for testing
  void simulateError(PlayerError error) {
    _currentState = PlayerState.error;
    _stateController.add(_currentState);
    _errorController.add(error);
  }

  void simulateBuffering() {
    _currentState = PlayerState.buffering;
    _stateController.add(_currentState);
    _bufferController.add(const BufferState(
      bufferedDuration: Duration(seconds: 3),
      bufferPercentage: 0.6,
      isBuffering: true,
    ));
  }

  void setMockDuration(Duration duration) {
    _totalDuration = duration;
    _durationController.add(_totalDuration);
  }
  
  void _startBufferTimer() {
    _bufferTimer?.cancel();
    _bufferTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      _emitBufferState();
    });
  }
  
  void _emitBufferState() {
    if (_totalDuration == Duration.zero) return;
    
    final bufferPercentage = _bufferedDuration.inMilliseconds / _totalDuration.inMilliseconds;
    
    _bufferController.add(BufferState(
      bufferedDuration: _bufferedDuration,
      bufferPercentage: bufferPercentage.clamp(0.0, 1.0),
      isBuffering: _currentState == PlayerState.buffering,
    ));
  }
}
