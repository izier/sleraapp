import Flutter
import AVFoundation
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let voiceSynthesizer = AVSpeechSynthesizer()
  private let cookingVoiceChannel = "bumbu/cooking_voice_guide"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let controller = window?.rootViewController as? FlutterViewController {
      registerCookingVoiceChannel(messenger: controller.binaryMessenger)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "CookingVoiceGuide") {
      registerCookingVoiceChannel(messenger: registrar.messenger())
    }
  }

  private func registerCookingVoiceChannel(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: cookingVoiceChannel, binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(nil)
        return
      }

      switch call.method {
      case "speak":
        guard
          let args = call.arguments as? [String: Any],
          let text = args["text"] as? String
        else {
          result(nil)
          return
        }
        let languageCode = args["languageCode"] as? String ?? "en"
        let speechRate = args["speechRate"] as? Double ?? 1.0
        let interrupt = args["interrupt"] as? Bool ?? true
        self.speak(
          text: text,
          languageCode: languageCode,
          speechRate: speechRate,
          interrupt: interrupt
        )
        result(nil)
      case "stop":
        self.voiceSynthesizer.stopSpeaking(at: .immediate)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func speak(text: String, languageCode: String, speechRate: Double, interrupt: Bool) {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    if trimmed.isEmpty {
      return
    }
    if interrupt {
      voiceSynthesizer.stopSpeaking(at: .immediate)
    }
    let utterance = AVSpeechUtterance(string: trimmed)
    utterance.voice = AVSpeechSynthesisVoice(
      language: languageCode.lowercased().hasPrefix("id") ? "id-ID" : "en-US"
    )
    let normalizedRate = min(max(speechRate, 0.6), 1.4)
    utterance.rate = Float(AVSpeechUtteranceDefaultSpeechRate * normalizedRate)
    voiceSynthesizer.speak(utterance)
  }
}
