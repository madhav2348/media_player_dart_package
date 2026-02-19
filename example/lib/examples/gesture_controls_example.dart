import 'package:flutter/material.dart';
import 'package:advanced_media_player/advanced_media_player.dart';

class GestureControlsExample extends StatefulWidget {
  const GestureControlsExample({Key? key}) : super(key: key);

  @override
  State<GestureControlsExample> createState() => _GestureControlsExampleState();
}

class _GestureControlsExampleState extends State<GestureControlsExample> {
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
        config: PlayerConfiguration(
          autoPlay: false,
          gestureConfig: GestureConfiguration(
            doubleTapToSeek: true,
            seekIncrement: const Duration(seconds: 10),
            swipeToAdjustBrightness: true,
            swipeToAdjustVolume: true,
            swipeToSeek: true,
          ),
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
        title: const Text('Gesture Controls'),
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
                    'Gesture Controls Example',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'This example demonstrates gesture-based controls for intuitive playback.',
                  ),
                  const SizedBox(height: 16),

                  _buildGestureGuideCard(),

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
                      '''// Configure gestures
await controller.initialize(
  source,
  config: PlayerConfiguration(
    gestureConfig: GestureConfiguration(
      doubleTapToSeek: true,
      seekIncrement: Duration(seconds: 10),
      swipeToAdjustBrightness: true,
      swipeToAdjustVolume: true,
      swipeToSeek: true,
    ),
  ),
);

// Gestures are handled automatically
// by the AdvancedMediaPlayerWidget''',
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

  Widget _buildGestureGuideCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.touch_app),
                const SizedBox(width: 8),
                const Text(
                  'Gesture Guide',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildGestureItem(
              Icons.touch_app,
              'Double-tap left side',
              'Seek backward 10 seconds',
            ),
            const Divider(),
            _buildGestureItem(
              Icons.touch_app,
              'Double-tap right side',
              'Seek forward 10 seconds',
            ),
            const Divider(),
            _buildGestureItem(
              Icons.swipe_vertical,
              'Swipe up/down (left side)',
              'Adjust brightness',
            ),
            const Divider(),
            _buildGestureItem(
              Icons.swipe_vertical,
              'Swipe up/down (right side)',
              'Adjust volume',
            ),
            const Divider(),
            _buildGestureItem(
              Icons.swipe,
              'Swipe left/right',
              'Seek through video',
            ),
            const Divider(),
            _buildGestureItem(
              Icons.tap_and_play,
              'Single tap',
              'Show/hide controls',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGestureItem(IconData icon, String gesture, String action) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 32, color: Colors.blue),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  gesture,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  action,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
