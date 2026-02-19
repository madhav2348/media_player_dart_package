# Casting Setup Guide

This guide explains how to set up and use the casting functionality in Advanced Media Player, including Chromecast and AirPlay support.

## Overview

The Advanced Media Player supports casting media to external devices:
- **Chromecast** (Android, Web)
- **AirPlay** (iOS, macOS)

## Features

- Device discovery and connection
- Seamless media transfer with position preservation
- Remote playback control (play, pause, seek, speed)
- Automatic local playback resumption on disconnect
- Cast state monitoring

## Basic Usage

### 1. Initialize Controller with Casting

```dart
import 'package:advanced_media_player/advanced_media_player.dart';

final controller = AdvancedMediaPlayerController(
  castConfig: const CastConfiguration(
    autoDiscovery: true,
    discoveryTimeout: Duration(seconds: 10),
    resumeLocalOnDisconnect: true,
    preservePositionOnCast: true,
  ),
);
```

### 2. Register Cast Providers

Register the appropriate cast providers for your target platforms:

```dart
// For Android/Web - Chromecast
controller.registerCastProvider(
  CastDeviceType.chromecast,
  ChromecastProvider(),
);

// For iOS/macOS - AirPlay
controller.registerCastProvider(
  CastDeviceType.airplay,
  AirPlayProvider(),
);
```

### 3. Discover Devices

```dart
try {
  final devices = await controller.discoverCastDevices();
  print('Found ${devices.length} cast devices');
  
  for (final device in devices) {
    print('${device.name} (${device.type})');
  }
} catch (e) {
  print('Discovery failed: $e');
}
```

### 4. Connect to a Device

```dart
try {
  await controller.startCasting(device);
  print('Connected to ${device.name}');
} catch (e) {
  print('Connection failed: $e');
}
```

### 5. Control Cast Playback

```dart
// Play/pause on cast device
await controller.castPlay();
await controller.castPause();

// Seek on cast device
await controller.castSeekTo(Duration(seconds: 30));

// Set playback speed
await controller.castSetPlaybackSpeed(1.5);

// Get position and duration
final position = await controller.getCastPosition();
final duration = await controller.getCastDuration();
```

### 6. Disconnect from Device

```dart
await controller.stopCasting();
// Local playback will resume automatically if configured
```

## Cast Configuration

### CastConfiguration Options

```dart
const CastConfiguration({
  // Automatically discover devices on initialization
  bool autoDiscovery = true,
  
  // Timeout for device discovery
  Duration discoveryTimeout = const Duration(seconds: 10),
  
  // Resume local playback when disconnecting
  bool resumeLocalOnDisconnect = true,
  
  // Preserve playback position when casting
  bool preservePositionOnCast = true,
});
```

## Monitoring Cast State

### Listen to Cast State Changes

```dart
controller.castStateStream?.listen((state) {
  switch (state) {
    case CastState.notConnected:
      print('Not connected');
      break;
    case CastState.discovering:
      print('Discovering devices...');
      break;
    case CastState.connecting:
      print('Connecting...');
      break;
    case CastState.connected:
      print('Connected');
      break;
    case CastState.playing:
      print('Playing on cast device');
      break;
    case CastState.paused:
      print('Paused on cast device');
      break;
    case CastState.buffering:
      print('Buffering...');
      break;
    case CastState.error:
      print('Cast error');
      break;
  }
});
```

### Listen to Device List Updates

```dart
controller.castDeviceListStream?.listen((devices) {
  print('Available devices updated: ${devices.length}');
});
```

### Check Cast Status

```dart
// Check if currently casting
if (controller.isCasting) {
  print('Casting to ${controller.connectedCastDevice?.name}');
}

// Check if casting is available
if (controller.isCastingAvailable) {
  print('Casting is available');
}

// Get current cast state
final state = controller.castState;
```

## Platform-Specific Setup

### Android (Chromecast)

#### 1. Add Dependencies

Add the Google Cast SDK to your `android/build.gradle`:

```gradle
dependencies {
    implementation 'com.google.android.gms:play-services-cast-framework:21.3.0'
}
```

#### 2. Update AndroidManifest.xml

```xml
<application>
    <!-- Cast options provider -->
    <meta-data
        android:name="com.google.android.gms.cast.framework.OPTIONS_PROVIDER_CLASS_NAME"
        android:value="com.example.advanced_media_player.CastOptionsProvider" />
</application>
```

#### 3. Create CastOptionsProvider

Create a Kotlin class in your Android plugin:

```kotlin
class CastOptionsProvider : OptionsProvider {
    override fun getCastOptions(context: Context): CastOptions {
        return CastOptions.Builder()
            .setReceiverApplicationId(CastMediaControlIntent.DEFAULT_MEDIA_RECEIVER_APPLICATION_ID)
            .build()
    }
}
```

### iOS/macOS (AirPlay)

#### 1. Enable Background Modes

In your `Info.plist`, add:

```xml
<key>UIBackgroundModes</key>
<array>
    <string>audio</string>
</array>
```

#### 2. Configure AVAudioSession

AirPlay is automatically available through AVPlayer. No additional setup required.

### Web (Chromecast)

#### 1. Add Cast SDK Script

In your `web/index.html`, add:

```html
<script src="https://www.gstatic.com/cv/js/sender/v1/cast_sender.js?loadCastFramework=1"></script>
```

#### 2. Initialize Cast Framework

The ChromecastProvider will automatically initialize the Cast framework.

## UI Integration

### Cast Button

Add a cast button to your UI:

```dart
IconButton(
  icon: Icon(
    controller.isCasting ? Icons.cast_connected : Icons.cast,
    color: controller.isCasting ? Colors.blue : null,
  ),
  onPressed: () {
    // Show cast device picker
    showCastDialog(context);
  },
)
```

### Cast Dialog Example

```dart
void showCastDialog(BuildContext context) async {
  final devices = await controller.discoverCastDevices();
  
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Cast to Device'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: devices.map((device) => ListTile(
          leading: Icon(
            device.type == CastDeviceType.chromecast
                ? Icons.cast
                : Icons.airplay,
          ),
          title: Text(device.name),
          onTap: () {
            Navigator.pop(context);
            controller.startCasting(device);
          },
        )).toList(),
      ),
    ),
  );
}
```

### Cast Overlay

Show a casting indicator when media is being cast:

```dart
if (controller.isCasting)
  Container(
    color: Colors.black,
    child: Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.cast_connected, size: 64, color: Colors.white),
          const SizedBox(height: 16),
          Text(
            'Casting to ${controller.connectedCastDevice?.name}',
            style: const TextStyle(color: Colors.white, fontSize: 18),
          ),
        ],
      ),
    ),
  )
```

## Best Practices

### 1. Handle Cast Lifecycle

```dart
// Store state before casting
final wasPlaying = await controller.playerStateStream.first == PlayerState.playing;
final position = await controller.positionStream.first;

// Start casting
await controller.startCasting(device);

// Restore state on disconnect
controller.castStateStream?.listen((state) {
  if (state == CastState.notConnected && wasPlaying) {
    controller.play();
  }
});
```

### 2. Error Handling

```dart
try {
  await controller.startCasting(device);
} on CastException catch (e) {
  // Handle cast-specific errors
  print('Cast error: ${e.message}');
} catch (e) {
  // Handle general errors
  print('Error: $e');
}
```

### 3. Resource Management

```dart
@override
void dispose() {
  // Disconnect from cast device before disposing
  if (controller.isCasting) {
    controller.stopCasting();
  }
  controller.dispose();
  super.dispose();
}
```

### 4. Network Considerations

- Cast devices must be on the same network as the device
- Ensure media URLs are accessible from the cast device
- Use HTTPS URLs for better compatibility
- Consider CORS settings for web-based casting

## Troubleshooting

### Devices Not Found

1. Ensure devices are on the same network
2. Check firewall settings
3. Verify cast provider is registered
4. Increase discovery timeout

### Connection Fails

1. Check device compatibility
2. Verify network connectivity
3. Ensure media URL is accessible
4. Check platform-specific setup

### Playback Issues

1. Verify media format is supported by cast device
2. Check network bandwidth
3. Ensure proper error handling
4. Monitor cast state changes

## Supported Media Formats

### Chromecast
- Video: MP4, HLS, DASH
- Audio: MP3, AAC
- Subtitles: VTT, TTML

### AirPlay
- Video: MP4, HLS
- Audio: MP3, AAC, ALAC
- Subtitles: VTT, CEA-608

## Limitations

- Cast device discovery requires network access
- Some features may not be available on all platforms
- DRM-protected content may have restrictions
- Cast device capabilities vary by model

## Example

See the complete example in `example/lib/examples/casting_example.dart` for a full implementation.

## API Reference

### CastController

- `discoverDevices()` - Discover available cast devices
- `connect(device)` - Connect to a cast device
- `disconnect()` - Disconnect from current device
- `loadMedia(source)` - Load media on cast device
- `play()` - Play on cast device
- `pause()` - Pause on cast device
- `seekTo(position)` - Seek on cast device
- `setPlaybackSpeed(speed)` - Set playback speed

### CastProvider

Abstract interface for platform-specific cast implementations:
- `ChromecastProvider` - Chromecast implementation
- `AirPlayProvider` - AirPlay implementation

### CastDevice

Represents a cast device:
- `id` - Unique device identifier
- `name` - Device name
- `type` - Device type (chromecast, airplay)
- `metadata` - Additional device information

### CastState

Enum representing cast connection state:
- `notConnected` - Not connected to any device
- `discovering` - Discovering devices
- `connecting` - Connecting to device
- `connected` - Connected but not playing
- `playing` - Playing media
- `paused` - Paused
- `buffering` - Buffering
- `disconnecting` - Disconnecting
- `error` - Error occurred

## Support

For issues or questions about casting functionality, please refer to:
- [API Documentation](API_DOCUMENTATION.md)
- [Platform Setup Guide](PLATFORM_SETUP.md)
- [GitHub Issues](https://github.com/example/advanced_media_player/issues)
