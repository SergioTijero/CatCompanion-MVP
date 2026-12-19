import Flutter
import Foundation

#if canImport(FoundationModels)
import FoundationModels
#endif

final class FoundationModelsHandler: NSObject, FlutterPlugin {
  private static let channelName = "com.sergiotijero.catCompanion/assistant"

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: channelName,
      binaryMessenger: registrar.messenger()
    )
    let instance = FoundationModelsHandler()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "checkAvailability":
      result(["status": currentAvailabilityStatus()])

    case "respond":
      guard let args = call.arguments as? [String: Any],
            let instructions = args["instructions"] as? String,
            let prompt = args["prompt"] as? String else {
        result(
          FlutterError(
            code: "INVALID_ARGUMENTS",
            message: "Missing instructions or prompt",
            details: nil
          )
        )
        return
      }
      respond(instructions: instructions, prompt: prompt, result: result)

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func currentAvailabilityStatus() -> String {
    #if canImport(FoundationModels)
    if #available(iOS 26.0, *) {
      switch SystemLanguageModel.default.availability {
      case .available:
        return "available"
      case .unavailable(let reason):
        switch reason {
        case .deviceNotEligible:
          return "device_not_eligible"
        case .appleIntelligenceNotEnabled:
          return "apple_intelligence_not_enabled"
        case .modelNotReady:
          return "model_not_ready"
        @unknown default:
          return "unavailable"
        }
      }
    }
    return "unsupported_os"
    #else
    return "unavailable"
    #endif
  }

  private func respond(
    instructions: String,
    prompt: String,
    result: @escaping FlutterResult
  ) {
    #if canImport(FoundationModels)
    guard #available(iOS 26.0, *) else {
      result(
        FlutterError(
          code: "UNSUPPORTED_OS",
          message: "Apple Foundation Models requires iOS 26 or later.",
          details: nil
        )
      )
      return
    }
    guard SystemLanguageModel.default.availability == .available else {
      result(
        FlutterError(
          code: "MODEL_UNAVAILABLE",
          message: "Apple Foundation Models is unavailable (\(currentAvailabilityStatus())).",
          details: nil
        )
      )
      return
    }
    Task {
      do {
        let session = LanguageModelSession(
          model: .default,
          instructions: Instructions(instructions)
        )
        let response = try await session.respond(to: Prompt(prompt))
        DispatchQueue.main.async {
          result(["content": response.content])
        }
      } catch {
        DispatchQueue.main.async {
          result(
            FlutterError(
              code: "GENERATION_ERROR",
              message: error.localizedDescription,
              details: nil
            )
          )
        }
      }
    }
    #else
    result(
      FlutterError(
        code: "MODEL_UNAVAILABLE",
        message: "FoundationModels framework is not available in this SDK.",
        details: nil
      )
    )
    #endif
  }
}
