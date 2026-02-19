import Flutter
import UIKit
import AVFoundation
import AVKit

public class AdvancedMediaPlayerPlugin: NSObject, FlutterPlugin {
  private var methodChannel: FlutterMethodChannel?
  private var pipMethodChannel: FlutterMethodChannel?
  private var stateEventChannel: FlutterEventChannel?
  private var positionEventChannel: FlutterEventChannel?
  private var durationEventChannel: FlutterEventChannel?
  private var bufferEventChannel: FlutterEventChannel?
  private var errorEventChannel: FlutterEventChannel?
  private var pipStateEventChannel: FlutterEventChannel?
  
  private var player: AVPlayer?
  private var playerItem: AVPlayerItem?
  private var timeObserver: Any?
  private var playerLayer: AVPlayerLayer?
  private var pipController: AVPictureInPictureController?
  
  private var stateStreamHandler: EventStreamHandler?
  private var positionStreamHandler: EventStreamHandler?
  private var durationStreamHandler: EventStreamHandler?
  private var bufferStreamHandler: EventStreamHandler?
  private var errorStreamHandler: EventStreamHandler?
  private var pipStateStreamHandler: EventStreamHandler?
  
  // PiP configuration
  private var autoEnterOnBackground = false
  private var pauseOnExit = false
  private var isInPipMode = false

  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = AdvancedMediaPlayerPlugin()
    
    let methodChannel = FlutterMethodChannel(name: "advanced_media_player", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(instance, channel: methodChannel)
    instance.methodChannel = methodChannel
    
    let pipMethodChannel = FlutterMethodChannel(name: "advanced_media_player/pip", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(instance, channel: pipMethodChannel)
    instance.pipMethodChannel = pipMethodChannel

    instance.stateStreamHandler = EventStreamHandler()
    instance.stateEventChannel = FlutterEventChannel(name: "advanced_media_player/state", binaryMessenger: registrar.messenger())
    instance.stateEventChannel?.setStreamHandler(instance.stateStreamHandler)
    
    instance.positionStreamHandler = EventStreamHandler()
    instance.positionEventChannel = FlutterEventChannel(name: "advanced_media_player/position", binaryMessenger: registrar.messenger())
    instance.positionEventChannel?.setStreamHandler(instance.positionStreamHandler)
    
    instance.durationStreamHandler = EventStreamHandler()
    instance.durationEventChannel = FlutterEventChannel(name: "advanced_media_player/duration", binaryMessenger: registrar.messenger())
    instance.durationEventChannel?.setStreamHandler(instance.durationStreamHandler)
    
    instance.bufferStreamHandler = EventStreamHandler()
    instance.bufferEventChannel = FlutterEventChannel(name: "advanced_media_player/buffer", binaryMessenger: registrar.messenger())
    instance.bufferEventChannel?.setStreamHandler(instance.bufferStreamHandler)
    
    instance.errorStreamHandler = EventStreamHandler()
    instance.errorEventChannel = FlutterEventChannel(name: "advanced_media_player/error", binaryMessenger: registrar.messenger())
    instance.errorEventChannel?.setStreamHandler(instance.errorStreamHandler)
    
    instance.pipStateStreamHandler = EventStreamHandler()
    instance.pipStateEventChannel = FlutterEventChannel(name: "advanced_media_player/pip_state", binaryMessenger: registrar.messenger())
    instance.pipStateEventChannel?.setStreamHandler(instance.pipStateStreamHandler)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    // Handle PiP method calls
    if call.method.starts(with: "pip") || pipMethodChannel != nil {
      switch call.method {
      case "isSupported":
        isPipSupported(result: result)
        return
      case "enterPip":
        enterPip(result: result)
        return
      case "exitPip":
        exitPip(result: result)
        return
      case "configure":
        configurePip(call: call, result: result)
        return
      default:
        break
      }
    }
    
    // Handle regular method calls
    switch call.method {
    case "initialize":
      initialize(call: call, result: result)
    case "play":
      play(result: result)
    case "pause":
      pause(result: result)
    case "stop":
      stop(result: result)
    case "seekTo":
      seekTo(call: call, result: result)
    case "setPlaybackSpeed":
      setPlaybackSpeed(call: call, result: result)
    case "dispose":
      dispose(result: result)
    case "setQuality":
      setQuality(call: call, result: result)
    case "getAvailableQualities":
      getAvailableQualities(result: result)
    case "setSubtitle":
      result(nil)
    case "getAvailableSubtitles":
      result([])
    default:
      result(FlutterMethodNotImplemented)
    }
  }
  
  private func initialize(call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let args = call.arguments as? [String: Any],
          let uri = args["uri"] as? String else {
      result(FlutterError(code: "INVALID_ARGUMENT", message: "URI is required", details: nil))
      return
    }
    
    // Clean up existing player
    cleanupPlayer()
    
    guard let url = URL(string: uri) else {
      result(FlutterError(code: "INVALID_URI", message: "Invalid URI format", details: nil))
      return
    }
    
    // Get media type and headers
    let mediaType = args["type"] as? String
    let headers = args["headers"] as? [String: String]
    
    // Validate format support
    if !isSupportedFormat(url: url) {
      let errorEvent: [String: Any] = [
        "code": "unsupportedFormat",
        "message": "Media format not supported on iOS. Supported formats: MP4, M4V, MOV, HLS (m3u8), MP3, M4A, AAC",
        "details": "URL: \(uri)",
        "recoverable": false,
        "timestamp": Int64(Date().timeIntervalSince1970 * 1000)
      ]
      errorStreamHandler?.sendEvent(event: errorEvent)
      stateStreamHandler?.sendEvent(event: "error")
      result(FlutterError(code: "UNSUPPORTED_FORMAT", message: "Format not supported", details: nil))
      return
    }
    
    // Create player item based on media type
    if let headers = headers, !headers.isEmpty {
      // Create asset with custom headers
      let asset = AVURLAsset(url: url, options: ["AVURLAssetHTTPHeaderFieldsKey": headers])
      playerItem = AVPlayerItem(asset: asset)
    } else {
      playerItem = AVPlayerItem(url: url)
    }
    
    player = AVPlayer(playerItem: playerItem)
    
    // Configure player for optimal playback
    player?.automaticallyWaitsToMinimizeStalling = true
    
    // Enable audio session for background playback support
    do {
      try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
      try AVAudioSession.sharedInstance().setActive(true)
    } catch {
      print("Failed to configure audio session: \(error)")
    }
    
    // Observe player item status
    playerItem?.addObserver(self, forKeyPath: "status", options: [.new], context: nil)
    playerItem?.addObserver(self, forKeyPath: "loadedTimeRanges", options: [.new], context: nil)
    playerItem?.addObserver(self, forKeyPath: "playbackBufferEmpty", options: [.new], context: nil)
    playerItem?.addObserver(self, forKeyPath: "playbackLikelyToKeepUp", options: [.new], context: nil)
    
    // Observe player rate
    player?.addObserver(self, forKeyPath: "rate", options: [.new], context: nil)
    
    // Setup time observer for position updates
    let interval = CMTime(seconds: 0.2, preferredTimescale: CMTimeScale(NSEC_PER_SEC))
    timeObserver = player?.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
      self?.updatePosition(time: time)
    }
    
    // Observe playback end
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(playerDidFinishPlaying),
      name: .AVPlayerItemDidPlayToEndTime,
      object: playerItem
    )
    
    // Observe errors
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(playerItemFailedToPlay),
      name: .AVPlayerItemFailedToPlayToEndTime,
      object: playerItem
    )
    
    // Observe stalls
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(playerItemPlaybackStalled),
      name: .AVPlayerItemPlaybackStalled,
      object: playerItem
    )
    
    // Setup PiP controller
    setupPipController()
    
    stateStreamHandler?.sendEvent(event: "loading")
    result(nil)
  }
  
  /// Setup Picture-in-Picture controller
  private func setupPipController() {
    guard AVPictureInPictureController.isPictureInPictureSupported() else {
      return
    }
    
    // Create player layer if not exists
    if playerLayer == nil {
      playerLayer = AVPlayerLayer(player: player)
    }
    
    // Create PiP controller
    if let layer = playerLayer {
      pipController = AVPictureInPictureController(playerLayer: layer)
      pipController?.delegate = self
    }
  }
  
  /// Check if the media format is supported by AVPlayer on iOS
  /// Supported formats:
  /// - Video: MP4 (.mp4, .m4v), MOV (.mov), HLS (.m3u8)
  /// - Audio: MP3 (.mp3), AAC (.aac, .m4a)
  private func isSupportedFormat(url: URL) -> Bool {
    let pathExtension = url.pathExtension.lowercased()
    let urlString = url.absoluteString.lowercased()
    
    // Video formats supported by AVPlayer
    let supportedVideoFormats = ["mp4", "m4v", "mov", "m3u8"]
    
    // Audio formats supported by AVPlayer
    let supportedAudioFormats = ["mp3", "m4a", "aac"]
    
    // Check file extension
    if supportedVideoFormats.contains(pathExtension) || supportedAudioFormats.contains(pathExtension) {
      return true
    }
    
    // Check for HLS streams (may not have .m3u8 extension)
    if urlString.contains(".m3u8") || urlString.contains("/hls/") {
      return true
    }
    
    // For URLs without extensions, assume supported (will fail later if not)
    if pathExtension.isEmpty && (url.scheme == "http" || url.scheme == "https") {
      return true
    }
    
    // For local files without extension, assume supported
    if url.isFileURL && pathExtension.isEmpty {
      return true
    }
    
    return false
  }
  
  private func play(result: @escaping FlutterResult) {
    player?.play()
    result(nil)
  }
  
  private func pause(result: @escaping FlutterResult) {
    player?.pause()
    result(nil)
  }
  
  private func stop(result: @escaping FlutterResult) {
    player?.pause()
    player?.seek(to: .zero)
    result(nil)
  }
  
  private func seekTo(call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let args = call.arguments as? [String: Any],
          let positionMs = args["position"] as? Int64 else {
      result(FlutterError(code: "INVALID_ARGUMENT", message: "Position is required", details: nil))
      return
    }
    
    let time = CMTime(value: positionMs, timescale: 1000)
    player?.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero)
    result(nil)
  }
  
  private func setPlaybackSpeed(call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let args = call.arguments as? [String: Any],
          let speed = args["speed"] as? Double else {
      result(FlutterError(code: "INVALID_ARGUMENT", message: "Speed is required", details: nil))
      return
    }
    
    player?.rate = Float(speed)
    result(nil)
  }
  
  private func setQuality(call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let args = call.arguments as? [String: Any],
          let qualityId = args["qualityId"] as? String else {
      result(FlutterError(code: "INVALID_ARGUMENT", message: "Quality ID is required", details: nil))
      return
    }
    
    if qualityId == "auto" {
      playerItem?.preferredPeakBitRate = 0
    } else {
      // Parse quality and set preferred peak bitrate
      if let height = Int(qualityId.replacingOccurrences(of: "p", with: "")) {
        let bitrate = Double(height * height * 2)
        playerItem?.preferredPeakBitRate = bitrate
      }
    }
    
    result(nil)
  }
  
  private func getAvailableQualities(result: @escaping FlutterResult) {
    var qualities: [[String: Any]] = []
    
    // Add auto quality
    qualities.append([
      "id": "auto",
      "width": 0,
      "height": 0,
      "bitrate": 0,
      "label": "Auto"
    ])
    
    // Get available qualities from asset tracks
    if let asset = playerItem?.asset {
      for track in asset.tracks(withMediaType: .video) {
        if let formatDescriptions = track.formatDescriptions as? [CMFormatDescription] {
          for formatDescription in formatDescriptions {
            let dimensions = CMVideoFormatDescriptionGetDimensions(formatDescription)
            let height = Int(dimensions.height)
            let width = Int(dimensions.width)
            
            if height > 0 {
              qualities.append([
                "id": "\(height)p",
                "width": width,
                "height": height,
                "bitrate": Int(track.estimatedDataRate),
                "label": "\(height)p"
              ])
            }
          }
        }
      }
    }
    
    result(qualities)
  }
  
  private func dispose(result: @escaping FlutterResult) {
    cleanupPlayer()
    result(nil)
  }
  
  private func isPipSupported(result: @escaping FlutterResult) {
    result(AVPictureInPictureController.isPictureInPictureSupported())
  }
  
  private func enterPip(result: @escaping FlutterResult) {
    guard AVPictureInPictureController.isPictureInPictureSupported() else {
      result(FlutterError(code: "NOT_SUPPORTED", message: "PiP not supported on this device", details: nil))
      return
    }
    
    guard let pip = pipController else {
      result(FlutterError(code: "NOT_INITIALIZED", message: "PiP controller not initialized", details: nil))
      return
    }
    
    if pip.isPictureInPictureActive {
      result(true)
      return
    }
    
    pip.startPictureInPicture()
    result(true)
  }
  
  private func exitPip(result: @escaping FlutterResult) {
    guard let pip = pipController else {
      result(false)
      return
    }
    
    if !pip.isPictureInPictureActive {
      result(true)
      return
    }
    
    pip.stopPictureInPicture()
    result(true)
  }
  
  private func configurePip(call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let args = call.arguments as? [String: Any] else {
      result(FlutterError(code: "INVALID_ARGUMENT", message: "Invalid arguments", details: nil))
      return
    }
    
    if let autoEnter = args["autoEnterOnBackground"] as? Bool {
      autoEnterOnBackground = autoEnter
    }
    
    if let pauseExit = args["pauseOnExit"] as? Bool {
      pauseOnExit = pauseExit
    }
    
    result(nil)
  }
  
  private func cleanupPlayer() {
    if let observer = timeObserver {
      player?.removeTimeObserver(observer)
      timeObserver = nil
    }
    
    // Remove observers safely
    if playerItem != nil {
      playerItem?.removeObserver(self, forKeyPath: "status")
      playerItem?.removeObserver(self, forKeyPath: "loadedTimeRanges")
      playerItem?.removeObserver(self, forKeyPath: "playbackBufferEmpty")
      playerItem?.removeObserver(self, forKeyPath: "playbackLikelyToKeepUp")
    }
    
    if player != nil {
      player?.removeObserver(self, forKeyPath: "rate")
    }
    
    NotificationCenter.default.removeObserver(self)
    
    player?.pause()
    player = nil
    playerItem = nil
    playerLayer = nil
    pipController = nil
  }
  
  public override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
    if keyPath == "status" {
      if let item = object as? AVPlayerItem {
        switch item.status {
        case .readyToPlay:
          stateStreamHandler?.sendEvent(event: "ready")
          if let duration = playerItem?.duration, duration.isValid {
            let durationMs = Int64(CMTimeGetSeconds(duration) * 1000)
            durationStreamHandler?.sendEvent(event: durationMs)
          }
        case .failed:
          stateStreamHandler?.sendEvent(event: "error")
          if let error = item.error {
            sendError(error: error)
          }
        default:
          break
        }
      }
    } else if keyPath == "loadedTimeRanges" {
      updateBufferState()
    } else if keyPath == "playbackBufferEmpty" {
      if let item = playerItem, item.isPlaybackBufferEmpty {
        stateStreamHandler?.sendEvent(event: "buffering")
      }
    } else if keyPath == "playbackLikelyToKeepUp" {
      if let item = playerItem, item.isPlaybackLikelyToKeepUp {
        // Resume playing state if player was playing before buffering
        if let rate = player?.rate, rate > 0 {
          stateStreamHandler?.sendEvent(event: "playing")
        }
      }
    } else if keyPath == "rate" {
      if let rate = player?.rate {
        if rate > 0 {
          stateStreamHandler?.sendEvent(event: "playing")
        } else {
          if let item = playerItem, item.currentTime() >= item.duration {
            stateStreamHandler?.sendEvent(event: "completed")
          } else {
            stateStreamHandler?.sendEvent(event: "paused")
          }
        }
      }
    }
  }
  
  private func updatePosition(time: CMTime) {
    let positionMs = Int64(CMTimeGetSeconds(time) * 1000)
    positionStreamHandler?.sendEvent(event: positionMs)
    updateBufferState()
  }
  
  private func updateBufferState() {
    guard let item = playerItem else { return }
    
    let bufferedMs: Int64
    let percentage: Double
    
    if let timeRange = item.loadedTimeRanges.first?.timeRangeValue {
      let bufferedTime = CMTimeGetSeconds(timeRange.start) + CMTimeGetSeconds(timeRange.duration)
      bufferedMs = Int64(bufferedTime * 1000)
      
      if item.duration.isValid {
        let totalDuration = CMTimeGetSeconds(item.duration)
        percentage = totalDuration > 0 ? (bufferedTime / totalDuration) * 100.0 : 0.0
      } else {
        percentage = 0.0
      }
    } else {
      bufferedMs = 0
      percentage = 0.0
    }
    
    let isBuffering = !item.isPlaybackLikelyToKeepUp
    
    bufferStreamHandler?.sendEvent(event: [
      "bufferedMs": bufferedMs,
      "percentage": percentage,
      "isBuffering": isBuffering
    ])
  }
  
  @objc private func playerDidFinishPlaying() {
    stateStreamHandler?.sendEvent(event: "completed")
  }
  
  @objc private func playerItemFailedToPlay(notification: Notification) {
    if let error = notification.userInfo?[AVPlayerItemFailedToPlayToEndTimeErrorKey] as? Error {
      sendError(error: error)
    }
  }
  
  @objc private func playerItemPlaybackStalled() {
    stateStreamHandler?.sendEvent(event: "buffering")
  }
  
  private func sendError(error: Error) {
    let nsError = error as NSError
    let errorCode: String
    let isRecoverable: Bool
    var technicalDetails: String? = nil
    
    // Map error codes to PlayerError codes
    switch nsError.domain {
    case NSURLErrorDomain:
      switch nsError.code {
      case NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost, NSURLErrorTimedOut:
        errorCode = "networkError"
        isRecoverable = true
        technicalDetails = "Network connectivity issue: \(nsError.code)"
      case NSURLErrorFileDoesNotExist, NSURLErrorBadURL:
        errorCode = "sourceNotFound"
        isRecoverable = false
        technicalDetails = "Invalid or missing media source"
      case NSURLErrorCannotDecodeContentData, NSURLErrorCannotDecodeRawData:
        errorCode = "decodingError"
        isRecoverable = false
        technicalDetails = "Content decoding failed"
      default:
        errorCode = "networkError"
        isRecoverable = true
        technicalDetails = "URL error code: \(nsError.code)"
      }
    case AVFoundationErrorDomain:
      switch nsError.code {
      case AVError.fileFormatNotRecognized.rawValue, AVError.unsupportedOutputSettings.rawValue:
        errorCode = "unsupportedFormat"
        isRecoverable = false
        technicalDetails = "Media format not supported on iOS"
      case AVError.decodeFailed.rawValue, AVError.invalidSourceMedia.rawValue:
        errorCode = "decodingError"
        isRecoverable = false
        technicalDetails = "Media decoding error"
      case AVError.contentIsNotAuthorized.rawValue, AVError.applicationIsNotAuthorized.rawValue:
        errorCode = "drmError"
        isRecoverable = false
        technicalDetails = "DRM authorization failed"
      case AVError.noDataCaptured.rawValue, AVError.sessionNotRunning.rawValue:
        errorCode = "unknown"
        isRecoverable = true
        technicalDetails = "Playback session error"
      default:
        errorCode = "unknown"
        isRecoverable = false
        technicalDetails = "AVFoundation error code: \(nsError.code)"
      }
    default:
      errorCode = "unknown"
      isRecoverable = false
      technicalDetails = "Error domain: \(nsError.domain), code: \(nsError.code)"
    }
    
    errorStreamHandler?.sendEvent(event: [
      "code": errorCode,
      "message": error.localizedDescription,
      "details": technicalDetails ?? "",
      "recoverable": isRecoverable,
      "timestamp": Int64(Date().timeIntervalSince1970 * 1000)
    ])
  }
  
  class EventStreamHandler: NSObject, FlutterStreamHandler {
    private var eventSink: FlutterEventSink?
    
    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
      self.eventSink = events
      return nil
    }
    
    func onCancel(withArguments arguments: Any?) -> FlutterError? {
      self.eventSink = nil
      return nil
    }
    
    func sendEvent(event: Any) {
      DispatchQueue.main.async {
        self.eventSink?(event)
      }
    }
  }
}


// MARK: - AVPictureInPictureControllerDelegate
extension AdvancedMediaPlayerPlugin: AVPictureInPictureControllerDelegate {
  public func pictureInPictureControllerWillStartPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
    isInPipMode = true
    pipStateStreamHandler?.sendEvent(event: "active")
  }
  
  public func pictureInPictureControllerDidStartPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
    // PiP started successfully
  }
  
  public func pictureInPictureController(_ pictureInPictureController: AVPictureInPictureController, failedToStartPictureInPictureWithError error: Error) {
    isInPipMode = false
    pipStateStreamHandler?.sendEvent(event: "inactive")
    print("Failed to start PiP: \(error.localizedDescription)")
  }
  
  public func pictureInPictureControllerWillStopPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
    isInPipMode = false
    pipStateStreamHandler?.sendEvent(event: "inactive")
    
    // Pause if configured
    if pauseOnExit {
      player?.pause()
    }
  }
  
  public func pictureInPictureControllerDidStopPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
    // PiP stopped successfully
  }
  
  public func pictureInPictureController(_ pictureInPictureController: AVPictureInPictureController, restoreUserInterfaceForPictureInPictureStopWithCompletionHandler completionHandler: @escaping (Bool) -> Void) {
    // Restore UI when returning from PiP
    completionHandler(true)
  }
}
