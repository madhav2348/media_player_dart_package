import 'package:flutter/material.dart';
import 'package:advanced_media_player/advanced_media_player.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Advanced Media Player Demo',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const PlayerDemoPage(),
    );
  }
}

class PlayerDemoPage extends StatefulWidget {
  const PlayerDemoPage({Key? key}) : super(key: key);

  @override
  State<PlayerDemoPage> createState() => _PlayerDemoPageState();
}

class _PlayerDemoPageState extends State<PlayerDemoPage> {
  late AdvancedMediaPlayerController _controller;
  bool _isInitialized = false;

  // Sample video URLs
  final List<MediaSource> _sampleVideos = [
    NetworkMediaSource(
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
    ),
    NetworkMediaSource(
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ElephantsDream.mp4',
    ),
    NetworkMediaSource(
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4',
    ),
  ];

  int _currentVideoIndex = 0;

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
        _sampleVideos[_currentVideoIndex],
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

  Future<void> _switchVideo(int index) async {
    if (index == _currentVideoIndex) return;

    setState(() {
      _isInitialized = false;
      _currentVideoIndex = index;
    });

    await _controller.dispose();
    await _initializePlayer();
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
        title: const Text('Advanced Media Player Demo'),
        actions: [
          PopupMenuButton<int>(
            icon: const Icon(Icons.video_library),
            tooltip: 'Select Video',
            onSelected: _switchVideo,
            itemBuilder: (context) {
              return List.generate(_sampleVideos.length, (index) {
                return PopupMenuItem<int>(
                  value: index,
                  child: Row(
                    children: [
                      if (index == _currentVideoIndex)
                        const Icon(Icons.check, size: 20)
                      else
                        const SizedBox(width: 20),
                      const SizedBox(width: 8),
                      Text('Video ${index + 1}'),
                    ],
                  ),
                );
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Player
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

          // Controls and info
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Player Controls',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (_isInitialized) ...[
                    // Player state
                    StreamBuilder<PlayerState>(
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
                    ),

                    // Position and duration
                    StreamBuilder<Duration>(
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
                    ),

                    // Buffer state
                    StreamBuilder<double>(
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
                    ),

                    // Features
                    const SizedBox(height: 16),
                    const Text(
                      'Features',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),

                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => _controller.setPlaybackSpeed(0.5),
                          icon: const Icon(Icons.slow_motion_video),
                          label: const Text('0.5x'),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => _controller.setPlaybackSpeed(1.0),
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('1.0x'),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => _controller.setPlaybackSpeed(1.5),
                          icon: const Icon(Icons.fast_forward),
                          label: const Text('1.5x'),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => _controller.setPlaybackSpeed(2.0),
                          icon: const Icon(Icons.fast_forward),
                          label: const Text('2.0x'),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),
                    const Text(
                      'About',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Advanced Media Player',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'A comprehensive cross-platform Flutter media player with:',
                            ),
                            SizedBox(height: 8),
                            Text('• Multi-format support (MP4, HLS, DASH, MP3, AAC)'),
                            Text('• Quality selection and adaptive streaming'),
                            Text('• Subtitle support (SRT, VTT, ASS)'),
                            Text('• Playback speed control (0.25x - 2.0x)'),
                            Text('• Fullscreen mode'),
                            Text('• Buffer management'),
                            Text('• Cross-platform (Android, iOS, Web, Windows, macOS, Linux)'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    } else {
      return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
  }
}
