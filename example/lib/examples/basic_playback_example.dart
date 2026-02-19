import 'package:flutter/material.dart';
import 'package:advanced_media_player/advanced_media_player.dart';

class BasicPlaybackExample extends StatefulWidget {
  const BasicPlaybackExample({Key? key}) : super(key: key);

  @override
  State<BasicPlaybackExample> createState() => _BasicPlaybackExampleState();
}

class _BasicPlaybackExampleState extends State<BasicPlaybackExample> {
  late AdvancedMediaPlayerController _controller;
  bool _isInitialized = false;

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
          initialPlaybackSpeed: 1.0,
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
        title: const Text('Basic Playback'),
      ),
      body: Column(
        children: [
          // Video player
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Container(
              color: Colors.black,
              child: _isInitialized
                  ? AdvancedMediaPlayerWidget(
                      controller: _controller,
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
                    'Basic Playback Example',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'This example demonstrates basic video playback with standard controls.',
                  ),
                  const SizedBox(height: 16),

                  if (_isInitialized) ...[
                    _buildStateCard(),
                    const SizedBox(height: 8),
                    _buildPositionCard(),
                    const SizedBox(height: 8),
                    _buildBufferCard(),
                  ],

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
                      '''// Initialize controller
final controller = AdvancedMediaPlayerController(
  platformPlayer: PlatformPlayerFactory.create(),
);

// Load media
await controller.initialize(
  NetworkMediaSource('video_url.mp4'),
  config: PlayerConfiguration(
    autoPlay: false,
  ),
);

// Use the widget
AdvancedMediaPlayerWidget(
  controller: controller,
)''',
                      style: TextStyle(fontFamily: 'monospace', fontSize: 12),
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

  Widget _buildStateCard() {
    return StreamBuilder<PlayerState>(
      stream: _controller.playerStateStream,
      builder: (context, snapshot) {
        final state = snapshot.data ?? PlayerState.idle;
        return Card(
          child: ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Player State'),
            subtitle: Text(state.toString().split('.').last),
          ),
        );
      },
    );
  }

  Widget _buildPositionCard() {
    return StreamBuilder<Duration>(
      stream: _controller.positionStream,
      builder: (context, positionSnapshot) {
        return StreamBuilder<Duration>(
          stream: _controller.durationStream,
          builder: (context, durationSnapshot) {
            final position = positionSnapshot.data ?? Duration.zero;
            final duration = durationSnapshot.data ?? Duration.zero;

            return Card(
              child: ListTile(
                leading: const Icon(Icons.timer),
                title: const Text('Playback Time'),
                subtitle: Text(
                  '${_formatDuration(position)} / ${_formatDuration(duration)}',
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBufferCard() {
    return StreamBuilder<double>(
      stream: _controller.bufferPercentageStream,
      builder: (context, snapshot) {
        final percentage = snapshot.data ?? 0.0;
        return Card(
          child: ListTile(
            leading: const Icon(Icons.cloud_download),
            title: const Text('Buffer'),
            subtitle: LinearProgressIndicator(
              value: percentage / 100.0,
            ),
            trailing: Text('${percentage.toStringAsFixed(1)}%'),
          ),
        );
      },
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
}
