# Advanced Media Player

A comprehensive, cross-platform Flutter media player package with YouTube-like features and enhanced performance.

## Features

### Core Playback
- ✅ Multi-format support (MP4, HLS, DASH, MP3, AAC)
- ✅ Local files, network URLs, and asset playback
- ✅ Playback speed control (0.25x - 2.0x)
- ✅ Seek operations with accurate positioning
- ✅ State management with streams

### Platform Support
- ✅ Android (ExoPlayer)
- ✅ iOS (AVPlayer)
- ✅ Web (HTML5 Video)
- 🚧 Desktop (Windows, macOS, Linux) - Coming soon

### Video Quality
- ✅ Manual quality selection
- ✅ Adaptive quality streaming
- ✅ Quality detection from media sources
- ✅ Smooth quality switching

### Subtitles
- ✅ Multiple subtitle formats (SRT, VTT, ASS/SSA)
- ✅ Subtitle styling customization
- ✅ Synchronized subtitle rendering
- ✅ Multiple subtitle track support

### UI Components
- ✅ Customizable player widget
- ✅ Built-in control bar
- ✅ Quality selector
- ✅ Subtitle overlay
- ✅ Fullscreen mode

### Advanced Features
- ✅ Buffer management
- ✅ Error handling and recovery
- ✅ Gesture controls
- ✅ Fullscreen support
- 🚧 Picture-in-Picture mode - Coming soon
- 🚧 Chromecast/AirPlay support - Coming soon

## Installation

Add this to your package's `pubspec.yaml` file:

```yaml
dependencies:
  advanced_media_player: ^0.1.0
```

## Quick Start

### Basic Usage

```dart
import 'package:advanced_media_player/advanced_media_player.dart';

// Create controller
final controller = AdvancedMediaPlayerController(
  platformPlayer: MethodChannelPlayer(),
);

// Initialize with media source
await controller.initialize(
  NetworkMediaSource('https://example.com/video.mp4'),
  config: const PlayerConfiguration(
    autoPlay: true,
  ),
);

// Control playback
await controller.play();
await controller.pause();
await controller.seekTo(Duration(seconds: 30));
await controller.setPlaybackSpeed(1.5);

// Dispose when done
await controller.dispose();
```

### Using the Widget

```dart
AdvancedMediaPlayerWidget(
  controller: controller,
  uiConfig: const PlayerUIConfiguration(
    showControls: true,
    autoHideControls: true,
  ),
)
```

### Custom Controls

```dart
AdvancedMediaPlayerWidget(
  controller: controller,
  customControls: YourCustomControlsWidget(
    controller: controller,
  ),
)
```

## Platform Setup

### Android

Add to `android/app/build.gradle`:

```gradle
dependencies {
    implementation 'androidx.media3:media3-exoplayer:1.2.0'
    implementation 'androidx.media3:media3-ui:1.2.0'
}
```

### iOS

Add to `ios/Podfile`:

```ruby
platform :ios, '12.0'
```

### Web

No additional setup required. Uses HTML5 video element.

## Advanced Usage

### Quality Management

```dart
// Get available qualities
final qualities = controller.availableQualities;

// Set specific quality
await controller.setQuality(qualities[1]);

// Enable auto quality
await controller.enableAutoQuality(true);
```

### Subtitle Support

```dart
// Load subtitle from content
await controller.loadSubtitle(
  subtitleContent,
  SubtitleFormat.srt,
);

// Get available subtitle tracks
final tracks = await controller.availableSubtitles;

// Set subtitle track
await controller.setSubtitleTrack(tracks.first);
```

### Fullscreen Mode

```dart
// Toggle fullscreen
await controller.toggleFullscreen();

// Enter fullscreen
await controller.enterFullscreen();

// Exit fullscreen
await controller.exitFullscreen();

// Check fullscreen state
final isFullscreen = controller.isFullscreen;
```

### Buffer Management

```dart
// Configure buffer settings
const config = PlayerConfiguration(
  bufferConfig: BufferConfiguration(
    minBufferDuration: Duration(seconds: 5),
    maxBufferDuration: Duration(seconds: 30),
    adaptiveBuffering: true,
  ),
);

// Monitor buffer state
controller.bufferPercentageStream.listen((percentage) {
  print('Buffer: $percentage%');
});
```

### Error Handling

```dart
controller.errorStream.listen((error) {
  print('Error: ${error.code} - ${error.message}');
  
  if (error.isRecoverable) {
    // Attempt recovery
  }
});
```

## API Reference

### AdvancedMediaPlayerController

Main controller for media playback operations.

#### Methods

- `initialize(MediaSource source, {PlayerConfiguration? config})` - Initialize player
- `play()` - Start playback
- `pause()` - Pause playback
- `stop()` - Stop playback
- `seekTo(Duration position)` - Seek to position
- `setPlaybackSpeed(double speed)` - Set playback speed
- `setQuality(VideoQuality quality)` - Set video quality
- `loadSubtitle(String content, SubtitleFormat format)` - Load subtitles
- `toggleFullscreen()` - Toggle fullscreen mode
- `dispose()` - Release resources

#### Streams

- `playerStateStream` - Player state changes
- `positionStream` - Current playback position
- `durationStream` - Total media duration
- `bufferStateStream` - Buffer state changes
- `errorStream` - Player errors
- `bufferPercentageStream` - Buffer percentage
- `subtitleCueStream` - Current subtitle cue

### MediaSource

Base class for media sources.

- `NetworkMediaSource(String url)` - Network URL
- `FileMediaSource(String path)` - Local file
- `AssetMediaSource(String path)` - Asset file

### PlayerConfiguration

Configuration options for the player.

```dart
const PlayerConfiguration({
  bool autoPlay = false,
  bool looping = false,
  double initialPlaybackSpeed = 1.0,
  Duration? startPosition,
  BufferConfiguration bufferConfig = const BufferConfiguration(),
})
```

## Examples

Check out the [example](example/) directory for complete examples:

- Basic playback
- Quality selection
- Subtitle support
- Custom UI
- Fullscreen mode
- Playback speed control

## Performance

The player is optimized for:
- Minimal memory usage
- Smooth 60fps UI rendering
- Efficient resource management
- Low battery consumption

## Testing

The package includes comprehensive test coverage:
- Unit tests for all components
- Property-based tests for core functionality
- Platform integration tests

Run tests:

```bash
flutter test
```

## Contributing

Contributions are welcome! Please read our [contributing guidelines](CONTRIBUTING.md) first.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Roadmap

### v0.2.0
- Picture-in-Picture mode
- Playlist management
- Background audio playback

### v0.3.0
- Chromecast support
- AirPlay support
- Advanced analytics

### v1.0.0
- DRM support (Widevine, FairPlay)
- Desktop platform support
- Performance optimizations

## Support

- [Documentation](https://github.com/yourusername/advanced_media_player/wiki)
- [Issue Tracker](https://github.com/yourusername/advanced_media_player/issues)
- [Discussions](https://github.com/yourusername/advanced_media_player/discussions)

## Acknowledgments

Built with Flutter and powered by:
- ExoPlayer (Android)
- AVPlayer (iOS)
- HTML5 Video (Web)
