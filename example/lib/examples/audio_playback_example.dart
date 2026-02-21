import 'package:flutter/material.dart';
import 'package:advanced_media_player/advanced_media_player.dart';

/// Example demonstrating audio-only playback with background support
/// and platform media controls integration
class AudioPlaybackExample extends StatefulWidget {
  const AudioPlaybackExample({Key? key}) : super(key: key);

  @override
  State<AudioPlaybackExample> createState() => _AudioPlaybackExampleState();
}

class _AudioPlaybackExampleState extends State<AudioPlaybackExample> {
  late AdvancedMediaPlayerController _controller;
  bool _isInitialized = false;
  PlayerState _playerState = PlayerState.idle;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _hasAudioFocus = false;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    // Create controller with background playback and media controls enabled
    _controller = AdvancedMediaPlayerController(
      platformPlayer: MethodChannelPlayer(),
      backgroundConfig: const BackgroundConfiguration(
        enableBackgroundPlayback: true,
        pauseVideoOnBackground: true,
        autoEnterPipOnBackground: false,
        pauseOnAppPause: false,
      ),
      audioFocusConfig: const AudioFocusConfiguration(
        onFocusLoss: AudioFocusBehavior.pause,
        onFocusLossTransient: AudioFocusBehavior.pause,
        onFocusLossTransientCanDuck: AudioFocusBehavior.duck,
        autoResumeOnGain: true,
        duckVolume: 0.3,
      ),
      mediaControlsConfig: const MediaControlsConfiguration(
        showPlayPause: true,
        showNext: false,
        showPrevious: false,
        showSeekForward: true,
        showSeekBackward: true,
        showStop: false,
        seekIncrement: Duration(seconds: 10),
      ),
    );

    // Listen to player state changes
    _controller.playerStateStream.listen((state) {
      if (mounted) {
        setState(() {
          _playerState = state;
        });
      }
    });

    // Listen to position changes
    _controller.positionStream.listen((position) {
      if (mounted) {
        setState(() {
          _position = position;
        });
      }
    });

    // Listen to duration changes
    _controller.durationStream.listen((duration) {
      if (mounted) {
        setState(() {
          _duration = duration;
        });
      }
    });

    // Listen to audio focus changes
    _controller.audioFocusChangeStream?.listen((change) {
      if (mounted) {
        setState(() {
          _hasAudioFocus = change == AudioFocusChange.gain;
        });
        
        // Show snackbar for audio focus changes
        String message;
        switch (change) {
          case AudioFocusChange.gain:
            message = 'Audio focus gained';
            break;
          case AudioFocusChange.loss:
            message = 'Audio focus lost';
            break;
          case AudioFocusChange.lossTransient:
            message = 'Audio focus lost temporarily';
            break;
          case AudioFocusChange.lossTransientCanDuck:
            message = 'Audio focus lost (ducking)';
            break;
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    });

    // Listen to media control actions
    _controller.mediaControlActionStream?.listen((action) {
      print('Media control action: $action');
    });

    // Initialize with an audio source
    final audioSource = NetworkMediaSource(
      'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
    );

    await _controller.initialize(
      audioSource,
      config: const PlayerConfiguration(
        autoPlay: false,
        enableAnalytics: false,
      ),
    );

    // Update media metadata for platform controls
    await _controller.updateMediaMetadata(
      const MediaMetadata(
        title: 'SoundHelix Song 1',
        artist: 'SoundHelix',
        album: 'Example Album',
        duration: Duration(minutes: 5),
      ),
    );

    // Show media controls
    await _controller.showMediaControls();

    setState(() {
      _isInitialized = true;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '$hours:${twoDigits(minutes)}:${twoDigits(seconds)}';
    }
    return '${twoDigits(minutes)}:${twoDigits(seconds)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Audio Playback Example'),
      ),
      body: _isInitialized
          ? _buildAudioPlayer()
          : const Center(
              child: CircularProgressIndicator(),
            ),
    );
  }

  Widget _buildAudioPlayer() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Album art placeholder
          Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.music_note,
              size: 100,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 32),

          // Track info
          const Text(
            'SoundHelix Song 1',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'SoundHelix',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 32),

          // Progress bar
          Column(
            children: [
              Slider(
                value: _duration.inMilliseconds > 0
                    ? _position.inMilliseconds / _duration.inMilliseconds
                    : 0.0,
                onChanged: (value) {
                  final newPosition = Duration(
                    milliseconds: (value * _duration.inMilliseconds).round(),
                  );
                  _controller.seekTo(newPosition);
                },
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_formatDuration(_position)),
                    Text(_formatDuration(_duration)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),

          // Playback controls
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.replay_10),
                iconSize: 40,
                onPressed: () => _controller.seekBackward(),
              ),
              const SizedBox(width: 16),
              IconButton(
                icon: Icon(
                  _playerState == PlayerState.playing
                      ? Icons.pause_circle_filled
                      : Icons.play_circle_filled,
                ),
                iconSize: 64,
                onPressed: () {
                  if (_playerState == PlayerState.playing) {
                    _controller.pause();
                  } else {
                    _controller.play();
                  }
                },
              ),
              const SizedBox(width: 16),
              IconButton(
                icon: const Icon(Icons.forward_10),
                iconSize: 40,
                onPressed: () => _controller.seekForward(),
              ),
            ],
          ),
          const SizedBox(height: 32),

          // Status indicators
          Wrap(
            spacing: 16,
            children: [
              Chip(
                label: Text('State: ${_playerState.name}'),
                backgroundColor: _playerState == PlayerState.playing
                    ? Colors.green[100]
                    : Colors.grey[200],
              ),
              Chip(
                label: Text('Audio Focus: ${_hasAudioFocus ? 'Yes' : 'No'}'),
                backgroundColor: _hasAudioFocus
                    ? Colors.green[100]
                    : Colors.red[100],
              ),
              Chip(
                label: Text(
                  'Media Controls: ${_controller.areMediaControlsInitialized ? 'Active' : 'Inactive'}',
                ),
                backgroundColor: _controller.areMediaControlsInitialized
                    ? Colors.green[100]
                    : Colors.grey[200],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Info card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Background Playback Features:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text('• Audio continues when app is backgrounded'),
                  Text('• Platform media controls (lock screen, notification)'),
                  Text('• Audio focus handling (phone calls, notifications)'),
                  Text('• Automatic pause/resume on focus changes'),
                  Text('• Volume ducking for transient interruptions'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
