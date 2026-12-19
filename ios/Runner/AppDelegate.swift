import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = LocalNotificationsHandler.shared
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let notificationsRegistrar = engineBridge.pluginRegistry.registrar(
      forPlugin: "CatCompanionNotifications"
    ) {
      LocalNotificationsHandler.register(with: notificationsRegistrar)
    }
    if let assistantRegistrar = engineBridge.pluginRegistry.registrar(
      forPlugin: "CatCompanionAssistant"
    ) {
      FoundationModelsHandler.register(with: assistantRegistrar)
    }
  }
}
