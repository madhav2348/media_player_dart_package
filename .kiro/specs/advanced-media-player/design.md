# Design Document: Advanced Media Player

## Overview

The Advanced Media Player is a Flutter package that provides a comprehensive, cross-platform media playback solution. The architecture follows a layered approach with clear separation between platform-specific implementations and the unified Flutter API layer.

The design emphasizes:
- **Platform abstraction**: Unified API across iOS, Android, Web, and Desktop
- **Composability**: Modular components that can be used independently or together
- **Performance**: Efficient resource management and optimized rendering
- **Extensibility**: Plugin architecture for custom features and platform implementations

## Architecture

### High-Level Architecture

```mermaid
graph TB
    subgraph "Flutter Layer"
        API[Player Controller API]
        UI[UI Components]
        STATE[State Management]
    end
    
    subgraph "Core Layer"
        CTRL[Playback Controller]
        BUFFER[Buffer Manager]
        QUALITY[Quality Manager]
        PLAYLIST[Playlist Manager]
        SUBTITLE[Subtitle Engine]
        ANALYTICS[Analytics Tracker]
    end
    
    subgraph "Platform Layer"
        ANDROID[Android - ExoPlayer]
        IOS[iOS - AVPlayer]
        WEB[Web - HTML5]
        DESKTOP[Desktop - Native]
    end
    
    UI --> API
    API --> CTRL
    API --> STATE
    CTRL --> BUFFER
    CTRL --> QUALITY
    CTRL --> PLAYLIST
    CTRL --> SUBTITLE
    CTRL --> ANALYTICS
    CTRL --> ANDROID
    CTRL --> IOS
    CTRL --> WEB
    CTRL --> DESKTOP
```

### Component Layers

1. **Flutter API Layer**: Exposes Dart API for developers, manages widget lifecycle
2. **Core Business Logic Layer**: Platform-agnostic logic for playback control, buffering, quality management
3. **Platform Abstraction Layer**: Defines interfaces for platform-specific implementations
4. **Platform Implementation Layer**: Native code for each supported platform

## Components and Interfaces

### 1. AdvancedMediaPlayerController

The main controller that developers interact with.

```dart
class AdvancedMediaPlayerController {
  // Lifecycle
  Future<void> initialize(MediaSource source, {PlayerConfiguration? config});
  Future<void> dispose();
  
  // Playback control
  Future<void> play();
  Future<void> pause();
  Future<void> stop();
  Future<void> seekTo(Duration position);
  Future<void> setPlaybackSpeed(double speed);
  
  // State streams
  Stream<PlayerState> get playerStateStream;
  Stream<Duration> get positionStream;
  Stream<Duration> get durationStream;
  Stream<BufferState> get bufferStateStream;
  Stream<PlayerError> get errorStream;
  
  // Quality management
  Future<void> setQuality(VideoQuality quality);
  Future<void> enableAutoQuality(bool enable);
  List<VideoQuality> get availableQualities;
  
  // Playlist
  PlaylistManager get playlist;
  
  // Subtitles
  Future<void> setSubtitleTrack(SubtitleTrack? track);
  List<SubtitleTrack> get availableSubtitles;
  
  // Casting
  Future<void> startCasting(CastDevice device);
  Future<void> stopCasting();
  
  // Picture-in-Picture
  Future<void> enablePictureInPicture();
  Future<void> disablePictureInPicture();
  
  // Analytics
  void trackCustomEvent(String eventName, Map<String, dynamic> data);
}
```

### 2. MediaSource

Represents the source of media content.

```dart
abstract class MediaSource {
  String get uri;
  MediaSourceType get type;
  Map<String, String>? get headers;
  DrmConfiguration? get drmConfig;
}

class NetworkMediaSource extends MediaSource {
  NetworkMediaSource(String url, {Map<String, String>? headers, DrmConfiguration? drm});
}

class FileMediaSource extends MediaSource {
  FileMediaSource(String filePath);
}

class AssetMediaSource extends MediaSource {
  AssetMediaSource(String assetPath);
}
```

### 3. PlatformPlayer Interface

Abstract interface that all platform implementations must implement.

```dart
abstract class PlatformPlayer {
  Future<void> initialize(MediaSource source);
  Future<void> play();
  Future<void> pause();
  Future<void> seekTo(Duration position);
  Future<void> setPlaybackSpeed(double speed);
  Future<void> dispose();
  
  Stream<PlayerState> get stateStream;
  Stream<Duration> get positionStream;
  Stream<Duration> get durationStream;
  Stream<BufferState> get bufferStream;
  Stream<PlayerError> get errorStream;
  
  // Quality management
  Future<void> setQuality(String qualityId);
  Future<List<VideoQuality>> getAvailableQualities();
  
  // Subtitle support
  Future<void> setSubtitle(String? subtitleUrl);
  Future<List<SubtitleTrack>> getAvailableSubtitles();
}
```

### 4. BufferManager

Manages media buffering and preloading strategies.

```dart
class BufferManager {
  BufferConfiguration config;
  
  BufferManager({required this.config});
  
  void updateNetworkConditions(NetworkMetrics metrics);
  BufferStrategy calculateBufferStrategy();
  void adjustBufferSize(Duration minBuffer, Duration maxBuffer);
  
  Stream<BufferState> get bufferStateStream;
}

class BufferConfiguration {
  Duration minBufferDuration;
  Duration maxBufferDuration;
  Duration initialBufferDuration;
  bool adaptiveBuffering;
}

class BufferState {
  Duration bufferedDuration;
  double bufferPercentage;
  bool isBuffering;
}
```

### 5. QualityManager

Handles video quality selection and adaptive streaming.

```dart
class QualityManager {
  List<VideoQuality> availableQualities;
  VideoQuality? currentQuality;
  bool autoQualityEnabled;
  
  Future<void> switchQuality(VideoQuality quality);
  void enableAutoQuality();
  void disableAutoQuality();
  
  VideoQuality selectOptimalQuality(NetworkMetrics metrics);
  
  Stream<VideoQuality> get qualityChangeStream;
}

class VideoQuality {
  String id;
  int width;
  int height;
  int bitrate;
  String label; // "1080p", "720p", etc.
}
```

### 6. PlaylistManager

Manages sequential playback of multiple media items.

```dart
class PlaylistManager {
  List<MediaSource> items;
  int currentIndex;
  PlaylistMode mode;
  
  void addItem(MediaSource source);
  void removeItem(int index);
  void moveItem(int from, int to);
  void clear();
  
  Future<void> next();
  Future<void> previous();
  Future<void> jumpTo(int index);
  
  void setMode(PlaylistMode mode);
  void shuffle();
  
  Stream<PlaylistState> get stateStream;
}

enum PlaylistMode {
  none,      // Stop after last item
  repeatOne, // Repeat current item
  repeatAll, // Loop through all items
}
```

### 7. SubtitleEngine

Parses and renders subtitles.

```dart
class SubtitleEngine {
  Future<List<SubtitleCue>> parseSubtitle(String content, SubtitleFormat format);
  SubtitleCue? getCurrentCue(Duration position);
  
  Stream<SubtitleCue?> getCueStream(Stream<Duration> positionStream);
}

class SubtitleCue {
  Duration startTime;
  Duration endTime;
  String text;
  SubtitleStyle? style;
}

class SubtitleStyle {
  Color? textColor;
  Color? backgroundColor;
  double? fontSize;
  TextAlign? alignment;
}

enum SubtitleFormat {
  srt,
  vtt,
  ass,
}
```

### 8. GestureController

Handles touch and mouse gestures for player control.

```dart
class GestureController {
  GestureConfiguration config;
  
  void handleDoubleTapLeft(Function() onSeekBackward);
  void handleDoubleTapRight(Function() onSeekForward);
  void handleVerticalSwipeLeft(Function(double delta) onBrightnessChange);
  void handleVerticalSwipeRight(Function(double delta) onVolumeChange);
  void handleHorizontalSwipe(Function(double delta) onSeek);
  void handleTap(Function() onToggleControls);
}

class GestureConfiguration {
  bool doubleTapToSeek;
  Duration seekIncrement;
  bool swipeToAdjustBrightness;
  bool swipeToAdjustVolume;
  bool swipeToSeek;
}
```

### 9. CastProvider

Manages casting to external devices.

```dart
abstract class CastProvider {
  Future<List<CastDevice>> discoverDevices();
  Future<void> connect(CastDevice device);
  Future<void> disconnect();
  Future<void> loadMedia(MediaSource source);
  Future<void> play();
  Future<void> pause();
  Future<void> seekTo(Duration position);
  
  Stream<CastState> get castStateStream;
}

class ChromecastProvider extends CastProvider {
  // Chromecast-specific implementation
}

class AirPlayProvider extends CastProvider {
  // AirPlay-specific implementation
}

class CastDevice {
  String id;
  String name;
  CastDeviceType type;
}

enum CastDeviceType {
  chromecast,
  airplay,
}
```

### 10. AnalyticsTracker

Collects and reports playback metrics.

```dart
class AnalyticsTracker {
  void trackEvent(AnalyticsEvent event);
  void trackError(PlayerError error);
  void trackMetric(String metricName, dynamic value);
  
  AnalyticsReport generateReport();
  
  Stream<AnalyticsEvent> get eventStream;
}

class AnalyticsEvent {
  String eventType;
  DateTime timestamp;
  Map<String, dynamic> data;
}

class AnalyticsReport {
  Duration totalWatchTime;
  int bufferEventCount;
  int qualityChangeCount;
  int errorCount;
  Map<String, int> eventCounts;
}
```

### 11. UI Components

Pre-built, customizable UI widgets.

```dart
class AdvancedMediaPlayer extends StatefulWidget {
  final AdvancedMediaPlayerController controller;
  final Widget? customControls;
  final PlayerUIConfiguration? uiConfig;
  
  // Provides default UI with video surface and controls
}

class PlayerControlBar extends StatelessWidget {
  final AdvancedMediaPlayerController controller;
  final ControlBarConfiguration config;
  
  // Play/pause, seek bar, time display, fullscreen, quality selector
}

class QualitySelector extends StatelessWidget {
  final AdvancedMediaPlayerController controller;
  final List<VideoQuality> qualities;
  
  // Quality selection dropdown/menu
}

class SubtitleOverlay extends StatelessWidget {
  final Stream<SubtitleCue?> cueStream;
  final SubtitleStyle style;
  
  // Renders subtitle text over video
}
```

## Data Models

### PlayerState

```dart
enum PlayerState {
  idle,       // Not initialized
  loading,    // Loading media
  ready,      // Ready to play
  playing,    // Currently playing
  paused,     // Paused
  buffering,  // Buffering data
  completed,  // Playback completed
  error,      // Error occurred
}
```

### PlayerConfiguration

```dart
class PlayerConfiguration {
  bool autoPlay;
  bool looping;
  double initialPlaybackSpeed;
  Duration? startPosition;
  BufferConfiguration bufferConfig;
  bool enableAutoQuality;
  bool enablePictureInPicture;
  GestureConfiguration gestureConfig;
  SubtitleStyle? defaultSubtitleStyle;
  bool enableAnalytics;
}
```

### PlayerError

```dart
class PlayerError {
  PlayerErrorCode code;
  String message;
  dynamic originalError;
  DateTime timestamp;
}

enum PlayerErrorCode {
  sourceNotFound,
  networkError,
  decodingError,
  drmError,
  unsupportedFormat,
  permissionDenied,
  unknown,
}
```

### NetworkMetrics

```dart
class NetworkMetrics {
  double bandwidthBytesPerSecond;
  Duration latency;
  NetworkType networkType;
  DateTime timestamp;
}

enum NetworkType {
  wifi,
  cellular,
  ethernet,
  unknown,
}
```

## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system—essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*


### Core Playback Properties

Property 1: Media source initialization
*For any* valid media source (local file, network URL, or asset), initializing the player should result in the player entering either the loading or ready state
**Validates: Requirements 1.1, 1.2**

Property 2: Format support
*For any* supported media format (MP4, HLS, DASH, MP3, AAC), providing media in that format should result in successful playback without format-related errors
**Validates: Requirements 1.3**

Property 3: Playback state transitions
*For any* playback session, initiating playback should emit a sequence of state events that includes loading → ready → playing
**Validates: Requirements 1.4**

Property 4: Seek accuracy
*For any* valid timestamp within the media duration, seeking to that timestamp should result in the player position being within 500ms of the requested position
**Validates: Requirements 1.6**

### Cross-Platform Properties

Property 5: Graceful degradation
*For any* platform-specific feature that is unavailable, attempting to use that feature should return an appropriate error or no-op without crashing the application
**Validates: Requirements 2.6**

### Quality Management Properties

Property 6: Quality availability
*For any* media source with multiple quality streams, the available qualities list should contain all streams provided by the source
**Validates: Requirements 3.1**

Property 7: Quality switch timing
*For any* quality level selection, the player should complete the quality switch within 2 seconds of the request
**Validates: Requirements 3.2**

Property 8: Adaptive quality adjustment
*For any* network bandwidth change when auto-quality is enabled, the player should adjust to an appropriate quality level based on the new bandwidth within 5 seconds
**Validates: Requirements 3.3**

Property 9: Position preservation during state changes
*For any* quality change, casting transition, or fullscreen toggle, the playback position should be preserved within 100ms of the original position
**Validates: Requirements 3.4, 8.5, 11.3**

### Playback Control Properties

Property 10: Playback speed range
*For any* playback speed value between 0.25x and 2.0x, setting that speed should result in the player playing at the requested speed
**Validates: Requirements 4.1**

Property 11: Gesture-based seeking
*For any* double-tap gesture (left or right), the player should seek backward or forward by the configured increment (default 10 seconds)
**Validates: Requirements 4.4, 4.5**

Property 12: Volume adjustment via gesture
*For any* vertical swipe gesture on the right side, the volume should change proportionally to the swipe distance
**Validates: Requirements 4.7**

### Picture-in-Picture Properties

Property 13: PiP state preservation
*For any* player state when entering PiP mode, the playback state (playing/paused) and position should be maintained in PiP mode
**Validates: Requirements 5.3**

Property 14: PiP exit behavior
*For any* PiP window closure, the player should either return to normal mode or pause based on the configured behavior
**Validates: Requirements 5.4**

Property 15: Automatic PiP activation
*For any* app backgrounding event when PiP is configured and supported, the player should automatically enter PiP mode
**Validates: Requirements 5.5**

### Subtitle Properties

Property 16: Subtitle format support
*For any* subtitle file in a supported format (SRT, VTT, SSA/ASS), the subtitle engine should successfully parse the file without errors
**Validates: Requirements 6.1**

Property 17: Subtitle parsing round-trip
*For any* valid subtitle cue list, serializing to a format and then parsing should produce an equivalent cue list with matching timestamps and text
**Validates: Requirements 6.2**

Property 18: Subtitle track selection
*For any* media source with multiple subtitle tracks, selecting a track should result in that track being active and other tracks being inactive
**Validates: Requirements 6.3**

Property 19: Subtitle style application
*For any* subtitle style configuration (font size, color, background, position), applying the style should result in rendered subtitles reflecting those style properties
**Validates: Requirements 6.4**

Property 20: Subtitle synchronization accuracy
*For any* subtitle cue with a start time, the cue should appear within 100ms of its designated start time during playback
**Validates: Requirements 6.5**

### Playlist Properties

Property 21: Playlist order preservation
*For any* sequence of add operations to a playlist, the items should appear in the playlist in the order they were added
**Validates: Requirements 7.1**

Property 22: Playlist auto-advance
*For any* media item in a playlist (except the last in non-repeat mode), when that item completes, the next item should automatically begin playing within 1 second
**Validates: Requirements 7.2**

Property 23: Playlist mode behavior
*For any* playlist mode (none, repeatOne, repeatAll), the playlist should follow the expected playback pattern: none stops after last item, repeatOne loops current item, repeatAll loops entire playlist
**Validates: Requirements 7.3**

Property 24: Playlist manipulation integrity
*For any* sequence of add, remove, and reorder operations, the playlist should maintain referential integrity with no duplicate indices or missing items
**Validates: Requirements 7.4**

Property 25: Playlist navigation timing
*For any* playlist navigation request (next, previous, jumpTo), the player should begin loading the target item within 1 second
**Validates: Requirements 7.5**

### Buffer Management Properties

Property 26: Adaptive buffering
*For any* network condition change, the buffer manager should adjust buffer strategy to maintain smooth playback
**Validates: Requirements 10.1**

Property 27: Low buffer response
*For any* buffer level drop below 5 seconds, the buffer manager should increase buffer priority within 1 second
**Validates: Requirements 10.2**

Property 28: Buffer state exposure
*For any* buffer level change, the buffer state stream should emit the updated buffer information within 500ms
**Validates: Requirements 10.3**

Property 29: Offline playback continuity
*For any* network disconnection during playback, the player should continue playing buffered content without interruption until buffer is exhausted
**Validates: Requirements 10.4**

Property 30: Buffer configuration respect
*For any* buffer configuration (min, max, initial), the buffer manager should maintain buffer levels within the configured bounds
**Validates: Requirements 10.5**

### Fullscreen Properties

Property 31: Fullscreen toggle
*For any* fullscreen toggle operation, the player should transition between fullscreen and normal mode and emit the corresponding state change event
**Validates: Requirements 11.1**

Property 32: Fullscreen orientation support
*For any* orientation (portrait or landscape), the player should support fullscreen mode in that orientation
**Validates: Requirements 11.5**

### Analytics Properties

Property 33: Lifecycle event tracking
*For any* playback lifecycle transition (start, pause, resume, complete, error), the analytics tracker should emit a corresponding event with accurate timestamp
**Validates: Requirements 12.1**

Property 34: Metrics accumulation
*For any* playback session, the analytics tracker should accurately accumulate metrics including watch time, buffer events, quality changes, and errors
**Validates: Requirements 12.2**

Property 35: Error information completeness
*For any* playback error, the emitted error object should contain error code, message, and timestamp
**Validates: Requirements 12.3, 12.5**

Property 36: Error recovery attempts
*For any* recoverable error (network timeout, temporary decode failure), the player should attempt automatic recovery at least once before emitting a fatal error
**Validates: Requirements 12.4**

Property 37: Custom event tracking
*For any* custom event tracked through the controller, the analytics tracker should record the event with the provided name and data
**Validates: Requirements 12.6**

### Resource Management Properties

Property 38: Resource cleanup on disposal
*For any* player instance, calling dispose should release all platform resources (native players, streams, listeners) within 2 seconds
**Validates: Requirements 13.2**

Property 39: Background pause behavior
*For any* app backgrounding event when background playback is disabled, the player should pause within 500ms
**Validates: Requirements 13.5**

### Audio Playback Properties

Property 40: Audio-only playback
*For any* audio-only media source, the player should successfully play the audio without requiring a video surface
**Validates: Requirements 14.1**

Property 41: Audio focus handling
*For any* audio focus loss event, the player should either pause or duck volume based on the configured behavior
**Validates: Requirements 14.4**

Property 42: Audio format support
*For any* supported audio format (MP3, AAC, OGG, FLAC), providing audio in that format should result in successful playback
**Validates: Requirements 14.5**

### Security Properties

Property 43: DRM error handling
*For any* DRM license failure or expiration, the player should emit an error event with code drmError and descriptive message
**Validates: Requirements 15.4**

Property 44: HTTPS certificate validation
*For any* HTTPS media source with invalid certificate, the player should reject the source and emit a security error
**Validates: Requirements 15.5**

## Error Handling

### Error Categories

1. **Source Errors**: Invalid URLs, missing files, unsupported formats
2. **Network Errors**: Connection failures, timeouts, bandwidth issues
3. **Decoding Errors**: Corrupted media, unsupported codecs
4. **DRM Errors**: License failures, authentication issues
5. **Platform Errors**: Permission denied, resource unavailable
6. **Configuration Errors**: Invalid parameters, incompatible settings

### Error Handling Strategy

**Error Detection**:
- Platform players emit errors through error streams
- Core layer catches and categorizes errors
- Errors are enriched with context (timestamp, player state, media source)

**Error Recovery**:
- Automatic retry for transient network errors (max 3 attempts with exponential backoff)
- Quality downgrade for bandwidth-related buffering issues
- Fallback to alternative sources if provided
- Graceful degradation for optional features

**Error Reporting**:
- All errors emitted through errorStream
- Analytics tracker records error events
- Detailed error information for debugging
- User-friendly error messages for UI display

**Error Propagation**:
```dart
class PlayerError {
  final PlayerErrorCode code;
  final String message;
  final String? technicalDetails;
  final dynamic originalError;
  final DateTime timestamp;
  final bool isRecoverable;
}
```

### Platform-Specific Error Handling

**Android (ExoPlayer)**:
- Map ExoPlaybackException to PlayerError
- Handle source loading errors, renderer errors, unexpected errors
- Retry logic for network errors

**iOS (AVPlayer)**:
- Map AVPlayerItem errors to PlayerError
- Handle asset loading failures, playback stalls
- Monitor playback buffer empty events

**Web (HTML5)**:
- Map MediaError to PlayerError
- Handle MEDIA_ERR_ABORTED, MEDIA_ERR_NETWORK, MEDIA_ERR_DECODE, MEDIA_ERR_SRC_NOT_SUPPORTED
- CORS error detection and reporting

## Testing Strategy

### Dual Testing Approach

The testing strategy employs both unit tests and property-based tests to ensure comprehensive coverage:

**Unit Tests**: Focus on specific examples, edge cases, and integration points
- Platform-specific implementations (ExoPlayer, AVPlayer, HTML5)
- UI component rendering and interaction
- Error handling for specific error codes
- Configuration validation
- Edge cases (empty playlists, single-item playlists, boundary values)

**Property-Based Tests**: Verify universal properties across all inputs
- Core playback behaviors across random media sources
- State transitions with random operation sequences
- Buffer management under varying network conditions
- Playlist operations with random item sequences
- Quality switching with random quality selections
- Subtitle parsing with generated subtitle files

### Property-Based Testing Configuration

**Framework**: Use the appropriate PBT library for Dart/Flutter
- Consider using `test` package with custom generators
- Or integrate with `faker` for data generation

**Test Configuration**:
- Minimum 100 iterations per property test
- Each test tagged with: **Feature: advanced-media-player, Property {number}: {property_text}**
- Seed-based randomization for reproducibility
- Shrinking support for minimal failing examples

**Generator Strategy**:
- Media sources: Generate valid URLs, file paths, and asset paths
- Timestamps: Generate random durations within valid ranges
- Quality levels: Generate random resolution and bitrate combinations
- Playlist items: Generate lists of varying lengths (0-100 items)
- Subtitle cues: Generate valid cue structures with random timestamps and text
- Network conditions: Generate bandwidth values from 100kbps to 100Mbps

### Test Organization

```
test/
├── unit/
│   ├── platform/
│   │   ├── android_player_test.dart
│   │   ├── ios_player_test.dart
│   │   └── web_player_test.dart
│   ├── core/
│   │   ├── buffer_manager_test.dart
│   │   ├── quality_manager_test.dart
│   │   ├── playlist_manager_test.dart
│   │   └── subtitle_engine_test.dart
│   └── ui/
│       ├── player_widget_test.dart
│       └── control_bar_test.dart
├── property/
│   ├── playback_properties_test.dart
│   ├── quality_properties_test.dart
│   ├── playlist_properties_test.dart
│   ├── subtitle_properties_test.dart
│   ├── buffer_properties_test.dart
│   └── analytics_properties_test.dart
└── integration/
    ├── end_to_end_playback_test.dart
    └── platform_integration_test.dart
```

### Testing Priorities

**High Priority** (Must test):
- Core playback functionality (Properties 1-4)
- State management and transitions (Property 3)
- Error handling and recovery (Properties 35-36)
- Resource cleanup (Property 38)
- Cross-platform compatibility (Property 5)

**Medium Priority** (Should test):
- Quality management (Properties 6-9)
- Playlist operations (Properties 21-25)
- Buffer management (Properties 26-30)
- Subtitle support (Properties 16-20)
- Analytics tracking (Properties 33-37)

**Lower Priority** (Nice to test):
- Advanced gestures (Properties 11-12)
- PiP mode (Properties 13-15)
- Fullscreen mode (Properties 31-32)
- Audio-only features (Properties 40-42)

### Mock and Stub Strategy

**Platform Player Mocks**:
- Create mock implementations of PlatformPlayer interface
- Simulate various playback scenarios and error conditions
- Control timing for testing async behaviors

**Network Condition Simulation**:
- Mock network metrics for adaptive quality testing
- Simulate bandwidth changes, latency spikes, disconnections

**Cast Provider Mocks**:
- Mock cast device discovery and connection
- Test casting state transitions without physical devices

**Time Control**:
- Use fake timers for testing time-based behaviors
- Control playback position for testing seek and synchronization

### Integration Testing

**Platform Integration**:
- Test on actual devices for each platform
- Verify native player integration
- Test platform-specific features (PiP, casting, media controls)

**End-to-End Scenarios**:
- Complete playback lifecycle from initialization to disposal
- Playlist playback with quality changes
- Error recovery scenarios
- Background/foreground transitions

### Performance Testing

While not part of unit/property tests, performance should be validated:
- Memory usage monitoring during extended playback
- Frame rate measurement during video playback
- Battery consumption profiling
- Startup time measurement
- Quality switch latency measurement

### Continuous Integration

**Automated Test Execution**:
- Run all unit tests on every commit
- Run property tests (100 iterations) on every PR
- Run integration tests on nightly builds
- Platform-specific tests on respective CI runners (macOS for iOS, Linux for Android/Web)

**Coverage Goals**:
- Minimum 80% code coverage for core logic
- 100% coverage for critical paths (playback, error handling)
- Property tests should cover all testable acceptance criteria
