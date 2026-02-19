import 'package:flutter/material.dart';
import 'package:advanced_media_player/advanced_media_player.dart';

class CustomUIExample extends StatefulWidget {
  const CustomUIExample({Key? key}) : super(key: key);

  @override
  State<CustomUIExample> createState() => _CustomUIExampleState();
}

class _CustomUIExampleState extends State<CustomUIExample> {
  late AdvancedMediaPlayerController _controller;
  bool _isInitialized = false;
  bool _showControls = true;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    _controller = AdvancedMediaPlayerController(
      platformPlayer: PlatformPlayerFactory.create(),
    );

    try {
      await _controller.initialize(
        NetworkMediaSource(
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
        ),
        config: const PlayerConfiguration(
          autoPlay: false,
        ),
      );

      setState(() {
        _isInitialized = true;
      });
    } catch (e) {
      debugPrint('Error initializing player: $e');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Custom UI'),
      ),
      body: Column(
        children: [
          // Video player with custom UI
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Container(
              color: Colors.black,
              child: _isInitialized
                  ? Stack(
                      children: [
                        // Video surface
                        AdvancedMediaPlayerWidget(
                          controller: _controller,
                          showDefaultControls: false,
                        ),

                        // Custom controls overlay
                        if (_showControls) _buildCustomControls(),

                        // Tap to toggle controls
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _showControls = !_showControls;
                            });
                          },
                          behavior: HitTestBehavior.translucent,
                          child: Container(),
                        ),
                      ],
                    )
                  : const Center(
                      child: CircularProgressIndicator(),
                    ),
            ),
          ),

          // Info section
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Custom UI Example',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'This example demonstrates how to build a completely custom player interface.',
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    'Code Example:',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      '''// Disable default controls
AdvancedMediaPlayerWidget(
  controller: controller,
  showDefaultControls: false,
)

// Build custom UI with streams
StreamBuilder<PlayerState>(
  stream: controller.playerStateStream,
  builder: (context, snapshot) {
    final state = snapshot.data;
    return CustomPlayButton(
      isPlaying: state == PlayerState.playing,
      onPressed: () {
        if (state == PlayerState.playing) {
          controller.pause();
        } else {
          controller.play();
        }
      },
    );
  },
)

// Custom seek bar
StreamBuilder<Duration>(
  stream: controller.positionStream,
  builder: (context, snapshot) {
    return CustomSeekBar(
      position: snapshot.data,
      duration: controller.duration,
      onSeek: (position) {
        controller.seekTo(position);
      },
    );
  },
)''',
                      style: TextStyle(fontFamily: 'monospace', fontSize: 11),
                    ),
                  ),

                  const SizedBox(height: 16),
                  Card(
                    color: Colors.purple[50],
                    child: const Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.palette, color: Colors.purple),
                              SizedBox(width: 8),
                              Text(
                                'Customization Options',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          SizedBox(height: 8),
                          Text('• Custom play/pause buttons'),
                          Text('• Custom seek bar design'),
                          Text('• Custom time display'),
                          Text('• Custom quality selector'),
                          Text('• Custom subtitle styling'),
                          Text('• Custom loading indicators'),
                          Text('• Custom error displays'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomControls() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withOpacity(0.7),
            Colors.transparent,
            Colors.transparent,
            Colors.black.withOpacity(0.7),
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Top bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.movie, color: Colors.white),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Custom Player UI',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.settings, color: Colors.white),
                  onPressed: () {},
                ),
              ],
            ),
          ),

          // Center play button
          Center(
            child: StreamBuilder<PlayerState>(
              stream: _controller.playerStateStream,
              builder: (context, snapshot) {
                final state = snapshot.data ?? PlayerState.idle;
                final isPlaying = state == PlayerState.playing;

                return Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    iconSize: 64,
                    icon: Icon(
                      isPlaying ? Icons.pause : Icons.play_arrow,
                      color: Colors.white,
                    ),
                    onPressed: () {
                      if (isPlaying) {
                        _controller.pause();
                      } else {
                        _controller.play();
                      }
                    },
                  ),
                );
              },
            ),
          ),

          // Bottom controls
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Seek bar
                StreamBuilder<Duration>(
                  stream: _controller.positionStream,
                  builder: (context, positionSnapshot) {
                    return StreamBuilder<Duration>(
                      stream: _controller.durationStream,
                      builder: (context, durationSnapshot) {
                        final position = positionSnapshot.data ?? Duration.zero;
                        final duration = durationSnapshot.data ?? const Duration(seconds: 1);
                        final progress = position.inMilliseconds / duration.inMilliseconds;

                        return SliderTheme(
                          data: SliderThemeData(
                            trackHeight: 3,
                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                            overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                          ),
                          child: Slider(
                            value: progress.clamp(0.0, 1.0),
                            onChanged: (value) {
                              final newPosition = duration * value;
                              _controller.seekTo(newPosition);
                            },
                            activeColor: Colors.red,
                            inactiveColor: Colors.white.withOpacity(0.3),
                          ),
                        );
                      },
                    );
                  },
                ),

                // Time and controls
                Row(
                  children: [
                    StreamBuilder<Duration>(
                      stream: _controller.positionStream,
                      builder: (context, snapshot) {
                        final position = snapshot.data ?? Duration.zero;
                        return Text(
                          _formatDuration(position),
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                        );
                      },
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.replay_10, color: Colors.white),
                      onPressed: () {
                        final current = _controller.position;
                        _controller.seekTo(current - const Duration(seconds: 10));
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.forward_10, color: Colors.white),
                      onPressed: () {
                        final current = _controller.position;
                        _controller.seekTo(current + const Duration(seconds: 10));
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.fullscreen, color: Colors.white),
                      onPressed: () => _controller.toggleFullscreen(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
}
