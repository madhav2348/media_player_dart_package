import 'dart:async';
import 'package:flutter/services.dart';
import '../models/media_source.dart';
import '../models/player_state.dart';
import '../models/player_error.dart';
import 'platform_player.dart';

/// Platform channel implementation of PlatformPlayer
class MethodChannelPlayer implements PlatformPlayer {
  static const MethodChannel _channel = MethodChannel('advanced_media_player');
  static const EventChannel _stateChannel = EventChannel('advanced_media_player/state');
  static const EventChannel _positionChannel = EventChannel('advanced_media_player/position');
  static const EventChannel _durationChannel = EventChannel('advanced_media_player/duration');
  static const EventChannel _bufferChannel = EventChannel('advanced_media_player/buffer');
  static const EventChannel _errorChannel = EventChannel('advanced_media_player/error');

  final _stateController = StreamController<PlayerState>.broadcast();
  final _positionController = StreamController<Duration>.broadcast();
  final _durationController = StreamController<Duration>.broadcast();
  final _bufferController = StreamController<BufferState>.broadcast();
  final _errorController = StreamController<PlayerError>.broadcast();

  StreamSubscription? _stateSubscription;
  StreamSubscription? _positionSubscription;
  StreamSubscription? _durationSubscription;
  StreamSubscription? _bufferSubscription;
  StreamSubscription? _errorSubscription;

  MethodChannelPlayer() {
    _setupEventChannels();
  }

  void _setupEventChannels() {
    _stateSubscription = _stateChannel.receiveBroadcastStream().listen((event) {
      final state = _parsePlayerState(event as String);
      _stateController.add(state);
    });

    _positionSubscription = _positionChannel.receiveBroadcastStream().listen((event) {
      final position = Duration(milliseconds: event as int);
      _positionController.add(position);
    });

    _durationSubscription = _durationChannel.receiveBroadcastStream().listen((event) {
      final duration = Duration(milliseconds: event as int);
      _durationController.add(duration);
    });

    _bufferSubscription = _bufferChannel.receiveBroadcastStream().listen((event) {
      final data = event as Map;
      final bufferState = BufferState(
        bufferedDuration: Duration(milliseconds: data['bufferedMs'] as int),
        bufferPercentage: data['percentage'] as double,
        isBuffering: data['isBuffering'] as bool,
      );
      _bufferController.add(bufferState);
    });

    _errorSubscription = _errorChannel.receiveBroadcastStream().listen((event) {
      final data = event as Map;
      final error = PlayerError(
        code: _parseErrorCode(data['code'] as String),
        message: data['message'] as String,
        technicalDetails: data['details'] as String?,
        timestamp: DateTime.now(),
        isRecoverable: data['recoverable'] as bool? ?? false,
      );
      _errorController.add(error);
    });
  }

  PlayerState _parsePlayerState(String state) {
    switch (state) {
      case 'idle':
        return PlayerState.idle;
      case 'loading':
        return PlayerState.loading;
      case 'ready':
        return PlayerState.ready;
      case 'playing':
        return PlayerState.playing;
      case 'paused':
        return PlayerState.paused;
      case 'buffering':
        return PlayerState.buffering;
      case 'completed':
        return PlayerState.completed;
      case 'error':
        return PlayerState.error;
      default:
        return PlayerState.idle;
    }
  }

  PlayerErrorCode _parseErrorCode(String code) {
    switch (code) {
      case 'sourceNotFound':
        return PlayerErrorCode.sourceNotFound;
      case 'networkError':
        return PlayerErrorCode.networkError;
      case 'decodingError':
        return PlayerErrorCode.decodingError;
      case 'drmError':
        return PlayerErrorCode.drmError;
      case 'unsupportedFormat':
        return PlayerErrorCode.unsupportedFormat;
      case 'permissionDenied':
        return PlayerErrorCode.permissionDenied;
      default:
        return PlayerErrorCode.unknown;
    }
  }

  @override
  Future<void> initialize(MediaSource source) async {
    await _channel.invokeMethod('initialize', {
      'uri': source.uri,
      'type': source.type.name,
      'headers': source.headers,
      'drmConfig': source.drmConfig != null
          ? {
              'licenseUrl': source.drmConfig!.licenseUrl,
              'scheme': source.drmConfig!.scheme,
              'headers': source.drmConfig!.headers,
            }
          : null,
    });
  }

  @override
  Future<void> play() async {
    await _channel.invokeMethod('play');
  }

  @override
  Future<void> pause() async {
    await _channel.invokeMethod('pause');
  }

  @override
  Future<void> stop() async {
    await _channel.invokeMethod('stop');
  }

  @override
  Future<void> seekTo(Duration position) async {
    await _channel.invokeMethod('seekTo', {
      'position': position.inMilliseconds,
    });
  }

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    await _channel.invokeMethod('setPlaybackSpeed', {
      'speed': speed,
    });
  }

  @override
  Future<void> setPitchCorrection(bool enabled) async {
    await _channel.invokeMethod('setPitchCorrection', {
      'enabled': enabled,
    });
  }

  @override
  Future<void> dispose() async {
    await _stateSubscription?.cancel();
    await _positionSubscription?.cancel();
    await _durationSubscription?.cancel();
    await _bufferSubscription?.cancel();
    await _errorSubscription?.cancel();

    await _stateController.close();
    await _positionController.close();
    await _durationController.close();
    await _bufferController.close();
    await _errorController.close();

    await _channel.invokeMethod('dispose');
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
    await _channel.invokeMethod('setQuality', {
      'qualityId': qualityId,
    });
  }

  @override
  Future<List<VideoQuality>> getAvailableQualities() async {
    final result = await _channel.invokeMethod('getAvailableQualities');
    final qualities = (result as List).map((q) {
      final data = q as Map;
      return VideoQuality(
        id: data['id'] as String,
        width: data['width'] as int,
        height: data['height'] as int,
        bitrate: data['bitrate'] as int,
        label: data['label'] as String,
      );
    }).toList();
    return qualities;
  }

  @override
  Future<void> setSubtitle(String? subtitleUrl) async {
    await _channel.invokeMethod('setSubtitle', {
      'url': subtitleUrl,
    });
  }

  @override
  Future<List<SubtitleTrack>> getAvailableSubtitles() async {
    final result = await _channel.invokeMethod('getAvailableSubtitles');
    final subtitles = (result as List).map((s) {
      final data = s as Map;
      return SubtitleTrack(
        id: data['id'] as String,
        language: data['language'] as String?,
        label: data['label'] as String,
        url: data['url'] as String?,
      );
    }).toList();
    return subtitles;
  }
}
