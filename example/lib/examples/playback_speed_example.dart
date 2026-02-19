import 'package:flutter/material.dart';
import 'package:advanced_media_player/advanced_media_player.dart';

class PlaybackSpeedExample extends StatefulWidget {
  const PlaybackSpeedExample({Key? key}) : super(key: key);

  @override
  State<PlaybackSpeedExample> createState() => _PlaybackSpeedExampleState();
}

class _PlaybackSpeedExampleState extends State<PlaybackSpeedExample> {
  late AdvancedMediaPlayerController _controller;
  bool _isInitialized = false;
  double _currentSpeed = 1.0;

  final List<double> _speedOptions = [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];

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

  Future<void> _setSpeed(double speed) async {
    await _controller.setPlaybackSpeed(speed);
    setState(() {
      _currentSpeed = speed;
    });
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
        title: const Text('Playback Speed'),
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
                    'Playback Speed Example',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'This example demonstrates playback speed control from 0.25x to 2.0x with pitch correction.',
                  ),
                  const SizedBox(height: 16),

                  if (_isInitialized) ...[
                    _buildSpeedCard(),
                    const SizedBox(height: 8),
                    _buildSpeedSlider(),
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
                      '''// Set initial speed
await controller.initialize(
  source,
  config: PlayerConfiguration(
    initialPlaybackSpeed: 1.5,
  ),
);

// Change speed during playback
await controller.setPlaybackSpeed(2.0);

// Listen to speed changes
controller.playbackSpeedStream.listen((speed) {
  print('Speed: \${speed}x');
});''',
                      style: TextStyle(fontFamily: 'monospace', fontSize: 12),
                    ),
                  ),

                  const SizedBox(height: 16),
                  Card(
                    color: Colors.amber[50],
                    child: const Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.info_outline, color: Colors.amber),
                              SizedBox(width: 8),
                              Text(
                                'Features',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          SizedBox(height: 8),
                          Text('• Speed range: 0.25x to 2.0x'),
                          Text('• Automatic pitch correction'),
                          Text('• Smooth speed transitions'),
                          Text('• No audio distortion'),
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

  Widget _buildSpeedCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.speed),
                const SizedBox(width: 8),
                const Text(
                  'Playback Speed',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                '${_currentSpeed}x',
                style: const TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: _speedOptions.map((speed) {
                final isSelected = speed == _currentSpeed;
                return ElevatedButton(
                  onPressed: () => _setSpeed(speed),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isSelected ? Colors.blue : null,
                    foregroundColor: isSelected ? Colors.white : null,
                  ),
                  child: Text('${speed}x'),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpeedSlider() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Fine Control',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Text('0.25x'),
                Expanded(
                  child: Slider(
                    value: _currentSpeed,
                    min: 0.25,
                    max: 2.0,
                    divisions: 7,
                    label: '${_currentSpeed}x',
                    onChanged: (value) {
                      _setSpeed(value);
                    },
                  ),
                ),
                const Text('2.0x'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
