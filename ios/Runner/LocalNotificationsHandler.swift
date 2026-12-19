import Flutter
import UIKit
import UserNotifications

final class LocalNotificationsHandler: NSObject, FlutterPlugin, UNUserNotificationCenterDelegate {
  static let shared = LocalNotificationsHandler()
  private static let channelName = "com.sergiotijero.catCompanion/notifications"
  private static let idPrefix = "cat_companion_reminder_"
  private static let testId = "cat_companion_test"

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: channelName,
      binaryMessenger: registrar.messenger()
    )
    UNUserNotificationCenter.current().delegate = shared
    registrar.addMethodCallDelegate(shared, channel: channel)
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    completionHandler([.banner, .list, .sound])
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let center = UNUserNotificationCenter.current()
    switch call.method {
    case "getAuthorizationStatus":
      center.getNotificationSettings { settings in
        let status: String
        switch settings.authorizationStatus {
        case .authorized:
          status = "authorized"
        case .provisional:
          status = "provisional"
        case .denied:
          status = "denied"
        case .ephemeral:
          status = "authorized"
        case .notDetermined:
          status = "notDetermined"
        @unknown default:
          status = "notDetermined"
        }
        DispatchQueue.main.async {
          result(status)
        }
      }

    case "requestPermission":
      center.requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
        DispatchQueue.main.async {
          if let error = error {
            result(
              FlutterError(
                code: "NOTIFICATION_PERMISSION_ERROR",
                message: error.localizedDescription,
                details: nil
              )
            )
          } else {
            result(granted)
          }
        }
      }

    case "schedule":
      guard let args = call.arguments as? [String: Any],
            let id = args["id"] as? Int,
            let title = args["title"] as? String,
            let body = args["body"] as? String,
            let year = args["year"] as? Int,
            let month = args["month"] as? Int,
            let day = args["day"] as? Int,
            let hour = args["hour"] as? Int,
            let minute = args["minute"] as? Int else {
        result(
          FlutterError(
            code: "INVALID_ARGUMENTS",
            message: "Missing reminder scheduling parameters",
            details: nil
          )
        )
        return
      }
      var dateComponents = DateComponents()
      dateComponents.year = year
      dateComponents.month = month
      dateComponents.day = day
      dateComponents.hour = hour
      dateComponents.minute = minute

      let content = UNMutableNotificationContent()
      content.title = title
      content.body = body
      content.sound = .default

      let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: false)
      let identifier = "\(Self.idPrefix)\(id)"
      let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
      center.removePendingNotificationRequests(withIdentifiers: [identifier])
      center.add(request) { error in
        DispatchQueue.main.async {
          if let error = error {
            result(
              FlutterError(
                code: "SCHEDULE_ERROR",
                message: error.localizedDescription,
                details: nil
              )
            )
          } else {
            result(nil)
          }
        }
      }

    case "cancel":
      guard let args = call.arguments as? [String: Any],
            let id = args["id"] as? Int else {
        result(nil)
        return
      }
      let identifier = "\(Self.idPrefix)\(id)"
      center.removePendingNotificationRequests(withIdentifiers: [identifier])
      center.removeDeliveredNotifications(withIdentifiers: [identifier])
      result(nil)

    case "sendTestNotification":
      let args = call.arguments as? [String: Any]
      let title = (args?["title"] as? String) ?? "Cat Companion"
      let body = (args?["body"] as? String) ?? "Aviso de prueba programado."
      let content = UNMutableNotificationContent()
      content.title = title
      content.body = body
      content.sound = .default
      let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)
      let request = UNNotificationRequest(identifier: Self.testId, content: content, trigger: trigger)
      center.removePendingNotificationRequests(withIdentifiers: [Self.testId])
      center.add(request) { error in
        DispatchQueue.main.async {
          if let error = error {
            result(
              FlutterError(
                code: "TEST_NOTIFICATION_ERROR",
                message: error.localizedDescription,
                details: nil
              )
            )
          } else {
            result(nil)
          }
        }
      }

    case "getPendingIds":
      center.getPendingNotificationRequests { requests in
        let ids = requests.compactMap { request -> Int? in
          guard request.identifier.hasPrefix(Self.idPrefix) else { return nil }
          return Int(request.identifier.dropFirst(Self.idPrefix.count))
        }
        DispatchQueue.main.async {
          result(ids)
        }
      }

    case "openSettings":
      DispatchQueue.main.async {
        if let url = URL(string: UIApplication.openSettingsURLString) {
          UIApplication.shared.open(url)
        }
        result(nil)
      }

    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
