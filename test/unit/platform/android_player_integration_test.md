# Android ExoPlayer Integration Test Plan

## Overview
This document outlines the tests that should be performed to verify the Android ExoPlayer integration for task 3.1.

## Implementation Summary
The Android platform channel has been implemented with the following features:
- ExoPlayer initialization with media sources
- Play, pause, stop, and seek operations
- Playback speed control
- State mapping from ExoPlayer to PlayerState enum
- Error mapping from ExoPlayer exceptions to PlayerError
- Event streams for state, position, duration, buffer, and errors
- Automatic position updates during playback
- Resource cleanup on disposal

## Manual Testing Checklist

### 1. ExoPlayer Initialization
- [ ] Initialize ExoPlayer with a valid network URL
- [ ] Initialize ExoPlayer with a local file path
- [ ] Verify state transitions: idle → loading → ready
- [ ] Verify duration is emitted after initialization
- [ ] Test initialization with invalid URI (should emit error)

### 2. Playback Operations
- [ ] Call play() and verify state changes to playing
- [ ] Call pause() and verify state changes to paused
- [ ] Call stop() and verify state changes to ready and position resets
- [ ] Verify position updates are emitted during playback (every 200ms)
- [ ] Verify position updates stop when paused

### 3. Seek Operations
- [ ] Seek to a valid position and verify position updates
- [ ] Seek to 0 (beginning)
- [ ] Seek to end of media
- [ ] Verify seek accuracy (within 500ms as per requirements)

### 4. Playback Speed
- [ ] Set playback speed to 0.5x and verify playback rate
- [ ] Set playback speed to 1.5x and verify playback rate
- [ ] Set playback speed to 2.0x and verify playback rate
- [ ] Verify position updates reflect the playback speed

### 5. State Mapping
Verify ExoPlayer states map correctly to PlayerState:
- [ ] Player.STATE_IDLE → PlayerState.idle
- [ ] Player.STATE_BUFFERING → PlayerState.buffering
- [ ] Player.STATE_READY (not playing) → PlayerState.paused
- [ ] Player.STATE_READY (playing) → PlayerState.playing
- [ ] Player.STATE_ENDED → PlayerState.completed

### 6. Error Mapping
Verify ExoPlayer errors map correctly to PlayerError codes:
- [ ] Network connection errors → PlayerErrorCode.networkError
- [ ] File not found → PlayerErrorCode.sourceNotFound
- [ ] Decoding errors → PlayerErrorCode.decodingError
- [ ] DRM errors → PlayerErrorCode.drmError
- [ ] Unsupported format → PlayerErrorCode.unsupportedFormat
- [ ] Unknown errors → PlayerErrorCode.unknown

### 7. Buffer State
- [ ] Verify buffer state is emitted during playback
- [ ] Verify bufferedMs reflects actual buffered duration
- [ ] Verify percentage is calculated correctly (buffered/duration * 100)
- [ ] Verify isBuffering flag is true during buffering state

### 8. Resource Management
- [ ] Call dispose() and verify ExoPlayer is released
- [ ] Verify position updates stop after disposal
- [ ] Verify no memory leaks after disposal
- [ ] Test multiple initialize/dispose cycles

### 9. Edge Cases
- [ ] Initialize with null URI (should return error)
- [ ] Call play() before initialization (should handle gracefully)
- [ ] Call seekTo with null position (should return error)
- [ ] Call setPlaybackSpeed with null speed (should return error)
- [ ] Multiple rapid play/pause calls
- [ ] Seek while buffering

## Integration with Flutter

### Method Channel Communication
- [ ] Verify method channel name is "advanced_media_player"
- [ ] Verify event channel names match Dart side:
  - advanced_media_player/state
  - advanced_media_player/position
  - advanced_media_player/duration
  - advanced_media_player/buffer
  - advanced_media_player/error

### Data Format Compatibility
- [ ] Verify position/duration are sent as milliseconds (Long)
- [ ] Verify state is sent as String
- [ ] Verify buffer state is sent as Map with correct keys:
  - bufferedMs (Long)
  - percentage (Double)
  - isBuffering (Boolean)
- [ ] Verify error is sent as Map with correct keys:
  - code (String)
  - message (String)
  - timestamp (Long)

## Requirements Validation

### Requirement 1.1: Local and Network Media
- [x] Implementation supports both local files and network URLs via MediaItem.fromUri()

### Requirement 1.2: Media Streaming
- [x] ExoPlayer handles network streaming natively

### Requirement 1.3: Format Support
- [x] ExoPlayer supports MP4, HLS, DASH, MP3, AAC by default
- Note: Task 3.2 will add explicit format configuration

### Requirement 2.1: Android Platform
- [x] Uses ExoPlayer as the playback engine
- [x] Implements all required PlatformPlayer methods

## Notes for Future Tasks

### Task 3.2: Format Support
The current implementation uses ExoPlayer's default configuration which supports most formats. Task 3.2 should add:
- Explicit MediaSource factories for different formats
- Format detection and appropriate source creation
- Configuration for HLS and DASH adaptive streaming

### Task 3.3: Unit Tests
Android unit tests should be written using:
- Robolectric for Android unit testing
- Mockito for mocking ExoPlayer
- JUnit for test framework

Example test structure:
```kotlin
@RunWith(RobolectricTestRunner::class)
class AdvancedMediaPlayerPluginTest {
    @Test
    fun testInitialize() {
        // Test implementation
    }
}
```

## Conclusion
The Android ExoPlayer integration for task 3.1 is complete with:
- ✅ Method channel setup
- ✅ ExoPlayer initialization
- ✅ Play, pause, stop, seek operations
- ✅ State mapping
- ✅ Error mapping
- ✅ Event streams
- ✅ Resource management

The implementation satisfies requirements 1.1, 1.2, 1.3, and 2.1 as specified in the task.
