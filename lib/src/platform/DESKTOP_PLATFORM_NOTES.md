# Desktop Platform Implementation Notes

## Overview

The Advanced Media Player supports Windows, macOS, and Linux desktop platforms through native player integrations. Each platform uses the most appropriate native media framework for optimal performance and compatibility.

## Platform-Specific Implementations

### Windows

**Native Player**: Windows Media Foundation (WMF) or LibVLC

**Supported Formats**:
- Video: MP4, AVI, WMV, MKV
- Audio: MP3, AAC, WAV, WMA
- Streaming: HLS (with appropriate codecs), DASH (limited)

**Setup Requirements**:
1. Windows 10 or later (for best WMF support)
2. Visual Studio 2019 or later for building
3. CMake 3.10 or later

**Implementation Status**:
- ✅ Platform channel setup
- ⏳ WMF integration (TODO)
- ⏳ LibVLC fallback (TODO)
- ⏳ Event channel implementation (TODO)

**Future Enhancements**:
- Hardware acceleration support
- DRM support via PlayReady
- Advanced codec support

### macOS

**Native Player**: AVPlayer (AVFoundation)

**Supported Formats**:
- Video: MP4, MOV, M4V
- Audio: MP3, AAC, WAV, ALAC
- Streaming: HLS (native support), DASH (limited)

**Setup Requirements**:
1. macOS 10.11 or later
2. Xcode 12 or later
3. CocoaPods for dependency management

**Implementation Status**:
- ✅ Platform channel setup
- ✅ AVPlayer integration (basic)
- ⏳ Event channel implementation (TODO)
- ⏳ Observer setup for state/position/buffer (TODO)

**Features**:
- Native HLS support (no additional libraries needed)
- Hardware acceleration by default
- Picture-in-Picture support
- AirPlay support

### Linux

**Native Player**: GStreamer or LibVLC

**Supported Formats**:
- Video: MP4, WebM, MKV, AVI
- Audio: MP3, AAC, OGG, FLAC
- Streaming: HLS, DASH (with appropriate plugins)

**Setup Requirements**:
1. GTK 3.0 or later
2. GStreamer 1.0+ or LibVLC 3.0+
3. CMake 3.10 or later

**Implementation Status**:
- ✅ Platform channel setup
- ⏳ GStreamer integration (TODO)
- ⏳ LibVLC fallback (TODO)
- ⏳ Event channel implementation (TODO)

**Dependencies**:
```bash
# Ubuntu/Debian
sudo apt-get install libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev

# Or for LibVLC
sudo apt-get install libvlc-dev
```

## Architecture

### Method Channel Communication

All desktop platforms use Flutter's MethodChannel for communication between Dart and native code:

```
Dart Layer (DesktopPlayer)
    ↓
MethodChannelPlayer
    ↓
Platform Channel ("advanced_media_player")
    ↓
Native Implementation (Windows/macOS/Linux)
```

### Event Channels

Event channels are used for streaming data from native to Dart:

- `advanced_media_player/state` - Player state changes
- `advanced_media_player/position` - Playback position updates
- `advanced_media_player/duration` - Media duration
- `advanced_media_player/buffer` - Buffer state
- `advanced_media_player/error` - Error events

## Implementation Roadmap

### Phase 1: Basic Playback (Current)
- [x] Platform channel setup
- [x] Basic method handlers (initialize, play, pause, stop, seek)
- [ ] Native player initialization
- [ ] Event channel setup

### Phase 2: Core Features
- [ ] State management and observers
- [ ] Position/duration tracking
- [ ] Buffer state monitoring
- [ ] Error handling and recovery

### Phase 3: Advanced Features
- [ ] Quality management (HLS/DASH)
- [ ] Subtitle support
- [ ] Playback speed control
- [ ] Hardware acceleration

### Phase 4: Platform-Specific Features
- [ ] Windows: DRM support (PlayReady)
- [ ] macOS: Picture-in-Picture, AirPlay
- [ ] Linux: Advanced GStreamer pipeline configuration

## Testing

### Unit Tests
- Platform channel method calls
- Error handling
- State transitions

### Integration Tests
- Actual playback on each platform
- Format compatibility
- Performance benchmarks

### Manual Testing Checklist
- [ ] Local file playback
- [ ] Network streaming (HTTP/HTTPS)
- [ ] HLS streaming
- [ ] Audio-only playback
- [ ] Seek operations
- [ ] Playback speed adjustment
- [ ] Error recovery

## Known Limitations

### Windows
- DASH support requires additional codecs
- DRM support not yet implemented
- Some video codecs may require system codec packs

### macOS
- DASH support limited (requires third-party libraries)
- Some older macOS versions have limited codec support

### Linux
- Codec availability depends on installed GStreamer plugins
- Hardware acceleration support varies by distribution
- LibVLC may have licensing considerations

## Contributing

When implementing native player features:

1. Follow the existing MethodChannelPlayer interface
2. Implement all required methods from PlatformPlayer
3. Add appropriate error handling
4. Document platform-specific requirements
5. Add unit tests for new functionality
6. Test on actual hardware/OS versions

## Resources

### Windows
- [Windows Media Foundation Documentation](https://docs.microsoft.com/en-us/windows/win32/medfound/microsoft-media-foundation-sdk)
- [LibVLC Documentation](https://www.videolan.org/developers/vlc/doc/doxygen/html/)

### macOS
- [AVFoundation Programming Guide](https://developer.apple.com/documentation/avfoundation)
- [AVPlayer Documentation](https://developer.apple.com/documentation/avfoundation/avplayer)

### Linux
- [GStreamer Documentation](https://gstreamer.freedesktop.org/documentation/)
- [LibVLC Documentation](https://www.videolan.org/developers/vlc/doc/doxygen/html/)
