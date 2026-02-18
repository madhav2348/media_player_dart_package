import Cocoa
import FlutterMacOS
import AVFoundation

public class AdvancedMediaPlayerPlugin: NSObject, FlutterPlugin {
  private var player: AVPlayer?
  private var playerItem: AVPlayerItem?
  private var timeObserver: Any?
  
  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "advanced_media_player", binaryMessenger: registrar.messenger)
    let instance = AdvancedMediaPlayerPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "initialize":
      handleInitialize(call, result: result)
    case "play":
      handlePlay(result: result)
    case "pause":
      handlePause(result: result)
    case "stop":
      handleStop(result: result)
    case "seekTo":
      handleSeekTo(call, result: result)
    case "setPlaybackSpeed":
      handleSetPlaybackSpeed(call, result: result)
    case "dispose":
      handleDispose(result: result)
    case "setQuality":
      handleSetQuality(call, result: result)
    case "getAvailableQualities":
      handleGetAvailableQualities(result: result)
    case "setSubtitle":
      handleSetSubtitle(call, result: result)
    case "getAvailableSubtitles":
      handleGetAvailableSubtitles(result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }
  
  private func handleInitialize(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let args = call.arguments as? [String: Any],
          let uri = args["uri"] as? String else {
      result(FlutterError(code: "INVALID_ARGS", message: "Missing uri parameter", details: nil))
      return
    }
    
    guard let url = URL(string: uri) else {
      result(FlutterError(code: "INVALID_URL", message: "Invalid URL format", details: nil))
      return
    }
    
    // Create player item and player
    playerItem = AVPlayerItem(url: url)
    player = AVPlayer(playerItem: playerItem)
    
    // TODO: Set up observers for state, position, duration, buffer, and errors
    // TODO: Emit state changes through event channels
    
    result(true)
  }
  
  private func handlePlay(result: @escaping FlutterResult) {
    guard let player = player else {
      result(FlutterError(code: "NOT_INITIALIZED", message: "Player not initialized", details: nil))
      return
    }
    
    player.play()
    result(true)
  }
  
  private func handlePause(result: @escaping FlutterResult) {
    guard let player = player else {
      result(FlutterError(code: "NOT_INITIALIZED", message: "Player not initialized", details: nil))
      return
    }
    
    player.pause()
    result(true)
  }
  
  private func handleStop(result: @escaping FlutterResult) {
    guard let player = player else {
      result(FlutterError(code: "NOT_INITIALIZED", message: "Player not initialized", details: nil))
      return
    }
    
    player.pause()
    player.seek(to: .zero)
    result(true)
  }
  
  private func handleSeekTo(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let player = player else {
      result(FlutterError(code: "NOT_INITIALIZED", message: "Player not initialized", details: nil))
      return
    }
    
    guard let args = call.arguments as? [String: Any],
          let position = args["position"] as? Int else {
      result(FlutterError(code: "INVALID_ARGS", message: "Missing position parameter", details: nil))
      return
    }
    
    let time = CMTime(value: Int64(position), timescale: 1000)
    player.seek(to: time) { finished in
      result(finished)
    }
  }
  
  private func handleSetPlaybackSpeed(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let player = player else {
      result(FlutterError(code: "NOT_INITIALIZED", message: "Player not initialized", details: nil))
      return
    }
    
    guard let args = call.arguments as? [String: Any],
          let speed = args["speed"] as? Double else {
      result(FlutterError(code: "INVALID_ARGS", message: "Missing speed parameter", details: nil))
      return
    }
    
    player.rate = Float(speed)
    result(true)
  }
  
  private func handleDispose(result: @escaping FlutterResult) {
    if let observer = timeObserver {
      player?.removeTimeObserver(observer)
      timeObserver = nil
    }
    
    player?.pause()
    player = nil
    playerItem = nil
    
    result(true)
  }
  
  private func handleSetQuality(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    // TODO: Implement quality switching for HLS streams
    result(true)
  }
  
  private func handleGetAvailableQualities(result: @escaping FlutterResult) {
    // TODO: Get available quality levels from HLS stream
    result([])
  }
  
  private func handleSetSubtitle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    // TODO: Implement subtitle track selection
    result(true)
  }
  
  private func handleGetAvailableSubtitles(result: @escaping FlutterResult) {
    // TODO: Get available subtitle tracks
    result([])
  }
}
