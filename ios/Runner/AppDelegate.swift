import Flutter
import UIKit
import UserNotifications
import FirebaseCore
import FirebaseMessaging

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Firebase is also initialized from Dart; this helps early Messaging setup.
    if FirebaseApp.app() == nil {
      FirebaseApp.configure()
    }

    // Show notifications while app is in foreground
    UNUserNotificationCenter.current().delegate = self

    // Register for APNs — required before FCM getToken() works on iOS
    application.registerForRemoteNotifications()

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }

  override func application(
    _ application: UIApplication,
    didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
  ) {
    // CRITICAL for TestFlight/App Store:
    // Debug builds → APNs sandbox. Release/TestFlight → APNs production.
    // If FCM gets the wrong type, pushes work in simulator/debug but not TestFlight.
#if DEBUG
    Messaging.messaging().setAPNSToken(deviceToken, type: .sandbox)
    NSLog("APNs token registered (sandbox/debug)")
#else
    Messaging.messaging().setAPNSToken(deviceToken, type: .prod)
    NSLog("APNs token registered (production/TestFlight)")
#endif
    super.application(application, didRegisterForRemoteNotificationsWithDeviceToken: deviceToken)
  }

  override func application(
    _ application: UIApplication,
    didFailToRegisterForRemoteNotificationsWithError error: Error
  ) {
    NSLog("APNs registration failed: \(error.localizedDescription)")
    super.application(application, didFailToRegisterForRemoteNotificationsWithError: error)
  }

  // After the user taps Allow on the notification prompt, re-register so
  // Firebase Messaging receives a fresh APNs device token.
  override func applicationDidBecomeActive(_ application: UIApplication) {
    application.registerForRemoteNotifications()
    super.applicationDidBecomeActive(application)
  }
}
