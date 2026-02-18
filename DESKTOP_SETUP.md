# Desktop Platform Setup Guide

This guide provides instructions for setting up and using the Advanced Media Player on Windows, macOS, and Linux desktop platforms.

## Platform Support

The Advanced Media Player supports the following desktop platforms:

- **Windows**: Windows 10 and later
- **macOS**: macOS 10.11 (El Capitan) and later
- **Linux**: Ubuntu 18.04+, Fedora 30+, or equivalent distributions

## Prerequisites

### Windows

1. **Flutter SDK**: Flutter 3.10.0 or later
2. **Visual Studio 2019 or later** with:
   - Desktop development with C++ workload
   - Windows 10 SDK
3. **CMake**: Version 3.10 or later (usually included with Visual Studio)

### macOS

1. **Flutter SDK**: Flutter 3.10.0 or later
2. **Xcode**: Version 12 or later
3. **CocoaPods**: Install via `sudo gem install cocoapods`
4. **Command Line Tools**: Install via `xcode-select --install`

### Linux

1. **Flutter SDK**: Flutter 3.10.0 or later
2. **Build essentials**:
   ```bash
   sudo apt-get update
   sudo apt-get install clang cmake ninja-build pkg-config libgtk-3-dev
   ```
3. **GStreamer** (recommended) or **LibVLC**:
   ```bash
   # For GStreamer
   sudo apt-get install libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev
   
   # Or for LibVLC
   sudo apt-get install libvlc-dev
   ```

## Installation

Add the package to your `pubspec.yaml`:

```yaml
dependencies:
  advanced_media_player: ^0.1.0
```

Run:
```bash
flutter pub get
```

## Platform-Specific Configuration

### Windows

No additional configuration required. The plugin will automatically register with the Windows runner.

**Supported Media Formats**:
- Video: MP4, AVI, WMV, MKV
- Audio: MP3, AAC, WAV, WMA
- Streaming: HLS (with codecs), DASH (limited)

### macOS

1. Update your `macos/Podfile` to set the minimum deployment target:
   ```ruby
   platform :osx, '10.11'
   ```

2. Run pod install:
   ```bash
   cd macos
   pod install
   cd ..
   ```

**Supported Media Formats**:
- Video: MP4, MOV, M4V
- Audio: MP3, AAC, WAV, ALAC
- Streaming: HLS (native), DASH (limited)

**Features**:
- Native HLS support (no additional libraries)
- Hardware acceleration
- Picture-in-Picture support
- AirPlay support

### Linux

The plugin will automatically link against GTK and the available media framework (GStreamer or LibVLC).

**Supported Media Formats**:
- Video: MP4, WebM, MKV, AVI
- Audio: MP3, AAC, OGG, FLAC
- Streaming: HLS, DASH (with plugins)

**Note**: Codec availability depends on installed GStreamer plugins or LibVLC version.

## Usage

### Basic Example

```dart
import 'package:flutter/material.dart';
import 'package:advanced_media_player/advanced_media_player.dart';

class VideoPlayerPage extends StatefulWidget {
  @override
  _VideoPlayerPageState createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<VideoPlayerPage> {
  late AdvancedMediaPlayerController _controller;

  @override
  void initState() {
    super.initState();
    
    // Create controller with platform-specific player
    _controller = AdvancedMediaPlayerController(
      platformPlayer: PlatformPlayerFactory.create(),
    );

    // Initialize with a media source
    _controller.initialize(
      NetworkMediaSource('https://example.com/video.mp4'),
      config: PlayerConfiguration(
        autoPlay: true,
        initialPlaybackSpeed: 1.0,
      ),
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
      appBar: AppBar(title: Text('Video Player')),
      body: AdvancedMediaPlayerWidget(
        controller: _controller,
      ),
    );
  }
}
```

### Platform Detection

You can check which platform is running:

```dart
import 'package:advanced_media_player/advanced_media_player.dart';

void checkPlatform() {
  if (PlatformPlayerFactory.isPlatformSupported()) {
    print('Current platform: ${PlatformPlayerFactory.getCurrentPlatform()}');
  } else {
    print('Platform not supported');
  }
}
```

### Creating Platform-Specific Players

```dart
// Automatically detect and create appropriate player
final player = PlatformPlayerFactory.create();

// Or create for a specific platform (useful for testing)
final windowsPlayer = PlatformPlayerFactory.createForPlatform('windows');
final macosPlayer = PlatformPlayerFactory.createForPlatform('macos');
final linuxPlayer = PlatformPlayerFactory.createForPlatform('linux');
```

## Building for Desktop

### Windows

```bash
flutter build windows
```

The executable will be in `build/windows/runner/Release/`.

### macOS

```bash
flutter build macos
```

The app bundle will be in `build/macos/Build/Products/Release/`.

### Linux

```bash
flutter build linux
```

The executable will be in `build/linux/x64/release/bundle/`.

## Running on Desktop

### Windows

```bash
flutter run -d windows
```

### macOS

```bash
flutter run -d macos
```

### Linux

```bash
flutter run -d linux
```

## Troubleshooting

### Windows

**Issue**: Build fails with CMake errors
- **Solution**: Ensure Visual Studio 2019+ is installed with C++ workload

**Issue**: Video playback not working
- **Solution**: Install Windows Media Feature Pack if on Windows N/KN editions

### macOS

**Issue**: Build fails with CocoaPods errors
- **Solution**: Run `pod repo update` and `pod install` in the macos directory

**Issue**: Permission denied errors
- **Solution**: Add necessary entitlements in `macos/Runner/DebugProfile.entitlements`:
  ```xml
  <key>com.apple.security.network.client</key>
  <true/>
  ```

### Linux

**Issue**: Missing GTK or GStreamer libraries
- **Solution**: Install required dependencies:
  ```bash
  sudo apt-get install libgtk-3-dev libgstreamer1.0-dev
  ```

**Issue**: Video codecs not supported
- **Solution**: Install additional GStreamer plugins:
  ```bash
  sudo apt-get install gstreamer1.0-plugins-good gstreamer1.0-plugins-bad
  ```

## Current Implementation Status

### ✅ Completed
- Platform channel setup for all desktop platforms
- Basic method handlers (initialize, play, pause, stop, seek)
- Dart-side platform abstraction
- Platform factory for automatic player selection
- Example app with desktop support

### ⏳ In Progress
- Native player integration (Windows Media Foundation, AVPlayer, GStreamer)
- Event channel implementation for state/position/buffer updates
- Observer setup for real-time updates

### 📋 Planned
- Quality management for adaptive streaming
- Subtitle support
- Hardware acceleration
- Platform-specific features (PiP, AirPlay, etc.)

## Performance Considerations

### Windows
- Hardware acceleration is enabled by default when using Windows Media Foundation
- For best performance, ensure graphics drivers are up to date

### macOS
- AVPlayer provides hardware acceleration automatically
- Metal framework is used for video rendering

### Linux
- Hardware acceleration depends on GStreamer plugins and drivers
- VA-API (Intel) and VDPAU (NVIDIA) are supported when available

## Known Limitations

1. **Windows**: DASH streaming requires additional codec installation
2. **macOS**: DASH support is limited without third-party libraries
3. **Linux**: Codec availability varies by distribution and installed plugins
4. **All Platforms**: DRM support is not yet implemented

## Contributing

Contributions to improve desktop platform support are welcome! Please see the main README for contribution guidelines.

## License

See the LICENSE file in the root directory.

## Support

For issues specific to desktop platforms, please file an issue on GitHub with:
- Platform and version (e.g., Windows 11, macOS 13.0, Ubuntu 22.04)
- Flutter version
- Error messages or logs
- Steps to reproduce
