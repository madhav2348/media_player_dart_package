# Getting Started with Advanced Media Player

This guide will help you get up and running with Advanced Media Player in your Flutter app.

## Table of Contents

1. [Installation](#installation)
2. [Basic Setup](#basic-setup)
3. [Your First Video Player](#your-first-video-player)
4. [Adding Controls](#adding-controls)
5. [Handling States](#handling-states)
6. [Common Patterns](#common-patterns)
7. [Next Steps](#next-steps)

---

## Installation

### Step 1: Add Dependency

Add `advanced_media_player` to your `pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  advanced_media_player: ^1.0.0
```

### Step 2: Install Packages

Run the following command:

```bash
flutter pub get
```

### Step 3: Platform Setup

#### Android

Add internet permission to `android/app/src/main/AndroidManifest.xml`:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET"/>
    
    <application ...>
        ...
    </application>
</manifest>
```

#### iOS

Add network access to `ios/Runner/Info.plist`:

```xml
<dict>
    <key>NSAppTransportSecurity</key>
    <dict>
        <key>NSAllowsArbitraryLoads</key>
        <true/>
    </dict>
</dict>
```

#### Web

Add HLS.js to `web/index.html` (for HLS support):

```html
<!DOCTYPE html>
<html>
<head>
    ...
    <script src="https://cdn.jsdelivr.net/npm/hls.js@latest"></script>
</head>
<body>
    ...
</body>
</html>
```

---

## Basic Setup

### Import the Package

```dart
import 'package:advanced_media_player/advanced_media_player.dart';
```

### Understanding the Architecture

Advanced Media Player has three main components:

1. **Controller**: Manages playback and state
2. **Media Source**: Defines where the media comes from
3. **Widget**: Displays the video and controls

```
┌─────────────────────────────────────┐
│  AdvancedMediaPlayerWidget          │
│  (UI Layer)                          │
└──────────────┬──────────────────────┘
               │
┌──────────────▼──────────────────────┐
│  AdvancedMediaPlayerController      │
│  (Control Layer)                     │
└──────────────┬──────────────────────┘
               │
┌──────────────▼──────────────────────┐
│  PlatformPlayer                      │
│  (Platform-specific implementation)  │
└─────────────────────────────────────┘
```

---

## Your First Video Player

Let's create a simple video player step by step.

### Step 1: Create a Stateful Widget

```dart
import 'package:flutter/material.dart';
import 'package:advanced_media_player/advanced_media_player.dart';

class MyVideoPlayer extends StatefulWidget {
  const MyVideoPlayer({Key? key}) : super(key: key);

  @override
  State<MyVideoPlayer> createState() => _MyVideoPlayerState();
}

class _MyVideoPlayerState extends State<MyVideoPlayer> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Video Player')),
      body: Container(), // We'll add the player here
    );
  }
}
```

### Step 2: Create the Controller

```dart
class _MyVideoPlayerState extends State<MyVideoPlayer> {
  late AdvancedMediaPlayerController _controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    // Create the controller
    _controller = AdvancedMediaPlayerController(
      platformPlayer: PlatformPlayerFactory.create(),
    );

    // Initialize with a video source
    await _controller.initialize(
      NetworkMediaSource(
        'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
      ),
      config: const PlayerConfiguration(
        autoPlay: true,
      ),
    );

    // Update UI when ready
    setState(() {
      _isInitialized = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Video Player')),
      body: Container(),
    );
  }
}
```

### Step 3: Add the Widget

```dart
@override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(title: const Text('Video Player')),
    body: Center(
      child: _isInitialized
          ? AspectRatio(
              aspectRatio: 16 / 9,
              child: AdvancedMediaPlayerWidget(
                controller: _controller,
              ),
            )
          : const CircularProgressIndicator(),
    ),
  );
}
```

### Step 4: Clean Up Resources

```dart
@override
void dispose() {
  _controller.dispose();
  super.dispose();
}
```

### Complete Example

```dart
import 'package:flutter/material.dart';
import 'package:advanced_media_player/advanced_media_player.dart';

class MyVideoPlayer extends StatefulWidget {
  const MyVideoPlayer({Key? key}) : super(key: key);

  @override
  State<MyVideoPlayer> createState() => _MyVideoPlayerState();
}

class _MyVideoPlayerState extends State<MyVideoPlayer> {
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

    await _controller.initialize(
      NetworkMediaSource(
        'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
      ),
      config: const PlayerConfiguration(
        autoPlay: true,
      ),
    );

    setState(() {
      _isInitialized = true;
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
      appBar: AppBar(title: const Text('Video Player')),
      body: Center(
        child: _isInitialized
            ? AspectRatio(
                aspectRatio: 16 / 9,
                child: AdvancedMediaPlayerWidget(
                  controller: _controller,
                ),
              )
            : const CircularProgressIndicator(),
      ),
    );
  }
}
```

---

## Adding Controls

The widget includes default controls, but you can customize them.

### Using Default Controls

```dart
AdvancedMediaPlayerWidget(
  controller: _controller,
  showDefaultControls: true, // This is the default
)
```

### Custom Play/Pause Button

```dart
StreamBuilder<PlayerState>(
  stream: _controller.playerStateStream,
  builder: (context, snapshot) {
    final state = snapshot.data ?? PlayerState.idle;
    final isPlaying = state == PlayerState.playing;

    return IconButton(
      icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow),
      onPressed: () {
        if (isPlaying) {
          _controller.pause();
        } else {
          _controller.play();
        }
      },
    );
  },
)
```

### Custom Seek Bar

```dart
StreamBuilder<Duration>(
  stream: _controller.positionStream,
  builder: (context, positionSnapshot) {
    return StreamBuilder<Duration>(
      stream: _controller.durationStream,
      builder: (context, durationSnapshot) {
        final position = positionSnapshot.data ?? Duration.zero;
        final duration = durationSnapshot.data ?? const Duration(seconds: 1);
        final progress = position.inMilliseconds / duration.inMilliseconds;

        return Slider(
          value: progress.clamp(0.0, 1.0),
          onChanged: (value) {
            final newPosition = duration * value;
            _controller.seekTo(newPosition);
          },
        );
      },
    );
  },
)
```

---

## Handling States

### Listening to Player State

```dart
@override
void initState() {
  super.initState();
  _initializePlayer();
  
  // Listen to state changes
  _controller.playerStateStream.listen((state) {
    print('Player state: $state');
    
    switch (state) {
      case PlayerState.playing:
        print('Video is playing');
        break;
      case PlayerState.paused:
        print('Video is paused');
        break;
      case PlayerState.buffering:
        print('Video is buffering');
        break;
      case PlayerState.completed:
        print('Video completed');
        break;
      case PlayerState.error:
        print('Error occurred');
        break;
      default:
        break;
    }
  });
}
```

### Handling Errors

```dart
_controller.errorStream.listen((error) {
  print('Error: ${error.message}');
  
  // Show error to user
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Error: ${error.message}')),
  );
  
  // Handle specific error types
  switch (error.code) {
    case PlayerErrorCode.networkError:
      // Retry or show network error message
      break;
    case PlayerErrorCode.sourceNotFound:
      // Show "video not found" message
      break;
    default:
      // Generic error handling
      break;
  }
});
```

### Monitoring Playback Position

```dart
_controller.positionStream.listen((position) {
  print('Current position: ${position.inSeconds}s');
  
  // Save position for resume later
  _savePosition(position);
});
```

---

## Common Patterns

### Pattern 1: Video List

```dart
class VideoListPage extends StatelessWidget {
  final List<String> videoUrls = [
    'https://example.com/video1.mp4',
    'https://example.com/video2.mp4',
    'https://example.com/video3.mp4',
  ];

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: videoUrls.length,
      itemBuilder: (context, index) {
        return ListTile(
          title: Text('Video ${index + 1}'),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => VideoPlayerPage(url: videoUrls[index]),
              ),
            );
          },
        );
      },
    );
  }
}
```

### Pattern 2: Resume Playback

```dart
Future<void> _initializePlayer() async {
  _controller = AdvancedMediaPlayerController(
    platformPlayer: PlatformPlayerFactory.create(),
  );

  // Get saved position
  final savedPosition = await _getSavedPosition();

  await _controller.initialize(
    NetworkMediaSource(videoUrl),
    config: PlayerConfiguration(
      autoPlay: true,
      startPosition: savedPosition, // Resume from saved position
    ),
  );

  setState(() {
    _isInitialized = true;
  });
}
```

### Pattern 3: Loading Indicator

```dart
StreamBuilder<PlayerState>(
  stream: _controller.playerStateStream,
  builder: (context, snapshot) {
    final state = snapshot.data ?? PlayerState.idle;
    final isLoading = state == PlayerState.loading || 
                      state == PlayerState.buffering;

    return Stack(
      children: [
        AdvancedMediaPlayerWidget(controller: _controller),
        if (isLoading)
          const Center(
            child: CircularProgressIndicator(),
          ),
      ],
    );
  },
)
```

### Pattern 4: Error Retry

```dart
Widget _buildPlayer() {
  return StreamBuilder<PlayerState>(
    stream: _controller.playerStateStream,
    builder: (context, snapshot) {
      final state = snapshot.data ?? PlayerState.idle;

      if (state == PlayerState.error) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              const Text('Failed to load video'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _retryInitialization,
                child: const Text('Retry'),
              ),
            ],
          ),
        );
      }

      return AdvancedMediaPlayerWidget(controller: _controller);
    },
  );
}

Future<void> _retryInitialization() async {
  await _controller.dispose();
  await _initializePlayer();
}
```

---

## Next Steps

Now that you have a basic player working, explore more features:

### 1. Quality Selection

Learn how to implement adaptive streaming and manual quality selection.

```dart
// Enable auto quality
await _controller.initialize(
  source,
  config: PlayerConfiguration(
    enableAutoQuality: true,
  ),
);

// Or manually select quality
final qualities = _controller.availableQualities;
await _controller.setQuality(qualities[0]);
```

See [Quality Selection Example](example/lib/examples/quality_selection_example.dart)

### 2. Subtitles

Add subtitle support to your player.

```dart
await _controller.addSubtitleTrack(
  SubtitleTrack(
    id: 'en',
    language: 'en',
    label: 'English',
    content: srtContent,
    format: SubtitleFormat.srt,
  ),
);
```

See [Subtitle Example](example/lib/examples/subtitle_example.dart)

### 3. Gesture Controls

Enable intuitive gesture controls.

```dart
await _controller.initialize(
  source,
  config: PlayerConfiguration(
    gestureConfig: GestureConfiguration(
      doubleTapToSeek: true,
      swipeToAdjustVolume: true,
    ),
  ),
);
```

See [Gesture Controls Example](example/lib/examples/gesture_controls_example.dart)

### 4. Fullscreen Mode

Implement fullscreen functionality.

```dart
await _controller.toggleFullscreen();
```

See [Fullscreen Example](example/lib/examples/fullscreen_example.dart)

### 5. Custom UI

Build your own player interface.

```dart
AdvancedMediaPlayerWidget(
  controller: _controller,
  showDefaultControls: false,
  customControls: MyCustomControls(controller: _controller),
)
```

See [Custom UI Example](example/lib/examples/custom_ui_example.dart)

---

## Resources

- [API Documentation](API_DOCUMENTATION.md) - Complete API reference
- [Examples](example/) - Full working examples
- [Migration Guide](MIGRATION_GUIDE.md) - Migrate from other players
- [Platform Setup](PLATFORM_SETUP.md) - Detailed platform configuration

---

## Troubleshooting

### Video not playing

1. Check internet permission (Android)
2. Check App Transport Security (iOS)
3. Verify video URL is accessible
4. Check console for error messages

### Controls not showing

1. Ensure `showDefaultControls` is true
2. Check widget is properly sized
3. Verify controller is initialized

### Build errors

1. Run `flutter clean`
2. Run `flutter pub get`
3. Check platform-specific setup
4. Run `flutter doctor` to check environment

---

## Getting Help

- Check [FAQ](README.md#faq)
- Browse [Examples](example/)
- Open an [Issue](https://github.com/yourusername/advanced_media_player/issues)
- Join [Discussions](https://github.com/yourusername/advanced_media_player/discussions)

---

Happy coding! 🎉
