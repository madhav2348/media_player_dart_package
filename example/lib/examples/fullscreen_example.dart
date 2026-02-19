import 'package:flutter/material.dart';
import 'package:advanced_media_player/advanced_media_player.dart';

class FullscreenExample extends StatefulWidget {
  const FullscreenExample({Key? key}) : super(key: key);

  @override
  State<FullscreenExample> createState() => _FullscreenExampleState();
}

class _FullscreenExampleState extends State<FullscreenExample> {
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
        title: const Text('Fullscreen Mode'),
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
                    'Fullscreen Mode Example',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'This example demonstrates fullscreen mode with orientation support.',
                  ),
                  const SizedBox(height: 16),

                  if (_isInitialized) ...[
                    _buildFullscreenCard(),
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
                      '''// Toggle fullscreen
await controller.toggleFullscreen();

// Enter fullscreen
await controller.enterFullscreen();

// Exit fullscreen
await controller.exitFullscreen();

// Listen to fullscreen state
controller.isFullscreenStream.listen((isFullscreen) {
  print('Fullscreen: \$isFullscreen');
});

// The widget handles fullscreen automatically
// when the fullscreen button is tapped''',
                      style: TextStyle(fontFamily: 'monospace', fontSize: 12),
                    ),
                  ),

                  const SizedBox(height: 16),
                  Card(
                    color: Colors.green[50],
                    child: const Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.tips_and_updates, color: Colors.green),
                              SizedBox(width: 8),
                              Text(
                                'Features',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          SizedBox(height: 8),
                          Text('• Automatic orientation handling'),
                          Text('• System UI visibility management'),
                          Text('• State preservation during transitions'),
                          Text('• Support for portrait and landscape'),
                          Text('• Tap the fullscreen button in the player controls'),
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

  Widget _buildFullscreenCard() {
    return StreamBuilder<bool>(
      stream: _controller.isFullscreenStream,
      builder: (context, snapshot) {
        final isFullscreen = snapshot.data ?? false;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.fullscreen),
                    const SizedBox(width: 8),
                    const Text(
                      'Fullscreen Controls',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text('Status: '),
                    Text(
                      isFullscreen ? 'Fullscreen' : 'Normal',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isFullscreen ? Colors.green : Colors.grey,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => _controller.toggleFullscreen(),
                  icon: Icon(isFullscreen ? Icons.fullscreen_exit : Icons.fullscreen),
                  label: Text(isFullscreen ? 'Exit Fullscreen' : 'Enter Fullscreen'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
