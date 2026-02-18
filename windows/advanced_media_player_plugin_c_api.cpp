#include "include/advanced_media_player/advanced_media_player_plugin_c_api.h"

#include <flutter/plugin_registrar_windows.h>

#include "advanced_media_player_plugin.h"

void AdvancedMediaPlayerPluginCApiRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
  advanced_media_player::AdvancedMediaPlayerPlugin::RegisterWithRegistrar(
      flutter::PluginRegistrarManager::GetInstance()
          ->GetRegistrar<flutter::PluginRegistrarWindows>(registrar));
}
