import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'platform_player.dart';
import 'method_channel_player.dart';
import 'desktop_player.dart';

/// Factory for creating platform-specific player implementations
class PlatformPlayerFactory {
  /// Creates the appropriate platform player based on the current platform
  static PlatformPlayer create() {
    if (kIsWeb) {
      // Web platform uses HTML5Player
      // This would be imported conditionally in the actual implementation
      throw UnsupportedError(
        'Web platform should use Html5Player. Import advanced_media_player_web.dart instead.'
      );
    } else if (Platform.isAndroid || Platform.isIOS) {
      // Mobile platforms use MethodChannelPlayer
      return MethodChannelPlayer();
    } else if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
      // Desktop platforms use DesktopPlayer
      return DesktopPlayer.create();
    } else {
      throw UnsupportedError('Unsupported platform: ${Platform.operatingSystem}');
    }
  }

  /// Creates a player for a specific platform (useful for testing)
  static PlatformPlayer createForPlatform(String platform) {
    switch (platform.toLowerCase()) {
      case 'android':
      case 'ios':
        return MethodChannelPlayer();
      case 'windows':
        return WindowsPlayer();
      case 'macos':
        return MacOSPlayer();
      case 'linux':
        return LinuxPlayer();
      default:
        throw UnsupportedError('Unsupported platform: $platform');
    }
  }

  /// Checks if the current platform is supported
  static bool isPlatformSupported() {
    if (kIsWeb) return true;
    return Platform.isAndroid ||
        Platform.isIOS ||
        Platform.isWindows ||
        Platform.isMacOS ||
        Platform.isLinux;
  }

  /// Gets the current platform name
  static String getCurrentPlatform() {
    if (kIsWeb) return 'web';
    return Platform.operatingSystem;
  }
}
