import 'package:flutter/material.dart';
import 'package:advanced_media_player/advanced_media_player.dart';

class SubtitleExample extends StatefulWidget {
  const SubtitleExample({Key? key}) : super(key: key);

  @override
  State<SubtitleExample> createState() => _SubtitleExampleState();
}

class _SubtitleExampleState extends State<SubtitleExample> {
  late AdvancedMediaPlayerController _controller;
  bool _isInitialized = false;

  // Sample SRT subtitle content
  final String _sampleSRT = '''1
00:00:00,000 --> 00:00:05,000
Welcome to Advanced Media Player

2
00:00:05,000 --> 00:00:10,000
This example demonstrates subtitle support

3
00:00:10,000 --> 00:00:15,000
Subtitles can be in SRT, VTT, or ASS format''';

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

      // Add subtitle track
      await _controller.addSubtitleTrack(
        SubtitleTrack(
          id: 'sample-srt',
          language: 'en',
          label: 'English',
          content: _sampleSRT,
          format: SubtitleFormat.srt,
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
        title: const Text('Subtitle Support'),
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
                    'Subtitle Example',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'This example demonstrates subtitle support in SRT, VTT, and ASS formats.',
                  ),
                  const SizedBox(height: 16),

                  if (_isInitialized) ...[
                    _buildSubtitleTrackCard(),
                    const SizedBox(height: 8),
                    _buildSubtitleStyleCard(),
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
                      '''// Add subtitle track
await controller.addSubtitleTrack(
  SubtitleTrack(
    id: 'english',
    language: 'en',
    label: 'English',
    content: srtContent,
    format: SubtitleFormat.srt,
  ),
);

// Set subtitle style
controller.setSubtitleStyle(
  SubtitleStyle(
    fontSize: 16,
    textColor: Colors.white,
    backgroundColor: Colors.black54,
  ),
);

// Enable/disable subtitles
await controller.setSubtitleTrack(track);''',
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

  Widget _buildSubtitleTrackCard() {
    return StreamBuilder<SubtitleTrack?>(
      stream: _controller.currentSubtitleTrackStream,
      builder: (context, snapshot) {
        final currentTrack = snapshot.data;
        final tracks = _controller.availableSubtitleTracks;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.closed_caption),
                    const SizedBox(width: 8),
                    const Text(
                      'Subtitle Tracks',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  currentTrack != null
                      ? 'Current: ${currentTrack.label}'
                      : 'Subtitles disabled',
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton(
                      onPressed: () => _controller.setSubtitleTrack(null),
                      child: const Text('Off'),
                    ),
                    ...tracks.map((track) {
                      return ElevatedButton(
                        onPressed: () => _controller.setSubtitleTrack(track),
                        child: Text(track.label),
                      );
                    }).toList(),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSubtitleStyleCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.format_size),
                const SizedBox(width: 8),
                const Text(
                  'Subtitle Style',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Font Size:'),
            Wrap(
              spacing: 8,
              children: [12.0, 16.0, 20.0, 24.0].map((size) {
                return ElevatedButton(
                  onPressed: () {
                    _controller.setSubtitleStyle(
                      SubtitleStyle(
                        fontSize: size,
                        textColor: Colors.white,
                        backgroundColor: Colors.black54,
                      ),
                    );
                  },
                  child: Text('${size.toInt()}'),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
