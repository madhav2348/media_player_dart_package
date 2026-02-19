import 'dart:html' as html;
import 'dart:js' as js;

/// Helper class for HLS.js integration on web platform
class HlsSupport {
  static bool _hlsJsChecked = false;
  static bool _hlsJsAvailable = false;

  /// Check if HLS.js library is available
  static bool isHlsJsAvailable() {
    if (!_hlsJsChecked) {
      _hlsJsChecked = true;
      try {
        _hlsJsAvailable = js.context.hasProperty('Hls');
      } catch (e) {
        _hlsJsAvailable = false;
      }
    }
    return _hlsJsAvailable;
  }

  /// Check if HLS is natively supported by the browser
  static bool isHlsNativelySupported(html.VideoElement video) {
    return video.canPlayType('application/vnd.apple.mpegurl') != '' ||
           video.canPlayType('audio/mpegurl') != '';
  }

  /// Check if the URL is an HLS stream
  static bool isHlsUrl(String url) {
    final lowerUrl = url.toLowerCase();
    return lowerUrl.endsWith('.m3u8') || 
           lowerUrl.contains('.m3u8?') ||
           lowerUrl.contains('m3u8');
  }

  /// Check if the URL is a DASH stream
  static bool isDashUrl(String url) {
    final lowerUrl = url.toLowerCase();
    return lowerUrl.endsWith('.mpd') || 
           lowerUrl.contains('.mpd?') ||
           lowerUrl.contains('dash');
  }

  /// Attach HLS.js to a video element
  static dynamic attachHls(html.VideoElement video, String url, {
    Function(int)? onQualityChange,
  }) {
    if (!isHlsJsAvailable()) {
      throw UnsupportedError('HLS.js library not loaded');
    }

    try {
      // Create Hls instance
      final hls = js.JsObject(js.context['Hls']);
      
      // Attach to video element
      hls.callMethod('attachMedia', [video]);
      
      // Load source
      hls.callMethod('loadSource', [url]);
      
      // Setup quality change event listener if callback provided
      if (onQualityChange != null) {
        hls.callMethod('on', [
          js.context['Hls']['Events']['LEVEL_SWITCHED'],
          js.allowInterop((event, data) {
            try {
              final level = data['level'];
              if (level != null) {
                onQualityChange(level as int);
              }
            } catch (e) {
              print('Error in quality change callback: $e');
            }
          }),
        ]);
      }
      
      return hls;
    } catch (e) {
      throw Exception('Failed to initialize HLS.js: $e');
    }
  }

  /// Destroy HLS.js instance
  static void destroyHls(dynamic hls) {
    if (hls != null) {
      try {
        (hls as js.JsObject).callMethod('destroy');
      } catch (e) {
        print('Error destroying HLS instance: $e');
      }
    }
  }

  /// Get available quality levels from HLS.js
  static List<Map<String, dynamic>> getHlsQualities(dynamic hls) {
    if (hls == null) return [];

    try {
      final jsHls = hls as js.JsObject;
      final levels = jsHls['levels'];
      
      if (levels == null) return [];

      final levelsList = levels as List;
      final qualities = <Map<String, dynamic>>[];

      for (var i = 0; i < levelsList.length; i++) {
        final level = levelsList[i];
        if (level != null) {
          qualities.add({
            'id': i.toString(),
            'width': level['width'] ?? 0,
            'height': level['height'] ?? 0,
            'bitrate': level['bitrate'] ?? 0,
            'label': '${level['height'] ?? '?'}p',
          });
        }
      }

      return qualities;
    } catch (e) {
      print('Error getting HLS qualities: $e');
      return [];
    }
  }

  /// Set HLS quality level
  static void setHlsQuality(dynamic hls, int levelIndex) {
    if (hls == null) return;

    try {
      final jsHls = hls as js.JsObject;
      jsHls['currentLevel'] = levelIndex;
    } catch (e) {
      print('Error setting HLS quality: $e');
    }
  }

  /// Enable auto quality for HLS
  static void enableHlsAutoQuality(dynamic hls) {
    if (hls == null) return;

    try {
      final jsHls = hls as js.JsObject;
      jsHls['currentLevel'] = -1; // -1 means auto
    } catch (e) {
      print('Error enabling HLS auto quality: $e');
    }
  }
}
