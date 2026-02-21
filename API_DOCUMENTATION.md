# Advanced Media Player - API Documentation

## Table of Contents

1. [Core Classes](#core-classes)
2. [Controllers](#controllers)
3. [Models](#models)
4. [Widgets](#widgets)
5. [Platform Support](#platform-support)
6. [Common Use Cases](#common-use-cases)
7. [Migration Guide](#migration-guide)

---

## Core Classes

### AdvancedMediaPlayerController

The main controller for managing media playback.

#### Constructor

```dart
AdvancedMediaPlayerController({
  required PlatformPlayer platformPlayer,
})
```

**Parameters:**
- `platformPlayer`: Platform-specific player implementation (use `PlatformPlayerFactory.create()`)

#### Lifecycle Methods

##### initialize

```dart
Future<void> initialize(
  MediaSource source, {
  PlayerConfiguration? config,
})
```

Initializes the player with a media source.

**Parameters:**
- `source`: Media source (NetworkMediaSource, FileMediaSource, or AssetMediaSource)
- `config`: Optional player configuration

**Example:**
```dart
final controller = AdvancedMediaPlayerController(
  platformPlayer: PlatformPlayerFactory.create(),
);

await controller.initialize(
  NetworkMediaSource('https://example.com/video.mp4'),
  config: PlayerConfiguration(
    autoPlay: true,
    initialPlaybackSpeed: 1.0,
  ),
);
```

##### dispose

```dart
Future<void> dispose()
```

Releases all resources. Always call this when done with the player.

**Example:**
```dart
@override
void dispose() {
  controller.dispose();
  super.dispose();
}
```

#### Playback Control Methods

##### play

```dart
Future<void> play()
```

Starts or resumes playback.

##### pause

```dart
Future<void> pause()
```

Pauses playback.

##### stop

```dart
Future<void> stop()
```

Stops playback and resets position to zero.

##### seekTo

```dart
Future<void> seekTo(Duration position)
```

Seeks to a specific position in the media.

**Parameters:**
- `position`: Target position

**Example:**
```dart
// Seek to 30 seconds
await controller.seekTo(Duration(seconds: 30));

// Seek to 2 minutes
await controller.seekTo(Duration(minutes: 2));
```

##### setPlaybackSpeed

```dart
Future<void> setPlaybackSpeed(double speed)
```

Sets the playback speed with pitch correction.

**Parameters:**
- `speed`: Playback speed (0.25 to 2.0)

**Example:**
```dart
// Half speed
await controller.setPlaybackSpeed(0.5);

// Double speed
await controller.setPlaybackSpeed(2.0);
```

#### State Streams

##### playerStateStream

```dart
Stream<PlayerState> get playerStateStream
```

Stream of player state changes.

**States:**
- `PlayerState.idle`: Not initialized
- `PlayerState.loading`: Loading media
- `PlayerState.ready`: Ready to play
- `PlayerState.playing`: Currently playing
- `PlayerState.paused`: Paused
- `PlayerState.buffering`: Buffering data
- `PlayerState.completed`: Playback completed
- `PlayerState.error`: Error occurred

**Example:**
```dart
controller.playerStateStream.listen((state) {
  print('Player state: $state');
  if (state == PlayerState.error) {
    // Handle error
  }
});
```

##### positionStream

```dart
Stream<Duration> get positionStream
```

Stream of current playback position updates.

**Example:**
```dart
StreamBuilder<Duration>(
  stream: controller.positionStream,
  builder: (context, snapshot) {
    final position = snapshot.data ?? Duration.zero;
    return Text('Position: ${formatDuration(position)}');
  },
)
```

##### durationStream

```dart
Stream<Duration> get durationStream
```

Stream of media duration updates.

##### bufferPercentageStream

```dart
Stream<double> get bufferPercentageStream
```

Stream of buffer percentage (0-100).

##### errorStream

```dart
Stream<PlayerError> get errorStream
```

Stream of player errors.

**Example:**
```dart
controller.errorStream.listen((error) {
  print('Error: ${error.message}');
  showErrorDialog(error);
});
```

#### Quality Management

##### setQuality

```dart
Future<void> setQuality(VideoQuality quality)
```

Sets a specific video quality.

**Example:**
```dart
final qualities = controller.availableQualities;
if (qualities.isNotEmpty) {
  await controller.setQuality(qualities.first);
}
```

##### enableAutoQuality

```dart
Future<void> enableAutoQuality(bool enable)
```

Enables or disables automatic quality selection.

**Example:**
```dart
// Enable auto quality
await controller.enableAutoQuality(true);

// Disable auto quality
await controller.enableAutoQuality(false);
```

##### availableQualities

```dart
List<VideoQuality> get availableQualities
```

Gets list of available video qualities.

##### currentQualityStream

```dart
Stream<VideoQuality?> get currentQualityStream
```

Stream of current quality changes.

#### Subtitle Management

##### addSubtitleTrack

```dart
Future<void> addSubtitleTrack(SubtitleTrack track)
```

Adds a subtitle track.

**Example:**
```dart
await controller.addSubtitleTrack(
  SubtitleTrack(
    id: 'english',
    language: 'en',
    label: 'English',
    content: srtContent,
    format: SubtitleFormat.srt,
  ),
);
```

##### setSubtitleTrack

```dart
Future<void> setSubtitleTrack(SubtitleTrack? track)
```

Sets the active subtitle track (null to disable).

**Example:**
```dart
// Enable subtitles
await controller.setSubtitleTrack(track);

// Disable subtitles
await controller.setSubtitleTrack(null);
```

##### setSubtitleStyle

```dart
void setSubtitleStyle(SubtitleStyle style)
```

Sets subtitle styling.

**Example:**
```dart
controller.setSubtitleStyle(
  SubtitleStyle(
    fontSize: 18,
    textColor: Colors.white,
    backgroundColor: Colors.black54,
  ),
);
```

##### availableSubtitleTracks

```dart
List<SubtitleTrack> get availableSubtitleTracks
```

Gets list of available subtitle tracks.

#### Fullscreen Management

##### toggleFullscreen

```dart
Future<void> toggleFullscreen()
```

Toggles fullscreen mode.

##### enterFullscreen

```dart
Future<void> enterFullscreen()
```

Enters fullscreen mode.

##### exitFullscreen

```dart
Future<void> exitFullscreen()
```

Exits fullscreen mode.

##### isFullscreenStream

```dart
Stream<bool> get isFullscreenStream
```

Stream of fullscreen state changes.

#### Picture-in-Picture

##### enablePictureInPicture

```dart
Future<void> enablePictureInPicture()
```

Enables picture-in-picture mode (Android 8.0+, iOS 14.0+).

**Example:**
```dart
try {
  await controller.enablePictureInPicture();
} catch (e) {
  print('PiP not supported: $e');
}
```

##### disablePictureInPicture

```dart
Future<void> disablePictureInPicture()
```

Disables picture-in-picture mode.

##### pipStateStream

```dart
Stream<bool> get pipStateStream
```

Stream of PiP state changes.

#### Properties

##### position

```dart
Duration get position
```

Current playback position.

##### duration

```dart
Duration get duration
```

Total media duration.

##### isPlaying

```dart
bool get isPlaying
```

Whether the player is currently playing.

---

## Models

### MediaSource

Base class for media sources.

#### NetworkMediaSource

```dart
NetworkMediaSource(
  String url, {
  Map<String, String>? headers,
  DrmConfiguration? drmConfig,
})
```

Media source from network URL.

**Example:**
```dart
final source = NetworkMediaSource(
  'https://example.com/video.mp4',
  headers: {'Authorization': 'Bearer token'},
);
```

#### FileMediaSource

```dart
FileMediaSource(String filePath)
```

Media source from local file.

**Example:**
```dart
final source = FileMediaSource('/path/to/video.mp4');
```

#### AssetMediaSource

```dart
AssetMediaSource(String assetPath)
```

Media source from Flutter asset.

**Example:**
```dart
final source = AssetMediaSource('assets/videos/intro.mp4');
```

### PlayerConfiguration

Configuration for player initialization.

```dart
PlayerConfiguration({
  bool autoPlay = false,
  bool looping = false,
  double initialPlaybackSpeed = 1.0,
  Duration? startPosition,
  bool enableAutoQuality = false,
  bool enablePictureInPicture = false,
  GestureConfiguration? gestureConfig,
  SubtitleStyle? defaultSubtitleStyle,
})
```

**Example:**
```dart
final config = PlayerConfiguration(
  autoPlay: true,
  initialPlaybackSpeed: 1.5,
  enableAutoQuality: true,
  gestureConfig: GestureConfiguration(
    doubleTapToSeek: true,
    seekIncrement: Duration(seconds: 10),
  ),
);
```

### PlayerState

Enum representing player states.

```dart
enum PlayerState {
  idle,
  loading,
  ready,
  playing,
  paused,
  buffering,
  completed,
  error,
}
```

### PlayerError

Error information.

```dart
class PlayerError {
  final PlayerErrorCode code;
  final String message;
  final dynamic originalError;
  final DateTime timestamp;
}
```

**Error Codes:**
- `PlayerErrorCode.sourceNotFound`
- `PlayerErrorCode.networkError`
- `PlayerErrorCode.decodingError`
- `PlayerErrorCode.drmError`
- `PlayerErrorCode.unsupportedFormat`
- `PlayerErrorCode.permissionDenied`
- `PlayerErrorCode.unknown`

### VideoQuality

Video quality information.

```dart
class VideoQuality {
  final String id;
  final int width;
  final int height;
  final int bitrate;
  final String label; // "1080p", "720p", etc.
}
```

### SubtitleTrack

Subtitle track information.

```dart
class SubtitleTrack {
  final String id;
  final String language;
  final String label;
  final String content;
  final SubtitleFormat format;
}
```

**Supported Formats:**
- `SubtitleFormat.srt`
- `SubtitleFormat.vtt`
- `SubtitleFormat.ass`

### SubtitleStyle

Subtitle styling options.

```dart
class SubtitleStyle {
  final double? fontSize;
  final Color? textColor;
  final Color? backgroundColor;
  final TextAlign? alignment;
}
```

### GestureConfiguration

Gesture control configuration.

```dart
class GestureConfiguration {
  final bool doubleTapToSeek;
  final Duration seekIncrement;
  final bool swipeToAdjustBrightness;
  final bool swipeToAdjustVolume;
  final bool swipeToSeek;
}
```

---

## Widgets

### AdvancedMediaPlayerWidget

Main player widget with video surface and controls.

```dart
AdvancedMediaPlayerWidget({
  required AdvancedMediaPlayerController controller,
  bool showDefaultControls = true,
  Widget? customControls,
  PlayerUIConfiguration? uiConfig,
})
```

**Parameters:**
- `controller`: Player controller
- `showDefaultControls`: Whether to show default UI controls
- `customControls`: Custom controls widget
- `uiConfig`: UI configuration

**Example:**
```dart
AdvancedMediaPlayerWidget(
  controller: controller,
  showDefaultControls: true,
)
```

**Custom UI Example:**
```dart
AdvancedMediaPlayerWidget(
  controller: controller,
  showDefaultControls: false,
  customControls: MyCustomControls(controller: controller),
)
```

### PlayerControlBar

Pre-built control bar widget.

```dart
PlayerControlBar({
  required AdvancedMediaPlayerController controller,
  ControlBarConfiguration? config,
})
```

**Example:**
```dart
PlayerControlBar(
  controller: controller,
  config: ControlBarConfiguration(
    showQualityButton: true,
    showSpeedButton: true,
    showFullscreenButton: true,
  ),
)
```

### QualitySelector

Quality selection widget.

```dart
QualitySelector({
  required AdvancedMediaPlayerController controller,
  List<VideoQuality>? qualities,
})
```

### SubtitleOverlay

Subtitle overlay widget.

```dart
SubtitleOverlay({
  required Stream<SubtitleCue?> cueStream,
  SubtitleStyle? style,
})
```

---

## Platform Support

### Supported Platforms

| Platform | Player Engine | Minimum Version |
|----------|--------------|-----------------|
| Android  | ExoPlayer    | API 21 (5.0)    |
| iOS      | AVPlayer     | iOS 12.0        |
| Web      | HTML5 Video  | Modern browsers |
| Windows  | Media Foundation | Windows 10  |
| macOS    | AVPlayer     | macOS 10.13     |
| Linux    | GStreamer    | Ubuntu 18.04+   |

### Format Support

| Format | Android | iOS | Web | Desktop |
|--------|---------|-----|-----|---------|
| MP4    | ✓       | ✓   | ✓   | ✓       |
| HLS    | ✓       | ✓   | ✓*  | ✓       |
| DASH   | ✓       | ✗   | ✗   | ✓       |
| MP3    | ✓       | ✓   | ✓   | ✓       |
| AAC    | ✓       | ✓   | ✓   | ✓       |

*Web HLS requires hls.js library

### Feature Support

| Feature | Android | iOS | Web | Desktop |
|---------|---------|-----|-----|---------|
| Playback | ✓ | ✓ | ✓ | ✓ |
| Quality Selection | ✓ | ✓ | ✓ | ✓ |
| Subtitles | ✓ | ✓ | ✓ | ✓ |
| Speed Control | ✓ | ✓ | ✓ | ✓ |
| Fullscreen | ✓ | ✓ | ✓ | ✓ |
| PiP | ✓ (8.0+) | ✓ (14.0+) | ✗ | ✗ |
| Gestures | ✓ | ✓ | ✓ | ✓ |

---

## Common Use Cases

### Basic Video Playback

```dart
class VideoPlayerPage extends StatefulWidget {
  @override
  State<VideoPlayerPage> createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<VideoPlayerPage> {
  late AdvancedMediaPlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AdvancedMediaPlayerController(
      platformPlayer: PlatformPlayerFactory.create(),
    );
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    await _controller.initialize(
      NetworkMediaSource('https://example.com/video.mp4'),
      config: PlayerConfiguration(autoPlay: true),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AdvancedMediaPlayerWidget(controller: _controller),
    );
  }
}
```

### Adaptive Streaming with Quality Selection

```dart
await controller.initialize(
  NetworkMediaSource('https://example.com/playlist.m3u8'),
  config: PlayerConfiguration(
    enableAutoQuality: true,
  ),
);

// Listen to quality changes
controller.currentQualityStream.listen((quality) {
  print('Quality: ${quality?.label}');
});

// Manual quality selection
final qualities = controller.availableQualities;
await controller.setQuality(qualities[0]);
```

### Subtitles

```dart
// Add subtitle track
await controller.addSubtitleTrack(
  SubtitleTrack(
    id: 'en',
    language: 'en',
    label: 'English',
    content: srtContent,
    format: SubtitleFormat.srt,
  ),
);

// Enable subtitles
final tracks = controller.availableSubtitleTracks;
await controller.setSubtitleTrack(tracks.first);

// Style subtitles
controller.setSubtitleStyle(
  SubtitleStyle(
    fontSize: 18,
    textColor: Colors.white,
    backgroundColor: Colors.black.withOpacity(0.7),
  ),
);
```

### Error Handling

```dart
controller.errorStream.listen((error) {
  switch (error.code) {
    case PlayerErrorCode.networkError:
      showSnackBar('Network error. Please check your connection.');
      break;
    case PlayerErrorCode.sourceNotFound:
      showSnackBar('Video not found.');
      break;
    case PlayerErrorCode.unsupportedFormat:
      showSnackBar('Unsupported video format.');
      break;
    default:
      showSnackBar('An error occurred: ${error.message}');
  }
});
```

### Custom UI

```dart
Stack(
  children: [
    AdvancedMediaPlayerWidget(
      controller: controller,
      showDefaultControls: false,
    ),
    Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: CustomControlBar(controller: controller),
    ),
  ],
)
```

---

## Migration Guide

### From better_player

#### Controller Initialization

**better_player:**
```dart
BetterPlayerController controller = BetterPlayerController(
  BetterPlayerConfiguration(),
);
```

**advanced_media_player:**
```dart
AdvancedMediaPlayerController controller = AdvancedMediaPlayerController(
  platformPlayer: PlatformPlayerFactory.create(),
);
```

#### Data Source

**better_player:**
```dart
BetterPlayerDataSource dataSource = BetterPlayerDataSource(
  BetterPlayerDataSourceType.network,
  "https://example.com/video.mp4",
);
controller.setupDataSource(dataSource);
```

**advanced_media_player:**
```dart
await controller.initialize(
  NetworkMediaSource('https://example.com/video.mp4'),
);
```

#### Widget

**better_player:**
```dart
BetterPlayer(
  controller: controller,
)
```

**advanced_media_player:**
```dart
AdvancedMediaPlayerWidget(
  controller: controller,
)
```

#### Subtitles

**better_player:**
```dart
BetterPlayerSubtitlesSource(
  type: BetterPlayerSubtitlesSourceType.network,
  urls: ["https://example.com/subtitles.srt"],
)
```

**advanced_media_player:**
```dart
await controller.addSubtitleTrack(
  SubtitleTrack(
    id: 'en',
    language: 'en',
    label: 'English',
    content: srtContent,
    format: SubtitleFormat.srt,
  ),
);
```

#### State Listening

**better_player:**
```dart
controller.addEventsListener((event) {
  if (event.betterPlayerEventType == BetterPlayerEventType.play) {
    // Handle play
  }
});
```

**advanced_media_player:**
```dart
controller.playerStateStream.listen((state) {
  if (state == PlayerState.playing) {
    // Handle play
  }
});
```

### Key Differences

1. **Initialization**: advanced_media_player uses async initialization with `initialize()`
2. **Streams**: All state changes are exposed through typed streams
3. **Type Safety**: Strongly typed models for all configurations
4. **Platform Abstraction**: Cleaner platform abstraction layer
5. **Error Handling**: Comprehensive error types and recovery
6. **Quality Management**: Built-in adaptive quality with manual override
7. **Gesture Support**: Native gesture configuration

---

## Platform-Specific Setup

### Android

Add to `android/app/build.gradle`:

```gradle
android {
    compileSdkVersion 33
    
    defaultConfig {
        minSdkVersion 21
        targetSdkVersion 33
    }
}
```

Add internet permission to `AndroidManifest.xml`:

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

For PiP support, enable background modes:

```xml
<key>UIBackgroundModes</key>
<array>
    <string>audio</string>
</array>
```

### Web

Add to `web/index.html`:

```html
<script src="https://cdn.jsdelivr.net/npm/hls.js@latest"></script>
```

### Desktop

No additional setup required. Native players are bundled.

---

## Best Practices

1. **Always dispose controllers**: Call `dispose()` to release resources
2. **Handle errors**: Listen to `errorStream` for error handling
3. **Use streams**: Leverage streams for reactive UI updates
4. **Test on target platforms**: Behavior may vary across platforms
5. **Optimize for mobile**: Consider battery and data usage
6. **Provide fallbacks**: Handle unsupported features gracefully
7. **Use auto quality**: Enable for better user experience on varying networks

---

## Support

For issues, feature requests, or questions:
- GitHub: [repository_url]
- Documentation: [docs_url]
- Examples: See `example/` directory


---

## Audio-Only Playback Features

### Background Audio Playback

Enable audio to continue playing when the app is backgrounded.

#### Configuration

```dart
final controller = AdvancedMediaPlayerController(
  platformPlayer: PlatformPlayerFactory.create(),
  backgroundConfig: BackgroundConfiguration(
    enableBackgroundPlayback: true,
    pauseVideoOnBackground: true,
  ),
);
```

#### BackgroundConfiguration

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `enableBackgroundPlayback` | `bool` | `false` | Enable audio playback in background |
| `pauseVideoOnBackground` | `bool` | `true` | Pause video track when backgrounded |
| `autoEnterPipOnBackground` | `bool` | `false` | Auto-enter PiP when backgrounding |
| `pauseOnAppPause` | `bool` | `false` | Pause on app pause events |

### Platform Media Controls

Integrate with platform media controls (lock screen, notification, etc.).

#### Configuration

```dart
final controller = AdvancedMediaPlayerController(
  platformPlayer: PlatformPlayerFactory.create(),
  mediaControlsConfig: MediaControlsConfiguration(
    showPlayPause: true,
    showSeekForward: true,
    showSeekBackward: true,
    seekIncrement: Duration(seconds: 10),
  ),
);
```

#### MediaControlsConfiguration

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `showPlayPause` | `bool` | `true` | Show play/pause button |
| `showNext` | `bool` | `false` | Show next track button |
| `showPrevious` | `bool` | `false` | Show previous track button |
| `showSeekForward` | `bool` | `true` | Show seek forward button |
| `showSeekBackward` | `bool` | `true` | Show seek backward button |
| `showStop` | `bool` | `false` | Show stop button |
| `seekIncrement` | `Duration` | `10s` | Seek increment duration |

#### Setting Media Metadata

```dart
await controller.updateMediaMetadata(
  MediaMetadata(
    title: 'Song Title',
    artist: 'Artist Name',
    album: 'Album Name',
    artworkUrl: 'https://example.com/artwork.jpg',
    duration: Duration(minutes: 3, seconds: 45),
  ),
);
```

#### MediaMetadata

| Property | Type | Required | Description |
|----------|------|----------|-------------|
| `title` | `String` | Yes | Media title |
| `artist` | `String?` | No | Artist or author name |
| `album` | `String?` | No | Album name |
| `artworkUrl` | `String?` | No | Artwork/thumbnail URL |
| `duration` | `Duration?` | No | Media duration |

#### Media Control Methods

```dart
// Show media controls
await controller.showMediaControls();

// Hide media controls
await controller.hideMediaControls();

// Check if initialized
bool isInitialized = controller.areMediaControlsInitialized;

// Listen to control actions
controller.mediaControlActionStream?.listen((action) {
  switch (action) {
    case MediaControlAction.play:
      // Handle play
      break;
    case MediaControlAction.pause:
      // Handle pause
      break;
    // ... other actions
  }
});
```

#### MediaControlAction Enum

- `play`: Play action
- `pause`: Pause action
- `stop`: Stop action
- `next`: Next track action
- `previous`: Previous track action
- `seekForward`: Seek forward action
- `seekBackward`: Seek backward action

### Audio Focus Handling

Manage audio focus for proper behavior with system audio events.

#### Configuration

```dart
final controller = AdvancedMediaPlayerController(
  platformPlayer: PlatformPlayerFactory.create(),
  audioFocusConfig: AudioFocusConfiguration(
    onFocusLoss: AudioFocusBehavior.pause,
    onFocusLossTransient: AudioFocusBehavior.pause,
    onFocusLossTransientCanDuck: AudioFocusBehavior.duck,
    autoResumeOnGain: true,
    duckVolume: 0.3,
  ),
);
```

#### AudioFocusConfiguration

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `onFocusLoss` | `AudioFocusBehavior` | `pause` | Behavior on permanent focus loss |
| `onFocusLossTransient` | `AudioFocusBehavior` | `pause` | Behavior on temporary focus loss |
| `onFocusLossTransientCanDuck` | `AudioFocusBehavior` | `duck` | Behavior when can duck |
| `autoResumeOnGain` | `bool` | `true` | Auto-resume when focus regained |
| `duckVolume` | `double` | `0.3` | Volume level when ducking (0.0-1.0) |

#### AudioFocusBehavior Enum

- `pause`: Pause playback when focus is lost
- `duck`: Lower volume when focus is lost
- `ignore`: Continue playback normally

#### AudioFocusChange Enum

- `gain`: Audio focus gained
- `loss`: Audio focus lost permanently
- `lossTransient`: Audio focus lost temporarily
- `lossTransientCanDuck`: Audio focus lost but can duck

#### Audio Focus Methods

```dart
// Check if has audio focus
bool hasFocus = controller.hasAudioFocus;

// Listen to focus changes
controller.audioFocusChangeStream?.listen((change) {
  switch (change) {
    case AudioFocusChange.gain:
      print('Audio focus gained');
      break;
    case AudioFocusChange.loss:
      print('Audio focus lost');
      break;
    case AudioFocusChange.lossTransient:
      print('Audio focus lost temporarily');
      break;
    case AudioFocusChange.lossTransientCanDuck:
      print('Audio focus lost, ducking');
      break;
  }
});

// Handle focus change manually (usually handled automatically)
controller.handleAudioFocusChange(AudioFocusChange.loss);
```

### Complete Audio Playback Example

```dart
import 'package:flutter/material.dart';
import 'package:advanced_media_player/advanced_media_player.dart';

class AudioPlayerExample extends StatefulWidget {
  @override
  _AudioPlayerExampleState createState() => _AudioPlayerExampleState();
}

class _AudioPlayerExampleState extends State<AudioPlayerExample> {
  late AdvancedMediaPlayerController _controller;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    // Create controller with audio features
    _controller = AdvancedMediaPlayerController(
      platformPlayer: PlatformPlayerFactory.create(),
      backgroundConfig: BackgroundConfiguration(
        enableBackgroundPlayback: true,
        pauseVideoOnBackground: true,
      ),
      audioFocusConfig: AudioFocusConfiguration(
        onFocusLoss: AudioFocusBehavior.pause,
        onFocusLossTransient: AudioFocusBehavior.pause,
        onFocusLossTransientCanDuck: AudioFocusBehavior.duck,
        autoResumeOnGain: true,
        duckVolume: 0.3,
      ),
      mediaControlsConfig: MediaControlsConfiguration(
        showPlayPause: true,
        showSeekForward: true,
        showSeekBackward: true,
        seekIncrement: Duration(seconds: 10),
      ),
    );

    // Initialize with audio source
    await _controller.initialize(
      NetworkMediaSource('https://example.com/audio.mp3'),
      config: PlayerConfiguration(autoPlay: false),
    );

    // Set metadata
    await _controller.updateMediaMetadata(
      MediaMetadata(
        title: 'My Audio Track',
        artist: 'Artist Name',
        album: 'Album Name',
      ),
    );

    // Show media controls
    await _controller.showMediaControls();

    // Listen to audio focus changes
    _controller.audioFocusChangeStream?.listen((change) {
      print('Audio focus: $change');
    });

    // Listen to media control actions
    _controller.mediaControlActionStream?.listen((action) {
      print('Media control: $action');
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
      appBar: AppBar(title: Text('Audio Player')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () => _controller.play(),
              child: Text('Play'),
            ),
            ElevatedButton(
              onPressed: () => _controller.pause(),
              child: Text('Pause'),
            ),
          ],
        ),
      ),
    );
  }
}
```

### Platform-Specific Requirements

#### Android

Add to `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
<uses-permission android:name="android.permission.WAKE_LOCK" />
<uses-permission android:name="android.permission.MEDIA_CONTENT_CONTROL" />
```

#### iOS

Add to `ios/Runner/Info.plist`:

```xml
<key>UIBackgroundModes</key>
<array>
    <string>audio</string>
</array>
```

### See Also

- [Audio Playback Guide](AUDIO_PLAYBACK.md) - Detailed guide for audio features
- [Getting Started](GETTING_STARTED.md) - Basic setup and usage
- [Platform Setup](PLATFORM_SETUP.md) - Platform-specific configuration
