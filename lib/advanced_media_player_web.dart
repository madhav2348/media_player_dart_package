library advanced_media_player_web;

import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'src/platform/html5_player.dart';
import 'src/platform/platform_player.dart';

/// Web platform implementation of AdvancedMediaPlayer
class AdvancedMediaPlayerWeb {
  static void registerWith(Registrar registrar) {
    // Register the web plugin
    // The actual player instance will be created by the controller
  }

  /// Create a platform player instance for web
  static PlatformPlayer createPlayer() {
    return Html5Player();
  }
}
