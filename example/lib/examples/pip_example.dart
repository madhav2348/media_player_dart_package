import 'package:flutter/material.dart';
import 'package:advanced_media_player/advanced_media_player.dart';

class PipExample extends StatefulWidget {
  const PipExample({Key? key}) : super(key: key);

  @override
  State<PipExample> createState() => _PipExampleState();
}

class _PipExampleState extends State<PipExample> {
  late AdvancedMediaPlayerController _controller;
  bool _isInitialized = false;
  bool _isPipSupported = false;
  PipState _pipState = PipState.inactive;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    _controller = AdvancedMediaPlayerController(
      platformPlayer: PlatformPlayerFactory.create(),
      pipConfig: const PipConfiguration(
        autoEnterOnBackground: false,
        pauseOnExit: false,
      ),
    );

    try {
      await _controller.initialize(
        NetworkMediaSource(
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
        ),
        config: const PlayerConfiguration(
          autoPlay: false,
          enablePictureInPicture: true,
        ),
      );

      // Check PiP support
      final supported = await _controller.isPipSupported();
      
      // Listen to PiP state changes
      _controller.pipStateStream?.listen((state) {
        setState(() {
          _pipState = state;
        });
      });

      setState(() {
        _isInitialized = true;
        _isPipSupported = supported;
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

  Future<void> _enablePip() async {
    try {
      await _controller.enablePictureInPicture();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PiP mode enabled')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PiP not supported: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Picture-in-Picture'),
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
                    'Picture-in-Picture Example',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'This example demonstrates PiP mode for multitasking. '
                    'PiP is supported on Android 8.0+ and iOS 14.0+.',
                  ),
                  const SizedBox(height: 16),

                  if (_isInitialized) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.picture_in_picture),
                                const SizedBox(width: 8),
                                const Text(
                                  'PiP Controls',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'PiP Supported: ${_isPipSupported ? "Yes" : "No"}',
                              style: TextStyle(
                                color: _isPipSupported ? Colors.green : Colors.red,
                              ),
                            ),
                            Text(
                              'Current State: ${_pipState.toString().split('.').last}',
                              style: const TextStyle(fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: _isPipSupported ? _enablePip : null,
                              icon: const Icon(Icons.picture_in_picture_alt),
                              label: const Text('Enable PiP Mode'),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Tap the button to enter PiP mode. The video will continue '
                              'playing in a floating window while you use other apps.',
                              style: TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ),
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
                      '''// Configure PiP behavior
controller = AdvancedMediaPlayerController(
  platformPlayer: PlatformPlayerFactory.create(),
  pipConfig: PipConfiguration(
    autoEnterOnBackground: true,
    pauseOnExit: false,
  ),
);

// Enable PiP in configuration
await controller.initialize(
  source,
  config: PlayerConfiguration(
    enablePictureInPicture: true,
  ),
);

// Check if PiP is supported
bool supported = await controller.isPipSupported();

// Manually enable PiP
await controller.enablePictureInPicture();

// Disable PiP
await controller.disablePictureInPicture();

// Configure PiP at runtime
await controller.configurePip(
  autoEnterOnBackground: true,
  pauseOnExit: true,
);

// Listen to PiP state
controller.pipStateStream?.listen((state) {
  print('PiP state: \$state');
});''',
                      style: TextStyle(fontFamily: 'monospace', fontSize: 12),
                    ),
                  ),

                  const SizedBox(height: 16),
                  Card(
                    color: Colors.blue[50],
                    child: const Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.info_outline, color: Colors.blue),
                              SizedBox(width: 8),
                              Text(
                                'Platform Notes',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          SizedBox(height: 8),
                          Text('• Android: Requires API level 26 (Android 8.0) or higher'),
                          Text('• iOS: Requires iOS 14.0 or higher'),
                          Text('• Web: Not supported'),
                          Text('• Desktop: Not supported'),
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
}
