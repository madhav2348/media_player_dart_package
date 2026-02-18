#ifndef FLUTTER_PLUGIN_ADVANCED_MEDIA_PLAYER_PLUGIN_H_
#define FLUTTER_PLUGIN_ADVANCED_MEDIA_PLAYER_PLUGIN_H_

#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>

#include <memory>

namespace advanced_media_player {

class AdvancedMediaPlayerPlugin : public flutter::Plugin {
 public:
  static void RegisterWithRegistrar(flutter::PluginRegistrarWindows *registrar);

  AdvancedMediaPlayerPlugin();

  virtual ~AdvancedMediaPlayerPlugin();

  // Disallow copy and assign.
  AdvancedMediaPlayerPlugin(const AdvancedMediaPlayerPlugin&) = delete;
  AdvancedMediaPlayerPlugin& operator=(const AdvancedMediaPlayerPlugin&) = delete;

 private:
  // Called when a method is called on this plugin's channel from Dart.
  void HandleMethodCall(
      const flutter::MethodCall<flutter::EncodableValue> &method_call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

  // Method channel for communication with Dart
  static std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> method_channel_;
};

}  // namespace advanced_media_player

#endif  // FLUTTER_PLUGIN_ADVANCED_MEDIA_PLAYER_PLUGIN_H_
