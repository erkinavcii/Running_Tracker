import Flutter
import UIKit
import UserNotifications
import flutter_foreground_task

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    // The run is tracked in flutter_foreground_task's own engine; it needs
    // the plugins (raw_gnss, TTS, database) registered there too.
    SwiftFlutterForegroundTaskPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    registerScreenChannel()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// iOS side of lib/core/services/screen.dart (Android: MainActivity's
  /// FLAG_KEEP_SCREEN_ON): keeps the display on during the live run screen.
  private func registerScreenChannel() {
    guard let registrar = self.registrar(forPlugin: "SprintTrackerScreen") else { return }
    let channel = FlutterMethodChannel(name: "sprint_tracker/screen", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "keepOn":
        UIApplication.shared.isIdleTimerDisabled = (call.arguments as? Bool) == true
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
