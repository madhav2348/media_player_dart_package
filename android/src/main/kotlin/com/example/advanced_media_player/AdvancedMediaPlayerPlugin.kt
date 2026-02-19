package com.example.advanced_media_player

import android.app.Activity
import android.app.PictureInPictureParams
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Rational
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.common.PlaybackException
import androidx.media3.common.Tracks
import androidx.media3.common.C
import androidx.media3.common.MimeTypes
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.trackselection.DefaultTrackSelector
import androidx.media3.exoplayer.source.DefaultMediaSourceFactory
import androidx.media3.datasource.DefaultDataSource
import androidx.media3.exoplayer.dash.DashMediaSource
import androidx.media3.exoplayer.hls.HlsMediaSource
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

/** AdvancedMediaPlayerPlugin */
class AdvancedMediaPlayerPlugin: FlutterPlugin, MethodCallHandler, ActivityAware {
  private lateinit var methodChannel : MethodChannel
  private lateinit var pipMethodChannel: MethodChannel
  private lateinit var stateEventChannel: EventChannel
  private lateinit var positionEventChannel: EventChannel
  private lateinit var durationEventChannel: EventChannel
  private lateinit var bufferEventChannel: EventChannel
  private lateinit var errorEventChannel: EventChannel
  private lateinit var pipStateEventChannel: EventChannel
  
  private var exoPlayer: ExoPlayer? = null
  private var trackSelector: DefaultTrackSelector? = null
  private lateinit var context: Context
  private var activity: Activity? = null
  private val handler = Handler(Looper.getMainLooper())
  
  private var stateStreamHandler: EventStreamHandler? = null
  private var positionStreamHandler: EventStreamHandler? = null
  private var durationStreamHandler: EventStreamHandler? = null
  private var bufferStreamHandler: EventStreamHandler? = null
  private var errorStreamHandler: EventStreamHandler? = null
  private var pipStateStreamHandler: EventStreamHandler? = null
  
  // PiP configuration
  private var autoEnterOnBackground = false
  private var pauseOnExit = false
  private var isInPipMode = false

  override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
    context = flutterPluginBinding.applicationContext
    
    methodChannel = MethodChannel(flutterPluginBinding.binaryMessenger, "advanced_media_player")
    methodChannel.setMethodCallHandler(this)
    
    pipMethodChannel = MethodChannel(flutterPluginBinding.binaryMessenger, "advanced_media_player/pip")
    pipMethodChannel.setMethodCallHandler { call, result ->
      handlePipMethodCall(call, result)
    }

    stateStreamHandler = EventStreamHandler()
    stateEventChannel = EventChannel(flutterPluginBinding.binaryMessenger, "advanced_media_player/state")
    stateEventChannel.setStreamHandler(stateStreamHandler)
    
    positionStreamHandler = EventStreamHandler()
    positionEventChannel = EventChannel(flutterPluginBinding.binaryMessenger, "advanced_media_player/position")
    positionEventChannel.setStreamHandler(positionStreamHandler)
    
    durationStreamHandler = EventStreamHandler()
    durationEventChannel = EventChannel(flutterPluginBinding.binaryMessenger, "advanced_media_player/duration")
    durationEventChannel.setStreamHandler(durationStreamHandler)
    
    bufferStreamHandler = EventStreamHandler()
    bufferEventChannel = EventChannel(flutterPluginBinding.binaryMessenger, "advanced_media_player/buffer")
    bufferEventChannel.setStreamHandler(bufferStreamHandler)
    
    errorStreamHandler = EventStreamHandler()
    errorEventChannel = EventChannel(flutterPluginBinding.binaryMessenger, "advanced_media_player/error")
    errorEventChannel.setStreamHandler(errorStreamHandler)
    
    pipStateStreamHandler = EventStreamHandler()
    pipStateEventChannel = EventChannel(flutterPluginBinding.binaryMessenger, "advanced_media_player/pip_state")
    pipStateEventChannel.setStreamHandler(pipStateStreamHandler)
  }

  override fun onMethodCall(call: MethodCall, result: Result) {
    when (call.method) {
      "initialize" -> initialize(call, result)
      "play" -> play(result)
      "pause" -> pause(result)
      "stop" -> stop(result)
      "seekTo" -> seekTo(call, result)
      "setPlaybackSpeed" -> setPlaybackSpeed(call, result)
      "dispose" -> dispose(result)
      "setQuality" -> setQuality(call, result)
      "getAvailableQualities" -> getAvailableQualities(result)
      "setSubtitle" -> {
        // TODO: Set subtitle track (will be implemented later)
        result.success(null)
      }
      "getAvailableSubtitles" -> {
        // TODO: Get available subtitles (will be implemented later)
        result.success(emptyList<Map<String, Any>>())
      }
      else -> {
        result.notImplemented()
      }
    }
  }
  
  private fun initialize(call: MethodCall, result: Result) {
    try {
      val uri = call.argument<String>("uri")
      if (uri == null) {
        result.error("INVALID_ARGUMENT", "URI is required", null)
        return
      }
      
      // Release existing player if any
      exoPlayer?.release()
      
      // Create track selector for quality management
      trackSelector = DefaultTrackSelector(context)
      
      // Create data source factory for network and local sources
      val dataSourceFactory = DefaultDataSource.Factory(context)
      
      // Create media source factory with support for all formats
      val mediaSourceFactory = DefaultMediaSourceFactory(context)
        .setDataSourceFactory(dataSourceFactory)
      
      // Create ExoPlayer instance with track selector and media source factory
      exoPlayer = ExoPlayer.Builder(context)
        .setTrackSelector(trackSelector!!)
        .setMediaSourceFactory(mediaSourceFactory)
        .build()
      
      // Set up player listener
      exoPlayer?.addListener(object : Player.Listener {
        override fun onPlaybackStateChanged(playbackState: Int) {
          val state = mapExoPlayerStateToPlayerState(playbackState)
          stateStreamHandler?.sendEvent(state)
        }
        
        override fun onPlayerError(error: PlaybackException) {
          val errorMap = mapExoPlayerErrorToPlayerError(error)
          errorStreamHandler?.sendEvent(errorMap)
        }
        
        override fun onIsPlayingChanged(isPlaying: Boolean) {
          if (isPlaying) {
            startPositionUpdates()
          } else {
            stopPositionUpdates()
          }
        }
      })
      
      // Create media item with format detection
      val mediaItemBuilder = MediaItem.Builder().setUri(uri)
      
      // Detect and set MIME type based on URI extension or content type
      val mimeType = detectMimeType(uri)
      if (mimeType != null) {
        mediaItemBuilder.setMimeType(mimeType)
      }
      
      val mediaItem = mediaItemBuilder.build()
      exoPlayer?.setMediaItem(mediaItem)
      exoPlayer?.prepare()
      
      // Send initial state
      stateStreamHandler?.sendEvent("loading")
      
      result.success(null)
    } catch (e: Exception) {
      result.error("INITIALIZATION_ERROR", e.message, null)
    }
  }
  
  private fun detectMimeType(uri: String): String? {
    val lowerUri = uri.lowercase()
    return when {
      // Video formats
      lowerUri.endsWith(".mp4") || lowerUri.contains(".mp4?") -> MimeTypes.VIDEO_MP4
      lowerUri.endsWith(".m3u8") || lowerUri.contains(".m3u8?") || lowerUri.contains("/hls/") -> MimeTypes.APPLICATION_M3U8
      lowerUri.endsWith(".mpd") || lowerUri.contains(".mpd?") || lowerUri.contains("/dash/") -> MimeTypes.APPLICATION_MPD
      lowerUri.endsWith(".webm") || lowerUri.contains(".webm?") -> MimeTypes.VIDEO_WEBM
      lowerUri.endsWith(".mkv") || lowerUri.contains(".mkv?") -> MimeTypes.VIDEO_MATROSKA
      
      // Audio formats
      lowerUri.endsWith(".mp3") || lowerUri.contains(".mp3?") -> MimeTypes.AUDIO_MPEG
      lowerUri.endsWith(".aac") || lowerUri.contains(".aac?") -> MimeTypes.AUDIO_AAC
      lowerUri.endsWith(".m4a") || lowerUri.contains(".m4a?") -> MimeTypes.AUDIO_AAC
      lowerUri.endsWith(".ogg") || lowerUri.contains(".ogg?") -> MimeTypes.AUDIO_OGG
      lowerUri.endsWith(".flac") || lowerUri.contains(".flac?") -> MimeTypes.AUDIO_FLAC
      lowerUri.endsWith(".wav") || lowerUri.contains(".wav?") -> MimeTypes.AUDIO_WAV
      
      else -> null // Let ExoPlayer auto-detect
    }
  }
  
  private fun play(result: Result) {
    try {
      exoPlayer?.play()
      result.success(null)
    } catch (e: Exception) {
      result.error("PLAYBACK_ERROR", e.message, null)
    }
  }
  
  private fun pause(result: Result) {
    try {
      exoPlayer?.pause()
      result.success(null)
    } catch (e: Exception) {
      result.error("PLAYBACK_ERROR", e.message, null)
    }
  }
  
  private fun stop(result: Result) {
    try {
      exoPlayer?.stop()
      result.success(null)
    } catch (e: Exception) {
      result.error("PLAYBACK_ERROR", e.message, null)
    }
  }
  
  private fun seekTo(call: MethodCall, result: Result) {
    try {
      val positionMs = call.argument<Long>("position")
      if (positionMs == null) {
        result.error("INVALID_ARGUMENT", "Position is required", null)
        return
      }
      
      exoPlayer?.seekTo(positionMs)
      result.success(null)
    } catch (e: Exception) {
      result.error("SEEK_ERROR", e.message, null)
    }
  }
  
  private fun setPlaybackSpeed(call: MethodCall, result: Result) {
    try {
      val speed = call.argument<Double>("speed")
      if (speed == null) {
        result.error("INVALID_ARGUMENT", "Speed is required", null)
        return
      }
      
      exoPlayer?.setPlaybackSpeed(speed.toFloat())
      result.success(null)
    } catch (e: Exception) {
      result.error("PLAYBACK_ERROR", e.message, null)
    }
  }
  
  private fun dispose(result: Result) {
    try {
      stopPositionUpdates()
      exoPlayer?.release()
      exoPlayer = null
      result.success(null)
    } catch (e: Exception) {
      result.error("DISPOSE_ERROR", e.message, null)
    }
  }
  
  private fun mapExoPlayerStateToPlayerState(playbackState: Int): String {
    return when (playbackState) {
      Player.STATE_IDLE -> "idle"
      Player.STATE_BUFFERING -> "buffering"
      Player.STATE_READY -> if (exoPlayer?.isPlaying == true) "playing" else "paused"
      Player.STATE_ENDED -> "completed"
      else -> "idle"
    }
  }
  
  private fun mapExoPlayerErrorToPlayerError(error: PlaybackException): Map<String, Any> {
    val errorCode = when (error.errorCode) {
      PlaybackException.ERROR_CODE_IO_NETWORK_CONNECTION_FAILED,
      PlaybackException.ERROR_CODE_IO_NETWORK_CONNECTION_TIMEOUT -> "networkError"
      PlaybackException.ERROR_CODE_IO_FILE_NOT_FOUND,
      PlaybackException.ERROR_CODE_IO_BAD_HTTP_STATUS -> "sourceNotFound"
      PlaybackException.ERROR_CODE_DECODING_FAILED,
      PlaybackException.ERROR_CODE_DECODER_INIT_FAILED -> "decodingError"
      PlaybackException.ERROR_CODE_DRM_LICENSE_ACQUISITION_FAILED,
      PlaybackException.ERROR_CODE_DRM_PROVISIONING_FAILED -> "drmError"
      PlaybackException.ERROR_CODE_PARSING_CONTAINER_UNSUPPORTED,
      PlaybackException.ERROR_CODE_PARSING_MANIFEST_UNSUPPORTED -> "unsupportedFormat"
      else -> "unknown"
    }
    
    return mapOf(
      "code" to errorCode,
      "message" to (error.message ?: "Unknown error"),
      "timestamp" to System.currentTimeMillis()
    )
  }
  
  private var positionUpdateRunnable: Runnable? = null
  
  private fun startPositionUpdates() {
    stopPositionUpdates()
    
    positionUpdateRunnable = object : Runnable {
      override fun run() {
        exoPlayer?.let { player ->
          val position = player.currentPosition
          val duration = player.duration
          
          positionStreamHandler?.sendEvent(position)
          
          if (duration > 0) {
            durationStreamHandler?.sendEvent(duration)
          }
          
          val bufferedPosition = player.bufferedPosition
          val bufferedPercentage = if (duration > 0) {
            (bufferedPosition.toDouble() / duration.toDouble() * 100.0)
          } else {
            0.0
          }
          
          bufferStreamHandler?.sendEvent(mapOf(
            "bufferedMs" to bufferedPosition,
            "percentage" to bufferedPercentage,
            "isBuffering" to (player.playbackState == Player.STATE_BUFFERING)
          ))
        }
        
        handler.postDelayed(this, 200) // Update every 200ms
      }
    }
    
    handler.post(positionUpdateRunnable!!)
  }
  
  private fun stopPositionUpdates() {
    positionUpdateRunnable?.let {
      handler.removeCallbacks(it)
      positionUpdateRunnable = null
    }
  }
  
  private fun setQuality(call: MethodCall, result: Result) {
    try {
      val qualityId = call.argument<String>("qualityId")
      if (qualityId == null) {
        result.error("INVALID_ARGUMENT", "Quality ID is required", null)
        return
      }
      
      trackSelector?.let { selector ->
        val parametersBuilder = selector.parameters.buildUpon()
        
        if (qualityId == "auto") {
          // Enable adaptive quality
          parametersBuilder.clearVideoSizeConstraints()
          parametersBuilder.setMaxVideoSize(Int.MAX_VALUE, Int.MAX_VALUE)
        } else {
          // Parse quality (e.g., "1080p" -> 1080)
          val height = qualityId.replace("p", "").toIntOrNull()
          if (height != null) {
            parametersBuilder.setMaxVideoSize(Int.MAX_VALUE, height)
            parametersBuilder.setMinVideoSize(0, height)
          }
        }
        
        selector.parameters = parametersBuilder.build()
      }
      
      result.success(null)
    } catch (e: Exception) {
      result.error("QUALITY_ERROR", e.message, null)
    }
  }
  
  private fun getAvailableQualities(result: Result) {
    try {
      val qualities = mutableListOf<Map<String, Any>>()
      
      exoPlayer?.currentTracks?.let { tracks ->
        for (group in tracks.groups) {
          if (group.type == C.TRACK_TYPE_VIDEO) {
            for (i in 0 until group.length) {
              val format = group.getTrackFormat(i)
              if (format.height > 0) {
                qualities.add(mapOf(
                  "id" to "${format.height}p",
                  "width" to format.width,
                  "height" to format.height,
                  "bitrate" to format.bitrate,
                  "label" to "${format.height}p"
                ))
              }
            }
          }
        }
      }
      
      // Add auto quality option
      qualities.add(0, mapOf(
        "id" to "auto",
        "width" to 0,
        "height" to 0,
        "bitrate" to 0,
        "label" to "Auto"
      ))
      
      result.success(qualities)
    } catch (e: Exception) {
      result.error("QUALITY_ERROR", e.message, null)
    }
  }

  override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    methodChannel.setMethodCallHandler(null)
    pipMethodChannel.setMethodCallHandler(null)
    stopPositionUpdates()
    exoPlayer?.release()
    exoPlayer = null
  }
  
  override fun onAttachedToActivity(binding: ActivityPluginBinding) {
    activity = binding.activity
  }
  
  override fun onDetachedFromActivityForConfigChanges() {
    activity = null
  }
  
  override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
    activity = binding.activity
  }
  
  override fun onDetachedFromActivity() {
    activity = null
  }
  
  private fun handlePipMethodCall(call: MethodCall, result: Result) {
    when (call.method) {
      "isSupported" -> isPipSupported(result)
      "enterPip" -> enterPip(result)
      "exitPip" -> exitPip(result)
      "configure" -> configurePip(call, result)
      else -> result.notImplemented()
    }
  }
  
  private fun isPipSupported(result: Result) {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      val hasPipFeature = context.packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)
      result.success(hasPipFeature)
    } else {
      result.success(false)
    }
  }
  
  private fun enterPip(result: Result) {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      activity?.let { act ->
        try {
          val params = PictureInPictureParams.Builder()
            .setAspectRatio(Rational(16, 9))
            .build()
          
          val entered = act.enterPictureInPictureMode(params)
          if (entered) {
            isInPipMode = true
            pipStateStreamHandler?.sendEvent("active")
          }
          result.success(entered)
        } catch (e: Exception) {
          result.error("PIP_ERROR", "Failed to enter PiP: ${e.message}", null)
        }
      } ?: result.error("NO_ACTIVITY", "Activity not available", null)
    } else {
      result.error("NOT_SUPPORTED", "PiP requires Android O or higher", null)
    }
  }
  
  private fun exitPip(result: Result) {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      activity?.let { act ->
        try {
          if (isInPipMode) {
            // Exit PiP by moving task to front
            act.moveTaskToFront(act.taskId, 0)
            isInPipMode = false
            pipStateStreamHandler?.sendEvent("inactive")
            
            // Pause if configured
            if (pauseOnExit) {
              exoPlayer?.pause()
            }
          }
          result.success(true)
        } catch (e: Exception) {
          result.error("PIP_ERROR", "Failed to exit PiP: ${e.message}", null)
        }
      } ?: result.error("NO_ACTIVITY", "Activity not available", null)
    } else {
      result.success(false)
    }
  }
  
  private fun configurePip(call: MethodCall, result: Result) {
    try {
      autoEnterOnBackground = call.argument<Boolean>("autoEnterOnBackground") ?: autoEnterOnBackground
      pauseOnExit = call.argument<Boolean>("pauseOnExit") ?: pauseOnExit
      result.success(null)
    } catch (e: Exception) {
      result.error("CONFIG_ERROR", "Failed to configure PiP: ${e.message}", null)
    }
  }
  
  class EventStreamHandler : EventChannel.StreamHandler {
    private var eventSink: EventChannel.EventSink? = null
    
    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
      eventSink = events
    }
    
    override fun onCancel(arguments: Any?) {
      eventSink = null
    }
    
    fun sendEvent(event: Any) {
      Handler(Looper.getMainLooper()).post {
        eventSink?.success(event)
      }
    }
  }
}
