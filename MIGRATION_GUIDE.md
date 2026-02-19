# Migration Guide: From better_player to Advanced Media Player

This guide helps you migrate from `better_player` to `advanced_media_player`.

## Overview

Advanced Media Player provides a more modern, type-safe, and feature-rich API compared to better_player. The migration involves updating controller initialization, data source handling, and event listening patterns.

## Quick Comparison

| Feature | better_player | advanced_media_player |
|---------|---------------|----------------------|
| Initialization | Synchronous | Async with `initialize()` |
| State Management | Event callbacks | Typed streams |
| Data Sources | Configuration objects | Typed source classes |
| Error Handling | Generic events | Typed error objects |
| Quality Selection | Manual configuration | Built-in adaptive + manual |
| Subtitles | URL-based | Content-based with formats |
| Platform Support | Android, iOS, Web | Android, iOS, Web, Desktop |

## Step-by-Step Migration

### 1. Update Dependencies

**pubspec.yaml:**

```yaml
dependencies:
  # Remove
  # better_player: ^0.0.83
  
  # Add
  advanced_media_player: ^1.0.0
```

### 2. Update Imports

**Before:**
```dart
import 'package:better_player/better_player.dart';
```

**After:**
```dart
import 'package:advanced_media_player/advanced_media_player.dart';
```

### 3. Controller Initialization

**Before (better_player):**
```dart
class VideoPlayerPage extends StatefulWidget {
  @override
  _VideoPlayerPageState createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<VideoPlayerPage> {
  late BetterPlayerController _controller;

  @override
  void initState() {
    super.initState();
    
    BetterPlayerConfiguration configuration = BetterPlayerConfiguration(
      autoPlay: true,
      looping: false,
      aspectRatio: 16 / 9,
    );
    
    _controller = BetterPlayerController(configuration);
    
    BetterPlayerDataSource dataSource = BetterPlayerDataSource(
      BetterPlayerDataSourceType.network,
      "https://example.com/video.mp4",
    );
    
    _controller.setupDataSource(dataSource);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
```

**After (advanced_media_player):**
```dart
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

    try {
      await _controller.initialize(
        NetworkMediaSource('https://example.com/video.mp4'),
        config: PlayerConfiguration(
          autoPlay: true,
          looping: false,
        ),
      );
      
      setState(() {
        _isInitialized = true;
      });
    } catch (e) {
      print('Error initializing player: $e');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
```

### 4. Widget Usage

**Before (better_player):**
```dart
@override
Widget build(BuildContext context) {
  return BetterPlayer(
    controller: _controller,
  );
}
```

**After (advanced_media_player):**
```dart
@override
Widget build(BuildContext context) {
  return _isInitialized
      ? AdvancedMediaPlayerWidget(
          controller: _controller,
        )
      : Center(child: CircularProgressIndicator());
}
```

### 5. Data Sources

#### Network Source

**Before:**
```dart
BetterPlayerDataSource dataSource = BetterPlayerDataSource(
  BetterPlayerDataSourceType.network,
  "https://example.com/video.mp4",
  headers: {"Authorization": "Bearer token"},
);
```

**After:**
```dart
final source = NetworkMediaSource(
  'https://example.com/video.mp4',
  headers: {'Authorization': 'Bearer token'},
);
```

#### File Source

**Before:**
```dart
BetterPlayerDataSource dataSource = BetterPlayerDataSource(
  BetterPlayerDataSourceType.file,
  "/path/to/video.mp4",
);
```

**After:**
```dart
final source = FileMediaSource('/path/to/video.mp4');
```

#### Asset Source

**Before:**
```dart
BetterPlayerDataSource dataSource = BetterPlayerDataSource(
  BetterPlayerDataSourceType.asset,
  "assets/video.mp4",
);
```

**After:**
```dart
final source = AssetMediaSource('assets/video.mp4');
```

### 6. Event Listening

**Before (better_player):**
```dart
_controller.addEventsListener((event) {
  if (event.betterPlayerEventType == BetterPlayerEventType.play) {
    print('Playing');
  } else if (event.betterPlayerEventType == BetterPlayerEventType.pause) {
    print('Paused');
  } else if (event.betterPlayerEventType == BetterPlayerEventType.finished) {
    print('Finished');
  }
});
```

**After (advanced_media_player):**
```dart
_controller.playerStateStream.listen((state) {
  switch (state) {
    case PlayerState.playing:
      print('Playing');
      break;
    case PlayerState.paused:
      print('Paused');
      break;
    case PlayerState.completed:
      print('Finished');
      break;
    default:
      break;
  }
});
```

### 7. Playback Control

**Before (better_player):**
```dart
// Play
_controller.play();

// Pause
_controller.pause();

// Seek
_controller.seekTo(Duration(seconds: 30));

// Set speed
_controller.setSpeed(1.5);
```

**After (advanced_media_player):**
```dart
// Play
await _controller.play();

// Pause
await _controller.pause();

// Seek
await _controller.seekTo(Duration(seconds: 30));

// Set speed
await _controller.setPlaybackSpeed(1.5);
```

### 8. Subtitles

**Before (better_player):**
```dart
BetterPlayerDataSource dataSource = BetterPlayerDataSource(
  BetterPlayerDataSourceType.network,
  "https://example.com/video.mp4",
  subtitles: BetterPlayerSubtitlesSource(
    type: BetterPlayerSubtitlesSourceType.network,
    urls: ["https://example.com/subtitles.srt"],
  ),
);
```

**After (advanced_media_player):**
```dart
// Initialize player first
await _controller.initialize(
  NetworkMediaSource('https://example.com/video.mp4'),
);

// Add subtitle track
await _controller.addSubtitleTrack(
  SubtitleTrack(
    id: 'english',
    language: 'en',
    label: 'English',
    content: srtContent, // Load content separately
    format: SubtitleFormat.srt,
  ),
);

// Enable subtitles
final tracks = _controller.availableSubtitleTracks;
await _controller.setSubtitleTrack(tracks.first);
```

### 9. Quality Selection

**Before (better_player):**
```dart
BetterPlayerDataSource dataSource = BetterPlayerDataSource(
  BetterPlayerDataSourceType.network,
  "https://example.com/playlist.m3u8",
  useAsmsSubtitles: true,
  useAsmsTracks: true,
);

// Quality is handled automatically by HLS
```

**After (advanced_media_player):**
```dart
// Initialize with auto quality
await _controller.initialize(
  NetworkMediaSource('https://example.com/playlist.m3u8'),
  config: PlayerConfiguration(
    enableAutoQuality: true,
  ),
);

// Or manually select quality
final qualities = _controller.availableQualities;
await _controller.setQuality(qualities[0]);

// Listen to quality changes
_controller.currentQualityStream.listen((quality) {
  print('Quality: ${quality?.label}');
});
```

### 10. Fullscreen

**Before (better_player):**
```dart
_controller.enterFullScreen();
_controller.exitFullScreen();
```

**After (advanced_media_player):**
```dart
await _controller.enterFullscreen();
await _controller.exitFullscreen();

// Or toggle
await _controller.toggleFullscreen();

// Listen to fullscreen state
_controller.isFullscreenStream.listen((isFullscreen) {
  print('Fullscreen: $isFullscreen');
});
```

### 11. Picture-in-Picture

**Before (better_player):**
```dart
BetterPlayerConfiguration configuration = BetterPlayerConfiguration(
  allowedScreenSleep: false,
  autoDetectFullscreenDeviceOrientation: true,
);
```

**After (advanced_media_player):**
```dart
await _controller.initialize(
  source,
  config: PlayerConfiguration(
    enablePictureInPicture: true,
  ),
);

// Enable PiP
await _controller.enablePictureInPicture();

// Listen to PiP state
_controller.pipStateStream.listen((isInPip) {
  print('PiP: $isInPip');
});
```

### 12. Error Handling

**Before (better_player):**
```dart
_controller.addEventsListener((event) {
  if (event.betterPlayerEventType == BetterPlayerEventType.exception) {
    print('Error: ${event.parameters}');
  }
});
```

**After (advanced_media_player):**
```dart
_controller.errorStream.listen((error) {
  print('Error: ${error.message}');
  
  switch (error.code) {
    case PlayerErrorCode.networkError:
      // Handle network error
      break;
    case PlayerErrorCode.sourceNotFound:
      // Handle source not found
      break;
    case PlayerErrorCode.unsupportedFormat:
      // Handle unsupported format
      break;
    default:
      // Handle other errors
      break;
  }
});
```

### 13. Custom Controls

**Before (better_player):**
```dart
BetterPlayer(
  controller: _controller,
  betterPlayerConfiguration: BetterPlayerConfiguration(
    controlsConfiguration: BetterPlayerControlsConfiguration(
      enablePlayPause: true,
      enableMute: true,
      enableFullscreen: true,
    ),
  ),
);
```

**After (advanced_media_player):**
```dart
// Use default controls
AdvancedMediaPlayerWidget(
  controller: _controller,
  showDefaultControls: true,
);

// Or use custom controls
AdvancedMediaPlayerWidget(
  controller: _controller,
  showDefaultControls: false,
  customControls: MyCustomControls(controller: _controller),
);
```

## Feature Mapping

### Configuration Options

| better_player | advanced_media_player |
|---------------|----------------------|
| `autoPlay` | `PlayerConfiguration.autoPlay` |
| `looping` | `PlayerConfiguration.looping` |
| `startAt` | `PlayerConfiguration.startPosition` |
| `aspectRatio` | Handled by widget |
| `autoDetectFullscreenDeviceOrientation` | Automatic |
| `allowedScreenSleep` | Automatic |

### Control Methods

| better_player | advanced_media_player |
|---------------|----------------------|
| `play()` | `play()` |
| `pause()` | `pause()` |
| `seekTo()` | `seekTo()` |
| `setSpeed()` | `setPlaybackSpeed()` |
| `setVolume()` | Platform-specific |
| `enterFullScreen()` | `enterFullscreen()` |
| `exitFullScreen()` | `exitFullscreen()` |

### State Properties

| better_player | advanced_media_player |
|---------------|----------------------|
| `isPlaying()` | `isPlaying` property |
| `videoPlayerController?.value.position` | `position` property |
| `videoPlayerController?.value.duration` | `duration` property |
| `isFullScreen` | `isFullscreenStream` |

## Common Migration Issues

### Issue 1: Synchronous to Async

**Problem:** better_player initialization is synchronous, advanced_media_player is async.

**Solution:** Use `initState()` to call async initialization method:

```dart
@override
void initState() {
  super.initState();
  _initializePlayer();
}

Future<void> _initializePlayer() async {
  _controller = AdvancedMediaPlayerController(
    platformPlayer: PlatformPlayerFactory.create(),
  );
  await _controller.initialize(source, config: config);
  setState(() => _isInitialized = true);
}
```

### Issue 2: Event Callbacks to Streams

**Problem:** better_player uses callbacks, advanced_media_player uses streams.

**Solution:** Replace event listeners with stream subscriptions:

```dart
// Store subscription for cleanup
late StreamSubscription<PlayerState> _stateSubscription;

@override
void initState() {
  super.initState();
  _stateSubscription = _controller.playerStateStream.listen((state) {
    // Handle state
  });
}

@override
void dispose() {
  _stateSubscription.cancel();
  _controller.dispose();
  super.dispose();
}
```

### Issue 3: Subtitle URLs to Content

**Problem:** better_player uses URLs, advanced_media_player uses content.

**Solution:** Load subtitle content before adding track:

```dart
Future<void> _addSubtitles() async {
  final response = await http.get(Uri.parse('https://example.com/subs.srt'));
  final content = response.body;
  
  await _controller.addSubtitleTrack(
    SubtitleTrack(
      id: 'en',
      language: 'en',
      label: 'English',
      content: content,
      format: SubtitleFormat.srt,
    ),
  );
}
```

## Benefits of Migration

1. **Type Safety**: Strongly typed APIs reduce runtime errors
2. **Better Error Handling**: Comprehensive error types and recovery
3. **Reactive UI**: Stream-based state management for reactive UIs
4. **Desktop Support**: Works on Windows, macOS, and Linux
5. **Modern Architecture**: Cleaner separation of concerns
6. **Better Testing**: Easier to mock and test
7. **Active Development**: Regular updates and improvements
8. **Gesture Support**: Built-in gesture controls
9. **Quality Management**: Adaptive quality with manual override
10. **Better Documentation**: Comprehensive API docs and examples

## Need Help?

- Check the [API Documentation](API_DOCUMENTATION.md)
- Browse [Examples](example/)
- Open an issue on GitHub
- Join our community discussions

## Gradual Migration Strategy

If you have a large codebase, consider migrating gradually:

1. **Phase 1**: Add advanced_media_player dependency alongside better_player
2. **Phase 2**: Migrate one screen/feature at a time
3. **Phase 3**: Test thoroughly on all target platforms
4. **Phase 4**: Remove better_player dependency once complete

This allows you to migrate incrementally while maintaining a working app.
