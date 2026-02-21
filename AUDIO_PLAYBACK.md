# Audio-Only Playback Guide

This guide covers audio-only playback features including background playback, platform media controls integration, and audio focus handling.

## Features

### 1. Background Audio Playback

The Advanced Media Player supports background audio playback, allowing audio to continue playing when the app is backgrounded or the screen is locked.

#### Configuration

```dart
final controller = AdvancedMediaPlayerController(
  platformPlayer: MethodChannelPlayer(),
  backgroundConfig: const BackgroundConfiguration(
    enableBackgroundPlayback: true,  // Enable background audio
    pauseVideoOnBackground: true,    // Pause video track when backgrounded
    autoEnterPipOnBackground: false, // Don't auto-enter PiP
    pauseOnAppPause: false,          // Don't pause on app pause events
  ),
);
```

#### Background Configuration Options

- `enableBackgroundPlayback`: When `true`, audio continues playing when the app is backgrounded
- `pauseVideoOnBackground`: When `true`, only audio continues (video pauses to save resources)
- `autoEnterPipOnBackground`: When `true`, automatically enters PiP mode when backgrounding
- `pauseOnAppPause`: When `true`, pauses playback when the app receives pause events

### 2. Platform Media Controls

Platform media controls allow users to control playback from the lock screen, notification area, and other system interfaces.

#### Configuration

```dart
final controller = AdvancedMediaPlayerController(
  platformPlayer: MethodChannelPlayer(),
  mediaControlsConfig: const MediaControlsConfiguration(
    showPlayPause: true,      // Show play/pause button
    showNext: false,          // Show next track button
    showPrevious: false,      // Show previous track button
    showSeekForward: true,    // Show seek forward button
    showSeekBackward: true,   // Show seek backward button
    showStop: false,          // Show stop button
    seekIncrement: Duration(seconds: 10), // Seek increment
  ),
);
```

#### Setting Media Metadata

Update the metadata displayed in platform controls:

```dart
await controller.updateMediaMetadata(
  const MediaMetadata(
    title: 'Song Title',
    artist: 'Artist Name',
    album: 'Album Name',
    artworkUrl: 'https://example.com/artwork.jpg',
    duration: Duration(minutes: 3, seconds: 45),
  ),
);
```

#### Showing/Hiding Controls

```dart
// Show media controls
await controller.showMediaControls();

// Hide media controls
await controller.hideMediaControls();
```

#### Listening to Control Actions

```dart
controller.mediaControlActionStream?.listen((action) {
  switch (action) {
    case MediaControlAction.play:
      print('User pressed play from media controls');
      break;
    case MediaControlAction.pause:
      print('User pressed pause from media controls');
      break;
    case MediaControlAction.seekForward:
      print('User pressed seek forward');
      break;
    case MediaControlAction.seekBackward:
      print('User pressed seek backward');
      break;
    // ... handle other actions
  }
});
```

### 3. Audio Focus Handling

Audio focus management ensures proper behavior when other apps or system events need audio (phone calls, notifications, etc.).

#### Configuration

```dart
final controller = AdvancedMediaPlayerController(
  platformPlayer: MethodChannelPlayer(),
  audioFocusConfig: const AudioFocusConfiguration(
    onFocusLoss: AudioFocusBehavior.pause,              // Pause on permanent focus loss
    onFocusLossTransient: AudioFocusBehavior.pause,     // Pause on temporary focus loss
    onFocusLossTransientCanDuck: AudioFocusBehavior.duck, // Duck volume when possible
    autoResumeOnGain: true,                             // Resume when focus regained
    duckVolume: 0.3,                                    // Volume level when ducking (0.0-1.0)
  ),
);
```

#### Audio Focus Behaviors

- `AudioFocusBehavior.pause`: Pause playback when focus is lost
- `AudioFocusBehavior.duck`: Lower volume (duck) when focus is lost
- `AudioFocusBehavior.ignore`: Continue playback normally

#### Audio Focus Change Types

- `AudioFocusChange.gain`: Audio focus gained (can resume playback)
- `AudioFocusChange.loss`: Audio focus lost permanently (e.g., another app starts playing)
- `AudioFocusChange.lossTransient`: Audio focus lost temporarily (e.g., phone call)
- `AudioFocusChange.lossTransientCanDuck`: Audio focus lost but can duck (e.g., notification sound)

#### Listening to Focus Changes

```dart
controller.audioFocusChangeStream?.listen((change) {
  switch (change) {
    case AudioFocusChange.gain:
      print('Audio focus gained');
      break;
    case AudioFocusChange.loss:
      print('Audio focus lost permanently');
      break;
    case AudioFocusChange.lossTransient:
      print('Audio focus lost temporarily');
      break;
    case AudioFocusChange.lossTransientCanDuck:
      print('Audio focus lost, ducking volume');
      break;
  }
});
```

#### Checking Audio Focus State

```dart
// Check if currently has audio focus
bool hasFocus = controller.hasAudioFocus;
```

## Complete Example

```dart
import 'package:flutter/material.dart';
import 'package:advanced_media_player/advanced_media_player.dart';

class AudioPlayerScreen extends StatefulWidget {
  @override
  _AudioPlayerScreenState createState() => _AudioPlayerScreenState();
}

class _AudioPlayerScreenState extends State<AudioPlayerScreen> {
  late AdvancedMediaPlayerController _controller;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    // Create controller with all audio features enabled
    _controller = AdvancedMediaPlayerController(
      platformPlayer: MethodChannelPlayer(),
      backgroundConfig: const BackgroundConfiguration(
        enableBackgroundPlayback: true,
        pauseVideoOnBackground: true,
      ),
      audioFocusConfig: const AudioFocusConfiguration(
        onFocusLoss: AudioFocusBehavior.pause,
        onFocusLossTransient: AudioFocusBehavior.pause,
        onFocusLossTransientCanDuck: AudioFocusBehavior.duck,
        autoResumeOnGain: true,
        duckVolume: 0.3,
      ),
      mediaControlsConfig: const MediaControlsConfiguration(
        showPlayPause: true,
        showSeekForward: true,
        showSeekBackward: true,
        seekIncrement: Duration(seconds: 10),
      ),
    );

    // Initialize with audio source
    final audioSource = NetworkMediaSource(
      'https://example.com/audio.mp3',
    );

    await _controller.initialize(
      audioSource,
      config: const PlayerConfiguration(autoPlay: false),
    );

    // Set metadata for media controls
    await _controller.updateMediaMetadata(
      const MediaMetadata(
        title: 'My Audio Track',
        artist: 'Artist Name',
        album: 'Album Name',
      ),
    );

    // Show media controls
    await _controller.showMediaControls();

    // Listen to audio focus changes
    _controller.audioFocusChangeStream?.listen((change) {
      print('Audio focus changed: $change');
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
            IconButton(
              icon: Icon(Icons.play_arrow, size: 64),
              onPressed: () => _controller.play(),
            ),
            IconButton(
              icon: Icon(Icons.pause, size: 64),
              onPressed: () => _controller.pause(),
            ),
          ],
        ),
      ),
    );
  }
}
```

## Platform-Specific Setup

### Android

Add the following permissions to `android/app/src/main/AndroidManifest.xml`:

```xml
<!-- For background audio playback -->
<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
<uses-permission android:name="android.permission.WAKE_LOCK" />

<!-- For media controls -->
<uses-permission android:name="android.permission.MEDIA_CONTENT_CONTROL" />
```

### iOS

Add the following to `ios/Runner/Info.plist`:

```xml
<!-- Background audio capability -->
<key>UIBackgroundModes</key>
<array>
    <string>audio</string>
</array>

<!-- Audio session category -->
<key>AVAudioSessionCategory</key>
<string>AVAudioSessionCategoryPlayback</string>
```

## Best Practices

1. **Always request audio focus before playing**: The player automatically requests audio focus when `play()` is called

2. **Handle audio focus changes gracefully**: Configure appropriate behaviors for different focus loss scenarios

3. **Update metadata regularly**: Keep media controls metadata up-to-date for better user experience

4. **Clean up properly**: Always call `dispose()` to release audio focus and hide media controls

5. **Test background behavior**: Test your app's behavior when:
   - App is backgrounded
   - Screen is locked
   - Phone call is received
   - Notification sounds play
   - Another app starts playing audio

6. **Consider battery usage**: Background audio playback can drain battery. Consider:
   - Pausing when not needed
   - Using appropriate buffer sizes
   - Monitoring network usage

## Troubleshooting

### Audio stops when app is backgrounded

- Ensure `enableBackgroundPlayback` is set to `true`
- Check platform-specific permissions are configured
- Verify audio session is properly configured (iOS)

### Media controls not showing

- Call `showMediaControls()` after initialization
- Ensure metadata is set with `updateMediaMetadata()`
- Check platform-specific permissions

### Audio focus not working

- Verify `AudioFocusConfiguration` is properly set
- Check that callbacks are configured
- Test with actual interruptions (phone calls, notifications)

## See Also

- [API Documentation](API_DOCUMENTATION.md)
- [Getting Started Guide](GETTING_STARTED.md)
- [Platform Setup](PLATFORM_SETUP.md)
