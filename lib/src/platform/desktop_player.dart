import 'dart:io';
import 'method_channel_player.dart';
import 'platform_player.dart';

/// Desktop platform player implementation
/// 
/// Uses MethodChannelPlayer for Windows, macOS, and Linux platforms.
/// Each platform has native implementations:
/// - Windows: Uses Windows Media Foundation or LibVLC
/// - macOS: Uses AVPlayer (same as iOS)
/// - Linux: Uses GStreamer or LibVLC
class DesktopPlayer extends MethodChannelPlayer {
  DesktopPlayer() : super();

  /// Factory method to create appropriate desktop player based on platform
  static PlatformPlayer create() {
    if (Platform.isWindows) {
      return WindowsPlayer();
    } else if (Platform.isMacOS) {
      return MacOSPlayer();
    } else if (Platform.isLinux) {
      return LinuxPlayer();
    } else {
      throw UnsupportedError('Unsupported desktop platform');
    }
  }
}

/// Windows-specific player implementation
class WindowsPlayer extends DesktopPlayer {
  WindowsPlayer() : super();
  
  // Windows-specific implementations can be added here if needed
  // Currently uses the base MethodChannelPlayer implementation
}

/// macOS-specific player implementation
class MacOSPlayer extends DesktopPlayer {
  MacOSPlayer() : super();
  
  // macOS-specific implementations can be added here if needed
  // Currently uses the base MethodChannelPlayer implementation
}

/// Linux-specific player implementation
class LinuxPlayer extends DesktopPlayer {
  LinuxPlayer() : super();
  
  // Linux-specific implementations can be added here if needed
  // Currently uses the base MethodChannelPlayer implementation
}
