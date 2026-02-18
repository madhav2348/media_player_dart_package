#include "include/advanced_media_player/advanced_media_player_plugin.h"

#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>
#include <sys/utsname.h>

#include <cstring>

#define ADVANCED_MEDIA_PLAYER_PLUGIN(obj) \
  (G_TYPE_CHECK_INSTANCE_CAST((obj), advanced_media_player_plugin_get_type(), \
                               AdvancedMediaPlayerPlugin))

struct _AdvancedMediaPlayerPlugin {
  GObject parent_instance;
};

G_DEFINE_TYPE(AdvancedMediaPlayerPlugin, advanced_media_player_plugin, g_object_get_type())

// Called when a method call is received from Flutter.
static void advanced_media_player_plugin_handle_method_call(
    AdvancedMediaPlayerPlugin* self,
    FlMethodCall* method_call) {
  g_autoptr(FlMethodResponse) response = nullptr;

  const gchar* method = fl_method_call_get_name(method_call);

  if (strcmp(method, "initialize") == 0) {
    // TODO: Initialize media player with source
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(TRUE)));
  } else if (strcmp(method, "play") == 0) {
    // TODO: Start playback
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(TRUE)));
  } else if (strcmp(method, "pause") == 0) {
    // TODO: Pause playback
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(TRUE)));
  } else if (strcmp(method, "stop") == 0) {
    // TODO: Stop playback
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(TRUE)));
  } else if (strcmp(method, "seekTo") == 0) {
    // TODO: Seek to position
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(TRUE)));
  } else if (strcmp(method, "setPlaybackSpeed") == 0) {
    // TODO: Set playback speed
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(TRUE)));
  } else if (strcmp(method, "dispose") == 0) {
    // TODO: Dispose player resources
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(TRUE)));
  } else if (strcmp(method, "setQuality") == 0) {
    // TODO: Set video quality
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(TRUE)));
  } else if (strcmp(method, "getAvailableQualities") == 0) {
    // TODO: Get available qualities
    g_autoptr(FlValue) result = fl_value_new_list();
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(result));
  } else if (strcmp(method, "setSubtitle") == 0) {
    // TODO: Set subtitle track
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(TRUE)));
  } else if (strcmp(method, "getAvailableSubtitles") == 0) {
    // TODO: Get available subtitles
    g_autoptr(FlValue) result = fl_value_new_list();
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(result));
  } else {
    response = FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  }

  fl_method_call_respond(method_call, response, nullptr);
}

static void advanced_media_player_plugin_dispose(GObject* object) {
  G_OBJECT_CLASS(advanced_media_player_plugin_parent_class)->dispose(object);
}

static void advanced_media_player_plugin_class_init(AdvancedMediaPlayerPluginClass* klass) {
  G_OBJECT_CLASS(klass)->dispose = advanced_media_player_plugin_dispose;
}

static void advanced_media_player_plugin_init(AdvancedMediaPlayerPlugin* self) {}

static void method_call_cb(FlMethodChannel* channel, FlMethodCall* method_call,
                            gpointer user_data) {
  AdvancedMediaPlayerPlugin* plugin = ADVANCED_MEDIA_PLAYER_PLUGIN(user_data);
  advanced_media_player_plugin_handle_method_call(plugin, method_call);
}

void advanced_media_player_plugin_register_with_registrar(FlPluginRegistrar* registrar) {
  AdvancedMediaPlayerPlugin* plugin = ADVANCED_MEDIA_PLAYER_PLUGIN(
      g_object_new(advanced_media_player_plugin_get_type(), nullptr));

  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  g_autoptr(FlMethodChannel) channel =
      fl_method_channel_new(fl_plugin_registrar_get_messenger(registrar),
                            "advanced_media_player",
                            FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(channel, method_call_cb,
                                             g_object_ref(plugin),
                                             g_object_unref);

  g_object_unref(plugin);
}
