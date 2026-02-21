import 'package:flutter/material.dart';
import 'examples/basic_playback_example.dart';
import 'examples/quality_selection_example.dart';
import 'examples/subtitle_example.dart';
import 'examples/pip_example.dart';
import 'examples/fullscreen_example.dart';
import 'examples/gesture_controls_example.dart';
import 'examples/playback_speed_example.dart';
import 'examples/custom_ui_example.dart';
import 'examples/casting_example.dart';
import 'examples/audio_playback_example.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Advanced Media Player Examples',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const ExampleListPage(),
    );
  }
}

class ExampleListPage extends StatelessWidget {
  const ExampleListPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Advanced Media Player Examples'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildExampleCard(
            context,
            title: 'Basic Playback',
            description: 'Simple video playback with play, pause, and seek controls',
            icon: Icons.play_circle_outline,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BasicPlaybackExample()),
            ),
          ),
          _buildExampleCard(
            context,
            title: 'Quality Selection',
            description: 'Manual and automatic quality selection for adaptive streaming',
            icon: Icons.high_quality,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const QualitySelectionExample()),
            ),
          ),
          _buildExampleCard(
            context,
            title: 'Subtitles',
            description: 'Display subtitles in SRT, VTT, and ASS formats',
            icon: Icons.closed_caption,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SubtitleExample()),
            ),
          ),
          _buildExampleCard(
            context,
            title: 'Picture-in-Picture',
            description: 'Enable PiP mode for multitasking (Android & iOS)',
            icon: Icons.picture_in_picture,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PipExample()),
            ),
          ),
          _buildExampleCard(
            context,
            title: 'Fullscreen Mode',
            description: 'Toggle fullscreen with orientation support',
            icon: Icons.fullscreen,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FullscreenExample()),
            ),
          ),
          _buildExampleCard(
            context,
            title: 'Gesture Controls',
            description: 'Double-tap to seek, swipe for volume/brightness',
            icon: Icons.touch_app,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const GestureControlsExample()),
            ),
          ),
          _buildExampleCard(
            context,
            title: 'Playback Speed',
            description: 'Adjust playback speed from 0.25x to 2.0x',
            icon: Icons.speed,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PlaybackSpeedExample()),
            ),
          ),
          _buildExampleCard(
            context,
            title: 'Custom UI',
            description: 'Build your own custom player interface',
            icon: Icons.dashboard_customize,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CustomUIExample()),
            ),
          ),
          _buildExampleCard(
            context,
            title: 'Casting',
            description: 'Cast to Chromecast and AirPlay devices',
            icon: Icons.cast,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CastingExample()),
            ),
          ),
          _buildExampleCard(
            context,
            title: 'Audio Playback',
            description: 'Background audio with media controls and focus handling',
            icon: Icons.audiotrack,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AudioPlaybackExample()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExampleCard(
    BuildContext context, {
    required String title,
    required String description,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, size: 40, color: Theme.of(context).primaryColor),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Text(description),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
