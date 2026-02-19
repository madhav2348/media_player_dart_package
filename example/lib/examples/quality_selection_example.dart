import 'package:flutter/material.dart';
import 'package:advanced_media_player/advanced_media_player.dart';

class QualitySelectionExample extends StatefulWidget {
  const QualitySelectionExample({Key? key}) : super(key: key);

  @override
  State<QualitySelectionExample> createState() => _QualitySelectionExampleState();
}

class _QualitySelectionExampleState extends State<QualitySelectionExample> {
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
      // Using HLS stream with multiple quality levels
      await _controller.initialize(
        NetworkMediaSource(
          'https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8',
        ),
        config: const PlayerConfiguration(
          autoPlay: false,
          enableAutoQuality: true,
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
        title: const Text('Quality Selection'),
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
                    'Quality Selection Example',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'This example demonstrates manual and automatic quality selection for adaptive streaming.',
                  ),
                  const SizedBox(height: 16),

                  if (_isInitialized) ...[
                    _buildQualityCard(),
                    const SizedBox(height: 8),
                    _buildAutoQualityCard(),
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
                      '''// Enable auto quality
await controller.enableAutoQuality(true);

// Get available qualities
final qualities = controller.availableQualities;

// Set specific quality
await controller.setQuality(qualities[0]);

// Listen to quality changes
controller.currentQualityStream.listen((quality) {
  print('Quality changed to: \${quality.label}');
});''',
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

  Widget _buildQualityCard() {
    return StreamBuilder<VideoQuality?>(
      stream: _controller.currentQualityStream,
      builder: (context, snapshot) {
        final quality = snapshot.data;
        final qualities = _controller.availableQualities;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.high_quality),
                    const SizedBox(width: 8),
                    const Text(
                      'Current Quality',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  quality != null
                      ? '${quality.label} (${quality.width}x${quality.height})'
                      : 'Auto',
                ),
                const SizedBox(height: 16),
                const Text(
                  'Available Qualities:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: qualities.map((q) {
                    return ElevatedButton(
                      onPressed: () => _controller.setQuality(q),
                      child: Text(q.label),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAutoQualityCard() {
    return StreamBuilder<bool>(
      stream: _controller.autoQualityEnabledStream,
      builder: (context, snapshot) {
        final isEnabled = snapshot.data ?? false;

        return Card(
          child: SwitchListTile(
            secondary: const Icon(Icons.auto_awesome),
            title: const Text('Auto Quality'),
            subtitle: const Text('Automatically adjust quality based on network'),
            value: isEnabled,
            onChanged: (value) => _controller.enableAutoQuality(value),
          ),
        );
      },
    );
  }
}
