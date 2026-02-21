# Advanced Media Player

A comprehensive, cross-platform Flutter media player package with YouTube-like features and enhanced performance.

[![pub package](https://img.shields.io/pub/v/advanced_media_player.svg)](https://pub.dev/packages/advanced_media_player)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

## Features

✨ **Core Playback**
- Multi-format support (MP4, HLS, DASH, MP3, AAC)
- Network, local file, and asset playback
- Smooth playback with buffer management
- Playback speed control (0.25x - 2.0x)

🎬 **Video Quality**
- Automatic quality selection based on network
- Manual quality switching
- Adaptive streaming support
- Seamless quality transitions

📝 **Subtitles**
- Multiple format support (SRT, VTT, ASS)
- Customizable styling
- Multi-track support
- Precise synchronization

🎮 **Controls**
- Intuitive gesture controls
- Double-tap to seek
- Swipe for volume/brightness
- Fullscreen mode
- Picture-in-Picture (Android 8.0+, iOS 14.0+)

🎵 **Audio Features**
- Background audio playback
- Platform media controls (lock screen, notification)
- Audio focus handling
- Automatic pause/resume on interruptions
- Volume ducking support

🖥️ **Cross-Platform**
- Android (API 21+)
- iOS (12.0+)
- Web (modern browsers)
- Windows (10+)
- macOS (10.13+)
- Linux (Ubuntu 18.04+)

🎨 **Customizable UI**
- Default controls included
- Fully customizable interface
- Pre-built widgets
- Theme support

## Installation

Add to your `pubspec.yaml`:

```yaml
dependencies:
  advanced_media_player: ^1.0.0
```

Then run:

```bash
flutter pub get
```

## Quick Start

### Basic Usage

```dart
import 'package:flutter/material.dart';
import 'package:advanced_media_player/advanced_media_player.dart';

class VideoPlayerPage extends StatefulWidget {
  @override
  State<VideoPlayerPage> createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<VideoPlayerPage> {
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
      NetworkMediaSource('https://example.com/video.mp4'),
      config: PlayerConfiguration(
        autoPlay: true,
      ),
    );

    setState(() => _isInitialized = true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isInitialized
          ? AdvancedMediaPlayerWidget(controller: _controller)
          : Center(child: CircularProgressIndicator()),
    );
  }
}
```

### With Quality Selection

```dart
await _controller.initialize(
  NetworkMediaSource('https://example.com/playlist.m3u8'),
  config: PlayerConfiguration(
    autoPlay: true,
    enableAutoQuality: true,
  ),
);

// Listen to quality changes
_controller.currentQualityStream.listen((quality) {
  print('Quality: ${quality?.label}');
});

// Manual quality selection
final qualities = _controller.availableQualities;
await _controller.setQuality(qualities[0]);
```

### With Subtitles

```dart
// Add subtitle track
await _controller.addSubtitleTrack(
  SubtitleTrack(
    id: 'english',
    language: 'en',
    label: 'English',
    content: srtContent,
    format: SubtitleFormat.srt,
  ),
);

// Enable subtitles
final tracks = _controller.availableSubtitleTracks;
await _controller.setSubtitleTrack(tracks.first);

// Customize style
_controller.setSubtitleStyle(
  SubtitleStyle(
    fontSize: 18,
    textColor: Colors.white,
    backgroundColor: Colors.black54,
  ),
);
```

### With Gesture Controls

```dart
await _controller.initialize(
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
```

## Platform Setup

### Android

Add to `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

### iOS

Add to `ios/Runner/Info.plist`:

```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
</dict>
```

### Web

Add to `web/index.html`:

```html
<script src="https://cdn.jsdelivr.net/npm/hls.js@latest"></script>
```

See [Platform Setup Guide](PLATFORM_SETUP.md) for detailed instructions.

## Examples

The package includes comprehensive examples:

- **Basic Playback** - Simple video playback
- **Quality Selection** - Adaptive streaming with quality control
- **Subtitles** - Multi-format subtitle support
- **Picture-in-Picture** - PiP mode for multitasking
- **Fullscreen** - Fullscreen with orientation support
- **Gesture Controls** - Touch gestures for playback control
- **Playback Speed** - Speed adjustment with pitch correction
- **Custom UI** - Build your own player interface
- **Audio Playback** - Background audio with media controls
- **Casting** - Chromecast and AirPlay support

Run the example app:

```bash
cd example
flutter run
```

## Documentation

- [API Documentation](API_DOCUMENTATION.md) - Complete API reference
- [Getting Started Guide](GETTING_STARTED.md) - Quick start and basic usage
- [Audio Playback Guide](AUDIO_PLAYBACK.md) - Background audio and media controls
- [Migration Guide](MIGRATION_GUIDE.md) - Migrate from better_player
- [Platform Setup](PLATFORM_SETUP.md) - Platform-specific configuration

## Platform Support

| Platform | Player Engine | Minimum Version | Status |
|----------|--------------|-----------------|--------|
| Android  | ExoPlayer    | API 21 (5.0)    | ✅ Stable |
| iOS      | AVPlayer     | iOS 12.0        | ✅ Stable |
| Web      | HTML5 Video  | Modern browsers | ✅ Stable |
| Windows  | Media Foundation | Windows 10  | ✅ Stable |
| macOS    | AVPlayer     | macOS 10.13     | ✅ Stable |
| Linux    | GStreamer    | Ubuntu 18.04+   | ✅ Stable |

## Format Support

| Format | Android | iOS | Web | Desktop |
|--------|---------|-----|-----|---------|
| MP4    | ✅      | ✅  | ✅  | ✅      |
| HLS    | ✅      | ✅  | ✅* | ✅      |
| DASH   | ✅      | ❌  | ❌  | ✅      |
| MP3    | ✅      | ✅  | ✅  | ✅      |
| AAC    | ✅      | ✅  | ✅  | ✅      |

*Web HLS requires hls.js

## Feature Comparison

| Feature | advanced_media_player | better_player | video_player |
|---------|----------------------|---------------|--------------|
| Cross-platform | ✅ (6 platforms) | ✅ (3 platforms) | ✅ (6 platforms) |
| Quality selection | ✅ Auto + Manual | ✅ Manual | ❌ |
| Subtitles | ✅ SRT/VTT/ASS | ✅ SRT/VTT | ❌ |
| Gesture controls | ✅ Built-in | ❌ | ❌ |
| PiP mode | ✅ | ✅ | ❌ |
| Playback speed | ✅ 0.25x-2.0x | ✅ | ✅ |
| Error recovery | ✅ Automatic | ⚠️ Limited | ❌ |
| Type safety | ✅ Strongly typed | ⚠️ Partial | ✅ |
| Desktop support | ✅ | ❌ | ✅ |
| Active development | ✅ | ⚠️ | ✅ |

## Advanced Features

### Error Handling

```dart
_controller.errorStream.listen((error) {
  switch (error.code) {
    case PlayerErrorCode.networkError:
      showSnackBar('Network error');
      break;
    case PlayerErrorCode.sourceNotFound:
      showSnackBar('Video not found');
      break;
    default:
      showSnackBar('Error: ${error.message}');
  }
});
```

### State Management

```dart
_controller.playerStateStream.listen((state) {
  switch (state) {
    case PlayerState.playing:
      print('Playing');
      break;
    case PlayerState.paused:
      print('Paused');
      break;
    case PlayerState.buffering:
      print('Buffering');
      break;
    case PlayerState.completed:
      print('Completed');
      break;
    default:
      break;
  }
});
```

### Custom UI

```dart
Stack(
  children: [
    AdvancedMediaPlayerWidget(
      controller: _controller,
      showDefaultControls: false,
    ),
    Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: CustomControlBar(controller: _controller),
    ),
  ],
)
```

## Performance

- Efficient resource management
- Automatic buffer optimization
- 60fps UI rendering
- Low memory footprint
- Battery-friendly playback

## Testing

The package includes comprehensive tests:

- Unit tests for core functionality
- Property-based tests for correctness
- Integration tests for platform implementations
- Widget tests for UI components

Run tests:

```bash
flutter test
```

## Contributing

Contributions are welcome! Please read our [Contributing Guide](CONTRIBUTING.md) before submitting PRs.

### Development Setup

```bash
# Clone the repository
git clone https://github.com/yourusername/advanced_media_player.git

# Install dependencies
flutter pub get

# Run tests
flutter test

# Run example
cd example
flutter run
```

## Roadmap

### Current (v1.0)
- ✅ Core playback functionality
- ✅ Quality management
- ✅ Subtitle support
- ✅ Gesture controls
- ✅ Cross-platform support

### Planned (v1.1)
- 🔄 Playlist management
- 🔄 Casting support (Chromecast, AirPlay)
- 🔄 Advanced analytics
- 🔄 DRM support

### Future
- 📋 Background audio playback
- 📋 Media notifications
- 📋 Audio focus handling
- 📋 360° video support

## FAQ

**Q: Does it work on all platforms?**  
A: Yes, it supports Android, iOS, Web, Windows, macOS, and Linux.

**Q: Can I customize the UI?**  
A: Yes, you can use the default UI or build completely custom controls.

**Q: Does it support HLS/DASH?**  
A: Yes, HLS is supported on all platforms. DASH is supported on Android and Desktop.

**Q: How do I migrate from better_player?**  
A: See our [Migration Guide](MIGRATION_GUIDE.md) for step-by-step instructions.

**Q: Is PiP supported?**  
A: Yes, on Android 8.0+ and iOS 14.0+.

**Q: Can I use it for audio-only playback?**  
A: Yes, it supports audio formats (MP3, AAC) without video surface.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- Built with Flutter
- Uses ExoPlayer on Android
- Uses AVPlayer on iOS
- Uses HTML5 Video on Web
- Uses native players on Desktop

## Support

- 📖 [Documentation](API_DOCUMENTATION.md)
- 💬 [Discussions](https://github.com/yourusername/advanced_media_player/discussions)
- 🐛 [Issue Tracker](https://github.com/yourusername/advanced_media_player/issues)
- 📧 Email: support@example.com

## Sponsors

Support this project by becoming a sponsor. Your logo will show up here with a link to your website.

---

Made with ❤️ by the Advanced Media Player team
