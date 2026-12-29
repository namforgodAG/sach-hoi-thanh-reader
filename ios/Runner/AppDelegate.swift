import AVFoundation
import Flutter
import MediaPlayer
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var bgChannel: FlutterMethodChannel?
  private var remoteCommandsRegistered = false

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    configureAudioSession()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "com.hoithanh.church_reading_app/background_audio",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    self.bgChannel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return }
      switch call.method {
      case "updateNowPlaying":
        if let args = call.arguments as? [String: Any] {
          self.updateNowPlaying(args: args)
        }
        result(true)
      case "clearNowPlaying":
        self.clearNowPlaying()
        result(true)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    registerRemoteCommands()
  }

  /// Kích hoạt AVAudioSession (.playback + .spokenAudio) giúp iOS phát tiếp khi khóa màn hình
  /// và tự động hiển thị sóng âm + điều khiển trong Dynamic Island khi mở app khác song song.
  private func configureAudioSession() {
    let session = AVAudioSession.sharedInstance()
    do {
      try session.setCategory(
        .playback,
        mode: .spokenAudio,
        options: [.allowBluetooth, .allowBluetoothA2DP, .allowAirPlay]
      )
      try session.setActive(true)
    } catch {
      NSLog("VieNeuAudioSession error: %@", error.localizedDescription)
    }
  }

  private func updateNowPlaying(args: [String: Any]) {
    configureAudioSession()
    UIApplication.shared.beginReceivingRemoteControlEvents()

    let bookTitle = args["bookTitle"] as? String ?? "Sách Hội Thánh"
    let chapterTitle = args["chapterTitle"] as? String ?? ""
    let voiceName = args["voiceName"] as? String ?? "VieNeu ONNX"
    let isPlaying = args["isPlaying"] as? Bool ?? false
    let speed = args["speed"] as? Double ?? 1.0
    let sentenceIndex = args["sentenceIndex"] as? Int ?? 0
    let totalSentences = max(1, args["totalSentences"] as? Int ?? 1)

    var info: [String: Any] = [
      MPMediaItemPropertyTitle: bookTitle,
      MPMediaItemPropertyArtist: "\(chapterTitle) • \(voiceName)",
      MPMediaItemPropertyAlbumTitle: "Sách Hội Thánh",
      MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? speed : 0.0,
      MPMediaItemPropertyPlaybackDuration: Double(totalSentences * 6),
      MPNowPlayingInfoPropertyElapsedPlaybackTime: Double(sentenceIndex * 6),
    ]

    if let iconImage = UIImage(named: "AppIcon") {
      info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: iconImage.size) { _ in
        iconImage
      }
    }

    MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    if #available(iOS 13.0, *) {
      MPNowPlayingInfoCenter.default().playbackState = isPlaying ? .playing : .paused
    }
  }

  private func clearNowPlaying() {
    MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    if #available(iOS 13.0, *) {
      MPNowPlayingInfoCenter.default().playbackState = .stopped
    }
  }

  private func registerRemoteCommands() {
    if remoteCommandsRegistered { return }
    remoteCommandsRegistered = true
    let center = MPRemoteCommandCenter.shared()

    center.playCommand.isEnabled = true
    center.playCommand.addTarget { [weak self] _ in
      self?.bgChannel?.invokeMethod("remoteAction", arguments: "play")
      return .success
    }

    center.pauseCommand.isEnabled = true
    center.pauseCommand.addTarget { [weak self] _ in
      self?.bgChannel?.invokeMethod("remoteAction", arguments: "pause")
      return .success
    }

    center.togglePlayPauseCommand.isEnabled = true
    center.togglePlayPauseCommand.addTarget { [weak self] _ in
      self?.bgChannel?.invokeMethod("remoteAction", arguments: "toggle")
      return .success
    }

    center.nextTrackCommand.isEnabled = true
    center.nextTrackCommand.addTarget { [weak self] _ in
      self?.bgChannel?.invokeMethod("remoteAction", arguments: "next")
      return .success
    }

    center.previousTrackCommand.isEnabled = true
    center.previousTrackCommand.addTarget { [weak self] _ in
      self?.bgChannel?.invokeMethod("remoteAction", arguments: "previous")
      return .success
    }

    center.skipForwardCommand.isEnabled = true
    center.skipForwardCommand.preferredIntervals = [15]
    center.skipForwardCommand.addTarget { [weak self] _ in
      self?.bgChannel?.invokeMethod("remoteAction", arguments: "next")
      return .success
    }

    center.skipBackwardCommand.isEnabled = true
    center.skipBackwardCommand.preferredIntervals = [15]
    center.skipBackwardCommand.addTarget { [weak self] _ in
      self?.bgChannel?.invokeMethod("remoteAction", arguments: "previous")
      return .success
    }
  }
}
